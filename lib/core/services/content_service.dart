import '../config/api_config.dart';
import '../../models/benefit.dart';
import '../../models/directory_member.dart';
import '../../models/document.dart';
import '../../models/event.dart';
import '../../models/gallery_item.dart';
import '../../models/notice.dart';
import '../../models/property.dart';
import '../../models/user.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'storage_service.dart';

/// Fetches app content from the backend, falling back to bundled demo data
/// when no API is configured (or when a request fails).
class ContentService {
  ContentService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  Future<List<NoticeModel>> fetchNotices() async {
    final remote = await _getList(
      '/notices',
      NoticeModel.fromJson,
      NoticeModel.initialNotices,
    );
    final customRaw = await StorageService.getCustomNotices();
    final custom = customRaw.map(NoticeModel.fromJson).toList();
    final seen = custom.map((n) => n.id).toSet();
    return [...custom, ...remote.where((n) => !seen.contains(n.id))];
  }

  Future<NoticeModel> createNotice(NoticeModel notice) async {
    if (ApiConfig.isConfigured) {
      try {
        final token = await StorageService.getAuthToken();
        await _api.post(
          '/notices',
          body: notice.toJson(),
          token: token,
        );
      } on ApiException {
        // Backend may not expose POST /notices; keep local persistence.
      }
    }

    final existing = await StorageService.getCustomNotices();
    final updated = [notice.toJson(), ...existing];
    await StorageService.saveCustomNotices(updated);
    return notice;
  }

  Future<List<EventModel>> fetchEvents() async {
    final remote =
        await _getList('/events', EventModel.fromJson, EventModel.demoEvents);
    final customRaw = await StorageService.getCustomEvents();
    final custom = customRaw.map(EventModel.fromJson).toList();
    final seen = custom.map((e) => e.id).toSet();
    return [...custom, ...remote.where((e) => !seen.contains(e.id))];
  }

  Future<EventModel> createEvent(EventModel event) async {
    if (ApiConfig.isConfigured) {
      try {
        final token = await StorageService.getAuthToken();
        await _api.post(
          '/events',
          body: event.toJson(),
          token: token,
        );
      } on ApiException {
        // Backend may not expose POST /events; keep local persistence.
      }
    }

    final existing = await StorageService.getCustomEvents();
    final updated = [event.toJson(), ...existing];
    await StorageService.saveCustomEvents(updated);
    return event;
  }

  Future<List<DocumentModel>> fetchDocuments() async {
    return _getList(
      '/documents',
      DocumentModel.fromJson,
      DocumentModel.demoDocuments,
    );
  }

  Future<List<BenefitModel>> fetchBenefits() async {
    return _getList('/benefits', BenefitModel.fromJson, BenefitModel.demoBenefits);
  }

  Future<List<DirectoryMember>> fetchDirectory() async {
    return _getList(
      '/directory',
      DirectoryMember.fromJson,
      DirectoryMember.demoMembers,
    );
  }

  Future<List<GalleryItem>> fetchGallery() async {
    return _getList('/gallery', GalleryItem.fromJson, GalleryItem.demoItems);
  }

  Future<List<PropertyModel>> fetchProperties() async {
    final customRaw = await StorageService.getCustomProperties();
    final custom = customRaw.map(PropertyModel.fromJson).toList();

    if (!ApiConfig.isConfigured) return custom;

    try {
      final token = await StorageService.getAuthToken();
      final response = await _api.get('/properties', token: token);
      final raw = response['data'];
      if (raw is List) {
        return raw
            .map((e) => PropertyModel.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
      throw const ApiException('Unexpected property response.');
    } on ApiException {
      return custom;
    }
  }

  /// Fetches all association properties along with who added/owns each one
  /// (for President and Secretary) using existing backend endpoints or demo data.
  Future<List<PropertyModel>> fetchAllProperties() async {
    final customRaw = await StorageService.getCustomProperties();
    final custom = customRaw.map(PropertyModel.fromJson).toList();

    if (!ApiConfig.isConfigured) {
      final byName = <String, PropertyModel>{};
      for (final account in AuthService.demoAccounts.values) {
        final u = account.user;
        if (u.propertyName.isEmpty) continue;
        final isDemoResort = u.propertyName == PropertyModel.demoProperty.name;
        final base = isDemoResort
            ? PropertyModel.demoProperty
            : PropertyModel(
                id: 'prop_${u.id}',
                name: u.propertyName,
                category: u.propertyCategory,
                location: 'Cherai Beach, Kerala',
                district: 'Ernakulam, Kerala',
                registrationNo: 'KTD-${u.memberId}',
                roomCount: u.roomCount,
                rooms: const [],
                amenities: const [],
                outlets: const [],
                banquetHalls: const [],
                gallery: const [],
                staff: const [],
              );
        byName[u.propertyName.toLowerCase()] = base.copyWith(
          addedByName: u.name,
          addedByRole: u.role.displayName,
          addedByMemberId: u.memberId,
          addedByMobile: u.mobileNumber,
          addedByEmail: u.email,
          membershipStatus: u.membershipStatus,
        );
      }
      for (final p in custom) {
        byName[p.name.toLowerCase()] = p;
      }
      return byName.values.toList();
    }

    final token = await StorageService.getAuthToken();
    final membersByProperty = <String, UserModel>{};

    try {
      final membersResp = await _api.get('/admin/members', token: token);
      final rawMembers = membersResp['data'];
      if (rawMembers is List) {
        for (final item in rawMembers.whereType<Map>()) {
          final user = UserModel.fromJson(Map<String, dynamic>.from(item));
          if (user.propertyName.isNotEmpty) {
            membersByProperty[user.propertyName.toLowerCase()] = user;
          }
        }
      }
    } on ApiException {
      // Fallback to directory if /admin/members is unavailable.
    }

    final ownProperties = await fetchProperties();
    final ownByKey = <String, PropertyModel>{
      for (final p in ownProperties)
        if (p.id.isNotEmpty) p.id: p else p.name.toLowerCase(): p,
    };

    try {
      final resp = await _api.get('/admin/properties', token: token);
      final raw = resp['data'];
      if (raw is List) {
        final result = <PropertyModel>[];
        for (final item in raw.whereType<Map>()) {
          final map = Map<String, dynamic>.from(item);
          final id = map['id']?.toString() ?? '';
          final name = map['name']?.toString() ?? '';
          final category = map['category']?.toString() ?? '';

          final full = ownByKey[id] ?? ownByKey[name.toLowerCase()];
          final owner = membersByProperty[name.toLowerCase()];

          final base = full ??
              PropertyModel(
                id: id,
                name: name,
                category: category,
                location: 'Cherai Beach, Kerala',
                district: 'Ernakulam, Kerala',
                registrationNo: '',
                roomCount: owner?.roomCount ?? 0,
                rooms: const [],
                amenities: const [],
                outlets: const [],
                banquetHalls: const [],
                gallery: const [],
                staff: const [],
              );

          result.add(
            base.copyWith(
              addedByName: owner?.name ?? base.addedByName,
              addedByRole: owner?.role.displayName ?? base.addedByRole,
              addedByMemberId: owner?.memberId ?? base.addedByMemberId,
              addedByMobile: owner?.mobileNumber ?? base.addedByMobile,
              addedByEmail: owner?.email ?? base.addedByEmail,
              membershipStatus:
                  owner?.membershipStatus ?? base.membershipStatus,
              roomCount: base.roomCount > 0
                  ? base.roomCount
                  : (owner?.roomCount ?? 0),
            ),
          );
        }
        return result;
      }
    } on ApiException {
      // Fall back to own properties if admin endpoint fails.
    }

    return ownProperties;
  }

  Future<PropertyModel?> fetchProperty() async {
    final list = await fetchProperties();
    return list.isEmpty ? null : list.first;
  }

  Future<bool> registerForEvent(String eventId, int delegates) async {
    if (!ApiConfig.isConfigured) return true;

    try {
      final token = await StorageService.getAuthToken();
      await _api.post(
        '/events/$eventId/registrations',
        body: {'delegates': delegates},
        token: token,
      );
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<bool> submitSupportTicket({
    required String category,
    required String subject,
    required String message,
  }) async {
    if (!ApiConfig.isConfigured) return true;

    try {
      final token = await StorageService.getAuthToken();
      await _api.post(
        '/support/tickets',
        body: {
          'category': category,
          'subject': subject,
          'message': message,
        },
        token: token,
      );
      return true;
    } on ApiException {
      return false;
    }
  }

  Future<String?> updateProperty({
    required String name,
    required int roomCount,
  }) async {
    if (!ApiConfig.isConfigured) return null;

    try {
      final token = await StorageService.getAuthToken();
      await _api.post(
        '/property',
        body: {'name': name, 'room_count': roomCount},
        token: token,
      );
      return null;
    } on ApiException catch (e) {
      return e.message;
    }
  }

  Future<List<T>> _getList<T>(
    String path,
    T Function(Map<String, dynamic>) parse,
    List<T> fallback,
  ) async {
    if (!ApiConfig.isConfigured) return fallback;

    try {
      final token = await StorageService.getAuthToken();
      final response = await _api.get(path, token: token);
      final raw = response['data'] ??
          response['items'] ??
          response[path.split('/').last];

      if (raw is! List) {
        throw ApiException('Unexpected response from $path.');
      }

      return raw
          .whereType<Map>()
          .map((item) => parse(Map<String, dynamic>.from(item)))
          .toList();
    } on ApiException {
      return fallback;
    }
  }
}
