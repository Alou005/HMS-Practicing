import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../utils/lao.dart';
import '../widgets/common.dart';
import 'settings_screen.dart';

/// Dashboard ສ່ວນຕົວ (My Progress) — ໃຊ້ເບິ່ງຂອງໝູ່ໃນທີມໄດ້ນຳ
class ProfileScreen extends StatefulWidget {
  final String userId;
  final bool isMe;
  final Future<void> Function()? onSettingsChanged;
  const ProfileScreen({super.key, required this.userId, this.isMe = false, this.onSettingsChanged});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  MemberStats? _stats;
  List<PracticeLog> _logs = [];
  Map<DateTime, PracticeNote> _notes = {};
  Object? _error;
  int _historyShown = 20;
  bool _uploading = false;

  static const _moods = ['😫', '😕', '😐', '🙂', '😄'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        Api.memberStats(widget.userId),
        Api.logs(widget.userId),
        Api.notes(widget.userId),
      ]);
      if (!mounted) return;
      setState(() {
        _stats = r[0] as MemberStats;
        _logs = r[1] as List<PracticeLog>;
        _notes = r[2] as Map<DateTime, PracticeNote>;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = _stats;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isMe ? 'ຄວາມຄືບໜ້າຂອງຂ້ອຍ' : (s?.displayName ?? '')),
        actions: [
          if (widget.isMe)
            IconButton(
              tooltip: 'ຕັ້ງຄ່າ',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));
                await widget.onSettingsChanged?.call();
                _load();
              },
            ),
        ],
      ),
      body: s == null
          ? Center(
              child: _error != null
                  ? Padding(padding: const EdgeInsets.all(24), child: Text(friendlyError(_error!)))
                  : const CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                children: [
                  Row(children: [
                    _profileAvatar(s),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(s.displayName, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                        Text('@${s.username}${s.role == 'admin' ? '  ·  Admin' : ''}',
                            style: t.bodyMedium?.copyWith(color: HmsColors.muted)),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.2,
                    children: [
                      _tile('🔥', '${s.streak.current} ມື້', 'Streak ປັດຈຸບັນ', HmsColors.fire),
                      _tile('🏆', '${s.streak.best} ມື້', 'Streak ສູງສຸດ', HmsColors.primary),
                      _tile('⭐', '${s.streak.totalPoints}', 'ຄະແນນລວມ', const Color(0xFFE0A800)),
                      _tile('🎤', '${s.streak.totalPractices} ຄັ້ງ', 'ຊ້ອມທັງໝົດ', HmsColors.success),
                    ],
                  ),
                  if (widget.isMe) ...[
                    const SizedBox(height: 10),
                    Card(
                      child: ListTile(
                        leading: const Text('🧊', style: TextStyle(fontSize: 28)),
                        title: Text('Streak Freeze ເຫຼືອ ${s.streak.freezesLeft} ຄັ້ງ ໃນເດືອນນີ້'),
                        subtitle: const Text('ຖ້າລືມຊ້ອມ 1 ມື້ ລະບົບຈະໃຊ້ໃຫ້ອັດຕະໂນມັດ ເພື່ອບໍ່ໃຫ້ Streak ຂາດ'),
                      ),
                    ),
                  ],
                  const SectionTitle('📅 ປະຕິທິນການຊ້ອມ'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: PracticeHeatmap(
                        practiced: _logs.map((l) => l.date).toSet(),
                        freezes: s.freezeDays,
                        today: s.today,
                      ),
                    ),
                  ),
                  const SectionTitle('📊 ຈຳນວນມື້ຊ້ອມຕໍ່ອາທິດ'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 16, 8, 10),
                      child: WeeklyBars(practiced: _logs.map((l) => l.date).toSet(), today: s.today),
                    ),
                  ),
                  SectionTitle('🏅 Badge (${s.badges.where((b) => b.earned).length}/${s.badges.length})'),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [for (final b in s.badges) _badge(b)],
                      ),
                    ),
                  ),
                  const SectionTitle('🗒️ ປະຫວັດການຊ້ອມ'),
                  if (_logs.isEmpty)
                    const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('ຍັງບໍ່ມີປະຫວັດການຊ້ອມ')))
                  else
                    Card(
                      child: Column(children: [
                        for (final l in _logs.take(_historyShown)) _historyTile(l),
                        if (_logs.length > _historyShown)
                          TextButton(
                            onPressed: () => setState(() => _historyShown += 30),
                            child: const Text('ເບິ່ງເພີ່ມ'),
                          ),
                      ]),
                    ),
                ],
              ),
            ),
    );
  }

  // ---------------- ຮູບໂປຣໄຟລ໌ ----------------
  Widget _profileAvatar(MemberStats s) {
    final avatar = Avatar(name: s.displayName, url: s.avatarUrl, radius: 36);
    if (!widget.isMe) return avatar;
    return GestureDetector(
      onTap: _uploading ? null : () => _changeAvatar(s),
      child: Stack(clipBehavior: Clip.none, children: [
        avatar,
        if (_uploading)
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(color: Colors.black38, shape: BoxShape.circle),
              child: Center(
                child: SizedBox(
                    width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white)),
              ),
            ),
          ),
        Positioned(
          right: -2,
          bottom: -2,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: HmsColors.primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.photo_camera, size: 15, color: Colors.white),
          ),
        ),
      ]),
    );
  }

  Future<void> _changeAvatar(MemberStats s) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('ເລືອກຮູບຈາກຄັງຮູບ'),
            onTap: () => Navigator.pop(ctx, 'gallery'),
          ),
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('ຖ່າຍຮູບໃໝ່'),
            onTap: () => Navigator.pop(ctx, 'camera'),
          ),
          if (s.avatarUrl != null)
            ListTile(
              leading: const Icon(Icons.delete_outline, color: HmsColors.danger),
              title: const Text('ລຶບຮູບໂປຣໄຟລ໌', style: TextStyle(color: HmsColors.danger)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (choice == null || !mounted) return;

    try {
      if (choice == 'remove') {
        setState(() => _uploading = true);
        await Api.removeAvatar();
        if (mounted) showSnack(context, 'ລຶບຮູບໂປຣໄຟລ໌ແລ້ວ');
      } else {
        final picked = await ImagePicker().pickImage(
          source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
          preferredCameraDevice: CameraDevice.front,
          maxWidth: 512,
          maxHeight: 512,
          imageQuality: 80,
        );
        if (picked == null || !mounted) return;
        setState(() => _uploading = true);
        final bytes = await picked.readAsBytes();
        final name = picked.name;
        final dot = name.lastIndexOf('.');
        final ext = dot >= 0 ? name.substring(dot + 1) : 'jpg';
        await Api.uploadAvatar(bytes, extension: ext);
        if (mounted) showSnack(context, 'ອັບເດດຮູບໂປຣໄຟລ໌ແລ້ວ 🎉');
      }
      await _load();
      await widget.onSettingsChanged?.call();
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Widget _historyTile(PracticeLog l) {
    final n = _notes[l.date];
    final mood = n?.mood;
    return ListTile(
      leading: const Icon(Icons.check_circle, color: HmsColors.success),
      title: Text(laoDate(l.date, weekday: true)),
      subtitle: Text([
        '${l.exerciseCount} ຄລິບ · ${minutesText(l.watchedSeconds)} · +${l.points} ⭐',
        if (n?.note != null) '“${n!.note}”',
      ].join('\n')),
      isThreeLine: n?.note != null,
      trailing: mood != null && mood >= 1 && mood <= 5 ? Text(_moods[mood - 1], style: const TextStyle(fontSize: 24)) : null,
    );
  }

  Widget _tile(String emoji, String value, String label, Color color) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              FittedBox(
                child: Text(value, style: t.titleLarge?.copyWith(fontWeight: FontWeight.w900, color: color)),
              ),
              Text(label, style: t.bodySmall, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _badge(BadgeInfo b) {
    return Tooltip(
      message: '${b.name}: ${b.description}',
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        width: 74,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: b.earned ? const Color(0xFFFFF4E0) : const Color(0xFFF1EFF5),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(children: [
          Opacity(opacity: b.earned ? 1 : 0.25, child: Text(b.emoji, style: const TextStyle(fontSize: 30))),
          const SizedBox(height: 2),
          Text(b.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(fontSize: 11, color: b.earned ? null : HmsColors.muted)),
        ]),
      ),
    );
  }
}
