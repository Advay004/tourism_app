import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';

class ApplicationsScreen extends StatefulWidget {
  const ApplicationsScreen({super.key});

  @override
  State<ApplicationsScreen> createState() => _ApplicationsScreenState();
}

class _ApplicationsScreenState extends State<ApplicationsScreen> {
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
      final r = await _api.get('/applications', token: token);
      setState(() => _items = (r['data'] as List?)?.cast<Map<String, dynamic>>() ?? const []);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _apply() async {
    final nameCtrl = TextEditingController();
    final mobileCtrl = TextEditingController();
    final propCtrl = TextEditingController();
    final addrCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Membership Application'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Applicant Name')),
              const SizedBox(height: 8),
              TextField(controller: mobileCtrl, decoration: const InputDecoration(labelText: 'Mobile')),
              const SizedBox(height: 8),
              TextField(controller: propCtrl, decoration: const InputDecoration(labelText: 'Property Name')),
              const SizedBox(height: 8),
              TextField(controller: addrCtrl, decoration: const InputDecoration(labelText: 'Property Address')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final token = await _token();
      await _api.post('/applications', body: {
        'applicant_name': nameCtrl.text.trim(),
        'mobile': mobileCtrl.text.trim(),
        'property_name': propCtrl.text.trim(),
        'property_address': addrCtrl.text.trim(),
      }, token: token);
      await _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Membership Applications'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      floatingActionButton: FloatingActionButton(onPressed: _apply, child: const Icon(Icons.note_add_rounded)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _items.length,
                  itemBuilder: (context, i) {
                    final a = _items[i];
                    return Card(
                      child: ListTile(
                        title: Text(a['applicant_name']?.toString() ?? ''),
                        subtitle: Text('${a['property_name']} • ${a['status']}'),
                      ),
                    );
                  },
                ),
    );
  }
}
