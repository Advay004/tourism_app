import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/api_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/user.dart';

class MeetingsScreen extends ConsumerStatefulWidget {
  const MeetingsScreen({super.key});

  @override
  ConsumerState<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends ConsumerState<MeetingsScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _items = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<String?> _token() => StorageService.getAuthToken();

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (!ApiConfig.isConfigured) {
      setState(() {
        _items = const [
          {
            'id': 'mtg_demo_1',
            'title': 'Monthly Executive Committee Meeting',
            'agenda': 'Review member properties & upcoming events',
            'venue': 'Renai Blue Waters, Cherai',
            'scheduled_at': '2026-08-12 11:00 AM',
            'status': 'Scheduled',
          },
        ];
        _loading = false;
      });
      return;
    }

    try {
      final token = await _token();
      final r = await _api.get('/meetings', token: token);
      setState(() => _items =
          (r['data'] as List?)?.cast<Map<String, dynamic>>() ?? const []);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rsvp(String id) async {
    if (!ApiConfig.isConfigured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('RSVP recorded.')),
      );
      return;
    }
    try {
      final token = await _token();
      await _api.post(
        '/meetings/$id/rsvp',
        body: {'status': 'attending'},
        token: token,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('RSVP recorded.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  void _showAddMeetingModal() {
    final titleCtrl = TextEditingController();
    final agendaCtrl = TextEditingController();
    final venueCtrl = TextEditingController();
    final linkCtrl = TextEditingController();
    final now = DateTime.now();
    final initialMeetingAt = now.add(const Duration(hours: 1));
    var meetingDate = DateTime(
      initialMeetingAt.year,
      initialMeetingAt.month,
      initialMeetingAt.day,
    );
    var meetingTime = TimeOfDay.fromDateTime(initialMeetingAt);
    var mode = 'offline';
    var durationMinutes = 60;
    var saving = false;
    String? formError;

    String dateValue(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    String timeValue(TimeOfDay value) =>
        '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}:00';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 26),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Schedule Meeting',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: titleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Meeting Title *',
                      hintText: 'e.g. Monthly committee meeting',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: mode,
                    decoration: const InputDecoration(labelText: 'Meeting Type'),
                    items: const [
                      DropdownMenuItem(value: 'offline', child: Text('In person')),
                      DropdownMenuItem(value: 'online', child: Text('Online')),
                    ],
                    onChanged: saving
                        ? null
                        : (value) => setModalState(() {
                              mode = value ?? 'offline';
                              formError = null;
                            }),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(dateValue(meetingDate)),
                          onPressed: saving
                              ? null
                              : () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: meetingDate,
                                    firstDate: DateTime.now()
                                        .subtract(const Duration(days: 1)),
                                    lastDate: DateTime.now()
                                        .add(const Duration(days: 365 * 5)),
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      meetingDate = picked;
                                      formError = null;
                                    });
                                  }
                                },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.schedule_outlined),
                          label: Text(meetingTime.format(context)),
                          onPressed: saving
                              ? null
                              : () async {
                                  final picked = await showTimePicker(
                                    context: context,
                                    initialTime: meetingTime,
                                  );
                                  if (picked != null) {
                                    setModalState(() {
                                      meetingTime = picked;
                                      formError = null;
                                    });
                                  }
                                },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    value: durationMinutes,
                    decoration: const InputDecoration(labelText: 'Duration'),
                    items: const [30, 45, 60, 90, 120, 180]
                        .map((minutes) => DropdownMenuItem(
                              value: minutes,
                              child: Text(minutes < 60
                                  ? '$minutes minutes'
                                  : minutes % 60 == 0
                                      ? '${minutes ~/ 60} hour${minutes == 60 ? '' : 's'}'
                                      : '${minutes ~/ 60} hr ${minutes % 60} min'),
                            ))
                        .toList(),
                    onChanged: saving
                        ? null
                        : (value) => setModalState(() {
                              durationMinutes = value ?? 60;
                            }),
                  ),
                  const SizedBox(height: 12),
                  if (mode == 'offline')
                    TextField(
                      controller: venueCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Venue *',
                        hintText: 'Meeting location',
                      ),
                    )
                  else
                    TextField(
                      controller: linkCtrl,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'Meeting Link *',
                        hintText: 'https://…',
                        prefixIcon: Icon(Icons.link),
                      ),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: agendaCtrl,
                    minLines: 3,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Agenda',
                      hintText: 'Topics to discuss (optional)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  if (formError != null) ...[
                    const SizedBox(height: 10),
                    Text(formError!,
                        style: const TextStyle(color: AppColors.error)),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty) {
                                setModalState(() =>
                                    formError = 'Enter a meeting title.');
                                return;
                              }
                              if (mode == 'offline' &&
                                  venueCtrl.text.trim().isEmpty) {
                                setModalState(() => formError =
                                    'Enter the venue for this in person meeting.');
                                return;
                              }
                              if (mode == 'online' &&
                                  linkCtrl.text.trim().isEmpty) {
                                setModalState(() => formError =
                                    'Enter a link for this online meeting.');
                                return;
                              }
                              setModalState(() {
                                saving = true;
                                formError = null;
                              });
                              final scheduledAt = DateTime(
                                meetingDate.year,
                                meetingDate.month,
                                meetingDate.day,
                                meetingTime.hour,
                                meetingTime.minute,
                              );
                              final newItem = {
                                'id':
                                    'mtg_${DateTime.now().millisecondsSinceEpoch}',
                                'title': titleCtrl.text.trim(),
                                'agenda': agendaCtrl.text.trim(),
                                'venue': mode == 'offline'
                                    ? venueCtrl.text.trim()
                                    : linkCtrl.text.trim(),
                                'scheduled_at': scheduledAt.toIso8601String(),
                                'status': 'Scheduled',
                              };
                              if (ApiConfig.isConfigured) {
                                try {
                                  final token = await _token();
                                  final response = await _api.post(
                                    '/meetings',
                                    body: {
                                      'title': titleCtrl.text.trim(),
                                      'mode': mode,
                                      'date': dateValue(meetingDate),
                                      'time': timeValue(meetingTime),
                                      'location': mode == 'offline'
                                          ? venueCtrl.text.trim()
                                          : '',
                                      'agenda': agendaCtrl.text.trim(),
                                      'link': mode == 'online'
                                          ? linkCtrl.text.trim()
                                          : null,
                                      'duration_minutes': durationMinutes,
                                    },
                                    token: token,
                                  );
                                  await _load();
                                  final created = response['data'];
                                  if (created is Map) {
                                    newItem['id'] = created['id']?.toString() ??
                                        newItem['id'] as String;
                                    newItem['status'] =
                                        created['status']?.toString() ??
                                            newItem['status'] as String;
                                  }
                                } on ApiException catch (error) {
                                  if (mounted) {
                                    setModalState(() {
                                      saving = false;
                                      formError = error.message;
                                    });
                                  }
                                  return;
                                }
                              } else {
                                setState(() => _items = [newItem, ..._items]);
                              }
                              if (!mounted) return;
                              if (!sheetContext.mounted) return;
                              Navigator.pop(sheetContext);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                const SnackBar(
                                  content: Text('Meeting added.'),
                                ),
                              );
                            },
                      child: Text(saving ? 'Saving…' : 'Create Meeting'),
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

  @override
  Widget build(BuildContext context) {
    final canPublish =
        ref.watch(currentUserProvider).role.canPublishNoticesAndEvents;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meetings & RSVP'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: canPublish
          ? FloatingActionButton.extended(
              onPressed: _showAddMeetingModal,
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Meeting'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (context, i) {
                    final m = _items[i];
                    final isOnline = m['mode']?.toString() == 'online';
                    final place = isOnline
                        ? (m['link']?.toString() ?? '')
                        : (m['venue']?.toString() ??
                            m['location']?.toString() ?? '');
                    return Card(
                      child: ListTile(
                        title: Text(m['title']?.toString() ?? ''),
                        subtitle: Text(
                          '${isOnline ? 'Online' : place}${isOnline && place.isNotEmpty ? ' • $place' : ''}\n${m['scheduled_at'] ?? ''}\n${m['status'] ?? ''}',
                        ),
                        isThreeLine: true,
                        trailing: TextButton(
                          onPressed: () => _rsvp(m['id'].toString()),
                          child: const Text('RSVP'),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
