import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/content_providers.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/document.dart';

class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    Future.microtask(() => ref.read(documentsProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final documents = ref.watch(documentsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: const Text('Documents & Publications'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(documentsProvider.notifier).refresh(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Voice of Cherai'),
            Tab(text: 'Govt Circulars & CRZ'),
            Tab(text: 'Meeting Minutes'),
            Tab(text: 'By-Laws & SOPs'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (val) {
                setState(() {
                  _searchQuery = val;
                });
              },
              decoration: InputDecoration(
                hintText: 'Search documents, magazines, circulars...',
                prefixIcon: const Icon(Icons.search),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _documentsTab(documents, 'magazines'),
                _documentsTab(documents, 'circulars'),
                _documentsTab(documents, 'minutes'),
                _documentsTab(documents, 'bylaws'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _documentsTab(List<DocumentModel> documents, String group) {
    final items = documents
        .where((document) => document.group == group)
        .where(_matchesSearch)
        .toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(documentsProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          for (final document in items) _documentCard(document),
          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(child: Text('No documents in this section')),
            ),
        ],
      ),
    );
  }

  bool _matchesSearch(DocumentModel document) {
    final query = _searchQuery.toLowerCase();
    return query.isEmpty ||
        document.title.toLowerCase().contains(query) ||
        document.category.toLowerCase().contains(query);
  }

  Widget _documentCard(DocumentModel document) {
    final icon = switch (document.group) {
      'magazines' => Icons.menu_book_rounded,
      'circulars' => Icons.gavel_rounded,
      'minutes' => Icons.description_rounded,
      _ => Icons.account_balance_rounded,
    };
    final color = switch (document.group) {
      'magazines' => AppColors.primary,
      'circulars' => AppColors.warning,
      'minutes' => const Color(0xFF00ACC1),
      _ => AppColors.text,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.all(14),
          leading: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          title: Text(
            document.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      document.category,
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${document.fileSize} • ${document.date}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ],
          ),
          trailing: IconButton(
            icon: const Icon(Icons.download_rounded, color: AppColors.primary),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    document.url == null
                        ? 'Document link not available yet'
                        : 'Opening ${document.title}…',
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
