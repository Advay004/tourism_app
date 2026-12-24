import 'package:material_ui/material_ui.dart';

enum NoticeCategory { announcement, event, circular }

class NoticeModel {
  final String id;
  final String title;
  final String message;
  final NoticeCategory category;
  final String categoryLabel;
  final DateTime timestamp;
  final bool isRead;
  final IconData icon;
  final String? attachmentName;
  final String? attachmentUrl;

  const NoticeModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.categoryLabel,
    required this.timestamp,
    required this.isRead,
    required this.icon,
    this.attachmentName,
    this.attachmentUrl,
  });

  factory NoticeModel.fromJson(Map<String, dynamic> json) {
    final category = _categoryFrom(json['category']?.toString());
    return NoticeModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? json['body']?.toString() ?? '',
      category: category,
      categoryLabel: json['category_label']?.toString() ?? 'Announcement',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      isRead: json['is_read'] == true || json['isRead'] == true,
      icon: _iconFor(category),
      attachmentName: json['attachment_name']?.toString(),
      attachmentUrl: json['attachment_url']?.toString(),
    );
  }

  static NoticeCategory _categoryFrom(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'event':
      case 'meeting':
        return NoticeCategory.event;
      case 'circular':
      case 'official':
        return NoticeCategory.circular;
      case 'announcement':
      default:
        return NoticeCategory.announcement;
    }
  }

  static IconData _iconFor(NoticeCategory category) {
    switch (category) {
      case NoticeCategory.event:
        return Icons.groups_rounded;
      case NoticeCategory.circular:
        return Icons.description_rounded;
      case NoticeCategory.announcement:
        return Icons.campaign_rounded;
    }
  }

  NoticeModel copyWith({bool? isRead}) {
    return NoticeModel(
      id: id,
      title: title,
      message: message,
      category: category,
      categoryLabel: categoryLabel,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      icon: icon,
      attachmentName: attachmentName,
      attachmentUrl: attachmentUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'category': category.name,
        'category_label': categoryLabel,
        'timestamp': timestamp.toIso8601String(),
        'is_read': isRead,
        'attachment_name': attachmentName,
        'attachment_url': attachmentUrl,
      };

  static List<NoticeModel> get initialNotices => [
        NoticeModel(
          id: 'n_01',
          title: 'Executive Committee Meeting Scheduled',
          message:
              'The monthly Executive Committee meeting will be held at Renai Blue Waters, Cherai on 12th August 2026 at 11:00 AM. All committee members are requested to attend.',
          category: NoticeCategory.event,
          categoryLabel: 'Meeting Notice',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          isRead: false,
          icon: Icons.groups_rounded,
          attachmentName: 'Agenda_Aug2026.pdf',
        ),
        NoticeModel(
          id: 'n_03',
          title: 'Cherai Beach Environment & Cleanliness Drive',
          message:
              'Cherai Tourism Connect in association with local Grama Panchayat is organizing a Beach Cleaning Drive on 21st September 2028 at 8:00 AM. Refreshments will be provided for participating resort staff.',
          category: NoticeCategory.announcement,
          categoryLabel: 'Community Drive',
          timestamp: DateTime.now().subtract(const Duration(days: 1)),
          isRead: false,
          icon: Icons.eco_rounded,
        ),
        NoticeModel(
          id: 'n_04',
          title: 'New CRZ Regulations & Tourism Guidelines Update',
          message:
              'Official circular from Kerala Tourism Department regarding modified Coastal Regulation Zone permissions for beachside properties in Ernakulam District.',
          category: NoticeCategory.circular,
          categoryLabel: 'Official Circular',
          timestamp: DateTime.now().subtract(const Duration(days: 3)),
          isRead: true,
          icon: Icons.description_rounded,
          attachmentName: 'Govt_Circular_CRZ_2026.pdf',
        ),
        NoticeModel(
          id: 'n_05',
          title: 'Voice of Cherai - Autumn Edition Released',
          message:
              'The latest edition of Voice of Cherai quarterly tourism magazine is now available online in digital format under the Documents section.',
          category: NoticeCategory.announcement,
          categoryLabel: 'Publication',
          timestamp: DateTime.now().subtract(const Duration(days: 5)),
          isRead: true,
          icon: Icons.menu_book_rounded,
        ),
      ];
}
