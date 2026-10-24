import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../context.dart';
import '../providers.dart';

/// How long the app may sit in the background before App lock asks again.
const relockAfter = Duration(minutes: 5);

/// Covers the app with an unlock screen on a cold start, and after a while
/// in the background, when App lock is on. The app stays built underneath
/// so nothing is lost, but none of it is visible.
class LockGate extends ConsumerStatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LockGate> createState() => _LockGateState();
}

class _LockGateState extends ConsumerState<LockGate>
    with WidgetsBindingObserver {
  late bool locked;
  DateTime? _hiddenAt;

  @override
  void initState() {
    super.initState();
    final settings = ref.read(deviceSettingsProvider);
    locked = settings.appLock && !settings.isFirstRun;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _hiddenAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final hiddenAt = _hiddenAt;
      _hiddenAt = null;
      if (hiddenAt != null &&
          ref.read(deviceSettingsProvider).appLock &&
          DateTime.now().difference(hiddenAt) >= relockAfter) {
        setState(() => locked = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Offstage(offstage: locked, child: widget.child),
      if (locked)
        UnlockScreen(onUnlocked: () => setState(() => locked = false)),
    ],
  );
}

class UnlockScreen extends ConsumerStatefulWidget {
  const UnlockScreen({super.key, required this.onUnlocked});

  final VoidCallback onUnlocked;

  @override
  ConsumerState<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends ConsumerState<UnlockScreen> {
  bool busy = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
  }

  Future<void> _unlock() async {
    if (busy) return;
    setState(() => busy = true);
    final ok = await ref
        .read(authenticatorProvider)
        .authenticate(context.l10n.unlockReason);
    if (!mounted) return;
    setState(() {
      busy = false;
      failed = !ok;
    });
    if (ok) widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 48,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 20),
                Text(l.lockedTitle, style: theme.textTheme.headlineSmall),
                if (failed) ...[
                  const SizedBox(height: 8),
                  Text(l.unlockFailed),
                ],
                const SizedBox(height: 24),
                FilledButton.icon(
                  key: const Key('unlock'),
                  onPressed: busy ? null : _unlock,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(l.unlockButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
