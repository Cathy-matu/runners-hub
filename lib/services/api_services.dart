import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/user_profile.dart';

class ApiService {
  static const String _configuredBaseUrl =
      String.fromEnvironment('API_BASE_URL');
  static const Duration _timeout = Duration(seconds: 10);

  static String get baseUrl {
    if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/runners_hub_api';
    }
    return 'http://localhost/runners_hub_api';
  }

  static Uri imageUri(String imageUrl) {
    final uri = Uri.tryParse(imageUrl);
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return uri;
    }
    final apiBaseUrl = baseUrl.endsWith('/') ? baseUrl : '$baseUrl/';
    return Uri.parse(apiBaseUrl).resolve(imageUrl);
  }

  static Future<List<Map<String, dynamic>>> getGear() async {
    final response = await http
        .get(Uri.parse('$baseUrl/get_products.php'))
        .timeout(_timeout);
    final decoded = _decodeResponse(response);

    if (response.statusCode == 200) {
      if (decoded is! List) {
        throw const FormatException('Expected a JSON array of running gear.');
      }
      return decoded
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }

    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<bool> checkDatabase() async {
    final response =
        await http.get(Uri.parse('$baseUrl/health.php')).timeout(_timeout);
    final decoded = _decodeResponse(response);
    return response.statusCode == 200 &&
        decoded is Map &&
        decoded['database'] == 'connected';
  }

  static Future<UserProfile> registerUser({
    required String name,
    required String email,
    required String password,
    required String focus,
    required double shoeSizeEu,
    required double weeklyKm,
  }) async {
    final response = await _authRequest({
      'action': 'register',
      'full_name': name,
      'email': email,
      'password': password,
      'focus': focus,
      'shoe_size_eu': shoeSizeEu.toString(),
      'weekly_km': weeklyKm.toString(),
    }, successStatus: 201);
    return _authenticatedUserFromJson(response);
  }

  static Future<UserProfile> updateWeeklyDistance({
    required String userToken,
    required double weeklyKm,
  }) async {
    final body = <String, dynamic>{
      'action': 'update_distance',
      'weekly_km': weeklyKm,
    };
    final response = await http
        .post(
          Uri.parse('$baseUrl/auth.php'),
          headers: {
            'Authorization': 'Bearer $userToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode(body),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode != 200 || decoded is! Map) {
      throw Exception(_errorMessage(decoded, response.statusCode));
    }
    final user = decoded['user'];
    if (user is! Map) {
      throw const FormatException('The API did not return an updated user.');
    }
    return _userFromJson(
      Map<String, dynamic>.from(user),
      authToken: userToken,
    );
  }

  static Future<UserProfile> loginUser({
    required String email,
    required String password,
  }) async {
    final response = await _authRequest({
      'action': 'login',
      'email': email,
      'password': password,
    });
    return _authenticatedUserFromJson(response);
  }

  static Future<Map<String, dynamic>> _authRequest(
    Map<String, String> body, {
    int successStatus = 200,
  }) async {
    final response = await http
        .post(Uri.parse('$baseUrl/auth.php'), body: body)
        .timeout(_timeout);
    final decoded = _decodeResponse(response);

    if (response.statusCode == successStatus && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static UserProfile _userFromJson(
    Map<String, dynamic> json, {
    String? authToken,
  }) {
    return UserProfile(
      name: json['full_name'] as String,
      email: json['email'] as String,
      focus: json['focus'] as String? ?? 'daily',
      shoeSizeEu: (json['shoe_size_eu'] as num?)?.toDouble() ?? 42.0,
      weeklyKm: (json['weekly_km'] as num?)?.toDouble() ?? 30.0,
      authToken: json['token'] as String? ?? authToken,
    );
  }

  static UserProfile _authenticatedUserFromJson(
    Map<String, dynamic> response,
  ) {
    final token = response['token'];
    if (token is! String || token.isEmpty) {
      throw const FormatException('The API did not return a user token.');
    }
    return _userFromJson({
      ...Map<String, dynamic>.from(response['user'] as Map),
      'token': token,
    });
  }

  static Future<Map<String, dynamic>> getBag({
    required String userToken,
    required String date,
  }) async {
    final uri = Uri.parse('$baseUrl/cart.php').replace(
      queryParameters: {'date': date},
    );
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $userToken'},
    ).timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 200 && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<void> saveBag({
    required String userToken,
    required String date,
    required List<Map<String, dynamic>> entries,
  }) async {
    final response = await http
        .put(
          Uri.parse('$baseUrl/cart.php'),
          headers: {
            'Authorization': 'Bearer $userToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'date': date, 'entries': entries}),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 200 && decoded is Map) return;
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<Map<String, dynamic>> checkoutBag({
    required String userToken,
    required String date,
  }) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/checkout.php'),
          headers: {
            'Authorization': 'Bearer $userToken',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'date': date}),
        )
        .timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 201 && decoded is Map) {
      return Map<String, dynamic>.from(decoded);
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static Future<List<Map<String, dynamic>>> getOrders({
    required String userToken,
  }) async {
    final response = await http.get(
      Uri.parse('$baseUrl/checkout.php'),
      headers: {'Authorization': 'Bearer $userToken'},
    ).timeout(_timeout);
    final decoded = _decodeResponse(response);
    if (response.statusCode == 200 && decoded is List) {
      return decoded
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    }
    throw Exception(_errorMessage(decoded, response.statusCode));
  }

  static dynamic _decodeResponse(http.Response response) {
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw FormatException(
        'The API returned invalid JSON (HTTP ${response.statusCode}).',
      );
    }
  }

  static String _errorMessage(dynamic response, int statusCode) {
    if (response is Map && response['error'] is String) {
      return 'HTTP $statusCode: ${response['error']}';
    }
    return 'Request failed with HTTP $statusCode.';
  }
}
