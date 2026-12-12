import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_service.dart';
import '../data/libya.dart';
import '../state/app_state.dart';
import '../utils/digits_formatter.dart';

/// يتأكد أن المستخدم مسجّل، ويفتح شاشة التسجيل إن لم يكن. يعيد true عند النجاح.
Future<bool> ensureLoggedIn(BuildContext context) async {
  if (context.read<AppState>().isLoggedIn) return true;
  final r = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return r == true;
}

/// التسجيل على خطوتين: الاسم ورقم الهاتف، ثم رمز التحقق الذي يصل برسالة SMS.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();

  String? _verificationId;
  String _phone = '';
  bool _busy = false;
  String? _error;
  int _resendIn = 0;
  Timer? _timer;

  bool get _codeStep => _verificationId != null;

  @override
  void dispose() {
    _timer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _timer?.cancel();
    setState(() => _resendIn = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendIn--);
      if (_resendIn <= 0) t.cancel();
    });
  }

  Future<void> _sendCode() async {
    if (!_codeStep && !_formKey.currentState!.validate()) return;
    _phone = normalizeLibyanPhone(_phoneCtrl.text)!;
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await state.auth.sendCode(_phone);
      if (id == null) {
        await _finish(); // تم التحقق تلقائياً
        return;
      }
      if (!mounted) return;
      setState(() => _verificationId = id);
      _startResendTimer();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر إرسال الرمز، حاول مجدداً.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final code = toWesternDigits(_codeCtrl.text.trim());
    if (code.length != 6) {
      setState(() => _error = 'الرمز مكوّن من 6 أرقام.');
      return;
    }
    final state = context.read<AppState>();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await state.auth.confirmCode(_verificationId!, code);
      await _finish();
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'تعذّر التحقق، حاول مجدداً.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finish() async {
    final navigator = Navigator.of(context);
    await context.read<AppState>().completeLogin(_nameCtrl.text);
    navigator.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PopScope(
      canPop: !_codeStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _codeStep) {
          setState(() {
            _verificationId = null;
            _codeCtrl.clear();
            _error = null;
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
            title: Text(_codeStep ? 'رمز التحقق' : 'تسجيل الدخول')),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Center(
                  child: Text(_codeStep ? '📩' : '🐑🐪🐄',
                      style: const TextStyle(fontSize: 48)),
                ),
                const SizedBox(height: 12),
                Text(
                  _codeStep ? 'أدخل الرمز' : 'أهلاً بك في سوق المواشي',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(
                  _codeStep
                      ? 'أرسلنا رسالة فيها رمز من 6 أرقام إلى $_phone'
                      : 'سجّل باسمك ورقم هاتفك، وسنرسل لك رسالة برمز للتأكد من رقمك. سيظهر رقمك للمشترين للتواصل معك.',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
                const SizedBox(height: 28),
                if (!_codeStep) ...[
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
                    onFieldSubmitted: (_) => _sendCode(),
                  ),
                ] else
                  TextField(
                    controller: _codeCtrl,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.ltr,
                    maxLength: 6,
                    inputFormatters: [DigitsOnlyFormatter()],
                    style: theme.textTheme.headlineMedium
                        ?.copyWith(letterSpacing: 12),
                    decoration: const InputDecoration(
                      hintText: '······',
                      counterText: '',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) {
                      if (toWesternDigits(v).length == 6) _confirm();
                    },
                  ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 28),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52)),
                  onPressed:
                      _busy ? null : (_codeStep ? _confirm : _sendCode),
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : Text(_codeStep ? 'تأكيد' : 'إرسال رمز التحقق'),
                ),
                if (_codeStep) ...[
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed:
                        (_busy || _resendIn > 0) ? null : () => _sendCode(),
                    child: Text(_resendIn > 0
                        ? 'إعادة الإرسال بعد $_resendIn ثانية'
                        : 'لم تصلك الرسالة؟ أعد الإرسال'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                              _verificationId = null;
                              _codeCtrl.clear();
                              _error = null;
                            }),
                    child: const Text('تغيير رقم الهاتف'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
