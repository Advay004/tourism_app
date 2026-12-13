import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/core/config/role_dashboard.dart';
import 'package:cherai_tourism_connect/models/user.dart';

void main() {
  test('every role gets its own dashboard configuration', () {
    final headlines = <String>{};

    for (final role in UserRole.values) {
      final config = roleDashboardFor(role);

      expect(config.actions, isNotEmpty, reason: role.name);
      expect(config.headline, isNotEmpty);
      expect(config.summary, isNotEmpty);
      expect(config.tools, isNotEmpty, reason: role.name);

      headlines.add(config.headline);
    }

    expect(headlines.length, UserRole.values.length);
  });

  test('API role values and aliases are mapped correctly', () {
    expect(
      UserRoleExtension.fromApi('executive_committee'),
      UserRole.executiveCommittee,
    );
    expect(
      UserRoleExtension.fromApi('technology_coordinator'),
      UserRole.techCoordinator,
    );
    expect(
      UserRoleExtension.fromApi('representative_general_manager'),
      UserRole.representative,
    );
    expect(UserRoleExtension.fromApi('president'), UserRole.president);
    expect(UserRoleExtension.fromApi('something-else'), UserRole.member);
  });

  test('user JSON round-trips through the API shape', () {
    final original = UserModel.demoUser;
    final restored = UserModel.fromJson(original.toJson());

    expect(restored.id, original.id);
    expect(restored.name, original.name);
    expect(restored.role, original.role);
    expect(restored.mobileNumber, original.mobileNumber);
    expect(restored.memberId, original.memberId);
  });
}
