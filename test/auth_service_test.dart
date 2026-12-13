import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cherai_tourism_connect/core/services/auth_service.dart';
import 'package:cherai_tourism_connect/core/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('demo forgot-password flow rejects unknown numbers', () async {
    final service = AuthService();

    expect(await service.requestPasswordReset('9000000000'), isNotNull);
  });

  test('demo forgot-password flow validates OTP and stores the password',
      () async {
    final service = AuthService();

    expect(await service.requestPasswordReset('9876543210'), isNull);

    expect(
      await service.resetPassword(
        mobile: '9876543210',
        otp: '000000',
        newPassword: 'newsecret',
      ),
      isNotNull,
    );

    expect(
      await service.resetPassword(
        mobile: '9876543210',
        otp: AuthService.demoOtp,
        newPassword: 'short',
      ),
      isNotNull,
    );

    expect(
      await service.resetPassword(
        mobile: '9876543210',
        otp: AuthService.demoOtp,
        newPassword: 'newsecret',
      ),
      isNull,
    );

    expect(
      await StorageService.getDemoPassword('9876543210'),
      'newsecret',
    );
  });

  test('demo activation accepts the OTP without calling a backend', () async {
    final service = AuthService();

    expect(
      await service.requestActivationOtp(
        mobile: '9000000000',
        membershipNo: 'CTM-999',
      ),
      isNull,
    );

    expect(
      await service.requestActivationOtp(mobile: '9000000000', membershipNo: ''),
      isNotNull,
    );
  });
}
