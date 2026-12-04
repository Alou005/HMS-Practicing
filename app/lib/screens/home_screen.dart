import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../utils/lao.dart';
import 'celebration_screen.dart';
import 'practice_screen.dart';

class HomeScreen extends StatelessWidget {
  final HomeData home;
  final Future<void> Function() onRefresh;
  const HomeScreen({super.key, required this.home, required this.onRefresh});

  Future<void> _start(BuildContext context) async {
    if (home.set.isEmpty) {
      showSnack(context, 'ມື້ນີ້ຍັງບໍ່ມີຄລິບຝຶກ — ກະລຸນາແຈ້ງ Admin ໃຫ້ເພີ່ມຄລິບ', error: true);
      return;
    }
    final result = await Navigator.of(context).push<CompleteResult>(
      MaterialPageRoute(builder: (_) => PracticeScreen(home: home)),
    );
    if (result != null && context.mounted) {
      await Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CelebrationScreen(result: result, date: home.today),
      ));
    }
    await onRefresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = home.streak;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // ---- ຫົວ ----
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ສະບາຍດີ, ${home.displayName} 👋',
                      style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800, color: HmsColors.primaryDark)),
                  Text(laoDate(home.today, weekday: true), style: t.bodyMedium?.copyWith(color: HmsColors.muted)),
                ]),
              ),
              Image.asset('assets/branding/logo_full.png', height: 56),
            ]),
            const SizedBox(height: 20),

            // ---- Streak ----
            Container(
              decoration: BoxDecoration(
                gradient: HmsColors.brandGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: HmsColors.primary.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8)),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: Text(s.current > 0 ? '🔥' : '🌱', style: const TextStyle(fontSize: 40)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${s.current} ມື້',
                          style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w900, color: Colors.white)),
                      Text(s.current > 0 ? 'Streak ຕິດຕໍ່ກັນ' : 'ເລີ່ມ Streak ໃໝ່ມື້ນີ້ເລີຍ!',
                          style: t.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                    ]),
                  ),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    _Pill(text: '⭐ ${s.totalPoints}'),
                    const SizedBox(height: 8),
                    Tooltip(
                      message: 'Streak Freeze: ປ້ອງກັນ Streak ຂາດອັດຕະໂນມັດ ເມື່ອລືມຊ້ອມ 1 ມື້',
                      child: _Pill(text: '🧊 x${s.freezesLeft}'),
                    ),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ---- ປຸ່ມໃຫຍ່ ----
            _StatusBanner(done: home.done, sessionsDone: home.sessionsDone, sessionsRequired: home.sessionsRequired),
            const SizedBox(height: 12),
            SizedBox(
              height: 72,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: home.done ? HmsColors.success : HmsColors.primary,
                  textStyle: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                ),
                onPressed: () => _start(context),
                icon: Icon(home.done ? Icons.replay : Icons.play_arrow_rounded, size: 32),
                label: Text(home.done
                    ? 'ຊ້ອມອີກຄັ້ງ'
                    : home.sessionsRequired > 1
                        ? 'ເລີ່ມຊ້ອມຄັ້ງທີ ${home.sessionsDone + 1}/${home.sessionsRequired}'
                        : 'ເລີ່ມຕົ້ນ Daily Practice'),
              ),
            ),
            const SizedBox(height: 24),

            // ---- ຄລິບມື້ນີ້ ----
            Row(children: [
              Text('ຊຸດຝຶກມື້ນີ້', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
              const Spacer(),
              Text('⏱ ${minutesText(home.totalSeconds)}', style: t.bodyMedium?.copyWith(color: HmsColors.muted)),
            ]),
            const SizedBox(height: 8),
            if (home.set.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(18),
                  child: Text('ຍັງບໍ່ມີຄລິບໃນລະບົບ — Admin ສາມາດເພີ່ມໄດ້ໃນແຖບ Admin'),
                ),
              )
            else
              Card(
                child: Column(
                  children: [
                    for (final e in home.set)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: HmsColors.bg,
                          child: Text(e.emoji, style: const TextStyle(fontSize: 20)),
                        ),
                        title: Text(e.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(e.categoryLabel),
                        trailing: Text(formatDuration(e.durationSec)),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),

            // ---- ທີມມື້ນີ້ ----
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('ທີມ ${home.teamName} ມື້ນີ້',
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 14,
                      value: home.teamTotal == 0 ? 0 : home.teamDone / home.teamTotal,
                      backgroundColor: HmsColors.bg,
                      color: HmsColors.success,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('ຊ້ອມແລ້ວ ${home.teamDone} / ${home.teamTotal} ຄົນ', style: t.bodyMedium),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  const _Pill({required this.text});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
      );
}

class _StatusBanner extends StatelessWidget {
  final bool done;
  final int sessionsDone, sessionsRequired;
  const _StatusBanner({required this.done, this.sessionsDone = 0, this.sessionsRequired = 1});

  @override
  Widget build(BuildContext context) {
    final color = done ? HmsColors.success : HmsColors.fire;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        Text(done ? '✅' : '⭕', style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            done
                ? 'ມື້ນີ້ຊ້ອມຄົບແລ້ວ ເກັ່ງຫຼາຍ!'
                : sessionsRequired > 1
                    ? 'ມື້ນີ້ຊ້ອມແລ້ວ $sessionsDone/$sessionsRequired ຄັ້ງ — ຍັງເຫຼືອ ${sessionsRequired - sessionsDone} ຄັ້ງ'
                    : 'ມື້ນີ້ຍັງບໍ່ທັນຊ້ອມ',
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          ),
        ),
      ]),
    );
  }
}
