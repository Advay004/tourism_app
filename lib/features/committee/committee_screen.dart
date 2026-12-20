import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/navigation_utils.dart';

class CommitteeScreen extends StatefulWidget {
  const CommitteeScreen({super.key});

  @override
  State<CommitteeScreen> createState() => _CommitteeScreenState();
}

class _CommitteeScreenState extends State<CommitteeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _officeBearers = [
    ('Vinoj M.V.', 'President', 'Cherai Beach Resorts', '+91 98765 43210'),
    ('Shaju Antony', 'Secretary', 'Blue Waters Resort', '+91 98765 43211'),
    ('Saiju T.V.', 'Treasurer', 'Sea Lagoon Health Resort', '+91 98765 43212'),
  ];

  static const _committeeMembers = [
    ('Pradeep Kumar', 'Executive Committee', 'Malabar House Cherai', '+91 98765 43213'),
    ('Meera Nair', 'Technology Coordinator', 'Coastal Heritage Suites', '+91 98765 43214'),
    ('Ramesh Babu', 'Executive Committee', 'Palm Grove Beach Inn', '+91 98765 43218'),
    ('Deepa Menon', 'Executive Committee', 'Vypin Lagoon Villa', '+91 98765 43219'),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
                  Tab(text: 'Committee Members'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _officeBearersTab(),
                _committeeMembersTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _officeBearersTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
      children: [
        // Grouped card containing Office Bearers
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            children: [
              for (var i = 0; i < _officeBearers.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 74, endIndent: 16),
                _bearerRow(
                  _officeBearers[i].$1,
                  _officeBearers[i].$2,
                  _officeBearers[i].$3,
                  _officeBearers[i].$4,
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),

        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => AppNavigation.push(context, '/directory'),
            icon: const SizedBox.shrink(),
            label: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'View All Members',
                  style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
                ),
                SizedBox(width: 6),
                Icon(Icons.arrow_forward_rounded, size: 17),
              ],
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              elevation: 2,
              shadowColor: AppColors.primary.withValues(alpha: 0.3),
            ),
          ),
        ),

        const SizedBox(height: 26),

        Row(
          children: [
            const Text(
              'Contact Committee',
              style: TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.text,
              ),
            ),
            const Spacer(),
            Icon(
              Icons.share_outlined,
              size: 19,
              color: AppColors.secondaryText.withValues(alpha: 0.8),
            ),
          ],
        ),

        const SizedBox(height: 12),

        Row(
          children: [
            _quickContactBadge(
              'President',
              Icons.workspace_premium_rounded,
              const Color(0xFFE5A000),
              const Color(0xFFFFF4D6),
              'Vinoj M.V. • +91 98765 43210',
            ),
            const SizedBox(width: 10),
            _quickContactBadge(
              'Secretary',
              Icons.person_rounded,
              const Color(0xFF0A4EB8),
              const Color(0xFFE8F1FF),
              'Shaju Antony • +91 98765 43211',
            ),
            const SizedBox(width: 10),
            _quickContactBadge(
              'Treasurer',
              Icons.currency_rupee_rounded,
              const Color(0xFF1FA958),
              const Color(0xFFE8F8EE),
              'Saiju T.V. • +91 98765 43212',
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
    );
  }

  Widget _committeeMembersTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
            boxShadow: AppColors.cardShadow,
          ),
          child: Column(
            children: [
              for (var i = 0; i < _committeeMembers.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 74, endIndent: 16),
                _bearerRow(
                  _committeeMembers[i].$1,
                  _committeeMembers[i].$2,
                  _committeeMembers[i].$3,
                  _committeeMembers[i].$4,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _bearerRow(String name, String role, String resort, String phone) {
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
                initials,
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
                Text(
                  role,
                  style: const TextStyle(
                    color: AppColors.secondaryText,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
                Text(
                  resort,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          _circleAction(
            Icons.call_rounded,
            () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Calling $name ($phone)')),
            ),
          ),
          const SizedBox(width: 8),
          _circleAction(
            Icons.mail_outline_rounded,
            () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('Messaging $name ($role)')),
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
