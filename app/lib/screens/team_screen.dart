import 'package:flutter/material.dart';

import '../models.dart';
import '../services/api.dart';
import '../theme.dart';
import '../utils/lao.dart';
import '../widgets/common.dart';
import 'profile_screen.dart';

/// Dashboard ລວມຂອງທີມ — ທຸກຄົນເຫັນໄດ້
class TeamScreen extends StatefulWidget {
  final String me;
  const TeamScreen({super.key, required this.me});

  @override
  State<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends State<TeamScreen> {
  String _view = 'today';
  List<TeamMember> _today = [];
  List<LeaderRow> _board = [];
  int _weekRate = 0;
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        Api.teamToday(),
        Api.teamWeekRate(),
        if (_view != 'today') Api.leaderboard(_view),
      ]);
      if (!mounted) return;
      setState(() {
        _today = results[0] as List<TeamMember>;
        _weekRate = results[1] as int;
        if (_view != 'today') _board = results[2] as List<LeaderRow>;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _cheer(TeamMember m) async {
    final emoji = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('ໃຫ້ກຳລັງໃຈ ${m.displayName}', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 16),
            Wrap(spacing: 8, children: [
              for (final e in ['👏', '🔥', '💪', '🎤', '❤️', '⭐'])
                InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => Navigator.pop(ctx, e),
                  child: Padding(padding: const EdgeInsets.all(8), child: Text(e, style: const TextStyle(fontSize: 38))),
                ),
            ]),
          ]),
        ),
      ),
    );
    if (emoji == null) return;
    try {
      await Api.cheer(m.userId, emoji);
      if (mounted) showSnack(context, 'ສົ່ງ $emoji ໃຫ້ ${m.displayName} ແລ້ວ');
      _load();
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  void _openMember(String userId) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ProfileScreen(userId: userId, isMe: userId == widget.me),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final done = _today.where((m) => m.done).length;
    return Scaffold(
      appBar: AppBar(title: const Text('ທີມ HMS')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            Row(children: [
              Expanded(
                child: _StatCard(
                  title: 'ມື້ນີ້ຊ້ອມແລ້ວ',
                  value: '$done/${_today.length}',
                  color: HmsColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatCard(title: 'ອັດຕາຊ້ອມອາທິດນີ້', value: '$_weekRate%', color: HmsColors.primary),
              ),
            ]),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'today', label: Text('ມື້ນີ້')),
                ButtonSegment(value: 'week', label: Text('ອັນດັບອາທິດ')),
                ButtonSegment(value: 'month', label: Text('ອັນດັບເດືອນ')),
              ],
              selected: {_view},
              onSelectionChanged: (s) {
                setState(() => _view = s.first);
                _load();
              },
            ),
            const SizedBox(height: 12),
            if (_loading && _today.isEmpty)
              const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
            else if (_error != null)
              Padding(padding: const EdgeInsets.all(24), child: Text(friendlyError(_error!)))
            else if (_view == 'today')
              Card(
                child: Column(children: [
                  for (final m in _today)
                    ListTile(
                      onTap: () => _openMember(m.userId),
                      leading: Avatar(name: m.displayName, url: m.avatarUrl),
                      title: Text(m.displayName + (m.userId == widget.me ? ' (ຂ້ອຍ)' : ''),
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(m.done
                          ? '✅ ຊ້ອມແລ້ວ ${m.completedAt != null ? timeText(TimeOfDay.fromDateTime(m.completedAt!)) : ''}'
                              '${m.cheers > 0 ? '  ·  👏 ${m.cheers}' : ''}'
                          : '⭕ ຍັງບໍ່ຊ້ອມ'),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (m.streak > 0)
                          Text('🔥${m.streak}',
                              style: t.titleSmall?.copyWith(color: HmsColors.fire, fontWeight: FontWeight.w800)),
                        if (m.done && m.userId != widget.me)
                          IconButton(
                            tooltip: 'ໃຫ້ກຳລັງໃຈ',
                            onPressed: m.iCheered ? null : () => _cheer(m),
                            icon: Text(m.iCheered ? '✔️' : '👏', style: const TextStyle(fontSize: 22)),
                          ),
                      ]),
                    ),
                ]),
              )
            else
              Card(
                child: Column(children: [
                  for (var i = 0; i < _board.length; i++)
                    ListTile(
                      onTap: () => _openMember(_board[i].userId),
                      leading: SizedBox(
                        width: 84,
                        child: Row(children: [
                          SizedBox(
                            width: 34,
                            child: Text(
                              i < 3 ? ['🥇', '🥈', '🥉'][i] : '${i + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: i < 3 ? 26 : 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Avatar(name: _board[i].displayName, url: _board[i].avatarUrl, radius: 20),
                        ]),
                      ),
                      title: Text(_board[i].displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('ຊ້ອມ ${_board[i].days} ມື້  ·  🔥 ${_board[i].streak}'),
                      trailing: Text('⭐ ${_board[i].points}',
                          style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                    ),
                ]),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title, value;
  final Color color;
  const _StatCard({required this.title, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w900, color: color)),
          Text(title, style: t.bodyMedium),
        ]),
      ),
    );
  }
}
