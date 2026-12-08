import 'package:flutter/material.dart';

import '../services/api_services.dart';
import '../configs/routes.dart';
import '../state/app_state.dart';
import '../configs/app_theme.dart';
import '../utils/validators.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gradient_button.dart';

/// Onboarding form for runner account details.
class SignUpPage extends StatefulWidget {
  const SignUpPage({
    super.key,
    this.focus = 'daily',
    this.shoeSizeEu = 42.0,
    this.weeklyKm = 30.0,
    this.initialLoginMode = false,
  });

  final String focus;
  final double shoeSizeEu;
  final double weeklyKm;
  final bool initialLoginMode;

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  late bool _isLogin;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isLogin = widget.initialLoginMode;
  }

  @override
  void dispose() {
    for (final c in [_name, _email, _password]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !(_formKey.currentState?.validate() ?? false)) return;

    final state = AppScope.read(context);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = _isLogin
          ? await ApiService.loginUser(
              email: _email.text.trim(),
              password: _password.text,
            )
          : await ApiService.registerUser(
              name: _name.text.trim(),
              email: _email.text.trim(),
              password: _password.text,
              focus: widget.focus,
              shoeSizeEu: widget.shoeSizeEu,
              weeklyKm: widget.weeklyKm,
            );
      if (!mounted) return;

      await state.signIn(profile);
      if (!mounted) return;
      // Replace the whole stack so "back" never returns to the form.
      Navigator.of(context)
          .pushNamedAndRemoveUntil(Routes.main, (route) => false);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _toggleMode() {
    setState(() {
      _isLogin = !_isLogin;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const _Brand(),
                      const SizedBox(height: 28),
                      Text(
                        _isLogin
                            ? 'Welcome\nback.'
                            : 'Build your\nrunning kit.',
                        style: AppText.h1.copyWith(fontSize: 34),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isLogin
                            ? 'Log in to your Runners Hub store account.'
                            : 'Create your Runners Hub account.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: 28),

                      // ---- Account ----
                      if (!_isLogin) ...[
                        _FocusSummary(
                          focus: widget.focus,
                          shoeSizeEu: widget.shoeSizeEu,
                          weeklyKm: widget.weeklyKm,
                          onChange: () =>
                              Navigator.of(context).pushNamedAndRemoveUntil(
                            Routes.onboarding,
                            (route) => false,
                          ),
                        ),
                        const SizedBox(height: 20),
                        AppTextField(
                          controller: _name,
                          label: 'Full name',
                          icon: Icons.person_rounded,
                          keyboardType: TextInputType.name,
                          autofillHints: const [AutofillHints.name],
                          validator: (v) => Validators.required(v, 'Name'),
                        ),
                        const SizedBox(height: 14),
                      ],
                      AppTextField(
                        controller: _email,
                        label: 'Email',
                        icon: Icons.mail_rounded,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: Validators.email,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        controller: _password,
                        label: 'Password',
                        icon: Icons.lock_rounded,
                        obscure: true,
                        validator: Validators.password,
                      ),

                      if (_error != null) ...[
                        const SizedBox(height: 20),
                        Text(
                          _error!,
                          style: const TextStyle(color: AppColors.danger),
                        ),
                      ],
                      const SizedBox(height: 28),
                      GradientButton(
                        label: _loading
                            ? (_isLogin
                                ? 'Logging in...'
                                : 'Creating account...')
                            : (_isLogin ? 'Log In' : 'Create Account'),
                        icon: _loading ? null : Icons.arrow_forward_rounded,
                        onPressed: _loading ? null : _submit,
                      ),

                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: _toggleMode,
                          child: Text(
                            _isLogin
                                ? 'Need an account? Sign up'
                                : 'Already have an account? Log in',
                          ),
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
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            gradient: AppColors.accent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: AppColors.neon.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.directions_run_rounded,
            color: AppColors.onAccent,
          ),
        ),
        const SizedBox(width: 12),
        const Text('Runners Hub', style: AppText.h2),
      ],
    );
  }
}

class _FocusSummary extends StatelessWidget {
  const _FocusSummary({
    required this.focus,
    required this.shoeSizeEu,
    required this.weeklyKm,
    required this.onChange,
  });

  final String focus;
  final double shoeSizeEu;
  final double weeklyKm;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final focusLabel = switch (focus) {
      'race' => 'Road & Race',
      'trail' => 'Trail & Ultra',
      _ => 'Daily Training',
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          const Icon(Icons.track_changes_rounded, color: AppColors.neon),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$focusLabel · EU ${shoeSizeEu.toStringAsFixed(0)} · '
              '${weeklyKm.toStringAsFixed(1)} km/wk',
              style: AppText.body,
            ),
          ),
          TextButton(
            onPressed: onChange,
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}
