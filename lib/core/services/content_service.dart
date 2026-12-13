import '../config/api_config.dart';
import '../../models/benefit.dart';
import '../../models/directory_member.dart';
import '../../models/document.dart';
import '../../models/event.dart';
import '../../models/gallery_item.dart';
import '../../models/notice.dart';
import '../../models/property.dart';
import 'api_service.dart';
import 'storage_service.dart';

/// Fetches app content from the backend, falling back to bundled demo data
/// when no API is configured (or when a request fails).
class ContentService {
  ContentService({ApiService? api}) : _api = api ?? ApiService();

  final ApiService _api;

  Future<List<NoticeModel>> fetchNotices() async {
    return _getList(
      '/notices',
      NoticeModel.fromJson,
      NoticeModel.initialNotices,
    );
  }

  Future<List<EventModel>> fetchEvents() async {
    return _getList('/events', EventModel.fromJson, EventModel.demoEvents);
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
    if (!ApiConfig.isConfigured) return const [];

    try {
      final token = await StorageService.getAuthToken();
      final response = await _api.get('/properties', token: token);
      final raw = response['data'];
      if (raw is List) {
        return raw.map((e) => PropertyModel.fromJson(Map<String, dynamic>.from(e))).toList();
      }
      throw const ApiException('Unexpected property response.');
    } on ApiException {
      return const [];
    }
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
