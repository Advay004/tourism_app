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
    final dateCtrl = TextEditingController(text: '2026-12-28T11:00:00');
    var saving = false;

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
                    decoration:
                        const InputDecoration(labelText: 'Meeting Title'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: venueCtrl,
                    decoration: const InputDecoration(labelText: 'Venue'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dateCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Date & Time (ISO)',
                      hintText: '2026-12-28T11:00:00',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: agendaCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Agenda'),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saving
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty) return;
                              setModalState(() => saving = true);
                              final newItem = {
                                'id':
                                    'mtg_${DateTime.now().millisecondsSinceEpoch}',
                                'title': titleCtrl.text.trim(),
                                'agenda': agendaCtrl.text.trim(),
                                'venue': venueCtrl.text.trim(),
                                'scheduled_at': dateCtrl.text.trim(),
                                'status': 'Scheduled',
                              };
                              if (ApiConfig.isConfigured) {
                                try {
                                  final token = await _token();
                                  final q = Uri(queryParameters: {
                                    'title': titleCtrl.text.trim(),
                                    'agenda': agendaCtrl.text.trim(),
                                    'venue': venueCtrl.text.trim(),
                                    'scheduled_at': dateCtrl.text.trim(),
                                  }).query;
                                  await _api.post('/meetings?$q', token: token);
                                  await _load();
                                } on ApiException {
                                  if (mounted) {
                                    setState(() => _items = [newItem, ..._items]);
                                  }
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
                    return Card(
                      child: ListTile(
                        title: Text(m['title']?.toString() ?? ''),
                        subtitle: Text(
                          '${m['venue']} • ${m['scheduled_at']}\n${m['status']}',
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
