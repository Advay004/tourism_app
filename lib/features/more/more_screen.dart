import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/route_permissions.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/utils/navigation_utils.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(currentUserProvider);
    final canOpenSettings = RoutePermissions.canAccess(
      user.role,
      '/settings',
    );

    final menuItems = <_MoreMenuItem>[
      _MoreMenuItem(
        icon: Icons.campaign_rounded,
        title: l10n.tr('nav.notices'),
        color: const Color(0xFF0A4EB8),
        onTap: () => AppNavigation.changeTab(ref, 3),
      ),
      _MoreMenuItem(
        icon: Icons.folder_rounded,
        title: 'Documents',
        color: const Color(0xFFF5A623),
        onTap: () => AppNavigation.push(context, '/documents'),
      ),
      _MoreMenuItem(
        icon: Icons.menu_book_rounded,
        title: 'Voice of Cherai',
        color: const Color(0xFF00897B),
        onTap: () => AppNavigation.push(context, '/documents'),
      ),
      _MoreMenuItem(
        icon: Icons.support_agent_rounded,
        title: 'Help Desk',
        color: const Color(0xFF1565C0),
        onTap: () => AppNavigation.push(context, '/help-desk'),
      ),
      _MoreMenuItem(
        icon: Icons.contacts_rounded,
        title: 'Directory',
        color: const Color(0xFF7B42F6),
        onTap: () => AppNavigation.push(context, '/directory'),
      ),
      _MoreMenuItem(
        icon: Icons.person_rounded,
        title: l10n.tr('more.profile'),
        color: const Color(0xFF0284C7),
        onTap: () => AppNavigation.push(context, '/profile'),
      ),
      if (RoutePermissions.canAccess(user.role, '/committee'))
        _MoreMenuItem(
          icon: Icons.contact_phone_rounded,
          title: l10n.tr('more.contacts'),
          color: const Color(0xFF1FA958),
          onTap: () => AppNavigation.push(context, '/committee'),
        ),
      _MoreMenuItem(
        icon: Icons.collections_rounded,
        title: l10n.tr('more.gallery'),
        color: const Color(0xFFE65100),
        onTap: () => AppNavigation.push(context, '/gallery'),
      ),
      if (canOpenSettings)
        _MoreMenuItem(
          icon: Icons.settings_rounded,
          title: l10n.tr('more.settings'),
          color: const Color(0xFF334155),
          onTap: () => AppNavigation.push(context, '/settings'),
        ),
      if (RoutePermissions.canAccess(user.role, '/meetings'))
        _MoreMenuItem(
          icon: Icons.event_available_rounded,
          title: 'Meetings',
          color: const Color(0xFF0277BD),
          onTap: () => AppNavigation.push(context, '/meetings'),
        ),
      if (RoutePermissions.canAccess(user.role, '/applications'))
        _MoreMenuItem(
          icon: Icons.note_add_rounded,
          title: 'Applications',
          color: const Color(0xFFEF6C00),
          onTap: () => AppNavigation.push(context, '/applications'),
        ),
      _MoreMenuItem(
        icon: Icons.gavel_rounded,
        title: 'Bye-laws',
        color: const Color(0xFF5D4037),
        onTap: () => AppNavigation.push(context, '/byelaws'),
      ),
      if (RoutePermissions.canAccess(user.role, '/reports'))
        _MoreMenuItem(
          icon: Icons.bar_chart_rounded,
          title: 'Reports',
          color: const Color(0xFF2E7D32),
          onTap: () => AppNavigation.push(context, '/reports'),
        ),
      if (RoutePermissions.canAccess(user.role, '/admin'))
        _MoreMenuItem(
          icon: Icons.admin_panel_settings_rounded,
          title: 'Member Admin',
          color: const Color(0xFF6A1B9A),
          onTap: () => AppNavigation.push(context, '/admin'),
        ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.tr('more.title')),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded, color: Colors.white),
            onPressed: () => AppNavigation.push(context, '/directory'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Clean 3-column rounded white card grid
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.94,
                children: menuItems.map(_buildMenuTile).toList(),
              ),
            ),

            // Full-bleed scenic Cherai beach boat footer banner
            _buildScenicFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile(_MoreMenuItem item) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.85)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0A3981).withValues(alpha: 0.045),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: item.color.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(item.icon, color: item.color, size: 25),
              ),
              const SizedBox(height: 8),
              Text(
                item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.2,
                  height: 1.15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScenicFooter() {
    return SizedBox(
      height: 220,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            AppAssets.moreFooterBoat,
            fit: BoxFit.cover,
            alignment: Alignment.bottomCenter,
            errorBuilder: (_, __, ___) => Image.asset(
              AppAssets.beach,
              fit: BoxFit.cover,
            ),
          ),
          // Soft airy fade at the top blending seamlessly into background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.background,
                  AppColors.background.withValues(alpha: 0.72),
                  Colors.transparent,
                ],
                stops: const [0.0, 0.30, 0.72],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          const Positioned(
            top: 22,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Text(
                  'Cherai – Our Pride',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primaryDeep,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Our Responsibility',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primaryDeep,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Together We Grow',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 15,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreMenuItem {
  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  const _MoreMenuItem({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });
}
