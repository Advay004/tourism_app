import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/notices_provider.dart';
import '../../models/notice.dart';
import '../../models/user.dart';

class NoticesScreen extends ConsumerStatefulWidget {
  const NoticesScreen({super.key});

  @override
  ConsumerState<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends ConsumerState<NoticesScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(noticesProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final notices = ref.watch(noticesProvider);
    final unreadCount = ref.watch(unreadNoticesCountProvider);
    final canPublish =
        ref.watch(currentUserProvider).role.canPublishNoticesAndEvents;

    final filteredNotices = notices.where((n) {
      final matchesSearch =
          n.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
              n.message.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesSearch) return false;

      if (_selectedCategory == 'All') return true;
      if (_selectedCategory == 'Announcements') {
        return n.category == NoticeCategory.announcement;
      }
      if (_selectedCategory == 'Events') {
        return n.category == NoticeCategory.event;
      }
      if (_selectedCategory == 'Circulars') {
        return n.category == NoticeCategory.circular;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notices & Announcements'),
        centerTitle: true,
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () {
                ref.read(noticesProvider.notifier).markAllAsRead();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All notices marked as read')),
                );
              },
              child: const Text(
                'Mark All Read',
                style: TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
        ],
      ),
      floatingActionButton: canPublish
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FloatingActionButton.extended(
                heroTag: 'add_notice_fab',
                onPressed: _showAddNoticeModal,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Notice'),
              ),
            )
          : null,
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search notices or circulars...',
                prefixIcon:
                    const Icon(Icons.search, color: AppColors.secondaryText),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(
              children: [
                _filterChip('All'),
                _filterChip('Announcements'),
                _filterChip('Events'),
                _filterChip('Circulars'),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Notices List
          Expanded(
            child: filteredNotices.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_off_outlined,
                          size: 50,
                          color: AppColors.secondaryText,
                        ),
                        SizedBox(height: 10),
                        Text(
                          'No Notices Found',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(18, 6, 18, 20),
                    itemCount: filteredNotices.length,
                    itemBuilder: (context, index) {
                      final notice = filteredNotices[index];
                      return _noticeCard(notice);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label) {
    final isSelected = _selectedCategory == label;

    return Container(
      margin: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = label;
          });
        },
        selectedColor: AppColors.primary,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(
          color: isSelected ? Colors.white : AppColors.text,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          fontSize: 12,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? AppColors.primary : AppColors.border,
          ),
        ),
        showCheckmark: false,
      ),
    );
  }

  Widget _noticeCard(NoticeModel notice) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Material(
          color: notice.isRead
              ? Colors.white
              : AppColors.primaryLight.withValues(alpha: 0.3),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(
              color: notice.isRead
                  ? AppColors.border
                  : AppColors.primary.withValues(alpha: 0.3),
              width: notice.isRead ? 1 : 1.5,
            ),
          ),
          child: ListTile(
            onTap: () {
              ref.read(noticesProvider.notifier).markAsRead(notice.id);
              _showNoticeDetailModal(notice);
            },
            contentPadding: const EdgeInsets.all(14),
            leading: Stack(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: notice.isRead
                        ? AppColors.primaryLight
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    notice.icon,
                    color: notice.isRead ? AppColors.primary : Colors.white,
                    size: 24,
                  ),
                ),
                if (!notice.isRead)
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: AppColors.error,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            title: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    notice.categoryLabel,
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  _timeAgo(notice.timestamp),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                Text(
                  notice.title,
                  style: TextStyle(
                    fontWeight:
                        notice.isRead ? FontWeight.bold : FontWeight.w900,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  notice.message,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
                if (notice.attachmentName != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.attach_file_rounded,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        notice.attachmentName!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showNoticeDetailModal(NoticeModel notice) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(notice.icon, color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notice.categoryLabel,
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        _timeAgo(notice.timestamp),
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              notice.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text(
              notice.message,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.text,
                height: 1.5,
              ),
            ),
            if (notice.attachmentName != null) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.picture_as_pdf, color: AppColors.error),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        notice.attachmentName!,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Downloading ${notice.attachmentName}...',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.download, size: 14),
                      label: const Text('Download'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(80, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _showAddNoticeModal() {
    final titleCtrl = TextEditingController();
    final messageCtrl = TextEditingController();
    final labelCtrl = TextEditingController();
    final attachmentCtrl = TextEditingController();
    final attachmentUrlCtrl = TextEditingController();
    var category = NoticeCategory.announcement;
    var saving = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SizedBox(
          height: MediaQuery.sizeOf(context).height,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(sheetContext),
              ),
              title: const Text('Add Notice'),
              centerTitle: true,
              flexibleSpace: Container(
                decoration:
                    const BoxDecoration(gradient: AppColors.headerGradient),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
              child: Column(
                children: [
                  _noticeInput(titleCtrl, 'Title', 200, setModalState),
                  const SizedBox(height: 14),
                  _noticeCounter(
                    DropdownButtonFormField<NoticeCategory>(
                      initialValue: category,
                      decoration:
                          const InputDecoration(labelText: 'Notice type'),
                      items: const [
                        DropdownMenuItem(
                            value: NoticeCategory.announcement,
                            child: Text('Announcement')),
                        DropdownMenuItem(
                            value: NoticeCategory.event,
                            child: Text('Event / Meeting Notice')),
                        DropdownMenuItem(
                            value: NoticeCategory.circular,
                            child: Text('Official Circular')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          setModalState(() => category = value);
                        }
                      },
                    ),
                    '',
                    0,
                  ),
                  const SizedBox(height: 14),
                  _noticeInput(
                      messageCtrl, 'Notice details', 10000, setModalState,
                      maxLines: 7),
                  const SizedBox(height: 14),
                  _noticeInput(
                      labelCtrl, 'Label (optional)', 60, setModalState),
                  const SizedBox(height: 14),
                  _noticeInput(attachmentCtrl, 'Attachment name (optional)',
                      200, setModalState),
                  const SizedBox(height: 14),
                  _noticeInput(attachmentUrlCtrl, 'Attachment URL (optional)',
                      400, setModalState,
                      keyboardType: TextInputType.url),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty ||
                                  messageCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Title and details are required.')),
                                );
                                return;
                              }
                              setModalState(() => saving = true);
                              final defaultLabel = switch (category) {
                                NoticeCategory.announcement => 'Announcement',
                                NoticeCategory.event => 'Meeting Notice',
                                NoticeCategory.circular => 'Official Circular',
                              };
                              final notice = NoticeModel(
                                id: 'notice_${DateTime.now().millisecondsSinceEpoch}',
                                title: titleCtrl.text.trim(),
                                message: messageCtrl.text.trim(),
                                category: category,
                                categoryLabel: labelCtrl.text.trim().isEmpty
                                    ? defaultLabel
                                    : labelCtrl.text.trim(),
                                timestamp: DateTime.now(),
                                isRead: false,
                                icon: switch (category) {
                                  NoticeCategory.announcement =>
                                    Icons.campaign_rounded,
                                  NoticeCategory.event => Icons.groups_rounded,
                                  NoticeCategory.circular =>
                                    Icons.description_rounded,
                                },
                                attachmentName:
                                    attachmentCtrl.text.trim().isEmpty
                                        ? null
                                        : attachmentCtrl.text.trim(),
                                attachmentUrl:
                                    attachmentUrlCtrl.text.trim().isEmpty
                                        ? null
                                        : attachmentUrlCtrl.text.trim(),
                              );
                              await ref
                                  .read(noticesProvider.notifier)
                                  .addNotice(notice);
                              if (!mounted || !sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                    content: Text('Notice published.')),
                              );
                            },
                      icon: const Icon(Icons.publish_rounded),
                      label: Text(saving ? 'Publishing…' : 'Add Notice'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF405F9A),
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _noticeInput(
    TextEditingController controller,
    String hint,
    int maxLength,
    StateSetter setModalState, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return _noticeCounter(
      TextField(
        controller: controller,
        maxLength: maxLength,
        maxLines: maxLines,
        keyboardType: keyboardType,
        onChanged: (_) => setModalState(() {}),
        decoration: InputDecoration(
          hintText: hint,
          counterText: '',
          alignLabelWithHint: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(22),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      ),
      controller.text,
      maxLength,
    );
  }

  Widget _noticeCounter(Widget field, String value, int maxLength) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        field,
        if (maxLength > 0)
          Padding(
            padding: const EdgeInsets.only(right: 10, top: 4),
            child: Text('${value.length}/$maxLength',
                style: const TextStyle(
                    color: AppColors.secondaryText, fontSize: 12)),
          ),
      ],
    );
  }

  String _timeAgo(DateTime dateTime) {
    final diff = DateTime.now().difference(dateTime);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
