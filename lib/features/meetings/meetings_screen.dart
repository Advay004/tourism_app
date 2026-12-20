import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';

class MeetingsScreen extends StatefulWidget {
  const MeetingsScreen({super.key});

  @override
  State<MeetingsScreen> createState() => _MeetingsScreenState();
}

class _MeetingsScreenState extends State<MeetingsScreen> {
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
    try {
      final token = await _token();
      final r = await _api.get('/meetings', token: token);
      setState(() => _items = (r['data'] as List?)?.cast<Map<String, dynamic>>() ?? const []);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _rsvp(String id) async {
    try {
      final token = await _token();
      await _api.post('/meetings/$id/rsvp', body: {'status': 'attending'}, token: token);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('RSVP recorded.')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meetings & RSVP'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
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
                        subtitle: Text('${m['venue']} • ${m['scheduled_at']}\n${m['status']}'),
                        isThreeLine: true,
                        trailing: TextButton(onPressed: () => _rsvp(m['id'].toString()), child: const Text('RSVP')),
                      ),
                    );
                  },
                ),
    );
  }
}
