import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/notice.dart';
import '../services/content_service.dart';
import 'content_service_provider.dart';

class NoticesNotifier extends StateNotifier<List<NoticeModel>> {
  NoticesNotifier(this._service) : super(NoticeModel.initialNotices);

  final ContentService _service;

  Future<void> refresh() async {
    state = await _service.fetchNotices();
  }

  Future<void> addNotice(NoticeModel notice) async {
    final saved = await _service.createNotice(notice);
    state = [saved, ...state];
  }

  void markAsRead(String noticeId) {
    state = [
      for (final notice in state)
        if (notice.id == noticeId) notice.copyWith(isRead: true) else notice,
    ];
  }

  void markAllAsRead() {
    state = [for (final notice in state) notice.copyWith(isRead: true)];
  }
}

final noticesProvider =
    StateNotifierProvider<NoticesNotifier, List<NoticeModel>>((ref) {
  return NoticesNotifier(ref.watch(contentServiceProvider));
});

final unreadNoticesCountProvider = Provider<int>((ref) {
  final notices = ref.watch(noticesProvider);

  return notices.where((n) => !n.isRead).length;
});
