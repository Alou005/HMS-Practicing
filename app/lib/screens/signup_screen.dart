import 'package:flutter/material.dart';

import '../services/api.dart';
import '../theme.dart';
import '../utils/lao.dart';

/// ສະມາຊິກສ້າງບັນຊີເອງ (ບໍ່ຕ້ອງລໍ Admin ອະນຸມັດ)
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  final _code = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  bool _checking = true;
  bool _enabled = true;
  bool _codeRequired = false;

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  Future<void> _loadInfo() async {
    try {
      final info = await Api.signupInfo();
      if (!mounted) return;
      setState(() {
        _enabled = info.enabled;
        _codeRequired = info.codeRequired;
        _checking = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _checking = false);
      showSnack(context, friendlyError(e), error: true);
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    final username = _user.text.trim().toLowerCase();
    try {
      await Api.signUp(
        username: username,
        password: _pass.text,
        displayName: _name.text.trim(),
        code: _code.text.trim(),
      );
      await Api.signIn(username, _pass.text);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('ສ້າງບັນຊີໃໝ່')),
      body: _checking
          ? const Center(child: CircularProgressIndicator())
          : !_enabled
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('🔒', style: TextStyle(fontSize: 56)),
                      const SizedBox(height: 12),
                      Text('ຕອນນີ້ປິດການສະໝັກບັນຊີໃໝ່ຢູ່\nກະລຸນາຕິດຕໍ່ Admin ຂອງວົງ',
                          textAlign: TextAlign.center, style: t.titleMedium),
                    ]),
                  ),
                )
              : Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
                    children: [
                      Center(child: Image.asset('assets/branding/logo_full.png', height: 120)),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _name,
                        textInputAction: TextInputAction.next,
                        maxLength: 40,
                        decoration: const InputDecoration(
                          labelText: 'ຊື່ທີ່ສະແດງ',
                          hintText: 'ເຊັ່ນ: ນ້ອຍ ວ່າງ',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                        validator: (v) => (v ?? '').trim().isEmpty ? 'ກະລຸນາໃສ່ຊື່' : null,
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _user,
                        autocorrect: false,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'ຊື່ຜູ້ໃຊ້ (ໃຊ້ Login)',
                          hintText: 'ພາສາອັງກິດ ຫຼື ຕົວເລກ ເຊັ່ນ: noy01',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) => RegExp(r'^[a-z0-9._-]{3,30}$').hasMatch((v ?? '').trim().toLowerCase())
                            ? null
                            : 'ໃຊ້ a-z, 0-9 ຫຼື . _ - ຢ່າງໜ້ອຍ 3 ຕົວ (ບໍ່ມີຍະຫວ່າງ)',
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass,
                        obscureText: _obscure,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: 'ລະຫັດຜ່ານ (6 ຕົວຂຶ້ນໄປ)',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
                            onPressed: () => setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v ?? '').length < 6 ? 'ລະຫັດຜ່ານຕ້ອງມີຢ່າງໜ້ອຍ 6 ຕົວ' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _pass2,
                        obscureText: _obscure,
                        textInputAction: _codeRequired ? TextInputAction.next : TextInputAction.done,
                        decoration: const InputDecoration(
                          labelText: 'ຢືນຢັນລະຫັດຜ່ານ',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (v) => v != _pass.text ? 'ລະຫັດຜ່ານທັງສອງບໍ່ກົງກັນ' : null,
                      ),
                      if (_codeRequired) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _code,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'ລະຫັດວົງ',
                            hintText: 'ຂໍໄດ້ຈາກ Admin ຫຼື ກຸ່ມແຊັດຂອງວົງ',
                            prefixIcon: Icon(Icons.key_outlined),
                          ),
                          validator: (v) => (v ?? '').trim().isEmpty ? 'ກະລຸນາໃສ່ລະຫັດວົງ' : null,
                        ),
                      ],
                      const SizedBox(height: 26),
                      FilledButton(
                        onPressed: _loading ? null : _submit,
                        child: _loading
                            ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 3))
                            : const Text('ສ້າງບັນຊີ ແລະ ເຂົ້າສູ່ລະບົບ'),
                      ),
                      const SizedBox(height: 12),
                      Text('ຈື່ຊື່ຜູ້ໃຊ້ ແລະ ລະຫັດຜ່ານໄວ້ ເພື່ອ Login ເທື່ອຕໍ່ໄປ',
                          textAlign: TextAlign.center, style: t.bodySmall?.copyWith(color: HmsColors.muted)),
                    ],
                  ),
                ),
    );
  }
}
