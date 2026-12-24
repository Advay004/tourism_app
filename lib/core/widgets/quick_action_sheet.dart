import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/user.dart';
import '../constants/app_colors.dart';
import '../providers/auth_provider.dart';
import '../utils/navigation_utils.dart';

class QuickActionSheet extends ConsumerWidget {
  const QuickActionSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const QuickActionSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPublish =
        ref.watch(currentUserProvider).role.canPublishNoticesAndEvents;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => AppNavigation.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (canPublish) ...[
            _actionItem(
              context: context,
              icon: Icons.campaign_rounded,
              color: AppColors.primary,
              title: 'Publish Notice / Circular',
              subtitle: 'Post an announcement or notice to members',
              onTap: () {
                AppNavigation.pop(context);
                AppNavigation.push(context, '/notices');
              },
            ),
            _actionItem(
              context: context,
              icon: Icons.event_note_rounded,
              color: const Color(0xFF1565C0),
              title: 'Create Event / Meeting',
              subtitle: 'Add an upcoming event or committee meeting',
              onTap: () {
                AppNavigation.pop(context);
                AppNavigation.push(context, '/events');
              },
            ),
          ],
          _actionItem(
            context: context,
            icon: Icons.import_contacts_rounded,
            color: AppColors.success,
            title: 'Member Directory',
            subtitle: 'Find member properties and contact details',
            onTap: () {
              AppNavigation.pop(context);
              AppNavigation.push(context, '/directory');
            },
          ),
          _actionItem(
            context: context,
            icon: Icons.event_available_rounded,
            color: AppColors.primary,
            title: 'Register for Event',
            subtitle: 'Upcoming Executive & Committee Meetings',
            onTap: () {
              AppNavigation.pop(context);
              AppNavigation.push(context, '/events');
            },
          ),
          _actionItem(
            context: context,
            icon: Icons.contact_phone_rounded,
            color: const Color(0xFF8E24AA),
            title: 'Contact Committee',
            subtitle: 'Reach President, Secretary or Treasurer',
            onTap: () {
              AppNavigation.pop(context);
              AppNavigation.push(context, '/committee');
            },
          ),
          _actionItem(
            context: context,
            icon: Icons.support_agent_rounded,
            color: const Color(0xFF00ACC1),
            title: 'Report Issue / Help Desk',
            subtitle: 'Submit feedback to Cherai Tourism Board',
            onTap: () {
              AppNavigation.pop(context);
              AppNavigation.push(context, '/help-desk');
            },
          ),
        ],
      ),
    );
  }

  Widget _actionItem({
    required BuildContext context,
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.background,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          subtitle: Text(
            subtitle,
            style:
                const TextStyle(fontSize: 12, color: AppColors.secondaryText),
          ),
          trailing: const Icon(
            Icons.arrow_forward_ios_rounded,
            size: 14,
            color: AppColors.secondaryText,
          ),
        ),
      ),
    );
  }
}
