import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../utils/lao.dart';

/// ໜ້າສະຫຼອງຫຼັງຊ້ອມສຳເລັດ (ຄ້າຍ Duolingo)
class CelebrationScreen extends StatefulWidget {
  final CompleteResult result;
  final DateTime date;
  const CelebrationScreen({super.key, required this.result, required this.date});

  @override
  State<CelebrationScreen> createState() => _CelebrationScreenState();
}

class _CelebrationScreenState extends State<CelebrationScreen> with SingleTickerProviderStateMixin {
  late final ConfettiController _confetti = ConfettiController(duration: const Duration(seconds: 3));
  late final AnimationController _pop =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  final _note = TextEditingController();
  int? _mood;
  bool _saving = false;
  bool _saved = false;

  static const _praise = [
    'ເກັ່ງຫຼາຍ! ສຽງຂອງເຈົ້າດີຂຶ້ນທຸກມື້ 🎶',
    'ສຸດຍອດ! ຮັກສາຈັງຫວະນີ້ໄວ້ເດີ້ 💪',
    'ວົງ HMS ພູມໃຈໃນຕົວເຈົ້າ 🏔️',
    'ອີກມື້ໜຶ່ງທີ່ສຳເລັດ! ສູ້ໆ 🔥',
    'ສຽງດີຍ້ອນຂະຫຍັນຊ້ອມ — ເຈົ້າເຮັດໄດ້! 🎤',
  ];
  late final String _msg = _praise[Random().nextInt(_praise.length)];

  static const _moods = ['😫', '😕', '😐', '🙂', '😄'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _confetti.play());
  }

  @override
  void dispose() {
    _confetti.dispose();
    _pop.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    if (_mood == null && _note.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await Api.saveNote(widget.date, _mood, _note.text);
      if (mounted) {
        setState(() => _saved = true);
        showSnack(context, 'ບັນທຶກແລ້ວ ✍️');
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final r = widget.result;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        alignment: Alignment.topCenter,
        children: [
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              children: [
                ScaleTransition(
                  scale: CurvedAnimation(parent: _pop, curve: Curves.elasticOut),
                  child: Text(r.dayComplete ? '🔥' : '✅',
                      textAlign: TextAlign.center, style: const TextStyle(fontSize: 110)),
                ),
                if (r.dayComplete) ...[
                  Text('${r.streak}',
                      textAlign: TextAlign.center,
                      style: t.displayMedium?.copyWith(fontWeight: FontWeight.w900, color: HmsColors.fire)),
                  Text('ມື້ຕິດຕໍ່ກັນ!',
                      textAlign: TextAlign.center, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text(_msg, textAlign: TextAlign.center, style: t.titleMedium),
                ] else ...[
                  Text('${r.sessionsDone}/${r.sessionsRequired}',
                      textAlign: TextAlign.center,
                      style: t.displayMedium?.copyWith(fontWeight: FontWeight.w900, color: HmsColors.primary)),
                  Text('ສຳເລັດຄັ້ງທີ ${r.sessionsDone} ແລ້ວ!',
                      textAlign: TextAlign.center, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  Text('ກັບມາຊ້ອມອີກ ${r.sessionsRequired - r.sessionsDone} ຄັ້ງມື້ນີ້ ເພື່ອຮັກສາ Streak 🔥',
                      textAlign: TextAlign.center, style: t.titleMedium),
                ],
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: _Stat(label: 'ຄະແນນມື້ນີ້', value: '+${r.points} ⭐')),
                  const SizedBox(width: 12),
                  Expanded(child: _Stat(label: 'ຄະແນນລວມ', value: '${r.totalPoints}')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: r.dayComplete
                          ? _Stat(label: 'Streak ສູງສຸດ', value: '${r.best}')
                          : _Stat(label: 'Streak ຕອນນີ້', value: '${r.streak}')),
                ]),
                if (r.newBadges.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text('🎉 ໄດ້ຮັບ Badge ໃໝ່!',
                      textAlign: TextAlign.center, style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  for (final b in r.newBadges)
                    Card(
                      color: const Color(0xFFFFF4E0),
                      child: ListTile(
                        leading: Text(b.emoji, style: const TextStyle(fontSize: 34)),
                        title: Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Text(b.description),
                      ),
                    ),
                ],
                const SizedBox(height: 28),
                Text('ມື້ນີ້ສຽງເປັນແນວໃດ? (ບໍ່ບັງຄັບ)', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < _moods.length; i++)
                      InkWell(
                        borderRadius: BorderRadius.circular(30),
                        onTap: _saved ? null : () => setState(() => _mood = i + 1),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _mood == i + 1 ? HmsColors.primary.withValues(alpha: 0.15) : null,
                          ),
                          child: Text(_moods[i], style: const TextStyle(fontSize: 34)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _note,
                  enabled: !_saved,
                  maxLength: 500,
                  maxLines: 2,
                  decoration: const InputDecoration(hintText: 'ເຊັ່ນ: ມື້ນີ້ສຽງແໜບ, ຂຶ້ນສຽງສູງໄດ້ດີຂຶ້ນ...'),
                ),
                if (!_saved)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _saving ? null : _saveNote,
                      icon: const Icon(Icons.edit_note),
                      label: const Text('ບັນທຶກ'),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () async {
                    if (!_saved && (_mood != null || _note.text.trim().isNotEmpty)) await _saveNote();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  child: const Text('ສືບຕໍ່'),
                ),
              ],
            ),
          ),
          ConfettiWidget(
            confettiController: _confetti,
            blastDirectionality: BlastDirectionality.explosive,
            numberOfParticles: 30,
            gravity: 0.25,
            colors: const [HmsColors.primary, HmsColors.fire, HmsColors.success, HmsColors.ice, Colors.pink],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: HmsColors.bg, borderRadius: BorderRadius.circular(14)),
      child: Column(children: [
        Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(label, textAlign: TextAlign.center, style: t.bodySmall),
      ]),
    );
  }
}
