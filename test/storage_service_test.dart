import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cherai_tourism_connect/core/services/storage_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('demo passwords are stored per mobile number', () async {
    expect(await StorageService.getDemoPassword('9876543210'), isNull);

    await StorageService.saveDemoPassword('9876543210', 'newpass123');

    expect(
      await StorageService.getDemoPassword('9876543210'),
      'newpass123',
    );
    expect(await StorageService.getDemoPassword('9876543211'), isNull);
  });

  test('activated accounts round-trip through shared preferences', () async {
    expect(await StorageService.getActivatedAccount('9000000000'), isNull);

    await StorageService.saveActivatedAccount('9000000000', {
      'id': 'usr_act_1',
      'name': 'New Member',
      'role': 'member',
      'mobile': '9000000000',
      'member_id': 'CTM-999',
    });

    final restored = await StorageService.getActivatedAccount('9000000000');

    expect(restored, isNotNull);
    expect(restored!['name'], 'New Member');
    expect(restored['member_id'], 'CTM-999');
  });

  test('notification preference defaults to enabled', () async {
    expect(await StorageService.notificationsEnabled(), isTrue);

    await StorageService.setNotificationsEnabled(false);

    expect(await StorageService.notificationsEnabled(), isFalse);
  });
}
