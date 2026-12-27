import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/content_service_provider.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/directory_member.dart';

class CommitteeScreen extends ConsumerStatefulWidget {
  const CommitteeScreen({super.key});

  @override
  ConsumerState<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends ConsumerState<CommitteeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Future<List<DirectoryMember>> _membersFuture;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _membersFuture = ref.read(contentServiceProvider).fetchDirectory();
  }

  Future<void> _refresh() async {
    final next = ref.read(contentServiceProvider).fetchDirectory();
    setState(() => _membersFuture = next);
    try {
      await next;
    } catch (_) {}
  }

  bool _isOfficeBearer(DirectoryMember m) {
    final r = m.role.trim().toLowerCase();
    return r == 'president' || r == 'secretary';
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: const Text('Executive Committee'),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
      ),
      body: Column(
        children: [
          // Curved blue header housing pill tabs
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0842A0), Color(0xFF073A90)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.elliptical(280, 22),
              ),
            ),
            child: Container(
              height: 42,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.white,
                labelStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Office Bearers'),
                  Tab(text: 'Members'),
                ],
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<DirectoryMember>>(
              future: _membersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final all = snapshot.data ?? DirectoryMember.demoMembers;
                final officeBearers = all.where(_isOfficeBearer).toList();
                final otherMembers =
                    all.where((m) => !_isOfficeBearer(m)).toList();

                return TabBarView(
                  controller: _tabController,
                  children: [
                    _officeBearersTab(officeBearers),
                    _membersTab(otherMembers),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _officeBearersTab(List<DirectoryMember> officeBearers) {
    final president = officeBearers
        .where((m) => m.role.trim().toLowerCase() == 'president')
        .firstOrNull;
    final secretary = officeBearers
        .where((m) => m.role.trim().toLowerCase() == 'secretary')
        .firstOrNull;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: officeBearers.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No office bearers listed.',
                        style: TextStyle(color: AppColors.secondaryText),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < officeBearers.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 74, endIndent: 16),
                        _bearerRow(
                          officeBearers[i].name,
                          officeBearers[i].role,
                          officeBearers[i].propertyName,
                          officeBearers[i].mobile,
                          showDetails: true,
                        ),
                      ],
                    ],
                  ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Contact Committee',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: AppColors.text,
            ),
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              _quickContactBadge(
                'President',
                Icons.workspace_premium_rounded,
                const Color(0xFFE5A000),
                const Color(0xFFFFF4D6),
                president == null
                    ? 'President contact unavailable'
                    : '${president.name} • ${president.mobile}',
              ),
              const SizedBox(width: 10),
              _quickContactBadge(
                'Secretary',
                Icons.person_rounded,
                const Color(0xFF0A4EB8),
                const Color(0xFFE8F1FF),
                secretary == null
                    ? 'Secretary contact unavailable'
                    : '${secretary.name} • ${secretary.mobile}',
              ),
            ],
          ),

        const SizedBox(height: 14),

        Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => AppNavigation.push(context, '/help-desk'),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
                boxShadow: AppColors.cardShadow,
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Send a Message',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.mutedText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    ),
    );
  }

  Widget _membersTab(List<DirectoryMember> members) {
    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: members.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No members listed.',
                        style: TextStyle(color: AppColors.secondaryText),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < members.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 74, endIndent: 16),
                        _bearerRow(
                          members[i].name,
                          members[i].role,
                          members[i].propertyName,
                          members[i].mobile,
                          showDetails: false,
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _bearerRow(
    String name,
    String role,
    String property,
    String phone, {
    required bool showDetails,
  }) {
    final initials = name
        .split(' ')
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0])
        .join();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryLight, width: 2),
            ),
            child: CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.primaryLight,
              child: Text(
                initials.isEmpty ? '?' : initials,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.text,
                  ),
                ),
                if (showDetails) ...[
                  Text(
                    role,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  if (property.isNotEmpty)
                    Text(
                      property,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mutedText,
                        fontSize: 11.5,
                      ),
                    ),
                  if (phone.isNotEmpty)
                    Text(
                      phone,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                ] else if (property.isNotEmpty)
                  Text(
                    property,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                    ),
                  ),
              ],
            ),
          ),
          if (showDetails && phone.isNotEmpty)
            _circleAction(
              Icons.call_rounded,
              () => ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Calling $name ($phone)')),
              ),
            ),
        ],
      ),
    );
  }

  Widget _circleAction(IconData icon, VoidCallback onTap) {
    return Material(
      color: AppColors.primaryLight,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Icon(icon, color: AppColors.primary, size: 19),
        ),
      ),
    );
  }

  Widget _quickContactBadge(
    String title,
    IconData icon,
    Color iconColor,
    Color bgColor,
    String info,
  ) {
    return Expanded(
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(info)),
          ),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.cardShadow,
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 23),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
