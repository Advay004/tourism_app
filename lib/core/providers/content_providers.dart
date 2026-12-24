import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/content_service.dart';
import '../../models/benefit.dart';
import '../../models/directory_member.dart';
import '../../models/document.dart';
import '../../models/event.dart';
import '../../models/gallery_item.dart';
import '../../models/property.dart';
import 'content_service_provider.dart';

class EventsNotifier extends StateNotifier<List<EventModel>> {
  EventsNotifier(this._service) : super(EventModel.demoEvents);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchEvents();
  }

  Future<void> addEvent(EventModel event) async {
    final saved = await _service.createEvent(event);
    state = [saved, ...state];
  }
}

final eventsProvider =
    StateNotifierProvider<EventsNotifier, List<EventModel>>((ref) {
  return EventsNotifier(ref.watch(contentServiceProvider));
});

class DocumentsNotifier extends StateNotifier<List<DocumentModel>> {
  DocumentsNotifier(this._service) : super(DocumentModel.demoDocuments);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchDocuments();
  }
}

final documentsProvider =
    StateNotifierProvider<DocumentsNotifier, List<DocumentModel>>((ref) {
  return DocumentsNotifier(ref.watch(contentServiceProvider));
});

class BenefitsNotifier extends StateNotifier<List<BenefitModel>> {
  BenefitsNotifier(this._service) : super(BenefitModel.demoBenefits);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchBenefits();
  }
}

final benefitsProvider =
    StateNotifierProvider<BenefitsNotifier, List<BenefitModel>>((ref) {
  return BenefitsNotifier(ref.watch(contentServiceProvider));
});

class DirectoryNotifier extends StateNotifier<List<DirectoryMember>> {
  DirectoryNotifier(this._service) : super(DirectoryMember.demoMembers);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchDirectory();
  }
}

final directoryProvider =
    StateNotifierProvider<DirectoryNotifier, List<DirectoryMember>>((ref) {
  return DirectoryNotifier(ref.watch(contentServiceProvider));
});

class GalleryNotifier extends StateNotifier<List<GalleryItem>> {
  GalleryNotifier(this._service) : super(GalleryItem.demoItems);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchGallery();
  }
}

final galleryProvider =
    StateNotifierProvider<GalleryNotifier, List<GalleryItem>>((ref) {
  return GalleryNotifier(ref.watch(contentServiceProvider));
});

class PropertyNotifier extends StateNotifier<List<PropertyModel>> {
  PropertyNotifier(this._service) : super(const []);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchProperties();
  }

  void set(List<PropertyModel> properties) => state = properties;
}

final propertyProvider =
    StateNotifierProvider<PropertyNotifier, List<PropertyModel>>((ref) {
  return PropertyNotifier(ref.watch(contentServiceProvider));
});

class AllPropertiesNotifier extends StateNotifier<List<PropertyModel>> {
  AllPropertiesNotifier(this._service) : super(const []);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchAllProperties();
  }
}

final allPropertiesProvider =
    StateNotifierProvider<AllPropertiesNotifier, List<PropertyModel>>((ref) {
  return AllPropertiesNotifier(ref.watch(contentServiceProvider));
});
