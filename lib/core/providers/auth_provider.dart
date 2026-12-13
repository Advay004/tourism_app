import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user.dart';
import '../services/auth_service.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final loginLoadingProvider = StateProvider<bool>((ref) => false);

final keepSignedInProvider = StateProvider<bool>((ref) => true);

final currentUserProvider = StateProvider<UserModel>((ref) {
  return UserModel.demoUser;
});
