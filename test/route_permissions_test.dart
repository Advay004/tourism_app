import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/core/config/route_permissions.dart';
import 'package:cherai_tourism_connect/models/user.dart';

void main() {
  test('settings is limited to the president and technology coordinator', () {
    expect(RoutePermissions.canAccess(UserRole.president, '/settings'), isTrue);
    expect(
      RoutePermissions.canAccess(UserRole.techCoordinator, '/settings'),
      isTrue,
    );

    for (final role in [
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.executiveCommittee,
      UserRole.member,
      UserRole.representative,
    ]) {
      expect(RoutePermissions.canAccess(role, '/settings'), isFalse);
    }
  });

  test('committee directory is limited to committee roles', () {
    for (final role in [
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.executiveCommittee,
    ]) {
      expect(RoutePermissions.canAccess(role, '/committee'), isTrue);
    }

    expect(RoutePermissions.canAccess(UserRole.member, '/committee'), isFalse);
    expect(
      RoutePermissions.canAccess(UserRole.representative, '/committee'),
      isFalse,
    );
  });

  test('unrestricted routes are available to every signed-in role', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/dashboard'), isTrue);
      expect(RoutePermissions.canAccess(role, '/notices'), isTrue);
      expect(RoutePermissions.canAccess(role, '/directory'), isTrue);
    }
  });

  test('normalization ignores query strings and trailing slashes', () {
    expect(RoutePermissions.normalize('/settings/'), '/settings');
    expect(RoutePermissions.normalize('/settings?tab=language'), '/settings');
    expect(
      RoutePermissions.canAccess(UserRole.member, '/settings?tab=language'),
      isFalse,
    );
  });
}
