import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/lao.dart';

/// ຮູບໂປຣໄຟລ໌ແບບຕົວອັກສອນຫຍໍ້ ພ້ອມສີປະຈຳຕົວ
class Avatar extends StatelessWidget {
  final String name;
  final String? url;
  final double radius;
  const Avatar({super.key, required this.name, this.url, this.radius = 22});

  static const _palette = [
    Color(0xFF6C3BD1), Color(0xFFFF8A00), Color(0xFF2EB872), Color(0xFF3FA9F5),
    Color(0xFFE5484D), Color(0xFF00A3A3), Color(0xFFB5179E), Color(0xFF7D5A50),
  ];

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : String.fromCharCodes(trimmed.runes.take(1));
    final color = _palette[trimmed.hashCode.abs() % _palette.length];
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: color,
      child: Text(initial,
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: radius * 0.85)),
    );
    final u = url;
    if (u == null || u.isEmpty) return fallback;
    final px = (radius * 2 * MediaQuery.devicePixelRatioOf(context)).round();
    return ClipOval(
      child: SizedBox(
        width: radius * 2,
        height: radius * 2,
        child: Image.network(
          u,
          fit: BoxFit.cover,
          cacheWidth: px,
          gaplessPlayback: true,
          loadingBuilder: (_, child, progress) => progress == null ? child : fallback,
          errorBuilder: (_, __, ___) => fallback,
        ),
      ),
    );
  }
}

/// ປະຕິທິນແບບ GitHub Contribution Graph
class PracticeHeatmap extends StatelessWidget {
  final Set<DateTime> practiced;
  final Set<DateTime> freezes;
  final DateTime today;
  final int weeks;
  const PracticeHeatmap({
    super.key,
    required this.practiced,
    required this.today,
    this.freezes = const {},
    this.weeks = 17,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // ເລີ່ມວັນຈັນຂອງ (weeks-1) ອາທິດກ່ອນ
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final start = DateTime(thisMonday.year, thisMonday.month, thisMonday.day - 7 * (weeks - 1));

    return LayoutBuilder(builder: (context, c) {
      final labelW = 22.0;
      final cell = ((c.maxWidth - labelW) / weeks).clamp(8.0, 22.0);
      final box = cell - 3;
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ຊື່ເດືອນ
        Row(children: [
          SizedBox(width: labelW),
          for (var w = 0; w < weeks; w++)
            SizedBox(
              width: cell,
              child: Builder(builder: (_) {
                final d = DateTime(start.year, start.month, start.day + 7 * w);
                final showLabel = w == 0 || d.day <= 7;
                return showLabel
                    ? Text(laoMonthsShort[d.month - 1],
                        overflow: TextOverflow.visible, softWrap: false, style: t.labelSmall)
                    : const SizedBox();
              }),
            ),
        ]),
        const SizedBox(height: 2),
        for (var dow = 0; dow < 7; dow++)
          Row(children: [
            SizedBox(
              width: labelW,
              child: dow % 2 == 0 ? Text(laoWeekdaysShort[dow], style: t.labelSmall) : null,
            ),
            for (var w = 0; w < weeks; w++)
              Builder(builder: (_) {
                final d = DateTime(start.year, start.month, start.day + 7 * w + dow);
                Color color;
                if (d.isAfter(today)) {
                  color = Colors.transparent;
                } else if (practiced.contains(d)) {
                  color = HmsColors.success;
                } else if (freezes.contains(d)) {
                  color = HmsColors.ice.withValues(alpha: 0.6);
                } else {
                  color = const Color(0xFFEAE6F2);
                }
                return Container(
                  width: box,
                  height: box,
                  margin: const EdgeInsets.all(1.5),
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(3),
                    border: d == today ? Border.all(color: HmsColors.primary, width: 1.5) : null,
                  ),
                );
              }),
          ]),
        const SizedBox(height: 8),
        Row(children: [
          _legend(HmsColors.success, 'ຊ້ອມແລ້ວ', t),
          const SizedBox(width: 12),
          _legend(HmsColors.ice.withValues(alpha: 0.6), 'ໃຊ້ Freeze', t),
          const SizedBox(width: 12),
          _legend(const Color(0xFFEAE6F2), 'ບໍ່ໄດ້ຊ້ອມ', t),
        ]),
      ]);
    });
  }

  Widget _legend(Color c, String label, TextTheme t) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: t.labelSmall),
      ]);
}

/// ກາຟແທ່ງ: ຈຳນວນມື້ທີ່ຊ້ອມ ຕໍ່ອາທິດ (8 ອາທິດຫຼ້າສຸດ)
class WeeklyBars extends StatelessWidget {
  final Set<DateTime> practiced;
  final DateTime today;
  final int weeks;
  const WeeklyBars({super.key, required this.practiced, required this.today, this.weeks = 8});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final thisMonday = today.subtract(Duration(days: today.weekday - 1));
    final data = <(DateTime, int)>[];
    for (var w = weeks - 1; w >= 0; w--) {
      final mon = DateTime(thisMonday.year, thisMonday.month, thisMonday.day - 7 * w);
      var c = 0;
      for (var i = 0; i < 7; i++) {
        if (practiced.contains(DateTime(mon.year, mon.month, mon.day + i))) c++;
      }
      data.add((mon, c));
    }
    return SizedBox(
      height: 150,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final (mon, c) in data)
            Expanded(
              child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                Text('$c', style: t.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Container(
                  height: 100 * c / 7 + 2,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: c == 7 ? HmsColors.fire : HmsColors.primary.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                const SizedBox(height: 4),
                Text('${mon.day}/${mon.month}', style: t.labelSmall),
              ]),
            ),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      );
}
