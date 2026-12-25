import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/content_service_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/property.dart';

class PropertyManagementScreen extends ConsumerStatefulWidget {
  const PropertyManagementScreen({super.key});

  @override
  ConsumerState<PropertyManagementScreen> createState() =>
      _PropertyManagementScreenState();
}

class _PropertyManagementScreenState
    extends ConsumerState<PropertyManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late Future<List<PropertyModel>> _properties;
  late Future<List<Map<String, dynamic>>> _requests;
  String _query = '';
  String _owner = 'All owners';
  String _type = 'All types';
  String _sort = 'Newest';
  String _status = 'All statuses';
  bool _ascending = false;
  final TextEditingController _minRooms = TextEditingController();
  List<PropertyModel> _cachedProperties = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _properties = ref.read(contentServiceProvider).fetchAllProperties().then((v) {
      _cachedProperties = v;
      return v;
    });
    _requests = _loadRequests();
  }

  Future<List<Map<String, dynamic>>> _loadRequests() async {
    if (!ApiConfig.isConfigured) return const [];
    final token = await StorageService.getAuthToken();
    final response = await ApiService().get(
      '/admin/properties?approval_status=needs_review',
      token: token,
    );
    final data = response['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map((item) {
          final property = Map<String, dynamic>.from(item);
          final pending = property['pending_changes'];
          final hasPendingChanges = pending is Map && pending.isNotEmpty;
          return <String, dynamic>{
            ...property,
            'proposed_property': hasPendingChanges ? pending : property,
            'current_property': hasPendingChanges ? property : null,
            'owner_name': (property['owner'] as Map?)?['name'] ?? '',
            'owner_phone': (property['owner'] as Map?)?['phone'] ?? '',
            'owner_email': (property['owner'] as Map?)?['email'] ?? '',
          };
        })
        .toList();
  }

  Future<void> _refresh() async {
    setState(_load);
    try {
      await Future.wait([_properties, _requests]);
    } catch (_) {}
  }

  String _s(String value) =>
      value.trim().isEmpty ? 'Not provided' : value.trim();
  String _mapText(Map<String, dynamic> map, String key) =>
      map[key]?.toString() ?? '';

  Future<void> _decide(Map<String, dynamic> request, bool approve) async {
    final reason = TextEditingController();
    if (!approve) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reject property request'),
          content: TextField(
            controller: reason,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Reason (optional)',
              hintText: 'Add a reason for the owner',
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Reject')),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    try {
      final token = await StorageService.getAuthToken();
      final id = _mapText(request, 'id');
      if (id.isEmpty) throw const ApiException('This request has no ID.');
      await ApiService().post(
        '/admin/properties/$id/${approve ? 'approve' : 'reject'}',
        body: approve ? const {} : {'reason': reason.text.trim()},
        token: token,
      );
      await _refresh();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(approve
              ? 'Property request approved.'
              : 'Property request rejected.'),
        ));
      }
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(error.message), backgroundColor: AppColors.error),
        );
      }
    } finally {
      reason.dispose();
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _minRooms.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          leading: const SafeBackButton(color: Colors.white),
          title: const Text('Manage Properties'),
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
        body: Column(children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: AnimatedBuilder(
              animation: _tabs,
              builder: (context, _) => Container(
                height: 54,
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(
                    color: const Color(0xFF475569),
                    width: 1.1,
                  ),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(27),
                  child: Row(
                    children: [
                      Expanded(
                        child: _segmentTab(
                          index: 0,
                          icon: Icons.domain_rounded,
                          label: 'All Properties',
                        ),
                      ),
                      Container(
                        width: 1,
                        height: double.infinity,
                        color: const Color(0xFF475569),
                      ),
                      Expanded(
                        child: _segmentTab(
                          index: 1,
                          icon: Icons.fact_check_outlined,
                          label: 'Approval\nRequests',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [_propertiesTab(), _approvalTab()],
            ),
          ),
        ]),
      );

  Widget _segmentTab({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final selected = _tabs.index == index;
    return InkWell(
      onTap: () => _tabs.animateTo(index),
      child: Container(
        color: selected ? const Color(0xFFDDE3FF) : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: AppColors.text),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.15,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: AppColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _approvalTab() => FutureBuilder<List<Map<String, dynamic>>>(
        future: _requests,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) return _errorState(snapshot.error.toString());
          final requests = snapshot.data ?? const [];
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                Text('Pending decisions · ${requests.length}',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                if (requests.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 90),
                    child: Center(
                        child: Text('No property requests need review.')),
                  ),
                for (final request in requests) _requestCard(request),
              ],
            ),
          );
        },
      );

  Widget _requestCard(Map<String, dynamic> request) {
    final proposedRaw = request['proposed_property'] ?? request['pending_changes'];
    final currentRaw = request['current_property'];
    final proposed = proposedRaw is Map
        ? Map<String, dynamic>.from(proposedRaw)
        : request;
    final current = currentRaw is Map && currentRaw.isNotEmpty
        ? Map<String, dynamic>.from(currentRaw)
        : null;
    final isUpdate = current != null;
    final owner = _mapText(request, 'owner_name').isNotEmpty
        ? _mapText(request, 'owner_name')
        : _mapText(request, 'added_by_name');
    final photos =
        proposed['gallery'] is List ? proposed['gallery'] as List : const [];
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(_s(_mapText(proposed, 'name')),
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800))),
            Chip(
              label: Text(isUpdate ? 'UPDATE' : 'NEW'),
              backgroundColor: AppColors.warningSoft,
              labelStyle: const TextStyle(
                  color: AppColors.text, fontWeight: FontWeight.bold),
            ),
          ]),
          if (photos.isNotEmpty)
            SizedBox(
              height: 130,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (final photo in photos)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Image.network(
                      photo.toString(),
                      width: 180,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox(
                          width: 180, child: Icon(Icons.broken_image_outlined)),
                    ),
                  ),
              ]),
            ),
          Text('Owner: ${_s(owner)}'),
          Text(
              'Phone: ${_s(_mapText(request, 'owner_phone').isNotEmpty ? _mapText(request, 'owner_phone') : _mapText(request, 'added_by_mobile'))}'),
          Text(
              'Email: ${_s(_mapText(request, 'owner_email').isNotEmpty ? _mapText(request, 'owner_email') : _mapText(request, 'added_by_email'))}'),
          Text(
              'Location: ${_s(_mapText(proposed, 'location'))}, ${_s(_mapText(proposed, 'district'))}'),
          const SizedBox(height: 10),
          if (isUpdate) ...[
            const Text('Approved details vs proposed details',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            for (final field in [
              'name',
              'category',
              'location',
              'district',
              'room_count'
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                    '${field.replaceAll('_', ' ')}   ${_s(_mapText(current, field))}  →  ${_s(_mapText(proposed, field))}'),
              ),
          ],
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: OutlinedButton(
              onPressed: () => _decide(request, false),
              child: const Text('Reject'),
            )),
            const SizedBox(width: 10),
            Expanded(
                child: FilledButton(
              onPressed: () => _decide(request, true),
              child: const Text('Approve'),
            )),
          ]),
        ]),
      ),
    );
  }

  Widget _propertiesTab() => Column(
        children: [
          _filterPanel(),
          Expanded(
            child: FutureBuilder<List<PropertyModel>>(
              future: _properties,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return _errorState(snapshot.error);
                }
                final all = snapshot.data ?? const <PropertyModel>[];
                final minRooms = int.tryParse(_minRooms.text.trim()) ?? 0;
                final items = all.where((p) {
                  final searchable = [
                    p.name,
                    p.category,
                    p.location,
                    p.district,
                    p.addedByName,
                    p.addedByMobile,
                    p.addedByEmail,
                    p.registrationNo,
                  ].join(' ').toLowerCase();
                  return searchable.contains(_query.toLowerCase()) &&
                      (_owner == 'All owners' || p.addedByName == _owner) &&
                      (_type == 'All types' || p.category == _type) &&
                      (_status == 'All statuses' ||
                          _status == p.membershipStatus) &&
                      p.roomCount >= minRooms;
                }).toList();

                items.sort((a, b) {
                  final cmp = switch (_sort) {
                    'Property name' =>
                      a.name.toLowerCase().compareTo(b.name.toLowerCase()),
                    'Owner' => a.addedByName
                        .toLowerCase()
                        .compareTo(b.addedByName.toLowerCase()),
                    'Type' => a.category
                        .toLowerCase()
                        .compareTo(b.category.toLowerCase()),
                    'Room count' => a.roomCount.compareTo(b.roomCount),
                    _ => 0,
                  };
                  return _ascending ? cmp : -cmp;
                });

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    children: [
                      Text(
                        '${items.length} properties',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (items.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(top: 70),
                          child: Center(
                            child: Text('No properties match these filters.'),
                          ),
                        ),
                      for (final property in items)
                        Card(
                          margin: const EdgeInsets.only(top: 10),
                          child: ListTile(
                            title: Text(
                              property.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Text(
                              '${property.addedByName.isEmpty ? 'Owner not listed' : property.addedByName} · ${property.category} · ${property.roomCount} rooms\n${property.location}, ${property.district}\n${property.addedByMobile} · ${property.addedByEmail}\nStatus: ${property.membershipStatus.isEmpty ? 'Not reviewed' : property.membershipStatus}',
                            ),
                            isThreeLine: true,
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      );

  Widget _filterPanel() {
    final statuses = <String>{
      'All statuses',
      ..._cachedProperties
          .map((p) => p.membershipStatus)
          .where((e) => e.isNotEmpty),
    }.toList();
    final types = <String>{
      'All types',
      ..._cachedProperties.map((p) => p.category).where((e) => e.isNotEmpty),
    }.toList();
    final owners = <String>{
      'All owners',
      ..._cachedProperties.map((p) => p.addedByName).where((e) => e.isNotEmpty),
    }.toList();

    final selectedStatus = statuses.contains(_status) ? _status : 'All statuses';
    final selectedType = types.contains(_type) ? _type : 'All types';
    final selectedOwner = owners.contains(_owner) ? _owner : 'All owners';

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: _filterDecoration(
              null,
              hint: 'Search property, owner, phone or location...',
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.text,
                size: 20,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _dropdownField(
                  label: 'Review status',
                  value: selectedStatus,
                  options: statuses,
                  onChanged: (v) => setState(() => _status = v),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _dropdownField(
                  label: 'Property type',
                  value: selectedType,
                  options: types,
                  onChanged: (v) => setState(() => _type = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _dropdownField(
            label: 'Property owner',
            value: selectedOwner,
            options: owners,
            onChanged: (v) => setState(() => _owner = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 112,
                child: TextField(
                  controller: _minRooms,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                  decoration: _filterDecoration(
                    null,
                    hint: 'Min rooms',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _dropdownField(
                  label: 'Sort by',
                  value: _sort,
                  options: const [
                    'Newest',
                    'Property name',
                    'Owner',
                    'Type',
                    'Room count',
                  ],
                  onChanged: (v) => setState(() => _sort = v),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: _ascending ? 'Descending' : 'Ascending',
                onPressed: () => setState(() => _ascending = !_ascending),
                icon: Icon(
                  _ascending
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String> onChanged,
  }) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        isExpanded: true,
        icon: const Icon(Icons.arrow_drop_down_rounded, color: AppColors.text),
        decoration: _filterDecoration(label),
        items: options
            .map(
              (option) => DropdownMenuItem<String>(
                value: option,
                child: Text(
                  option,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            )
            .toList(),
        onChanged: (selected) {
          if (selected != null) onChanged(selected);
        },
      );

  InputDecoration _filterDecoration(
    String? label, {
    String? hint,
    Widget? prefixIcon,
  }) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: prefixIcon,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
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
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
      );

  Widget _errorState(Object? error) {
    final message = error is ApiException
        ? error.message
        : (error?.toString().replaceFirst('Exception: ', '') ??
            'Could not load property data.');
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: AppColors.text),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _refresh,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF3E5A8A),
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
