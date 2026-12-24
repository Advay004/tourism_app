import '../../models/user.dart';

/// Role-based route permissions.
///
/// Routes that are not listed here are available to every signed-in member.
class RoutePermissions {
  const RoutePermissions._();

  static const Map<String, Set<UserRole>> _restricted = {
    '/property-management': {UserRole.president, UserRole.secretary},
    '/help-desk-requests': {UserRole.president, UserRole.secretary},
    '/committee': {
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.executiveCommittee,
    },
    '/admin': {
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.techCoordinator,
    },
    '/waivers': {
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.executiveCommittee,
      UserRole.member,
      UserRole.representative,
    },
    '/meetings': {
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.executiveCommittee,
      UserRole.member,
      UserRole.representative,
    },
    '/applications': {
      UserRole.president,
      UserRole.secretary,
      UserRole.executiveCommittee,
      UserRole.applicant,
    },
    '/reports': {
      UserRole.president,
      UserRole.secretary,
      UserRole.treasurer,
      UserRole.auditor,
    },
  };

  /// Whether [role] may open [location]. Query strings and trailing slashes
  /// are ignored.
  static bool canAccess(UserRole role, String location) {
    final path = normalize(location);
    final allowed = _restricted[path];

    return allowed == null || allowed.contains(role);
  }

  static String normalize(String location) {
    var path = location.split('?').first;

    if (path.length > 1 && path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }

    return path;
  }

  /// Roles allowed to open [location], or `null` when unrestricted.
  static Set<UserRole>? allowedRoles(String location) {
    return _restricted[normalize(location)];
  }
}
