import 'package:flutter/material.dart';

import '../views/gear_selection_page.dart';
import '../views/main_user_page.dart';
import '../views/runner_onboarding_page.dart';
import '../views/sign_up_page.dart';
import '../controllers/app_controller.dart';

class SignUpArguments {
  const SignUpArguments({
    this.focus,
    this.shoeSizeEu,
    this.weeklyKm,
    this.initialLoginMode = false,
  });

  final String? focus;
  final double? shoeSizeEu;
  final double? weeklyKm;
  final bool initialLoginMode;
}

/// Central place for route names, route construction (with a shared
/// fade + slide transition) and navigation helpers.
class Routes {
  Routes._();

  static const String onboarding = '/';
  static const String signUp = '/signup';
  static const String main = '/main';
  static const String catalog = '/catalog';

  /// Builds the page for [settings]. Store pages require a signed-in runner.
  static Route<dynamic> generate(RouteSettings settings, AppController state) {
    final Widget page;
    switch (settings.name) {
      case onboarding:
        page = const RunnerOnboardingPage();
        break;
      case signUp:
        final arguments = settings.arguments;
        final signupArguments =
            arguments is SignUpArguments ? arguments : const SignUpArguments();
        page = SignUpPage(
          focus: signupArguments.focus ?? 'daily',
          shoeSizeEu: signupArguments.shoeSizeEu ?? 42.0,
          weeklyKm: signupArguments.weeklyKm ?? 30.0,
          initialLoginMode: signupArguments.initialLoginMode,
        );
        break;
      case main:
        page = state.user == null
            ? const RunnerOnboardingPage()
            : const MainUserPage();
        break;
      case catalog:
        page = state.user == null
            ? const RunnerOnboardingPage()
            : const GearSelectionPage();
        break;
      default:
        page = const RunnerOnboardingPage();
    }
    return _fadeSlide<dynamic>(page, settings);
  }

  static PageRoute<T> _fadeSlide<T>(Widget page, RouteSettings settings) {
    return PageRouteBuilder<T>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.06, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  /// Pops if possible, otherwise lands on the dashboard (or onboarding).
  static void back(BuildContext context) {
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacementNamed(_home(context));
    }
  }

  /// Clears the stack and shows the dashboard (or onboarding if no user yet).
  static void toHome(BuildContext context) {
    Navigator.of(context).pushNamedAndRemoveUntil(
      _home(context),
      (route) => false,
    );
  }

  static String _home(BuildContext context) =>
      AppScope.read(context).user != null ? main : onboarding;
}
