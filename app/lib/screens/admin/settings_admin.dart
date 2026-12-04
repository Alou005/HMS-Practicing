import 'package:flutter/material.dart';

import '../../services/api.dart';
import '../../utils/lao.dart';

/// ຕັ້ງຄ່າລວມຂອງວົງ
class SettingsAdmin extends StatefulWidget {
  const SettingsAdmin({super.key});

  @override
  State<SettingsAdmin> createState() => _SettingsAdminState();
}

class _SettingsAdminState extends State<SettingsAdmin> {
  Map<String, dynamic>? _s;
  final _c = <String, TextEditingController>{};
  bool _saving = false;
  bool _signupEnabled = true;

  static const _numFields = [
    ('completion_threshold_pct', '% ຂອງຄລິບທີ່ຕ້ອງເບິ່ງ ຈຶ່ງນັບວ່າສຳເລັດ', 50, 100),
    ('points_per_practice', 'ຄະແນນຕໍ່ການຊ້ອມ 1 ຄັ້ງ', 0, 1000),
    ('streak_bonus_every', 'ໂບນັດທຸກໆ ... ມື້ຂອງ Streak', 1, 365),
    ('streak_bonus_points', 'ຄະແນນໂບນັດ Streak', 0, 1000),
    ('freezes_per_month', 'ຈຳນວນ Streak Freeze ຕໍ່ເດືອນ', 0, 10),
    ('sessions_per_day', 'ຈຳນວນຄັ້ງທີ່ຕ້ອງຊ້ອມຕໍ່ມື້', 1, 5),
    ('auto_pick_count', 'ຈຳນວນຄລິບຕໍ່ມື້ (ຕອນສຸ່ມອັດຕະໂນມັດ)', 1, 10),
    ('admin_alert_missed_days', 'ແຈ້ງ Admin ເມື່ອສະມາຊິກຂາດຊ້ອມ ... ມື້ຕິດກັນ', 1, 30),
  ];

  static const _timeFields = [
    ('default_reminder_time', 'ເວລາເຕືອນປະຈຳວັນ (ຄ່າເລີ່ມຕົ້ນ)'),
    ('default_danger_time', 'ເວລາເຕືອນ Streak ໃກ້ຫາຍ (ຄ່າເລີ່ມຕົ້ນ)'),
    ('admin_alert_time', 'ເວລາແຈ້ງ Admin'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final s = await Api.settings();
      s['completion_threshold_pct'] = ((s['completion_threshold'] as num) * 100).round();
      for (final f in _numFields) {
        _c[f.$1] = TextEditingController(text: '${s[f.$1]}');
      }
      _c['team_name'] = TextEditingController(text: s['team_name'] as String? ?? '');
      _c['signup_code'] = TextEditingController(text: s['signup_code'] as String? ?? '');
      _signupEnabled = s['signup_enabled'] as bool? ?? true;
      if (mounted) setState(() => _s = s);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> _pickTime(String key) async {
    final cur = parseTime(_s![key] as String?, const TimeOfDay(hour: 8, minute: 0));
    final t = await showTimePicker(
      context: context,
      initialTime: cur,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (t != null) setState(() => _s![key] = timeToSql(t));
  }

  Future<void> _save() async {
    final code = _c['signup_code']!.text.trim();
    final data = <String, dynamic>{
      'team_name': _c['team_name']!.text.trim(),
      'signup_enabled': _signupEnabled,
      'signup_code': code.isEmpty ? null : code,
    };
    for (final f in _numFields) {
      final v = int.tryParse(_c[f.$1]!.text.trim());
      if (v == null || v < f.$3 || v > f.$4) {
        showSnack(context, '"${f.$2}" ຕ້ອງຢູ່ລະຫວ່າງ ${f.$3} – ${f.$4}', error: true);
        return;
      }
      if (f.$1 == 'completion_threshold_pct') {
        data['completion_threshold'] = v / 100;
      } else {
        data[f.$1] = v;
      }
    }
    for (final f in _timeFields) {
      data[f.$1] = _s![f.$1];
    }
    setState(() => _saving = true);
    try {
      await Api.saveSettings(data);
      if (mounted) showSnack(context, 'ບັນທຶກການຕັ້ງຄ່າແລ້ວ');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    if (s == null) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(controller: _c['team_name'], decoration: const InputDecoration(labelText: 'ຊື່ວົງ')),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 14),
            child: Column(children: [
              SwitchListTile(
                title: const Text('ເປີດໃຫ້ສະມາຊິກສ້າງບັນຊີເອງ'),
                subtitle: const Text('ປິດ = ມີແຕ່ Admin ທີ່ເພີ່ມສະມາຊິກໄດ້'),
                value: _signupEnabled,
                onChanged: (v) => setState(() => _signupEnabled = v),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: _c['signup_code'],
                  enabled: _signupEnabled,
                  decoration: const InputDecoration(
                    labelText: 'ລະຫັດວົງ (ບໍ່ບັງຄັບ)',
                    hintText: 'ປ່ອຍຫວ່າງ = ໃຜກໍສະໝັກໄດ້',
                    helperText: 'ຖ້າຕັ້ງ: ຄົນທີ່ສະໝັກຕ້ອງໃສ່ລະຫັດນີ້ (ແຈ້ງໃນກຸ່ມແຊັດຂອງວົງ)',
                    helperMaxLines: 2,
                    prefixIcon: Icon(Icons.key_outlined),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        for (final f in _numFields) ...[
          TextField(
            controller: _c[f.$1],
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: f.$2),
          ),
          const SizedBox(height: 12),
        ],
        Card(
          child: Column(children: [
            for (final f in _timeFields)
              ListTile(
                title: Text(f.$2),
                trailing: Text(timeText(parseTime(s[f.$1] as String?, const TimeOfDay(hour: 8, minute: 0))),
                    style: Theme.of(context).textTheme.titleMedium),
                onTap: () => _pickTime(f.$1),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Text('ໝົດມື້ເວລາ 23:59 ຕາມເວລາລາວ (${s['timezone']}).',
            style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 20),
        FilledButton(onPressed: _saving ? null : _save, child: const Text('ບັນທຶກ')),
      ],
    );
  }
}
