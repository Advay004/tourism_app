import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/models/benefit.dart';
import 'package:cherai_tourism_connect/models/directory_member.dart';
import 'package:cherai_tourism_connect/models/document.dart';
import 'package:cherai_tourism_connect/models/event.dart';
import 'package:cherai_tourism_connect/models/gallery_item.dart';
import 'package:cherai_tourism_connect/models/notice.dart';
import 'package:cherai_tourism_connect/models/property.dart';

void main() {
  test('EventModel parses the API payload', () {
    final event = EventModel.fromJson({
      'id': 'EVT-9',
      'title': 'Coastal Workshop',
      'date': '12 NOV 2026',
      'time': '10:00 AM',
      'venue': 'Panchayat Hall',
      'category': 'Workshop',
      'seats_left': 22,
      'description': 'Coastal safety workshop.',
      'is_past': false,
      'minutes_url': 'https://example.com/minutes.pdf',
    });

    expect(event.id, 'EVT-9');
    expect(event.location, 'Panchayat Hall');
    expect(event.seats, '22');
    expect(event.isPast, isFalse);
    expect(event.minutesUrl, endsWith('minutes.pdf'));
  });

  test('DocumentModel parses file metadata', () {
    final document = DocumentModel.fromJson({
      'id': 'DOC-1',
      'title': 'CRZ Circular',
      'category': 'Official Notification',
      'group': 'circulars',
      'file_size': '1.2 MB PDF',
      'date': '02 Aug 2026',
      'file_url': 'https://example.com/doc.pdf',
    });

    expect(document.group, 'circulars');
    expect(document.fileSize, '1.2 MB PDF');
    expect(document.url, 'https://example.com/doc.pdf');
  });

  test('PropertyModel parses nested rooms, outlets and staff', () {
    final property = PropertyModel.fromJson({
      'name': 'Lagoon Bay Resort',
      'category': '4 Star Resort',
      'location': 'Cherai Beach Road',
      'district': 'Ernakulam',
      'registration_no': 'KTD-1',
      'room_count': '42',
      'rooms': [
        {'type': 'Deluxe', 'count': '20 Units', 'price': '₹ 5,000'},
      ],
      'amenities': ['Pool', 'Spa'],
      'outlets': [
        {'name': 'Cafe', 'description': 'All day dining'},
      ],
      'banquet_halls': [
        {'name': 'Ballroom', 'description': 'Capacity 300'},
      ],
      'staff': [
        {'name': 'Manager', 'role': 'GM', 'status': 'Active Access'},
      ],
    });

    expect(property.roomCount, 42);
    expect(property.rooms.single.type, 'Deluxe');
    expect(property.amenities, contains('Spa'));
    expect(property.outlets.single.name, 'Cafe');
    expect(property.banquetHalls.single.description, contains('300'));
    expect(property.staff.single.status, 'Active Access');
  });

  test('BenefitModel and DirectoryMember parse API fields', () {
    final benefit = BenefitModel.fromJson({
      'id': 'BEN-1',
      'category': 'Dining',
      'title': '20% OFF',
      'partner': 'Sunset Grill',
      'description': 'Member discount',
      'code': 'DINE20',
    });

    final member = DirectoryMember.fromJson({
      'id': 'usr_1',
      'name': 'Vinoj M.V.',
      'role': 'President',
      'property_name': 'Cherai Beach Resorts',
      'mobile': '9876543210',
      'email': 'vinoj@cheraitourism.com',
    });

    expect(benefit.code, 'DINE20');
    expect(member.propertyName, 'Cherai Beach Resorts');
    expect(member.mobile, '9876543210');
  });

  test('NoticeModel maps categories and icons', () {
    final circular = NoticeModel.fromJson({
      'id': 'N-1',
      'title': 'CRZ update',
      'message': 'Please review the updated circular.',
      'category': 'circular',
      'category_label': 'Circular',
      'timestamp': '2026-11-01T10:00:00.000Z',
      'is_read': true,
    });

    expect(circular.category, NoticeCategory.circular);
    expect(circular.isRead, isTrue);
    expect(circular.categoryLabel, 'Circular');
  });

  test('GalleryItem keeps asset and network sources', () {
    final asset = GalleryItem.fromJson({
      'id': 'IMG-1',
      'title': 'Beach',
      'category': 'Beach',
      'image_url': 'https://example.com/beach.jpg',
    });

    expect(asset.imageUrl, 'https://example.com/beach.jpg');
    expect(GalleryItem.demoItems.first.assetPath, isNotNull);
  });
}
