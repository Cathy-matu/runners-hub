/// The signed-up runner's account and running profile.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    this.focus = 'daily',
    this.shoeSizeEu = 42.0,
    this.weeklyKm = 30.0,
    this.authToken,
  });

  final String name;
  final String email;
  final String focus; // 'race', 'daily', or 'trail'
  final double shoeSizeEu;
  final double weeklyKm;
  final String? authToken;

  UserProfile copyWith({
    String? name,
    String? email,
    String? focus,
    double? shoeSizeEu,
    double? weeklyKm,
    String? authToken,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      focus: focus ?? this.focus,
      shoeSizeEu: shoeSizeEu ?? this.shoeSizeEu,
      weeklyKm: weeklyKm ?? this.weeklyKm,
      authToken: authToken ?? this.authToken,
    );
  }

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Runner' : parts.first;
  }
}
