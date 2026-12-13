import 'dart:convert';
import 'dart:math';

import '../../models/user.dart';
import '../config/api_config.dart';
import 'api_service.dart';
import 'storage_service.dart';

class LoginResult {
  final bool success;
  final bool requiresOtp;
  final String? errorMessage;
  final UserModel? user;

  const LoginResult({
    required this.success,
    required this.requiresOtp,
    this.errorMessage,
    this.user,
  });
}

class ActivationResult {
  final String? errorMessage;
  final UserModel? user;

  const ActivationResult({this.errorMessage, this.user});

  bool get success => errorMessage == null && user != null;
}

/// Handles authentication against the configured backend.
///
/// When `API_BASE_URL` is not provided the app runs in demo mode and uses the
/// local [demoAccounts] below, which makes it possible to open every
/// role-specific dashboard without a server.
class AuthService {
  AuthService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  static const String demoPassword = '123456';
  static const String demoOtp = '123456';

  static final Map<String, DemoAccount> demoAccounts = {
    '9876543210': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.president,
        id: 'usr_001',
        name: 'Vinoj M.V.',
        mobileNumber: '9876543210',
        memberId: 'CTM-PR-001',
        propertyName: 'Cherai Beach Resorts',
        propertyCategory: '5 Star Beach Resort',
      ),
    ),
    '9876543211': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.secretary,
        id: 'usr_002',
        name: 'Shaju Antony',
        mobileNumber: '9876543211',
        memberId: 'CTM-SC-002',
        propertyName: 'Blue Waters Resort',
        propertyCategory: '4 Star Resort',
      ),
    ),
    '9876543212': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.treasurer,
        id: 'usr_003',
        name: 'Saiju T.V.',
        mobileNumber: '9876543212',
        memberId: 'CTM-TR-003',
        propertyName: 'Sea Lagoon Health Resort',
        propertyCategory: '3 Star Resort',
      ),
    ),
    '9876543213': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.executiveCommittee,
        id: 'usr_004',
        name: 'Anoop Kumar',
        mobileNumber: '9876543213',
        memberId: 'CTM-EC-004',
        propertyName: 'Cherai Palace',
        propertyCategory: 'Heritage Hotel',
      ),
    ),
    '9876543214': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.techCoordinator,
        id: 'usr_005',
        name: 'Rahul Nair',
        mobileNumber: '9876543214',
        memberId: 'CTM-TC-005',
        propertyName: 'Lagoon Bay Resort',
        propertyCategory: '3 Star Resort',
      ),
    ),
    '9876543215': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.member,
        id: 'usr_006',
        name: 'Deepak Menon',
        mobileNumber: '9876543215',
        memberId: 'CTM-MB-006',
        propertyName: 'Palm Shore Homestay',
        propertyCategory: 'Homestay',
      ),
    ),
    '9876543216': DemoAccount(
      UserModel.demoAccount(
        role: UserRole.representative,
        id: 'usr_007',
        name: 'Priya Thomas',
        mobileNumber: '9876543216',
        memberId: 'CTM-RP-007',
        propertyName: 'Backwater Retreat',
        propertyCategory: '4 Star Resort',
      ),
    ),
  };

  Future<LoginResult> login({
    required String mobile,
    required String password,
    required bool keepSignedIn,
  }) async {
    await StorageService.setKeepSignedIn(keepSignedIn);

    if (ApiConfig.isConfigured) {
      return _remoteLogin(mobile: mobile, password: password);
    }

    return _demoLogin(mobile: mobile, password: password);
  }

  Future<LoginResult> _remoteLogin({
    required String mobile,
    required String password,
  }) async {
    try {
      final deviceId = await StorageService.getOrCreateDeviceId();

      final response = await _api.post(
        '/auth/login',
        body: {
          'mobile': mobile,
          'password': password,
          'device_id': deviceId,
        },
      );

      final requiresOtp =
          response['requires_otp'] == true || response['requiresOtp'] == true;

      if (requiresOtp) {
        return const LoginResult(success: false, requiresOtp: true);
      }

      final token = _readToken(response);
      final user = _readUser(response);

      if (token == null || user == null) {
        return const LoginResult(
          success: false,
          requiresOtp: false,
          errorMessage: 'The server returned an unexpected response.',
        );
      }

      await _persistSession(token, user);

      return LoginResult(success: true, requiresOtp: false, user: user);
    } on ApiException catch (error) {
      return LoginResult(
        success: false,
        requiresOtp: false,
        errorMessage: error.message,
      );
    }
  }

  Future<LoginResult> _demoLogin({
    required String mobile,
    required String password,
  }) async {
    final account = demoAccounts[mobile];
    final storedPassword =
        await StorageService.getDemoPassword(mobile) ?? demoPassword;

    UserModel? user = account?.user;

    if (user == null) {
      final activated = await StorageService.getActivatedAccount(mobile);
      if (activated == null) {
        return const LoginResult(
          success: false,
          requiresOtp: false,
          errorMessage: 'Invalid mobile number or password.',
        );
      }
      user = UserModel.fromJson(activated);
    }

    if (password != storedPassword) {
      return const LoginResult(
        success: false,
        requiresOtp: false,
        errorMessage: 'Invalid mobile number or password.',
      );
    }

    final deviceRegistered = await StorageService.isDeviceRegistered();

    if (!deviceRegistered) {
      return const LoginResult(success: false, requiresOtp: true);
    }

    final token =
        'demo_token_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';

    await _persistSession(token, user);

    return LoginResult(success: true, requiresOtp: false, user: user);
  }

  /// Returns the signed-in user, or `null` when the OTP was invalid.
  Future<UserModel?> verifyOtp(String mobile, String otp) async {
    if (ApiConfig.isConfigured) {
      try {
        final deviceId = await StorageService.getOrCreateDeviceId();

        final response = await _api.post(
          '/auth/verify-otp',
          body: {'mobile': mobile, 'otp': otp, 'device_id': deviceId},
        );

        final token = _readToken(response);
        final user = _readUser(response);

        if (token == null || user == null) return null;

        await _persistSession(token, user);
        await StorageService.setDeviceRegistered(true);

        return user;
      } on ApiException {
        return null;
      }
    }

    if (otp != demoOtp) return null;

    final account = demoAccounts[mobile];
    if (account == null) return null;

    final token =
        'demo_token_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';

    await _persistSession(token, account.user);
    await StorageService.setDeviceRegistered(true);

    return account.user;
  }

  /// Requests a fresh OTP for [mobile]. Returns whether the request was
  /// accepted by the backend (always true in demo mode for known accounts).
  Future<bool> resendOtp(String mobile) async {
    if (ApiConfig.isConfigured) {
      try {
        final deviceId = await StorageService.getOrCreateDeviceId();

        await _api.post(
          '/auth/resend-otp',
          body: {'mobile': mobile, 'device_id': deviceId},
        );

        return true;
      } on ApiException {
        return false;
      }
    }

    return demoAccounts.containsKey(mobile);
  }

  /// Requests a password-reset OTP. Returns `null` on success, or a
  /// human-readable error message.
  Future<String?> requestPasswordReset(String mobile) async {
    if (ApiConfig.isConfigured) {
      try {
        await _api.post('/auth/forgot-password', body: {'mobile': mobile});
        return null;
      } on ApiException catch (error) {
        return error.message;
      }
    }

    final known = demoAccounts.containsKey(mobile) ||
        await StorageService.getActivatedAccount(mobile) != null;

    return known ? null : 'No account found for this mobile number.';
  }

  /// Completes a password reset. Returns `null` on success, or a
  /// human-readable error message.
  Future<String?> resetPassword({
    required String mobile,
    required String otp,
    required String newPassword,
  }) async {
    if (ApiConfig.isConfigured) {
      try {
        await _api.post(
          '/auth/reset-password',
          body: {'mobile': mobile, 'otp': otp, 'password': newPassword},
        );
        return null;
      } on ApiException catch (error) {
        return error.message;
      }
    }

    if (newPassword.length < 6) {
      return 'Password must be at least 6 characters.';
    }

    if (otp != demoOtp) {
      return 'Invalid OTP. Please try again.';
    }

    final known = demoAccounts.containsKey(mobile) ||
        await StorageService.getActivatedAccount(mobile) != null;

    if (!known) return 'No account found for this mobile number.';

    await StorageService.saveDemoPassword(mobile, newPassword);

    return null;
  }

  /// Requests an activation OTP for a pending member. Returns `null` on
  /// success, or a human-readable error message.
  Future<String?> requestActivationOtp({
    required String mobile,
    required String membershipNo,
  }) async {
    if (ApiConfig.isConfigured) {
      try {
        await _api.post(
          '/auth/activate',
          body: {'mobile': mobile, 'membership_no': membershipNo},
        );
        return null;
      } on ApiException catch (error) {
        return error.message;
      }
    }

    if (membershipNo.trim().isEmpty) {
      return 'Enter your membership number.';
    }

    return null;
  }

  /// Verifies the activation OTP, sets the first password and signs the new
  /// member in.
  Future<ActivationResult> activateAccount({
    required String mobile,
    required String membershipNo,
    required String otp,
    required String password,
  }) async {
    if (ApiConfig.isConfigured) {
      try {
        final deviceId = await StorageService.getOrCreateDeviceId();

        final response = await _api.post(
          '/auth/activate/verify',
          body: {
            'mobile': mobile,
            'membership_no': membershipNo,
            'otp': otp,
            'password': password,
            'device_id': deviceId,
          },
        );

        final token = _readToken(response);
        final user = _readUser(response);

        if (token == null || user == null) {
          return const ActivationResult(
            errorMessage: 'The server returned an unexpected response.',
          );
        }

        await _persistSession(token, user);
        await StorageService.setDeviceRegistered(true);

        return ActivationResult(user: user);
      } on ApiException catch (error) {
        return ActivationResult(errorMessage: error.message);
      }
    }

    if (otp != demoOtp) {
      return const ActivationResult(
        errorMessage: 'Invalid OTP. Please try again.',
      );
    }

    if (password.length < 6) {
      return const ActivationResult(
        errorMessage: 'Password must be at least 6 characters.',
      );
    }

    final existing = demoAccounts[mobile]?.user;

    final user = existing ??
        UserModel.demoAccount(
          role: UserRole.member,
          id: 'usr_act_${mobile.hashCode.abs()}',
          name: 'Cherai Member',
          mobileNumber: mobile,
          memberId: membershipNo.trim(),
          propertyName: 'Cherai Member Property',
          propertyCategory: 'Member Property',
        );

    await StorageService.saveActivatedAccount(mobile, user.toJson());
    await StorageService.saveDemoPassword(mobile, password);

    final token =
        'demo_token_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999999)}';

    await _persistSession(token, user);
    await StorageService.setDeviceRegistered(true);

    return ActivationResult(user: user);
  }

  /// Restores a cached/remote session on app start.
  Future<UserModel?> restoreSession() async {
    if (!await hasActiveSession()) return null;

    if (ApiConfig.isConfigured) {
      final token = await StorageService.getAuthToken();

      try {
        final response = await _api.get('/auth/me', token: token);
        final user = _readUser(response, allowFlatUser: true);

        if (user != null) {
          await StorageService.saveUserJson(jsonEncode(user.toJson()));
          return user;
        }
      } on ApiException {
        // Fall back to the cached profile when the network is unavailable.
      }
    }

    return getStoredUser();
  }

  Future<UserModel?> getStoredUser() async {
    final raw = await StorageService.getUserJson();
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return UserModel.fromJson(decoded);
      if (decoded is Map) {
        return UserModel.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {
      // Corrupted cache: ignore and fall through to null.
    }

    return null;
  }

  Future<void> logout() async {
    final token = await StorageService.getAuthToken();

    if (ApiConfig.isConfigured && token != null && token.isNotEmpty) {
      try {
        await _api.post('/auth/logout', token: token);
      } on ApiException {
        // Best effort: the local session is cleared regardless.
      }
    }

    await StorageService.clearAuthToken();
    await StorageService.clearUser();
  }

  Future<bool> hasActiveSession() async {
    final token = await StorageService.getAuthToken();
    final keepSignedIn = await StorageService.keepSignedIn();

    return token != null && token.isNotEmpty && keepSignedIn;
  }

  Future<void> _persistSession(String token, UserModel user) async {
    await StorageService.saveAuthToken(token);
    await StorageService.saveUserJson(jsonEncode(user.toJson()));
  }

  String? _readToken(Map<String, dynamic> response) {
    final value =
        response['token'] ?? response['access_token'] ?? response['accessToken'];

    if (value is String && value.trim().isNotEmpty) return value;
    return null;
  }

  UserModel? _readUser(
    Map<String, dynamic> response, {
    bool allowFlatUser = false,
  }) {
    final raw = response['user'] ?? response['data'];

    if (raw is Map) {
      return UserModel.fromJson(Map<String, dynamic>.from(raw));
    }

    if (allowFlatUser &&
        (response.containsKey('role') || response.containsKey('mobile'))) {
      return UserModel.fromJson(response);
    }

    return null;
  }
}

class DemoAccount {
  final UserModel user;

  const DemoAccount(this.user);
}
