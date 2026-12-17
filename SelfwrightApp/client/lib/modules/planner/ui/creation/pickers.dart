import 'package:flutter/material.dart';

import '../../../../app/context.dart';
import '../../../../app/style.dart';
import '../../../../app/theme.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/time/time_zones.dart';
import '../labels.dart';

Future<LocalDate?> pickDate(
  BuildContext context,
  LocalDate initial, {
  LocalDate? first,
}) async {
  final picked = await showDatePicker(
    context: context,
    initialDate: DateTime(initial.year, initial.month, initial.day),
    firstDate: first == null
        ? DateTime(2000)
        : DateTime(first.year, first.month, first.day),
    lastDate: DateTime(2100),
  );
  return picked == null ? null : LocalDate.of(picked);
}

Future<int?> pickTime(BuildContext context, int? initialMinute) async {
  final start = initialMinute ?? 9 * 60;
  final picked = await showTimePicker(
    context: context,
    initialTime: TimeOfDay(hour: start ~/ 60, minute: start % 60),
  );
  return picked == null ? null : picked.hour * 60 + picked.minute;
}

/// Hours and minutes, up to 24 hours. Durations may run past midnight.
Future<int?> pickDuration(BuildContext context, int initial) => showDialog<int>(
  context: context,
  builder: (context) => _DurationDialog(initial: initial),
);

class _DurationDialog extends StatefulWidget {
  const _DurationDialog({required this.initial});

  final int initial;

  @override
  State<_DurationDialog> createState() => _DurationDialogState();
}

class _DurationDialogState extends State<_DurationDialog> {
  late int hours = widget.initial ~/ 60;
  late int minutes = (widget.initial % 60) ~/ 5 * 5;

  int get total => hours * 60 + minutes;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
      title: Text(l.qDuration),
      content: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: hours,
              items: [
                for (var h = 0; h <= 24; h++)
                  DropdownMenuItem(value: h, child: Text(l.durationHours(h))),
              ],
              onChanged: (v) => setState(() {
                hours = v ?? 0;
                if (hours == 24) minutes = 0;
              }),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: minutes,
              items: [
                for (var m = 0; m < 60; m += 5)
                  DropdownMenuItem(value: m, child: Text(l.durationMinutes(m))),
              ],
              onChanged: hours == 24
                  ? null
                  : (v) => setState(() => minutes = v ?? 0),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          onPressed: total > 0 ? () => Navigator.pop(context, total) : null,
          child: Text(durationText(l, total == 0 ? 5 : total)),
        ),
      ],
    );
  }
}

/// A searchable list of time zones.
Future<String?> pickTimeZone(BuildContext context, String? current) =>
    showAppSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (context) => _ZoneSheet(current: current),
    );

class _ZoneSheet extends StatefulWidget {
  const _ZoneSheet({this.current});

  final String? current;

  @override
  State<_ZoneSheet> createState() => _ZoneSheetState();
}

class _ZoneSheetState extends State<_ZoneSheet> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final zones = TimeZones.zoneIds
        .where((z) => z.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: context.l10n.fieldTimeZone,
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: zones.length,
              itemBuilder: (context, i) => ListTile(
                title: Text(zones[i].replaceAll('_', ' ')),
                selected: zones[i] == widget.current,
                onTap: () => Navigator.pop(context, zones[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A large tappable answer, used by the guided questions.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.selected = false,
    required this.onTap,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            PlannerShapes.of(context).tileRadius,
          ),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: colors.primary),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
                if (selected) Icon(Icons.check_circle, color: colors.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
