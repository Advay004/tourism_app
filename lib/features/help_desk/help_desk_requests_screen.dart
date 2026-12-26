import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/user.dart';

class HelpDeskRequestsScreen extends ConsumerStatefulWidget {
  const HelpDeskRequestsScreen({super.key});

  @override
  ConsumerState<HelpDeskRequestsScreen> createState() =>
      _HelpDeskRequestsScreenState();
}

class _HelpDeskRequestsScreenState
    extends ConsumerState<HelpDeskRequestsScreen> {
  static const _statusOptions = <({String value, String label})>[
    (value: 'open', label: 'Open'),
    (value: 'in_progress', label: 'In Progress'),
    (value: 'resolved', label: 'Resolved'),
    (value: 'closed', label: 'Closed'),
  ];

  late Future<List<Map<String, dynamic>>> _requests;
  String _query = '';
  String _statusFilter = 'All';
  final Set<String> _updatingIds = <String>{};

  bool get _isManager {
    final user = ref.watch(currentUserProvider);
    return user.role == UserRole.president || user.role == UserRole.secretary;
  }

  @override
  void initState() {
    super.initState();
    _requests = _load();
  }

  Future<List<Map<String, dynamic>>> _load() async {
    if (!ApiConfig.isConfigured) return const [];
    final token = await StorageService.getAuthToken();
    final response = await ApiService().get('/support/tickets', token: token);
    final data = response['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> _refresh() async {
    final next = _load();
    setState(() => _requests = next);
    try {
      await next;
    } catch (_) {}
  }

  String _text(Map<String, dynamic> request, String key) =>
      request[key]?.toString().trim() ?? '';

  String _firstText(Map<String, dynamic> request, List<String> keys) {
    for (final key in keys) {
      final v = _text(request, key);
      if (v.isNotEmpty) return v;
    }
    return '';
  }

  String _normalizedStatusValue(String raw) {
    final lower = raw.trim().toLowerCase().replaceAll(' ', '_');
    return switch (lower) {
      'in_progress' || 'resolved' || 'closed' || 'open' => lower,
      _ => 'open',
    };
  }

  Future<void> _updateStatus(
    Map<String, dynamic> item,
    String newStatus,
  ) async {
    final id = _text(item, 'id');
    if (id.isEmpty || _updatingIds.contains(id)) return;

    setState(() => _updatingIds.add(id));
    try {
      final token = await StorageService.getAuthToken();
      await ApiService().patch(
        '/support/tickets/$id/status',
        body: {'status': newStatus},
        token: token,
      );
      if (!mounted) return;
      setState(() {
        item['status'] = newStatus;
      });
      final label = _statusOptions
          .firstWhere(
            (o) => o.value == newStatus,
            orElse: () => (value: newStatus, label: newStatus),
          )
          .label;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ticket marked as $label.')),
      );
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _updatingIds.remove(id));
      }
    }
  }

  String _formatDate(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw)?.toLocal();
    if (dt == null) return raw;
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/${dt.year} $h:$min';
  }

  ({Color bg, Color fg, String label}) _statusStyle(String raw) {
    final upper = raw.trim().toUpperCase();
    return switch (upper) {
      'RESOLVED' || 'CLOSED' || 'COMPLETED' => (
          bg: AppColors.successSoft,
          fg: const Color(0xFF15803D),
          label: upper,
        ),
      'IN_PROGRESS' || 'IN PROGRESS' => (
          bg: const Color(0xFFEDE9FE),
          fg: AppColors.accentPurple,
          label: 'IN PROGRESS',
        ),
      'REJECTED' || 'CANCELLED' => (
          bg: const Color(0xFFFEE2E2),
          fg: AppColors.error,
          label: upper,
        ),
      _ => (
          bg: AppColors.warningSoft,
          fg: const Color(0xFFB45309),
          label: upper.isEmpty ? 'OPEN' : upper,
        ),
    };
  }

  IconData _categoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('account') || lower.contains('login')) {
      return Icons.manage_accounts_outlined;
    }
    if (lower.contains('member')) return Icons.card_membership_rounded;
    if (lower.contains('event')) return Icons.event_outlined;
    if (lower.contains('tech')) return Icons.build_outlined;
    return Icons.support_agent_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: Text(_isManager ? 'Help Desk Requests' : 'My Support Tickets'),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          _filterBar(),
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: _requests,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  final err = snapshot.error;
                  final msg = err is ApiException
                      ? err.message
                      : err.toString().replaceFirst('Exception: ', '');
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFEE2E2),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.cloud_off_rounded,
                              size: 32,
                              color: AppColors.error,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            msg.isEmpty
                                ? 'Could not load help desk requests.'
                                : msg,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              color: AppColors.text,
                            ),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _refresh,
                            style: FilledButton.styleFrom(
                              backgroundColor: const Color(0xFF3E5A8A),
                              foregroundColor: Colors.white,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 28,
                                vertical: 12,
                              ),
                            ),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final all = snapshot.data ?? const [];
                final items = all.where((item) {
                  final status = _statusStyle(_text(item, 'status')).label;
                  final matchesStatus = _statusFilter == 'All' ||
                      status == _statusFilter.toUpperCase();
                  final q = _query.trim().toLowerCase();
                  if (q.isEmpty) return matchesStatus;
                  final searchable = [
                    _text(item, 'subject'),
                    _text(item, 'message'),
                    _firstText(item, const ['requester_name', 'user_name']),
                    _text(item, 'category'),
                    _text(item, 'status'),
                  ].join(' ').toLowerCase();
                  return matchesStatus && searchable.contains(q);
                }).toList();

                if (all.isEmpty) {
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 140),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.inbox_outlined,
                              size: 40,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Center(
                          child: Text(
                            'No help desk requests yet',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Center(
                          child: Text(
                            'Member support tickets will appear here.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      Text(
                        '${items.length} ${items.length == 1 ? 'request' : 'requests'}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(
                            child: Text(
                              'No requests match your search or filter.',
                              style: TextStyle(color: AppColors.secondaryText),
                            ),
                          ),
                        ),
                      for (final item in items) _ticketCard(item),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterBar() {
    const statuses = ['All', 'Open', 'In Progress', 'Resolved', 'Closed'];
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: 'Search subject, member, category...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.text,
                size: 20,
              ),
              filled: true,
              fillColor: Colors.white,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD5DCE6)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD5DCE6)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: AppColors.primary, width: 1.4),
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: statuses.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final status = statuses[index];
                final selected = _statusFilter == status;
                return ChoiceChip(
                  label: Text(status),
                  selected: selected,
                  onSelected: (_) => setState(() => _statusFilter = status),
                  selectedColor: AppColors.primaryLight,
                  backgroundColor: AppColors.background,
                  side: BorderSide(
                    color: selected ? AppColors.primary : AppColors.border,
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.text,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _ticketCard(Map<String, dynamic> item) {
    final id = _text(item, 'id');
    final subject = _text(item, 'subject');
    final message = _text(item, 'message');
    final userName = _firstText(item, const ['requester_name', 'user_name']);
    final category = _text(item, 'category');
    final createdAt = _formatDate(_text(item, 'created_at'));
    final style = _statusStyle(_text(item, 'status'));
    final currentStatus = _normalizedStatusValue(_text(item, 'status'));
    final updating = _updatingIds.contains(id);
    final displayUser = userName.isEmpty ? 'Member' : userName;
    final initial = displayUser[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _showTicketDetails(item),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _categoryIcon(category),
                          size: 14,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          category.isEmpty ? 'General' : category,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      style.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.3,
                        color: style.fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                subject.isEmpty ? 'Support request' : subject,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.text,
                ),
              ),
              if (message.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    message,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.text,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
              if (_isManager) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  key: ValueKey('${id}_$currentStatus'),
                  initialValue: currentStatus,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'Update status',
                    filled: true,
                    fillColor: AppColors.background,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    suffixIcon: updating
                        ? const Padding(
                            padding: EdgeInsets.all(10),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                  items: _statusOptions
                      .map(
                        (opt) => DropdownMenuItem<String>(
                          value: opt.value,
                          child: Text(opt.label),
                        ),
                      )
                      .toList(),
                  onChanged: updating
                      ? null
                      : (value) {
                          if (value != null && value != currentStatus) {
                            _updateStatus(item, value);
                          }
                        },
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: AppColors.primaryLight,
                    child: Text(
                      initial,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      displayUser,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  if (createdAt.isNotEmpty) ...[
                    const Icon(
                      Icons.schedule_rounded,
                      size: 14,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      createdAt,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.secondaryText,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showTicketDetails(Map<String, dynamic> item) {
    final subject = _text(item, 'subject');
    final message = _text(item, 'message');
    final userName = _firstText(item, const ['requester_name', 'user_name']);
    final category = _text(item, 'category');
    final createdAt = _formatDate(_text(item, 'created_at'));
    final email = _firstText(item, const ['requester_email', 'user_email']);
    final mobile = _firstText(item, const ['requester_mobile', 'user_mobile']);
    final style = _statusStyle(_text(item, 'status'));

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      category.isEmpty ? 'General' : category,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: style.bg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      style.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: style.fg,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                subject.isEmpty ? 'Support request' : subject,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'From: ${userName.isEmpty ? 'Member' : userName}',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.secondaryText,
                ),
              ),
              if (mobile.isNotEmpty)
                Text(
                  'Phone: $mobile',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              if (email.isNotEmpty)
                Text(
                  'Email: $email',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              if (createdAt.isNotEmpty)
                Text(
                  'Submitted: $createdAt',
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(
                  message.isEmpty ? 'No description provided.' : message,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.text,
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
