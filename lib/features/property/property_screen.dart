import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:image_picker/image_picker.dart';

import 'package:http/http.dart' as http;

import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/navigation_utils.dart';
import '../../core/providers/content_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/property.dart';

class PropertyScreen extends ConsumerStatefulWidget {
  const PropertyScreen({super.key});

  @override
  ConsumerState<PropertyScreen> createState() => _PropertyScreenState();
}

class _PropertyScreenState extends ConsumerState<PropertyScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(propertyProvider.notifier).refresh());
  }

  @override
  Widget build(BuildContext context) {
    final properties = ref.watch(propertyProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: const SafeBackButton(color: Colors.white),
        title: const Text('My Properties'),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.read(propertyProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showPropertyModal(context, null),
        child: const Icon(Icons.add_rounded),
      ),
      body: properties.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.home_work_outlined, size: 64, color: AppColors.secondaryText),
                    const SizedBox(height: 16),
                    const Text('No properties added yet', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text('Tap + to add your property details.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.secondaryText)),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: properties.length,
              itemBuilder: (context, index) {
                final property = properties[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                property.name.isEmpty ? 'Untitled Property' : property.name,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _showPropertyModal(context, property),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.error),
                              onPressed: () => _deleteProperty(context, property),
                            ),
                          ],
                        ),
                        if (property.category.isNotEmpty)
                          Text(property.category, style: const TextStyle(color: AppColors.secondaryText)),
                        if (property.location.isNotEmpty)
                          Text(property.location, style: const TextStyle(color: AppColors.secondaryText, fontSize: 12)),
                        const SizedBox(height: 8),
                        Text('Rooms: ${property.roomCount}'),
                        if (property.outlets.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text('Restaurants & Spas', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...property.outlets.map((o) => Text('• ${o.name} ${o.description.isNotEmpty ? "- ${o.description}" : ""}')),
                        ],
                        if (property.banquetHalls.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text('Banquet & Events', style: TextStyle(fontWeight: FontWeight.w700)),
                          ...property.banquetHalls.map((b) => Text('• ${b.name} ${b.description.isNotEmpty ? "- ${b.description}" : ""}')),
                        ],
                        if (property.gallery.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          const Text('Gallery', style: TextStyle(fontWeight: FontWeight.w700)),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: property.gallery
                                .map((url) => ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: url.startsWith('http')
                                          ? Image.network(
                                              url,
                                              width: 80,
                                              height: 80,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Container(
                                                width: 80,
                                                height: 80,
                                                color: AppColors.primaryLight,
                                                child: const Icon(Icons.image_not_supported),
                                              ),
                                            )
                                          : Image.file(
                                              File(url),
                                              width: 80,
                                              height: 80,
                                              fit: BoxFit.cover,
                                              errorBuilder: (_, __, ___) => Container(
                                                width: 80,
                                                height: 80,
                                                color: AppColors.primaryLight,
                                                child: const Icon(Icons.image_not_supported),
                                              ),
                                            ),
                                    ))
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => _addImage(property),
                            icon: const Icon(Icons.add_photo_alternate_rounded),
                            label: const Text('Add Image'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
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
        final request = http.MultipartRequest('POST', Uri.parse('${ApiConfig.baseUrl}/properties/${property.id}/gallery'));
        request.headers['Authorization'] = 'Bearer $token';
        request.files.add(await http.MultipartFile.fromPath('file', picked.path));
        final response = await request.send();
        if (response.statusCode >= 200 && response.statusCode < 300) {
          await ref.read(propertyProvider.notifier).refresh();
        } else {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload failed.'), backgroundColor: AppColors.error));
        }
      } else {
        // demo: store local path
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
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e'), backgroundColor: AppColors.error));
    }
  }

  Future<void> _deleteProperty(BuildContext context, PropertyModel property) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete property?'),
        content: Text('Delete ${property.name}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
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
            current.where((p) => p.id != property.id && p.name != property.name).toList(),
          );
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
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
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: _modalContainer(
            title: property == null ? 'Add Property' : 'Update Property',
            child: Column(
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
                const SizedBox(height: 12),
                TextField(controller: categoryCtrl, decoration: const InputDecoration(labelText: 'Category')),
                const SizedBox(height: 12),
                TextField(controller: locationCtrl, decoration: const InputDecoration(labelText: 'Location')),
                const SizedBox(height: 12),
                TextField(controller: roomCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Rooms')),
                const SizedBox(height: 12),
                TextField(controller: restaurantsCtrl, decoration: const InputDecoration(labelText: 'Restaurants & Spas (comma separated)')),
                const SizedBox(height: 12),
                TextField(controller: hallsCtrl, decoration: const InputDecoration(labelText: 'Banquet Halls (comma separated)')),
                const SizedBox(height: 12),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (nameCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Property name is required.'), backgroundColor: AppColors.error),
                              );
                              return;
                            }
                            setModalState(() => saving = true);
                            final restaurants = restaurantsCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).map((s) => {'name': s, 'description': ''}).toList();
                            final halls = hallsCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).map((s) => {'name': s, 'description': ''}).toList();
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
                            if (!sheetContext.mounted) return;
                            Navigator.pop(sheetContext);
                            if (error != null) {
                              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), backgroundColor: AppColors.error));
                            } else {
                              if (!ApiConfig.isConfigured) {
                                // demo: append/update local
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
                                  outlets: restaurants.map((e) => PropertyOutlet(name: e['name']!, description: '')).toList(),
                                  banquetHalls: halls.map((e) => PropertyOutlet(name: e['name']!, description: '')).toList(),
                                  gallery: const [],
                                  staff: const [],
                                );
                                if (property == null) {
                                  ref.read(propertyProvider.notifier).set([...current, newProp]);
                                } else {
                                  ref.read(propertyProvider.notifier).set(current.map((p) => p.name == property.name ? newProp : p).toList());
                                }
                              } else {
                                await ref.read(propertyProvider.notifier).refresh();
                              }
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Property saved successfully!')),
                              );
                            }
                          },
                    child: Text(saving ? 'Saving…' : 'Save'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modalContainer({required String title, required Widget child}) {
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}
