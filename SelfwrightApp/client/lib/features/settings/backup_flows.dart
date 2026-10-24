import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/context.dart';
import '../../app/providers.dart';
import '../../core/backup/backup_codec.dart';
import '../../core/time/local_date.dart';

/// Encrypts a backup with a new password and hands it to the share sheet,
/// so it can go to Files, Drive or iCloud.
Future<void> exportBackup(BuildContext context, ProviderContainer ref) async {
  final l = context.l10n;
  final password = await _askPassword(context, confirm: true);
  if (password == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  final bytes = await _withProgress(
    context,
    l.backupWorking,
    () => BackupCodec.create(ref.read(databaseProvider), password),
  );
  if (bytes == null) return;
  final today = LocalDate.of(ref.read(clockProvider)());
  await _share(bytes, 'selfwright-backup-${today.toIso()}.swbackup');
  await ref
      .read(deviceSettingsProvider.notifier)
      .change((s) => s.copyWith(lastBackupAt: ref.read(clockProvider)()));
  messenger.showSnackBar(SnackBar(content: Text(l.backupDone)));
}

/// Restores a backup file. Newer changes on this phone are kept.
Future<void> importBackup(BuildContext context, ProviderContainer ref) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final file = await FilePicker.pickFile();
  if (file == null || !context.mounted) return;
  final bytes = await file.readAsBytes();
  if (!context.mounted) return;
  final password = await _askPassword(context, confirm: false);
  if (password == null || !context.mounted) return;
  try {
    final changed = await _withProgress(context, l.restoreWorking, () async {
      final tables = await BackupCodec.open(bytes, password);
      return BackupCodec.restore(ref.read(databaseProvider), tables);
    }, rethrowErrors: true);
    if (changed != null) {
      messenger.showSnackBar(SnackBar(content: Text(l.restoreDone(changed))));
    }
  } on BackupPasswordException {
    messenger.showSnackBar(SnackBar(content: Text(l.restoreWrongPassword)));
  } on BackupFormatException {
    messenger.showSnackBar(SnackBar(content: Text(l.restoreUnsupported)));
  }
}

/// Readable copies for data portability. Not encrypted.
Future<void> exportReadable(
  BuildContext context,
  ProviderContainer ref, {
  required bool csv,
}) async {
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final db = ref.read(databaseProvider);
  final text = csv
      ? await BackupCodec.exportEventsCsv(db)
      : await BackupCodec.exportJson(db);
  final today = LocalDate.of(ref.read(clockProvider)());
  await _share(
    Uint8List.fromList(utf8.encode(text)),
    'selfwright-${today.toIso()}.${csv ? 'csv' : 'json'}',
  );
  messenger.showSnackBar(SnackBar(content: Text(l.exportDone)));
}

Future<void> _share(Uint8List bytes, String name) async {
  final directory = await getTemporaryDirectory();
  final file = File(p.join(directory.path, name));
  await file.writeAsBytes(bytes, flush: true);
  await SharePlus.instance.share(ShareParams(files: [XFile(file.path)]));
}

Future<T?> _withProgress<T>(
  BuildContext context,
  String message,
  Future<T> Function() work, {
  bool rethrowErrors = false,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (context) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 20),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    ),
  );
  try {
    return await work();
  } on Object {
    if (rethrowErrors) rethrow;
    return null;
  } finally {
    navigator.pop();
  }
}

Future<String?> _askPassword(BuildContext context, {required bool confirm}) =>
    showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => _PasswordDialog(confirm: confirm),
    );

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.confirm});

  final bool confirm;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _submit() {
    final l = context.l10n;
    if (widget.confirm) {
      if (_first.text.length < BackupCodec.minPasswordLength) {
        setState(() => _error = l.passwordTooShort);
        return;
      }
      if (_first.text != _second.text) {
        setState(() => _error = l.passwordMismatch);
        return;
      }
    } else if (_first.text.isEmpty) {
      return;
    }
    Navigator.pop(context, _first.text);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(
        widget.confirm ? l.backupPasswordTitle : l.restorePasswordTitle,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.confirm) ...[
            Text(l.backupPasswordBody),
            const SizedBox(height: 16),
          ],
          TextField(
            key: const Key('backup-password'),
            controller: _first,
            autofocus: true,
            obscureText: true,
            decoration: InputDecoration(labelText: l.passwordLabel),
            onSubmitted: (_) => widget.confirm ? null : _submit(),
          ),
          if (widget.confirm) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('backup-password-repeat'),
              controller: _second,
              obscureText: true,
              decoration: InputDecoration(labelText: l.passwordRepeat),
              onSubmitted: (_) => _submit(),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.ok)),
      ],
    );
  }
}
