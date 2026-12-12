import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/libya.dart';
import '../state/app_state.dart';

/// يتأكد أن المستخدم مسجّل، ويفتح شاشة التسجيل إن لم يكن. يعيد true عند النجاح.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AppState>().isLoggedIn) return true;
  final r = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return r == true;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final phone = normalizeLibyanPhone(_phoneCtrl.text)!;
    final navigator = Navigator.of(context);
    await context
        .read<AppState>()
        .login(name: _nameCtrl.text, phone: phone);
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('تسجيل الدخول')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Center(child: Text('🐑🐪🐄', style: TextStyle(fontSize: 48))),
              const SizedBox(height: 12),
              Text(
                'أهلاً بك في سوق المواشي',
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall,
              ),
              const SizedBox(height: 6),
              Text(
                'سجّل باسمك ورقم هاتفك لتتمكن من نشر الإعلانات. سيظهر رقمك للمشترين للتواصل معك.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.outline),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'الاسم',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().length < 2)
                    ? 'اكتب اسمك (حرفان على الأقل)'
                    : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(
                  labelText: 'رقم الهاتف',
                  hintText: '09X XXX XXXX',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (v) => normalizeLibyanPhone(v ?? '') == null
                    ? 'أدخل رقم ليبيا صحيحاً، مثل 0912345678'
                    : null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 28),
              FilledButton(
                style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52)),
                onPressed: _submit,
                child: const Text('متابعة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
