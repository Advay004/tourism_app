import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/core/config/route_permissions.dart';
import 'package:cherai_tourism_connect/models/user.dart';

void main() {
  test('settings is available to every signed-in role', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/settings'), isTrue);
    }
  });

  test('committee directory is available to all signed-in roles', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/committee'), isTrue);
    }
  });

  test('unrestricted routes are available to every signed-in role', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/dashboard'), isTrue);
      expect(RoutePermissions.canAccess(role, '/notices'), isTrue);
    }
  });

  test('directory is disabled for all roles', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/directory'), isFalse);
    }
  });

  test('normalization ignores query strings and trailing slashes', () {
    expect(RoutePermissions.normalize('/settings/'), '/settings');
    expect(RoutePermissions.normalize('/settings?tab=language'), '/settings');
    expect(
      RoutePermissions.canAccess(UserRole.member, '/settings?tab=language'),
      isTrue,
    );
  });

  test('member admin is limited to president and secretary', () {
    expect(RoutePermissions.canAccess(UserRole.president, '/admin'), isTrue);
    expect(RoutePermissions.canAccess(UserRole.secretary, '/admin'), isTrue);
    for (final role in UserRole.values) {
      if (role != UserRole.president && role != UserRole.secretary) {
        expect(RoutePermissions.canAccess(role, '/admin'), isFalse);
      }
    }
  });

  test('meetings and applications are disabled for all roles', () {
    for (final role in UserRole.values) {
      expect(RoutePermissions.canAccess(role, '/meetings'), isFalse);
      expect(RoutePermissions.canAccess(role, '/applications'), isFalse);
    }
  });
}
