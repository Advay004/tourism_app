import 'package:flutter/material.dart';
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
        icon: Icons.person_rounded,
        title: l10n.tr('more.profile'),
        color: const Color(0xFFF2A900),
        onTap: () => AppNavigation.push(context, '/profile'),
      ),
      if (RoutePermissions.canAccess(user.role, '/committee'))
        _MoreMenuItem(
          icon: Icons.contact_phone_rounded,
          title: l10n.tr('more.contacts'),
          color: const Color(0xFFE53935),
          onTap: () => AppNavigation.push(context, '/committee'),
        ),
      if (RoutePermissions.canAccess(user.role, '/finance'))
        _MoreMenuItem(
          icon: Icons.account_balance_wallet_rounded,
          title: 'Finance',
          color: const Color(0xFF00897B),
          onTap: () => AppNavigation.push(context, '/finance'),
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
      _MoreMenuItem(
        icon: Icons.collections_rounded,
        title: l10n.tr('more.gallery'),
        color: const Color(0xFFD81B60),
        onTap: () => AppNavigation.push(context, '/gallery'),
      ),
      if (canOpenSettings)
        _MoreMenuItem(
          icon: Icons.settings_rounded,
          title: l10n.tr('more.settings'),
          color: const Color(0xFF455A64),
          onTap: () => AppNavigation.push(context, '/settings'),
        ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(l10n.tr('more.title')),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Search module coming soon')),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 3x3 Grid of Menu Options
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 0.95,
              children: menuItems.map((item) => _buildMenuTile(item)).toList(),
            ),

            const SizedBox(height: 24),

            // Committee Shortcut Card
            _buildCommitteeShortcutCard(context),

            const SizedBox(height: 24),

            // Quote & Scenic Banner matching Screen 8 in Reference Image
            _buildScenicQuoteBanner(),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile(_MoreMenuItem item) {
    return InkWell(
      onTap: item.onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, color: item.color, size: 28),
            ),
            const SizedBox(height: 10),
            Text(
              item.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCommitteeShortcutCard(BuildContext context) {
    return InkWell(
      onTap: () => AppNavigation.push(context, '/committee'),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Executive Committee Directory',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'President, Secretary, Treasurer Contact',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScenicQuoteBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: const DecorationImage(
          image: AssetImage(AppAssets.beach),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          children: [
            Text(
              'Cherai – Our Pride',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Our Responsibility',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Together We Grow',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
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
