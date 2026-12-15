import '../models/user_profile.dart';
import '../services/api_services.dart';

class SignUpController {
  Future<UserProfile> authenticate({
    required bool isLogin,
    required String name,
    required String email,
    required String password,
    required String focus,
    required double shoeSizeEu,
    required double weeklyKm,
  }) {
    if (isLogin) {
      return ApiService.loginUser(email: email, password: password);
    }

    return ApiService.registerUser(
      name: name,
      email: email,
      password: password,
      focus: focus,
      shoeSizeEu: shoeSizeEu,
      weeklyKm: weeklyKm,
    );
  }
}
