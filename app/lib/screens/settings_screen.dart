import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../services/api.dart';
import '../services/push.dart';
import '../theme.dart';
import '../utils/lao.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _loading = true;
  bool _notify = true;
  TimeOfDay _reminder = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _danger = const TimeOfDay(hour: 21, minute: 0);
  String _name = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final h = await Api.home();
      if (!mounted) return;
      setState(() {
        _notify = h.notifyEnabled;
        _reminder = parseTime(h.reminderTime, _reminder);
        _danger = parseTime(h.dangerTime, _danger);
        _name = h.displayName;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showSnack(context, friendlyError(e), error: true);
      }
    }
  }

  Future<void> _save(Map<String, dynamic> fields, String okMsg) async {
    try {
      await Api.updateMyProfile(fields);
      if (mounted) showSnack(context, okMsg);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> _pickTime(bool isReminder) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isReminder ? _reminder : _danger,
      helpText: isReminder ? 'ເວລາແຈ້ງເຕືອນປະຈຳວັນ' : 'ເວລາເຕືອນ Streak ໃກ້ຫາຍ',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null) return;
    final r = isReminder ? picked : _reminder;
    final d = isReminder ? _danger : picked;
    if (r.hour * 60 + r.minute >= d.hour * 60 + d.minute) {
      if (mounted) showSnack(context, 'ເວລາເຕືອນປະຈຳວັນ ຕ້ອງກ່ອນເວລາເຕືອນ Streak', error: true);
      return;
    }
    setState(() {
      _reminder = r;
      _danger = d;
    });
    await _save({'reminder_time': timeToSql(r), 'danger_time': timeToSql(d)}, 'ບັນທຶກເວລາແຈ້ງເຕືອນແລ້ວ');
  }

  Future<void> _editName() async {
    final c = TextEditingController(text: _name);
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ປ່ຽນຊື່ທີ່ສະແດງ'),
        content: TextField(controller: c, autofocus: true, maxLength: 40),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('ຍົກເລີກ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('ບັນທຶກ')),
        ],
      ),
    );
    if (v == null || v.isEmpty) return;
    setState(() => _name = v);
    await _save({'display_name': v}, 'ປ່ຽນຊື່ແລ້ວ');
  }

  Future<void> _changePassword() async {
    final a = TextEditingController();
    final b = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ປ່ຽນລະຫັດຜ່ານ'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: a, obscureText: true, decoration: const InputDecoration(labelText: 'ລະຫັດໃໝ່')),
          const SizedBox(height: 10),
          TextField(controller: b, obscureText: true, decoration: const InputDecoration(labelText: 'ຢືນຢັນລະຫັດໃໝ່')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ປ່ຽນ')),
        ],
      ),
    );
    if (ok != true) return;
    if (a.text.length < 6) {
      if (mounted) showSnack(context, 'ລະຫັດຜ່ານຕ້ອງມີຢ່າງໜ້ອຍ 6 ຕົວ', error: true);
      return;
    }
    if (a.text != b.text) {
      if (mounted) showSnack(context, 'ລະຫັດທັງສອງບໍ່ກົງກັນ', error: true);
      return;
    }
    try {
      await Api.changePassword(a.text);
      if (mounted) showSnack(context, 'ປ່ຽນລະຫັດຜ່ານແລ້ວ');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> _logout() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ອອກຈາກລະບົບ?'),
        content: const Text('ເຄື່ອງນີ້ຈະບໍ່ໄດ້ຮັບແຈ້ງເຕືອນຈົນກວ່າຈະເຂົ້າສູ່ລະບົບໃໝ່'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ອອກ')),
        ],
      ),
    );
    if (ok != true) return;
    await PushService.unregister();
    await Api.signOut();
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ຕັ້ງຄ່າ')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.badge_outlined),
                    title: const Text('ຊື່ທີ່ສະແດງ'),
                    subtitle: Text(_name),
                    trailing: const Icon(Icons.edit),
                    onTap: _editName,
                  ),
                ),
                const SizedBox(height: 16),
                Text('🔔 ການແຈ້ງເຕືອນ', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Card(
                  child: Column(children: [
                    SwitchListTile(
                      title: const Text('ເປີດການແຈ້ງເຕືອນ'),
                      value: _notify,
                      onChanged: (v) {
                        setState(() => _notify = v);
                        _save({'notify_enabled': v}, v ? 'ເປີດການແຈ້ງເຕືອນແລ້ວ' : 'ປິດການແຈ້ງເຕືອນແລ້ວ');
                        if (v) PushService.registerForUser();
                      },
                    ),
                    ListTile(
                      enabled: _notify,
                      leading: const Text('🎤', style: TextStyle(fontSize: 22)),
                      title: const Text('ເຕືອນປະຈຳວັນ'),
                      subtitle: const Text('ຖ້າຍັງບໍ່ທັນຊ້ອມ'),
                      trailing: Text(timeText(_reminder), style: t.titleMedium),
                      onTap: () => _pickTime(true),
                    ),
                    ListTile(
                      enabled: _notify,
                      leading: const Text('⚠️', style: TextStyle(fontSize: 22)),
                      title: const Text('ເຕືອນ Streak ໃກ້ຫາຍ'),
                      subtitle: const Text('ເຕືອນດ່ວນ ກ່ອນໝົດມື້'),
                      trailing: Text(timeText(_danger), style: t.titleMedium),
                      onTap: () => _pickTime(false),
                    ),
                  ]),
                ),
                if (Platform.isAndroid) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: const Color(0xFFFFF4E0),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('📱 ບໍ່ໄດ້ຮັບແຈ້ງເຕືອນ?', style: t.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        const Text(
                          'ມືຖື Xiaomi, Oppo, Vivo, Realme, Samsung ບາງລຸ້ນ ຈະປິດແອັບເພື່ອປະຢັດແບັດ:\n'
                          '1. ເຂົ້າ ການຕັ້ງຄ່າ → ແອັບ → HMS ຊ້ອມສຽງ\n'
                          '2. ແບັດເຕີຣີ → ເລືອກ "ບໍ່ຈຳກັດ" (No restrictions)\n'
                          '3. ເປີດ "ເລີ່ມອັດຕະໂນມັດ" (Autostart) ຖ້າມີ\n'
                          '4. ການແຈ້ງເຕືອນ → ອະນຸຍາດທັງໝົດ',
                        ),
                      ]),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text('🔐 ບັນຊີ', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                Card(
                  child: Column(children: [
                    ListTile(
                      leading: const Icon(Icons.password),
                      title: const Text('ປ່ຽນລະຫັດຜ່ານ'),
                      onTap: _changePassword,
                    ),
                    ListTile(
                      leading: const Icon(Icons.logout, color: HmsColors.danger),
                      title: const Text('ອອກຈາກລະບົບ', style: TextStyle(color: HmsColors.danger)),
                      onTap: _logout,
                    ),
                  ]),
                ),
              ],
            ),
    );
  }
}
