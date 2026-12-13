import 'package:go_router/go_router.dart';

import '../core/auth/session_manager.dart';
import '../core/config/route_permissions.dart';
import '../features/admin/admin_screen.dart';
import '../features/applications/applications_screen.dart';
import '../features/byelaws/byelaws_screen.dart';
import '../features/finance/finance_screen.dart';
import '../features/meetings/meetings_screen.dart';
import '../features/reports/reports_screen.dart';
import '../features/safety/safety_screen.dart';
import '../features/auth/activate_account_screen.dart';
import '../features/auth/forgot_password_screen.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/otp_screen.dart';
import '../features/auth/security_setup_screen.dart';
import '../features/belong/belong_screen.dart';
import '../features/committee/committee_screen.dart';
import '../features/directory/directory_screen.dart';
import '../features/documents/documents_screen.dart';
import '../features/errors/forbidden_screen.dart';
import '../features/events/events_screen.dart';
import '../features/gallery/gallery_screen.dart';
import '../features/help_desk/help_desk_screen.dart';
import '../features/waivers/waivers_screen.dart';
import '../features/home/main_navigation_screen.dart';
import '../features/more/more_screen.dart';
import '../features/notices/notices_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/property/property_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/splash/splash_screen.dart';

const Set<String> _publicRoutes = {
  '/splash',
  '/login',
  '/otp',
  '/forgot-password',
  '/activate-account',
};

final GoRouter appRouter = GoRouter(
  initialLocation: '/splash',
  redirect: (context, state) {
    final path = RoutePermissions.normalize(state.matchedLocation);
    final user = SessionManager.instance.currentUser;

    if (user == null) {
      return _publicRoutes.contains(path) ? null : '/login';
    }

    if (path == '/login' || path == '/otp') {
      return '/dashboard';
    }

    if (!_publicRoutes.contains(path) &&
        !RoutePermissions.canAccess(user.role, path)) {
      return '/forbidden';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/otp',
      builder: (context, state) =>
          OtpScreen(mobile: state.extra as String? ?? ''),
    ),
    GoRoute(
      path: '/security-setup',
      builder: (context, state) => const SecuritySetupScreen(),
    ),
    GoRoute(
      path: '/forgot-password',
      builder: (context, state) => const ForgotPasswordScreen(),
    ),
    GoRoute(
      path: '/activate-account',
      builder: (context, state) => const ActivateAccountScreen(),
    ),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const MainNavigationScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const MainNavigationScreen(),
    ),
    GoRoute(
      path: '/profile',
      builder: (context, state) => const ProfileScreen(),
    ),
    GoRoute(
      path: '/notices',
      builder: (context, state) => const NoticesScreen(),
    ),
    GoRoute(
      path: '/events',
      builder: (context, state) => const EventsScreen(),
    ),
    GoRoute(
      path: '/more',
      builder: (context, state) => const MoreScreen(),
    ),
    GoRoute(
      path: '/property',
      builder: (context, state) => const PropertyScreen(),
    ),
    GoRoute(
      path: '/belong',
      builder: (context, state) => const BelongScreen(),
    ),
    GoRoute(
      path: '/committee',
      builder: (context, state) => const CommitteeScreen(),
    ),
    GoRoute(
      path: '/documents',
      builder: (context, state) => const DocumentsScreen(),
    ),
    GoRoute(
      path: '/help-desk',
      builder: (context, state) => const HelpDeskScreen(),
    ),
    GoRoute(
      path: '/directory',
      builder: (context, state) => const DirectoryScreen(),
    ),
    GoRoute(
      path: '/gallery',
      builder: (context, state) => const GalleryScreen(),
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/admin',
      builder: (context, state) => const AdminScreen(),
    ),
    GoRoute(
      path: '/finance',
      builder: (context, state) => const FinanceScreen(),
    ),
    GoRoute(
      path: '/waivers',
      builder: (context, state) => const WaiversScreen(),
    ),
    GoRoute(
      path: '/meetings',
      builder: (context, state) => const MeetingsScreen(),
    ),
    GoRoute(
      path: '/applications',
      builder: (context, state) => const ApplicationsScreen(),
    ),
    GoRoute(
      path: '/safety',
      builder: (context, state) => const SafetyScreen(),
    ),
    GoRoute(
      path: '/byelaws',
      builder: (context, state) => const ByelawsScreen(),
    ),
    GoRoute(
      path: '/reports',
      builder: (context, state) => const ReportsScreen(),
    ),
    GoRoute(
      path: '/forbidden',
      builder: (context, state) => const ForbiddenScreen(),
    ),
  ],
);
