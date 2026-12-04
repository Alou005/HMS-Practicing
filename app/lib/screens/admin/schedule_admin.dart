import 'package:flutter/material.dart';

import '../../models.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../utils/lao.dart';

/// ຈັດຕາຕະລາງ: ກຳນົດວ່າມື້ໃດໃຊ້ຄລິບໃດ (ມື້ທີ່ບໍ່ໄດ້ກຳນົດ = ລະບົບສຸ່ມໃຫ້ອັດຕະໂນມັດ)
class ScheduleAdmin extends StatefulWidget {
  const ScheduleAdmin({super.key});

  @override
  State<ScheduleAdmin> createState() => _ScheduleAdminState();
}

class _ScheduleAdminState extends State<ScheduleAdmin> {
  static const _days = 28;
  late DateTime _start;
  Map<DateTime, List<String>> _schedule = {};
  Map<String, Exercise> _byId = {};
  List<Exercise> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final n = DateTime.now();
    _start = DateTime(n.year, n.month, n.day);
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Future.wait([
        Api.schedule(_start, _start.add(const Duration(days: _days))),
        Api.exercises(),
      ]);
      if (!mounted) return;
      setState(() {
        _schedule = r[0] as Map<DateTime, List<String>>;
        _all = r[1] as List<Exercise>;
        _byId = {for (final e in _all) e.id: e};
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showSnack(context, friendlyError(e), error: true);
      }
    }
  }

  Future<void> _edit(DateTime date) async {
    final changed = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => _DayEditor(
        date: date,
        all: _all.where((e) => e.active).toList(),
        initial: _schedule[date] ?? [],
      ),
    ));
    if (changed == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: _days + 1,
        itemBuilder: (context, i) {
          if (i == 0) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text('ກົດມື້ທີ່ຕ້ອງການເພື່ອເລືອກຄລິບ. ມື້ທີ່ບໍ່ໄດ້ກຳນົດ ລະບົບຈະສຸ່ມ 1 ຄລິບຕໍ່ໝວດ '
                  '(ວອມ → ຫາຍໃຈ → Scale ...) ໃຫ້ອັດຕະໂນມັດ ແລະ ທຸກຄົນໄດ້ຊຸດດຽວກັນ.'),
            );
          }
          final d = _start.add(Duration(days: i - 1));
          final ids = _schedule[d] ?? [];
          final names = ids.map((id) => _byId[id]?.title ?? '?').toList();
          final total = ids.fold<int>(0, (a, id) => a + (_byId[id]?.durationSec ?? 0));
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              onTap: () => _edit(d),
              leading: CircleAvatar(
                backgroundColor: i == 1 ? HmsColors.primary : HmsColors.bg,
                child: Text('${d.day}',
                    style: TextStyle(color: i == 1 ? Colors.white : null, fontWeight: FontWeight.w800)),
              ),
              title: Text(i == 1 ? 'ມື້ນີ້ · ${laoDate(d, weekday: true)}' : laoDate(d, weekday: true)),
              subtitle: Text(ids.isEmpty ? '🎲 ສຸ່ມອັດຕະໂນມັດ' : '${names.join(' → ')}  (${minutesText(total)})'),
              trailing: const Icon(Icons.chevron_right),
            ),
          );
        },
      ),
    );
  }
}

class _DayEditor extends StatefulWidget {
  final DateTime date;
  final List<Exercise> all;
  final List<String> initial;
  const _DayEditor({required this.date, required this.all, required this.initial});

  @override
  State<_DayEditor> createState() => _DayEditorState();
}

class _DayEditorState extends State<_DayEditor> {
  late final List<String> _selected = [...widget.initial];
  bool _applyWeek = false;
  bool _saving = false;
  List<Exercise>? _autoPreview;

  @override
  void initState() {
    super.initState();
    if (widget.initial.isEmpty) _loadAutoPreview();
  }

  Future<void> _loadAutoPreview() async {
    try {
      final v = await Api.practiceSet(widget.date);
      if (mounted) setState(() => _autoPreview = v);
    } catch (_) {}
  }

  Future<void> _save({bool clear = false}) async {
    setState(() => _saving = true);
    try {
      final ids = clear ? <String>[] : _selected;
      final days = _applyWeek ? 7 : 1;
      for (var i = 0; i < days; i++) {
        await Api.setSchedule(widget.date.add(Duration(days: i)), ids);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final e in widget.all) e.id: e};
    final total = _selected.fold<int>(0, (a, id) => a + (byId[id]?.durationSec ?? 0));
    return Scaffold(
      appBar: AppBar(title: Text(laoDate(widget.date, weekday: true))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (_selected.isEmpty && _autoPreview != null)
            Card(
              color: const Color(0xFFEFF7FF),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text('🎲 ຕອນນີ້ມື້ນີ້ໃຊ້ການສຸ່ມ: ${_autoPreview!.map((e) => e.title).join(' → ')}'),
              ),
            ),
          const SizedBox(height: 8),
          Text('ເລືອກຄລິບຕາມລຳດັບທີ່ຕ້ອງການ (ແນະນຳ 2-3 ຄລິບ, 5-15 ນາທີ)',
              style: Theme.of(context).textTheme.titleSmall),
          if (_selected.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('ເລືອກແລ້ວ ${_selected.length} ຄລິບ · ລວມ ${minutesText(total)}',
                  style: const TextStyle(color: HmsColors.primary, fontWeight: FontWeight.w700)),
            ),
          const SizedBox(height: 8),
          if (widget.all.isEmpty)
            const Text('ຍັງບໍ່ມີຄລິບທີ່ເປີດໃຊ້ — ກະລຸນາເພີ່ມໃນແຖບ "ຄລິບຝຶກ" ກ່ອນ'),
          Card(
            child: Column(children: [
              for (final e in widget.all)
                CheckboxListTile(
                  value: _selected.contains(e.id),
                  onChanged: (v) => setState(() {
                    if (v == true) {
                      _selected.add(e.id);
                    } else {
                      _selected.remove(e.id);
                    }
                  }),
                  secondary: _selected.contains(e.id)
                      ? CircleAvatar(
                          radius: 14,
                          backgroundColor: HmsColors.primary,
                          child: Text('${_selected.indexOf(e.id) + 1}',
                              style: const TextStyle(color: Colors.white, fontSize: 13)),
                        )
                      : Text(e.emoji, style: const TextStyle(fontSize: 22)),
                  title: Text(e.title),
                  subtitle: Text('${e.categoryLabel} · ${formatDuration(e.durationSec)}'),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            value: _applyWeek,
            onChanged: (v) => setState(() => _applyWeek = v),
            title: const Text('ນຳໃຊ້ກັບ 7 ມື້ ເລີ່ມແຕ່ມື້ນີ້'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _saving || _selected.isEmpty ? null : () => _save(),
            child: const Text('ບັນທຶກຕາຕະລາງ'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _saving ? null : () => _save(clear: true),
            child: const Text('🎲 ໃຊ້ການສຸ່ມອັດຕະໂນມັດ (ລ້າງຕາຕະລາງ)'),
          ),
        ],
      ),
    );
  }
}
