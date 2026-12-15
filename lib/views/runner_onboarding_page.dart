import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/runner_onboarding_controller.dart';
import '../configs/routes.dart';
import '../configs/app_theme.dart';
import '../widgets/app_card.dart';
import '../widgets/app_text_field.dart';
import '../widgets/backdrop.dart';
import '../widgets/gradient_button.dart';

class RunnerOnboardingPage extends StatefulWidget {
  const RunnerOnboardingPage({super.key});

  @override
  State<RunnerOnboardingPage> createState() => _RunnerOnboardingPageState();
}

class _RunnerOnboardingPageState extends State<RunnerOnboardingPage> {
  final _controller = RunnerOnboardingController();
  final _formKey = GlobalKey<FormState>();
  final _shoeSize = TextEditingController(text: '42');
  final _weeklyKm = TextEditingController(text: '30');
  String _focus = 'daily';

  @override
  void dispose() {
    _shoeSize.dispose();
    _weeklyKm.dispose();
    super.dispose();
  }

  double? get _shoeSizeEu => double.tryParse(_shoeSize.text.trim());
  double? get _weeklyDistanceKm => double.tryParse(_weeklyKm.text.trim());

  void _continue() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final shoe = _shoeSizeEu!;
    final km = _weeklyDistanceKm!;
    Navigator.of(context).pushNamed(
      Routes.signUp,
      arguments: _controller.signUpArguments(
        focus: _focus,
        shoeSizeEu: shoe,
        weeklyKm: km,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Backdrop(
        backgroundImage: 'assets/backgrounds/nairobi_running_club.jpg',
        imageOverlayOpacity: 0.56,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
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
                      const SizedBox(height: 32),
                      Text(
                        'Gear up for\nevery mile.',
                        style: AppText.h1.copyWith(fontSize: 36),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Choose your running focus to personalize your kit budget.',
                        style: AppText.caption,
                      ),
                      const SizedBox(height: 28),
                      const Text('YOUR RUNNING FOCUS', style: AppText.label),
                      const SizedBox(height: 12),
                      Column(
                        children: [
                          _FocusCard(
                            title: 'Road & Race',
                            icon: Icons.bolt_rounded,
                            selected: _focus == 'race',
                            onTap: () => setState(() => _focus = 'race'),
                          ),
                          const SizedBox(height: 10),
                          _FocusCard(
                            title: 'Daily Training',
                            icon: Icons.directions_run_rounded,
                            selected: _focus == 'daily',
                            onTap: () => setState(() => _focus = 'daily'),
                          ),
                          const SizedBox(height: 10),
                          _FocusCard(
                            title: 'Trail & Ultra',
                            icon: Icons.terrain_rounded,
                            selected: _focus == 'trail',
                            onTap: () => setState(() => _focus = 'trail'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      const Text('RUNNER PROFILE', style: AppText.label),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppTextField(
                              controller: _shoeSize,
                              label: 'Shoe Size (EU)',
                              icon: Icons.straighten_rounded,
                              suffixText: 'EU',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              validator: (value) => _decimalRange(
                                value,
                                35,
                                49,
                                'Enter EU 35–49',
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: AppTextField(
                              controller: _weeklyKm,
                              label: 'Weekly Distance',
                              icon: Icons.route_rounded,
                              suffixText: 'km',
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'[0-9.]'),
                                ),
                              ],
                              onChanged: (_) => setState(() {}),
                              validator: (value) => _decimalRange(
                                value,
                                5,
                                250,
                                'Enter 5–250 km',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 28),
                      GradientButton(
                        label: 'Continue to Sign Up',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: _continue,
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton(
                          onPressed: () => Navigator.of(context).pushNamed(
                            Routes.signUp,
                            arguments: const SignUpArguments(
                              initialLoginMode: true,
                            ),
                          ),
                          child: const Text(
                            'Already have an account? Log in',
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

  String? _decimalRange(
    String? value,
    double min,
    double max,
    String message,
  ) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Required';
    final number = double.tryParse(text);
    if (number == null || !number.isFinite) return 'Numbers only';
    if (number < min || number > max) return message;
    return null;
  }
}

class _FocusCard extends StatelessWidget {
  const _FocusCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = selected ? AppColors.neon : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: AppCard(
        onTap: onTap,
        borderColor: selected ? AppColors.neon : AppColors.border,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text(title, style: AppText.title)],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: accent,
            ),
          ],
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
