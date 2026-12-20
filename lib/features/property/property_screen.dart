import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import '../../core/config/api_config.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/content_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../core/utils/navigation_utils.dart';
import '../../models/property.dart';

class PropertyScreen extends ConsumerStatefulWidget {
  const PropertyScreen({super.key});

  @override
  ConsumerState<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState extends ConsumerState<PropertyScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(propertyProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final properties = ref.watch(propertyProvider);
    if (_selectedIndex >= properties.length && properties.isNotEmpty) {
      _selectedIndex = 0;
    }

    final property = properties.isNotEmpty ? properties[_selectedIndex] : null;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: const Text('My Property'),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            onSelected: (value) {
              if (value == 'add') {
                _showPropertyModal(context, null);
              } else if (value == 'refresh') {
                ref.read(propertyProvider.notifier).refresh();
              } else if (value == 'delete' && property != null) {
                _deleteProperty(context, property);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'add',
                child: Row(
                  children: [
                    Icon(Icons.add_business_rounded, size: 19),
                    SizedBox(width: 8),
                    Text('Add Property'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'refresh',
                child: Row(
                  children: [
                    Icon(Icons.refresh_rounded, size: 19),
                    SizedBox(width: 8),
                    Text('Refresh'),
                  ],
                ),
              ),
              if (property != null)
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete_outline_rounded, size: 19, color: AppColors.error),
                      SizedBox(width: 8),
                      Text('Delete Property', style: TextStyle(color: AppColors.error)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: property == null
          ? _emptyState(context)
          : RefreshIndicator(
              onRefresh: () => ref.read(propertyProvider.notifier).refresh(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 32),
                child: Column(
                  children: [
                    // Hero twilight resort pool photo + overlapping property card
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        SizedBox(
                          height: 220,
                          width: double.infinity,
                          child: Image.asset(
                            AppAssets.heroResortPool,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Image.asset(
                              AppAssets.galleryResort,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        // Subtle top vignette
                        Container(
                          height: 220,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.black.withValues(alpha: 0.25),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.2),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                        if (properties.length > 1)
                          Positioned(
                            top: 12,
                            left: 12,
                            right: 12,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (var i = 0; i < properties.length; i++)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: ChoiceChip(
                                        label: Text(
                                          properties[i].name.isEmpty
                                              ? 'Property ${i + 1}'
                                              : properties[i].name,
                                        ),
                                        selected: i == _selectedIndex,
                                        selectedColor: Colors.white,
                                        backgroundColor: Colors.black45,
                                        labelStyle: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: i == _selectedIndex
                                              ? AppColors.primary
                                              : Colors.white,
                                        ),
                                        onSelected: (_) {
                                          setState(() => _selectedIndex = i);
                                        },
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        // Overlapping white sheet header
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 184, 14, 0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: AppColors.border.withValues(alpha: 0.7),
                              ),
                              boxShadow: AppColors.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              property.name.isEmpty
                                                  ? 'Untitled Property'
                                                  : property.name,
                                              style: const TextStyle(
                                                fontSize: 19,
                                                fontWeight: FontWeight.w800,
                                                color: AppColors.text,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.successSoft,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              'Active',
                                              style: TextStyle(
                                                color: AppColors.success,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.location_on_rounded,
                                            size: 15,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              property.location.isNotEmpty
                                                  ? property.location
                                                  : 'Cherai Beach, Kerala',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.secondaryText,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: List.generate(
                                          5,
                                          (_) => const Icon(
                                            Icons.star_rounded,
                                            size: 18,
                                            color: Color(0xFFF5A623),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                                _detailRow(
                                  icon: Icons.badge_outlined,
                                  iconColor: const Color(0xFF0A4EB8),
                                  title: 'Property Details',
                                  subtitle: property.registrationNo.isNotEmpty
                                      ? 'Reg: ${property.registrationNo} • View & Edit'
                                      : 'View & Edit',
                                  onTap: () => _showPropertyModal(context, property),
                                ),
                                const Divider(height: 1, indent: 64),
                                _detailRow(
                                  icon: Icons.bed_rounded,
                                  iconColor: const Color(0xFF1565C0),
                                  title: 'Rooms & Facilities',
                                  subtitle: property.category.isNotEmpty
                                      ? '${property.roomCount} Rooms • ${property.category}'
                                      : '${property.roomCount} Rooms',
                                  onTap: () => _showPropertyModal(context, property),
                                ),
                                const Divider(height: 1, indent: 64),
                                _detailRow(
                                  icon: Icons.restaurant_rounded,
                                  iconColor: const Color(0xFF00897B),
                                  title: 'Restaurants & Spa',
                                  subtitle: property.outlets.isEmpty
                                      ? 'Tap to add outlets & wellness'
                                      : '${property.outlets.length} Outlets • ${property.outlets.map((o) => o.name).join(', ')}',
                                  onTap: () => _showOutletsSheet(
                                    'Restaurants & Spa',
                                    property.outlets,
                                    Icons.restaurant_rounded,
                                    () => _showPropertyModal(context, property),
                                  ),
                                ),
                                const Divider(height: 1, indent: 64),
                                _detailRow(
                                  icon: Icons.celebration_rounded,
                                  iconColor: const Color(0xFF7B42F6),
                                  title: 'Banquet & Events',
                                  subtitle: property.banquetHalls.isEmpty
                                      ? 'Tap to add banquet halls'
                                      : '${property.banquetHalls.length} Halls • ${property.banquetHalls.map((b) => b.name).join(', ')}',
                                  onTap: () => _showOutletsSheet(
                                    'Banquet & Events',
                                    property.banquetHalls,
                                    Icons.celebration_rounded,
                                    () => _showPropertyModal(context, property),
                                  ),
                                ),
                                const Divider(height: 1, indent: 64),
                                _detailRow(
                                  icon: Icons.photo_library_outlined,
                                  iconColor: const Color(0xFFE65100),
                                  title: 'Gallery',
                                  subtitle: '${property.gallery.length} Photos',
                                  onTap: () => _showGallerySheet(property),
                                ),
                                const Divider(height: 1, indent: 64),
                                _detailRow(
                                  icon: Icons.people_outline_rounded,
                                  iconColor: const Color(0xFF3949AB),
                                  title: 'Staff / Representatives',
                                  subtitle: property.staff.isEmpty
                                      ? 'Manage Access'
                                      : '${property.staff.length} Authorized Staff',
                                  onTap: () => _showStaffSheet(property),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () => _showPropertyModal(context, property),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(52),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(28),
                            ),
                            elevation: 2,
                            shadowColor: AppColors.primary.withValues(alpha: 0.35),
                          ),
                          child: const Text(
                            'View / Update Details',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _emptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: const BoxDecoration(
                color: AppColors.primaryLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.home_work_outlined,
                size: 52,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'No properties added yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            const Text(
              'Add your resort, hotel, or homestay details to manage your listing.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.secondaryText),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => _showPropertyModal(context, null),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Property'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(200, 50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailRow({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.11),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: iconColor, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.8,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.mutedText,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  void _showOutletsSheet(
    String title,
    List<PropertyOutlet> items,
    IconData icon,
    VoidCallback onEdit,
  ) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _modalContainer(
        title: title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'None listed yet. Tap Edit Details to add.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              )
            else
              ...items.map(
                (o) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: AppColors.primary, size: 20),
                  ),
                  title: Text(
                    o.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: o.description.isNotEmpty ? Text(o.description) : null,
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  onEdit();
                },
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Edit Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGallerySheet(PropertyModel property) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _modalContainer(
        title: 'Property Gallery (${property.gallery.length})',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (property.gallery.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'No photos uploaded yet.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: property.gallery
                    .map(
                      (url) => ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: url.startsWith('http')
                            ? Image.network(
                                url,
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _brokenImage(),
                              )
                            : Image.file(
                                File(url),
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => _brokenImage(),
                              ),
                      ),
                    )
                    .toList(),
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  _addImage(property);
                },
                icon: const Icon(Icons.add_photo_alternate_rounded),
                label: const Text('Add Photo'),
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brokenImage() {
    return Container(
      width: 96,
      height: 96,
      color: AppColors.primaryLight,
      child: const Icon(Icons.image_not_supported_outlined, color: AppColors.primary),
    );
  }

  void _showStaffSheet(PropertyModel property) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _modalContainer(
        title: 'Staff / Representatives',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (property.staff.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'No additional staff representatives assigned yet.',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              )
            else
              ...property.staff.map(
                (member) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(Icons.person_rounded, color: AppColors.primary),
                  ),
                  title: Text(
                    member.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(member.role),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.successSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      member.status,
                      style: const TextStyle(
                        color: AppColors.success,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _addImage(PropertyModel property) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    try {
      if (ApiConfig.isConfigured && property.id.isNotEmpty) {
        final token = await StorageService.getAuthToken();
        final request = http.MultipartRequest(
          'POST',
          Uri.parse('${ApiConfig.baseUrl}/properties/${property.id}/gallery'),
        );
        request.headers['Authorization'] = 'Bearer $token';
        request.files.add(await http.MultipartFile.fromPath('file', picked.path));
        final response = await request.send();
        if (response.statusCode >= 200 && response.statusCode < 300) {
          await ref.read(propertyProvider.notifier).refresh();
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Upload failed.'),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      } else {
        final current = ref.read(propertyProvider);
        ref.read(propertyProvider.notifier).set(
              current.map((p) {
                if (p.name != property.name) return p;
                return PropertyModel(
                  id: p.id,
                  name: p.name,
                  category: p.category,
                  location: p.location,
                  district: p.district,
                  registrationNo: p.registrationNo,
                  roomCount: p.roomCount,
                  rooms: p.rooms,
                  amenities: p.amenities,
                  outlets: p.outlets,
                  banquetHalls: p.banquetHalls,
                  gallery: [...p.gallery, picked.path],
                  staff: p.staff,
                );
              }).toList(),
            );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _deleteProperty(
    BuildContext context,
    PropertyModel property,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete property?'),
        content: Text('Delete ${property.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      if (ApiConfig.isConfigured && property.id.isNotEmpty) {
        final token = await StorageService.getAuthToken();
        final api = ApiService();
        await api.delete('/properties/${property.id}', token: token);
      }
      final current = ref.read(propertyProvider);
      ref.read(propertyProvider.notifier).set(
            current
                .where((p) => p.id != property.id && p.name != property.name)
                .toList(),
          );
    } on ApiException catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showPropertyModal(BuildContext context, PropertyModel? property) {
    final nameCtrl = TextEditingController(text: property?.name ?? '');
    final roomCtrl = TextEditingController(text: '${property?.roomCount ?? 0}');
    final categoryCtrl = TextEditingController(text: property?.category ?? '');
    final locationCtrl = TextEditingController(text: property?.location ?? '');
    final restaurantsCtrl = TextEditingController(
      text: property?.outlets.map((o) => o.name).join(', ') ?? '',
    );
    final hallsCtrl = TextEditingController(
      text: property?.banquetHalls.map((b) => b.name).join(', ') ?? '',
    );
    var saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: _modalContainer(
              title: property == null ? 'Add Property' : 'Update Property',
              child: Column(
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Property Name'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: categoryCtrl,
                    decoration: const InputDecoration(labelText: 'Category'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: locationCtrl,
                    decoration: const InputDecoration(labelText: 'Location'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: roomCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Total Rooms'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: restaurantsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Restaurants & Spas (comma separated)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hallsCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Banquet Halls (comma separated)',
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (nameCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Property name is required.'),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                                return;
                              }
                              setModalState(() => saving = true);
                              final restaurants = restaurantsCtrl.text
                                  .split(',')
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .map((s) => {'name': s, 'description': ''})
                                  .toList();
                              final halls = hallsCtrl.text
                                  .split(',')
                                  .map((s) => s.trim())
                                  .where((s) => s.isNotEmpty)
                                  .map((s) => {'name': s, 'description': ''})
                                  .toList();
                              final body = {
                                'name': nameCtrl.text.trim(),
                                'category': categoryCtrl.text.trim(),
                                'location': locationCtrl.text.trim(),
                                'room_count': int.tryParse(roomCtrl.text.trim()) ?? 0,
                                'outlets': restaurants,
                                'banquet_halls': halls,
                              };
                              String? error;
                              if (ApiConfig.isConfigured) {
                                final token = await StorageService.getAuthToken();
                                final api = ApiService();
                                try {
                                  if (property == null || property.id.isEmpty) {
                                    await api.post('/properties', body: body, token: token);
                                  } else {
                                    await api.post('/properties/${property.id}', body: body, token: token);
                                  }
                                } on ApiException catch (e) {
                                  error = e.message;
                                }
                              }
                              if (!mounted) return;
                              final messenger = ScaffoldMessenger.of(this.context);
                              if (!sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              if (error != null) {
                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(error),
                                    backgroundColor: AppColors.error,
                                  ),
                                );
                              } else {
                                if (!ApiConfig.isConfigured) {
                                  final current = ref.read(propertyProvider);
                                  final newProp = PropertyModel(
                                    name: nameCtrl.text.trim(),
                                    category: categoryCtrl.text.trim(),
                                    location: locationCtrl.text.trim(),
                                    district: '',
                                    registrationNo: '',
                                    roomCount: int.tryParse(roomCtrl.text.trim()) ?? 0,
                                    rooms: const [],
                                    amenities: const [],
                                    outlets: restaurants
                                        .map((e) => PropertyOutlet(name: e['name']!, description: ''))
                                        .toList(),
                                    banquetHalls: halls
                                        .map((e) => PropertyOutlet(name: e['name']!, description: ''))
                                        .toList(),
                                    gallery: property?.gallery ?? const [],
                                    staff: property?.staff ?? const [],
                                  );
                                  if (property == null) {
                                    ref.read(propertyProvider.notifier).set([...current, newProp]);
                                  } else {
                                    ref.read(propertyProvider.notifier).set(
                                          current
                                              .map((p) => p.name == property.name ? newProp : p)
                                              .toList(),
                                        );
                                  }
                                } else {
                                  await ref.read(propertyProvider.notifier).refresh();
                                }
                                if (!mounted) return;
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('Property saved successfully!'),
                                  ),
                                );
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Text(saving ? 'Saving…' : 'Save Changes'),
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

  Widget _modalContainer({required String title, required Widget child}) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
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
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
