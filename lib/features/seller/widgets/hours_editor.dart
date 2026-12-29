import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../data/models/models.dart';

/// Edit opening hours for each weekday.
class HoursEditor extends StatelessWidget {
  const HoursEditor({super.key, required this.hours, required this.onChanged});

  final List<DayHours> hours;
  final ValueChanged<List<DayHours>> onChanged;

  DayHours _for(int d) =>
      hours.where((h) => h.weekday == d).firstOrNull ?? DayHours(weekday: d);

  Future<int?> _pick(BuildContext context, int minutes) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  void _update(DayHours h) {
    onChanged([
      for (final d in AppDate.weekOrder) d == h.weekday ? h : _for(d),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final d in AppDate.weekOrder)
          Builder(builder: (context) {
            final h = _for(d);
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(
                    width: 76,
                    child: Text(AppDate.weekdays[d]!, style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                  Switch(value: h.isOpen, onChanged: (v) => _update(h.copyWith(isOpen: v))),
                  const SizedBox(width: 6),
                  if (!h.isOpen)
                    const Text('مسكّر', style: TextStyle(color: AppColors.textMuted))
                  else ...[
                    _TimeButton(
                      label: AppDate.minutesOfDay(h.openMinute),
                      onTap: () async {
                        final m = await _pick(context, h.openMinute);
                        if (m != null && m < h.closeMinute) _update(h.copyWith(openMinute: m));
                      },
                    ),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('-')),
                    _TimeButton(
                      label: AppDate.minutesOfDay(h.closeMinute),
                      onTap: () async {
                        final m = await _pick(context, h.closeMinute);
                        if (m != null && m > h.openMinute) _update(h.copyWith(closeMinute: m));
                      },
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
        ),
      );
}
