import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/content_providers.dart';
import '../../core/providers/content_service_provider.dart';
import '../../models/event.dart';
import '../../models/user.dart';

class EventsScreen extends ConsumerStatefulWidget {
  const EventsScreen({super.key});

  @override
  ConsumerState<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends ConsumerState<EventsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Map<String, int> _registrations = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    Future.microtask(() => ref.read(eventsProvider.notifier).refresh());
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Extracts `(day, month, year)` for the blue calendar badge.
  (String, String, String) _parseDateBadge(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    final parts = cleaned.split(RegExp(r'\s+|-'));
    if (parts.length >= 3) {
      final first = parts[0];
      final second = parts[1];
      final third = parts[2];
      // Handles "12 Aug 2026" or "2026-08-12"
      if (first.length == 4 && int.tryParse(first) != null) {
        return (third, _monthShort(second), first);
      }
      return (first.padLeft(2, '0'), _monthShort(second), third);
    }
    return ('•', 'EVENT', '');
  }

  String _monthShort(String raw) {
    const months = [
      'JAN',
      'FEB',
      'MAR',
      'APR',
      'MAY',
      'JUN',
      'JUL',
      'AUG',
      'SEP',
      'OCT',
      'NOV',
      'DEC',
    ];
    final num = int.tryParse(raw);
    if (num != null && num >= 1 && num <= 12) return months[num - 1];
    return raw.length > 3
        ? raw.substring(0, 3).toUpperCase()
        : raw.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(eventsProvider);
    final upcoming = events.where((event) => !event.isPast).toList();
    final past = events.where((event) => event.isPast).toList();
    final canPublish =
        ref.watch(currentUserProvider).role.canPublishNoticesAndEvents;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Events & Activities'),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: AppColors.headerGradient),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            onPressed: () => ref.read(eventsProvider.notifier).refresh(),
          ),
        ],
      ),
      floatingActionButton: canPublish
          ? Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: FloatingActionButton.extended(
                heroTag: 'add_event_fab',
                onPressed: _showAddEventModal,
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Add Event'),
              ),
            )
          : null,
      body: Column(
        children: [
          // Royal blue curved header housing crisp pill tabs
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF0842A0), Color(0xFF073A90)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: BorderRadius.vertical(
                bottom: Radius.elliptical(280, 22),
              ),
            ),
            child: Container(
              height: 42,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TabBar(
                controller: _tabController,
                indicator: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: AppColors.primary,
                unselectedLabelColor: Colors.white,
                labelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                unselectedLabelStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'Upcoming'),
                  Tab(text: 'Past Events'),
                  Tab(text: 'My Registrations'),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _upcomingTab(upcoming),
                _pastTab(past),
                _myRegistrationsTab(events),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _upcomingTab(List<EventModel> events) {
    return RefreshIndicator(
      onRefresh: () => ref.read(eventsProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          for (final event in events) _eventCard(event),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  'No upcoming events',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ),
          if (events.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => ref.read(eventsProvider.notifier).refresh(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(26),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'View All Events',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, size: 17),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _myRegistrationsTab(List<EventModel> events) {
    if (_registrations.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: AppColors.primaryLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.event_seat_outlined,
                  size: 46,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'No Event Registrations Yet',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Explore upcoming events to register delegates',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.secondaryText),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () => _tabController.animateTo(0),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(220, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: const Text('Browse Upcoming Events'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
      children: [
        for (final event in events)
          if (_registrations.containsKey(event.id))
            _registeredTile(
              event.title,
              event.date,
              '${_registrations[event.id]} Delegates Registered',
            ),
      ],
    );
  }

  Widget _pastTab(List<EventModel> events) {
    return RefreshIndicator(
      onRefresh: () => ref.read(eventsProvider.notifier).refresh(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 36),
        children: [
          for (final event in events) _pastEventTile(event),
          if (events.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 60),
              child: Center(
                child: Text(
                  'No past events',
                  style: TextStyle(color: AppColors.secondaryText),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _eventCard(EventModel event) {
    final isRegistered = _registrations.containsKey(event.id);
    final (day, month, year) = _parseDateBadge(event.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Bold royal blue date tile
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1565D8), Color(0xFF0A4EB8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  day,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                Text(
                  month,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
                if (year.isNotEmpty)
                  Text(
                    year,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 14,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.location,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 13.5,
                      color: AppColors.secondaryText,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        event.time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isRegistered)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.successSoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Joined ✓',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            ElevatedButton(
              onPressed: () => _showRegisterModal(event),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(78, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
                elevation: 0,
              ),
              child: const Text('Register'),
            ),
        ],
      ),
    );
  }

  void _showRegisterModal(EventModel event) {
    int delegates = 1;
    bool submitting = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
          ),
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
              const Text(
                'Event Registration',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                event.title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              if (event.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  event.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Number of Delegates:',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: delegates > 1
                            ? () => setModalState(() => delegates--)
                            : null,
                      ),
                      Text(
                        '$delegates',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: delegates < 5
                            ? () => setModalState(() => delegates++)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final messenger = ScaffoldMessenger.of(this.context);
                          setModalState(() => submitting = true);
                          final ok = await ref
                              .read(contentServiceProvider)
                              .registerForEvent(event.id, delegates);
                          if (!mounted) return;
                          if (!sheetContext.mounted) return;
                          if (ok) {
                            setState(() {
                              _registrations[event.id] = delegates;
                            });
                            Navigator.pop(sheetContext);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Registration confirmed for $delegates '
                                  'delegate(s).',
                                ),
                              ),
                            );
                          } else {
                            setModalState(() => submitting = false);
                            messenger.showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Could not complete registration.'),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  child: Text(
                    submitting ? 'Submitting…' : 'Confirm Registration',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _registeredTile(String title, String date, String status) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: const BoxDecoration(
              color: AppColors.successSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.success,
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                Text(
                  '$date • $status',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pastEventTile(EventModel event) {
    final (day, month, year) = _parseDateBadge(event.date);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 54,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  day,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    height: 1.05,
                  ),
                ),
                Text(
                  month,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (year.isNotEmpty)
                  Text(
                    year,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 9,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  event.attendees.isNotEmpty ? event.attendees : event.location,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.secondaryText,
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: AppColors.primaryLight,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      event.minutesUrl == null
                          ? 'Minutes not available yet'
                          : 'Opening minutes: ${event.minutesUrl}',
                    ),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(18),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                child: Text(
                  'View',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddEventModal() {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    final categoryCtrl = TextEditingController();
    final seatsCtrl = TextEditingController(text: '0');
    final descCtrl = TextEditingController();
    var date = DateTime.now();
    var time = const TimeOfDay(hour: 10, minute: 0);
    var saving = false;

    String dateLabel(DateTime value) =>
        '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.background,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => SizedBox(
          height: MediaQuery.sizeOf(context).height,
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              leading: IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(sheetContext),
              ),
              title: const Text('Add Event'),
              centerTitle: true,
              flexibleSpace: Container(
                decoration:
                    const BoxDecoration(gradient: AppColors.headerGradient),
              ),
            ),
            body: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 24, 18, 30),
              child: Column(
                children: [
                  _eventInput(titleCtrl, 'Event title', 200, setModalState),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (picked != null) {
                              setModalState(() => date = picked);
                            }
                          },
                          icon: const Icon(Icons.calendar_today_rounded,
                              size: 19),
                          label: Text(dateLabel(date)),
                          style: _eventPickerStyle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: context,
                              initialTime: time,
                            );
                            if (picked != null) {
                              setModalState(() => time = picked);
                            }
                          },
                          icon: const Icon(Icons.access_time_rounded, size: 19),
                          label: Text(time.format(context)),
                          style: _eventPickerStyle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _eventInput(
                      locationCtrl, 'Event location', 200, setModalState),
                  const SizedBox(height: 16),
                  _eventInput(
                      categoryCtrl, 'Category (optional)', 60, setModalState),
                  const SizedBox(height: 16),
                  _eventInput(
                    seatsCtrl,
                    'Seats available (0 for open access)',
                    5,
                    setModalState,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  _eventInput(
                    descCtrl,
                    'Event description',
                    10000,
                    setModalState,
                    maxLines: 7,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty ||
                                  locationCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text(
                                          'Event title and location are required.')),
                                );
                                return;
                              }
                              setModalState(() => saving = true);
                              final seatCount =
                                  int.tryParse(seatsCtrl.text.trim()) ?? 0;
                              final event = EventModel(
                                id: 'EVT-${DateTime.now().millisecondsSinceEpoch}',
                                title: titleCtrl.text.trim(),
                                date: dateLabel(date),
                                time: time.format(context),
                                location: locationCtrl.text.trim(),
                                category: categoryCtrl.text.trim().isEmpty
                                    ? 'Event'
                                    : categoryCtrl.text.trim(),
                                seats: seatCount <= 0
                                    ? 'Open Access'
                                    : '$seatCount Seats Left',
                                description: descCtrl.text.trim(),
                              );
                              await ref
                                  .read(eventsProvider.notifier)
                                  .addEvent(event);
                              if (!mounted || !sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(content: Text('Event added.')),
                              );
                            },
                      icon: const Icon(Icons.publish_rounded),
                      label: Text(saving ? 'Saving…' : 'Add Event'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF405F9A),
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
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

  static final ButtonStyle _eventPickerStyle = OutlinedButton.styleFrom(
    foregroundColor: AppColors.primary,
    side: const BorderSide(color: AppColors.primary, width: 1.4),
    minimumSize: const Size.fromHeight(54),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
  );

  Widget _eventInput(
    TextEditingController controller,
    String hint,
    int maxLength,
    StateSetter setModalState, {
    int maxLines = 1,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        TextField(
          controller: controller,
          maxLength: maxLength,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onChanged: (_) => setModalState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            counterText: '',
            alignLabelWithHint: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(22)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide: const BorderSide(color: AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(22),
              borderSide:
                  const BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 10, top: 4),
          child: Text('${controller.text.length}/$maxLength',
              style: const TextStyle(
                  color: AppColors.secondaryText, fontSize: 12)),
        ),
      ],
    );
  }
}
