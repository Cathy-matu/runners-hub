import '../configs/routes.dart';

class RunnerOnboardingController {
  SignUpArguments signUpArguments({
    required String focus,
    required double shoeSizeEu,
    required double weeklyKm,
  }) {
    return SignUpArguments(
      focus: focus,
      shoeSizeEu: shoeSizeEu,
      weeklyKm: weeklyKm,
    );
  }
}
