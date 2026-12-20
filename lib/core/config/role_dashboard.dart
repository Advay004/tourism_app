import 'package:material_ui/material_ui.dart';

import '../../models/user.dart';

/// A tile shown in the home "Quick Access" grid.
class DashboardAction {
  final IconData icon;
  final String label;
  final Color color;
  final String? route;
  final int? tabIndex;
  final bool noticeBadge;

  const DashboardAction({
    required this.icon,
    required this.label,
    required this.color,
    this.route,
    this.tabIndex,
    this.noticeBadge = false,
  }) : assert(route != null || tabIndex != null);
}

/// A wider card shown under "Role Tools" for committee-level roles.
class RoleTool {
  final IconData icon;
  final String title;
  final String description;
  final String? route;
  final int? tabIndex;

  const RoleTool({
    required this.icon,
    required this.title,
    required this.description,
    this.route,
    this.tabIndex,
  }) : assert(route != null || tabIndex != null);
}

class RoleDashboardConfig {
  final String headline;
  final String summary;
  final Color accent;
  final IconData badgeIcon;
  final List<DashboardAction> actions;
  final List<RoleTool> tools;

  const RoleDashboardConfig({
    required this.headline,
    required this.summary,
    required this.accent,
    required this.badgeIcon,
    required this.actions,
    this.tools = const [],
  });
}

// Shared actions -------------------------------------------------------------

const _propertyAction = DashboardAction(
  icon: Icons.domain_rounded,
  label: 'My Property',
  color: Color(0xFF0758C9),
  route: '/property',
);

const _belongAction = DashboardAction(
  icon: Icons.credit_card_rounded,
  label: 'Belong Card',
  color: Color(0xFFE7A220),
  route: '/belong',
);

const _noticesAction = DashboardAction(
  icon: Icons.campaign_rounded,
  label: 'Notices',
  color: Color(0xFF0A4EB8),
  tabIndex: 3,
  noticeBadge: true,
);

const _eventsAction = DashboardAction(
  icon: Icons.event_rounded,
  label: 'Events',
  color: Color(0xFF1565C0),
  tabIndex: 1,
);

const _documentsAction = DashboardAction(
  icon: Icons.folder_shared_rounded,
  label: 'Documents',
  color: Color(0xFF00ACC1),
  route: '/documents',
);

const _helpAction = DashboardAction(
  icon: Icons.support_agent_rounded,
  label: 'Help Desk',
  color: Color(0xFF5D4037),
  route: '/help-desk',
);

const _directoryAction = DashboardAction(
  icon: Icons.import_contacts_rounded,
  label: 'Directory',
  color: Color(0xFF22A447),
  route: '/directory',
);

const _committeeAction = DashboardAction(
  icon: Icons.groups_rounded,
  label: 'Committee',
  color: Color(0xFF3949AB),
  route: '/committee',
);

const _settingsAction = DashboardAction(
  icon: Icons.settings_rounded,
  label: 'Settings',
  color: Color(0xFF455A64),
  route: '/settings',
);

// Per-role dashboards --------------------------------------------------------

RoleDashboardConfig roleDashboardFor(UserRole role) {
  switch (role) {
    case UserRole.president:
      return const RoleDashboardConfig(
        headline: "President's Dashboard",
        summary: 'Oversee the association, committee and member services.',
        accent: Color(0xFF0758C9),
        badgeIcon: Icons.workspace_premium_rounded,
        actions: [
          _committeeAction,
          _directoryAction,
          _noticesAction,
          _eventsAction,
          _documentsAction,
          _propertyAction,
          _belongAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.groups_rounded,
            title: 'Committee Oversight',
            description: 'Review office bearers and executive committee members.',
            route: '/committee',
          ),
          RoleTool(
            icon: Icons.description_rounded,
            title: 'Official Documents',
            description: 'Access circulars, agendas and association records.',
            route: '/documents',
          ),
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Member Directory',
            description: 'Look up member properties and contact details.',
            route: '/directory',
          ),
        ],
      );

    case UserRole.secretary:
      return const RoleDashboardConfig(
        headline: "Secretary's Dashboard",
        summary: 'Coordinate members, notices and official records.',
        accent: Color(0xFF00897B),
        badgeIcon: Icons.assignment_ind_rounded,
        actions: [
          _directoryAction,
          _noticesAction,
          _eventsAction,
          _documentsAction,
          _committeeAction,
          _propertyAction,
          _belongAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Member Records',
            description: 'Maintain the member register and contact details.',
            route: '/directory',
          ),
          RoleTool(
            icon: Icons.event_note_rounded,
            title: 'Meeting Coordination',
            description: 'Track upcoming meetings and association events.',
            tabIndex: 1,
          ),
          RoleTool(
            icon: Icons.folder_shared_rounded,
            title: 'Official Documents',
            description: 'Agendas, minutes and governance records.',
            route: '/documents',
          ),
        ],
      );

    case UserRole.treasurer:
      return const RoleDashboardConfig(
        headline: "Treasurer's Dashboard",
        summary: 'Keep membership records and official documents in order.',
        accent: Color(0xFF22A447),
        badgeIcon: Icons.account_balance_rounded,
        actions: [
          _directoryAction,
          _documentsAction,
          _noticesAction,
          _eventsAction,
          _committeeAction,
          _propertyAction,
          _belongAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Membership Register',
            description: 'Review active members and membership validity.',
            route: '/directory',
          ),
          RoleTool(
            icon: Icons.description_rounded,
            title: 'Official Records',
            description: 'Access association documents and reports.',
            route: '/documents',
          ),
          RoleTool(
            icon: Icons.groups_rounded,
            title: 'Committee Contacts',
            description: 'Reach office bearers and committee members.',
            route: '/committee',
          ),
        ],
      );

    case UserRole.executiveCommittee:
      return const RoleDashboardConfig(
        headline: 'Executive Committee Dashboard',
        summary: 'Drive committee decisions and member engagement.',
        accent: Color(0xFF3949AB),
        badgeIcon: Icons.groups_rounded,
        actions: [
          _committeeAction,
          _eventsAction,
          _noticesAction,
          _documentsAction,
          _directoryAction,
          _belongAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.groups_rounded,
            title: 'Committee Actions',
            description: 'Coordinate with office bearers and committee members.',
            route: '/committee',
          ),
          RoleTool(
            icon: Icons.event_note_rounded,
            title: 'Event Planning',
            description: 'Review and plan upcoming association events.',
            tabIndex: 1,
          ),
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Member Directory',
            description: 'Find member properties and contact details.',
            route: '/directory',
          ),
        ],
      );

    case UserRole.techCoordinator:
      return const RoleDashboardConfig(
        headline: 'Technology Coordinator Dashboard',
        summary: 'Manage the app experience and member access.',
        accent: Color(0xFF00838F),
        badgeIcon: Icons.memory_rounded,
        actions: [
          _settingsAction,
          _directoryAction,
          _documentsAction,
          _noticesAction,
          _eventsAction,
          _helpAction,
          _propertyAction,
          _belongAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.settings_rounded,
            title: 'App Settings',
            description: 'Configure notifications, security and preferences.',
            route: '/settings',
          ),
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Member Directory',
            description: 'Support members with account and access issues.',
            route: '/directory',
          ),
          RoleTool(
            icon: Icons.folder_shared_rounded,
            title: 'Technical Documents',
            description: 'Guides and reference material for the platform.',
            route: '/documents',
          ),
        ],
      );

    case UserRole.member:
      return const RoleDashboardConfig(
        headline: 'Member Dashboard',
        summary: 'Everything you need as a Cherai Tourism member.',
        accent: Color(0xFF0758C9),
        badgeIcon: Icons.person_rounded,
        actions: [
          _propertyAction,
          _belongAction,
          _noticesAction,
          _eventsAction,
          _documentsAction,
          _directoryAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.credit_card_rounded,
            title: 'Belong Card',
            description: 'Open your digital membership card and QR code.',
            route: '/belong',
          ),
        ],
      );

    case UserRole.representative:
      return const RoleDashboardConfig(
        headline: 'Representative Dashboard',
        summary: 'Manage your property and member privileges.',
        accent: Color(0xFFEF6C00),
        badgeIcon: Icons.badge_rounded,
        actions: [
          _propertyAction,
          _belongAction,
          _eventsAction,
          _noticesAction,
          _documentsAction,
          _directoryAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.domain_rounded,
            title: 'Property Profile',
            description: 'Review property details, rooms and allocation.',
            route: '/property',
          ),
          RoleTool(
            icon: Icons.import_contacts_rounded,
            title: 'Member Directory',
            description: 'Connect with other member properties.',
            route: '/directory',
          ),
        ],
      );
  case UserRole.applicant:
      return const RoleDashboardConfig(
        headline: 'Applicant Dashboard',
        summary: 'Track your membership application and next steps.',
        accent: Color(0xFFEF6C00),
        badgeIcon: Icons.note_add_rounded,
        actions: [
          _propertyAction,
          _belongAction,
          _eventsAction,
          _noticesAction,
          _documentsAction,
          _directoryAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.note_add_rounded,
            title: 'My Application',
            description: 'Track your membership application status.',
            route: '/applications',
          ),
        ],
      );
    case UserRole.systemAdmin:
      return const RoleDashboardConfig(
        headline: 'System Administration',
        summary: 'Technical maintenance and user access.',
        accent: Color(0xFF455A64),
        badgeIcon: Icons.admin_panel_settings_rounded,
        actions: [
          _propertyAction,
          _belongAction,
          _eventsAction,
          _noticesAction,
          _documentsAction,
          _directoryAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.admin_panel_settings_rounded,
            title: 'Member Admin',
            description: 'Manage members and access.',
            route: '/admin',
          ),
        ],
      );
    case UserRole.auditor:
      return const RoleDashboardConfig(
        headline: 'Auditor Dashboard',
        summary: 'Read-only inspection of records and reports.',
        accent: Color(0xFF2E7D32),
        badgeIcon: Icons.fact_check_rounded,
        actions: [
          _propertyAction,
          _belongAction,
          _eventsAction,
          _noticesAction,
          _documentsAction,
          _directoryAction,
          _helpAction,
        ],
        tools: [
          RoleTool(
            icon: Icons.bar_chart_rounded,
            title: 'Reports',
            description: 'Inspect association reports.',
            route: '/reports',
          ),
        ],
      );
  }
}
