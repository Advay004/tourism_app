import '../../models/user.dart';

/// Process-wide session holder used by the router guard.
///
/// Riverpod owns the UI copy of the signed-in user; this singleton mirrors it
/// so `GoRouter.redirect` (which runs outside the widget tree) can tell whether
/// a route requires authentication and which role may open it.
class SessionManager {
  SessionManager._();

  static final SessionManager instance = SessionManager._();

  UserModel? _user;

  UserModel? get currentUser => _user;

  bool get isAuthenticated => _user != null;

  void setUser(UserModel? user) {
    _user = user;
  }

  void clear() {
    _user = null;
  }
}
