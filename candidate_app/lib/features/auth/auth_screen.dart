import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../services/services.dart';

// توفر شاشة المرشح بوابة دخول وحساب عبر AuthService دون الوصول لطبقة Firebase.
class CandidateAuthScreen extends StatefulWidget {
  const CandidateAuthScreen({super.key, required this.onAuthenticated});

  final VoidCallback onAuthenticated;

  @override
  State<CandidateAuthScreen> createState() => _CandidateAuthScreenState();
}

class _CandidateAuthScreenState extends State<CandidateAuthScreen> {
  final AuthService _auth = Services.auth;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _registerMode = false;
  bool _submitting = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    // يعطل المتحكمات عند مغادرة بوابة الجلسة لمنع الاعتماديات المعلقة.
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // ينفذ تسجيل الدخول أو التسجيل عبر واجهة Fake المعتمدة ويعرض أخطاء AuthFailure.
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false) || _submitting) return;
    setState(() => _submitting = true);

    try {
      if (_registerMode) {
        await _auth.register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      } else {
        await _auth.login(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
      if (!mounted) return;
      widget.onAuthenticated();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(error.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: theme.colorScheme.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 34,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _registerMode ? 'إنشاء حساب مرشح' : 'دخول المرشح',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _registerMode
                              ? 'أدخل بياناتك للبدء في التدريب والامتحانات.'
                              : 'سجل الدخول للوصول إلى الفئات والامتحانات.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (_registerMode) ...[
                          TextFormField(
                            controller: _nameController,
                            textInputAction: TextInputAction.next,
                            decoration: _field(
                              theme,
                              'الاسم',
                              Icons.badge_outlined,
                            ),
                            validator: (value) =>
                                value == null || value.trim().length < 2
                                ? 'أدخل اسماً مكوناً من حرفين على الأقل'
                                : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration: _field(
                            theme,
                            'البريد الإلكتروني',
                            Icons.email_outlined,
                          ),
                          validator: (value) =>
                              value == null || !value.contains('@')
                              ? 'أدخل بريداً إلكترونياً صحيحاً'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          decoration:
                              _field(
                                theme,
                                'كلمة المرور',
                                Icons.lock_outline,
                              ).copyWith(
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                  ),
                                ),
                              ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _submitting ? null : _submit,
                          icon: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Icon(
                                  _registerMode
                                      ? Icons.person_add_alt_1
                                      : Icons.login_rounded,
                                ),
                          label: Text(_registerMode ? 'إنشاء الحساب' : 'دخول'),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _submitting
                              ? null
                              : () => setState(
                                  () => _registerMode = !_registerMode,
                                ),
                          child: Text(
                            _registerMode
                                ? 'لدي حساب بالفعل — تسجيل الدخول'
                                : 'مستخدم جديد — إنشاء حساب',
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // يصوغ حقول المصادقة بتنسيق موحد وحدود معمارية واضحة.
  InputDecoration _field(ThemeData theme, String label, IconData icon) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      );
}
