import 'package:flutter/material.dart';

import '../../models.dart';
import '../../services/api.dart';
import '../../theme.dart';
import '../../utils/lao.dart';
import '../../widgets/common.dart';

/// ຈັດການສະມາຊິກ: ເພີ່ມ / ຣີເຊັດລະຫັດ / ປ່ຽນບົດບາດ / ປິດ / ລຶບ
class MembersAdmin extends StatefulWidget {
  const MembersAdmin({super.key});

  @override
  State<MembersAdmin> createState() => _MembersAdminState();
}

class _MembersAdminState extends State<MembersAdmin> {
  List<Member> _members = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await Api.members();
      if (mounted) setState(() => _members = r);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _run(Future<void> Function() f, String ok) async {
    try {
      await f();
      if (mounted) showSnack(context, ok);
      _load();
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> _add() async {
    final user = TextEditingController();
    final name = TextEditingController();
    final pass = TextEditingController();
    var role = 'member';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('ເພີ່ມສະມາຊິກ'),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'ຊື່ທີ່ສະແດງ', hintText: 'ເຊັ່ນ: ນ້ອຍ ວ່າງ'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: user,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'ຊື່ຜູ້ໃຊ້ (ສຳລັບ Login)',
                  hintText: 'a-z, 0-9 ເຊັ່ນ: noy01',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: pass,
                decoration: const InputDecoration(labelText: 'ລະຫັດຜ່ານເລີ່ມຕົ້ນ (6 ຕົວຂຶ້ນໄປ)'),
              ),
              const SizedBox(height: 10),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'member', label: Text('ສະມາຊິກ')),
                  ButtonSegment(value: 'admin', label: Text('Admin')),
                ],
                selected: {role},
                onSelectionChanged: (s) => setD(() => role = s.first),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ເພີ່ມ')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await _run(
      () => Api.createMember(
        username: user.text.trim().toLowerCase(),
        password: pass.text,
        displayName: name.text.trim(),
        role: role,
      ),
      'ເພີ່ມ ${name.text.trim()} ແລ້ວ — ແຈ້ງຊື່ຜູ້ໃຊ້ "${user.text.trim().toLowerCase()}" ແລະ ລະຫັດຜ່ານໃຫ້ລາວ',
    );
  }

  Future<void> _resetPassword(Member m) async {
    final pass = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ຣີເຊັດລະຫັດຜ່ານ ${m.displayName}'),
        content: TextField(controller: pass, decoration: const InputDecoration(labelText: 'ລະຫັດຜ່ານໃໝ່')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ຣີເຊັດ')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => Api.resetPassword(m.id, pass.text), 'ຣີເຊັດລະຫັດຜ່ານແລ້ວ');
  }

  Future<void> _delete(Member m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('ລຶບ ${m.displayName}?'),
        content: const Text('ປະຫວັດການຊ້ອມທັງໝົດຂອງຄົນນີ້ຈະຖືກລຶບຖາວອນ.\n'
            'ຖ້າພຽງອອກຈາກວົງຊົ່ວຄາວ ແນະນຳໃຫ້ "ປິດການໃຊ້ງານ" ແທນ.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('ຍົກເລີກ')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: HmsColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ລຶບຖາວອນ'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => Api.deleteMember(m.id), 'ລຶບແລ້ວ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.person_add),
        label: const Text('ເພີ່ມສະມາຊິກ'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                children: [
                  Text('ທັງໝົດ ${_members.where((m) => m.active).length} ຄົນ (ເປີດໃຊ້ງານ)',
                      style: const TextStyle(color: HmsColors.muted)),
                  const SizedBox(height: 8),
                  for (final m in _members)
                    Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: Opacity(opacity: m.active ? 1 : 0.4, child: Avatar(name: m.displayName, url: m.avatarUrl)),
                        title: Text(m.displayName,
                            style: TextStyle(
                                fontWeight: FontWeight.w600, color: m.active ? null : HmsColors.muted)),
                        subtitle: Text('@${m.username}'
                            '${m.role == 'admin' ? '  ·  Admin' : ''}'
                            '${m.active ? '' : '  ·  ປິດໃຊ້ງານ'}'),
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            switch (v) {
                              case 'reset':
                                _resetPassword(m);
                              case 'role':
                                _run(() => Api.updateMember(m.id, role: m.role == 'admin' ? 'member' : 'admin'),
                                    'ປ່ຽນບົດບາດແລ້ວ');
                              case 'active':
                                _run(() => Api.updateMember(m.id, active: !m.active),
                                    m.active ? 'ປິດການໃຊ້ງານແລ້ວ' : 'ເປີດການໃຊ້ງານແລ້ວ');
                              case 'delete':
                                _delete(m);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'reset', child: Text('🔑 ຣີເຊັດລະຫັດຜ່ານ')),
                            PopupMenuItem(
                                value: 'role',
                                child: Text(m.role == 'admin' ? '👤 ປ່ຽນເປັນສະມາຊິກ' : '⭐ ຕັ້ງເປັນ Admin')),
                            PopupMenuItem(
                                value: 'active', child: Text(m.active ? '⏸️ ປິດການໃຊ້ງານ' : '▶️ ເປີດການໃຊ້ງານ')),
                            const PopupMenuItem(value: 'delete', child: Text('🗑️ ລຶບຖາວອນ')),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
