import 'package:material_ui/material_ui.dart';

import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';

class ByelawsScreen extends StatefulWidget {
  const ByelawsScreen({super.key});

  @override
  State<ByelawsScreen> createState() => _ByelawsScreenState();
}

class _ByelawsScreenState extends State<ByelawsScreen> {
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
      final r = await _api.get('/byelaws', token: token);
      setState(() => _items = (r['data'] as List?)?.cast<Map<String, dynamic>>() ?? const []);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bye-laws & Documents'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (context, i) {
                    final b = _items[i];
                    return Card(
                      child: ListTile(
                        title: Text(b['title']?.toString() ?? ''),
                        subtitle: Text('Version ${b['version']} • ${b['published_at']}'),
                      ),
                    );
                  },
                ),
    );
  }
}
