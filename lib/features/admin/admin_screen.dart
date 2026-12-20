import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/admin_member.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _api = ApiService();

  List<AdminMember> _members = const [];
  List<String> _properties = const [];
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
      final membersRes = await _api.get('/admin/members', token: token);
      final propsRes = await _api.get('/admin/properties', token: token);
      final membersRaw = membersRes['data'];
      final propsRaw = propsRes['data'];
      setState(() {
        _members = (membersRaw is List)
            ? membersRaw
                .map((e) => AdminMember.fromJson(Map<String, dynamic>.from(e)))
                .toList()
            : const [];
        _properties = (propsRaw is List)
            ? propsRaw
                .map((e) => (e is Map ? e['name'] : null)?.toString() ?? '')
                .where((s) => s.isNotEmpty)
                .toList()
            : const [];
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createOrEdit({AdminMember? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final mobileCtrl = TextEditingController(text: existing?.mobile ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final memberCtrl = TextEditingController(text: existing?.memberId ?? '');
    final statusCtrl =
        TextEditingController(text: existing?.membershipStatus ?? 'Pending Activation');
    final validCtrl = TextEditingController(text: existing?.validTill ?? '');
    String role = existing?.role ?? 'member';
    String property = existing?.propertyName ?? '';

    final roles = const [
      'president',
      'secretary',
      'treasurer',
      'executive_committee',
      'tech_coordinator',
      'member',
      'representative',
    ];

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New Member' : 'Edit Member'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                TextField(
                  controller: mobileCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Mobile (10 digits)'),
                ),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email (optional)'),
                ),
                TextField(
                  controller: memberCtrl,
                  decoration: const InputDecoration(labelText: 'Membership Number'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: roles
                      .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => role = v ?? role),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _properties.contains(property) ? property : null,
                  decoration: const InputDecoration(labelText: 'Property'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('— None —')),
                    ..._properties.map((p) => DropdownMenuItem(value: p, child: Text(p))),
                  ],
                  onChanged: (v) => setDialogState(() => property = v ?? ''),
                ),
                TextField(
                  controller: statusCtrl,
                  decoration: const InputDecoration(labelText: 'Membership Status'),
                ),
                TextField(
                  controller: validCtrl,
                  decoration: const InputDecoration(labelText: 'Valid Till'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(existing == null ? 'Create' : 'Save'),
            ),
          ],
        ),
      ),
    );

    if (result != true) return;

    final body = <String, dynamic>{
      'name': nameCtrl.text.trim(),
      'mobile': mobileCtrl.text.trim(),
      'email': emailCtrl.text.trim(),
      'member_id': memberCtrl.text.trim(),
      'role': role,
      'property_name': property,
      'membership_status': statusCtrl.text.trim(),
      'valid_till': validCtrl.text.trim(),
    };

    try {
      final token = await _token();
      if (existing == null) {
        await _api.post('/admin/members', body: body, token: token);
      } else {
        await _api.patch('/admin/members/${existing.id}', body: body, token: token);
      }
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(existing == null ? 'Member created.' : 'Member updated.'),
          ),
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

  Future<void> _delete(AdminMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete member?'),
        content: Text(
          member.isActivated
              ? 'This member is activated and cannot be deleted.'
              : 'Delete pending member ${member.name}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: member.isActivated ? null : () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      final token = await _token();
      await _api.delete('/admin/members/${member.id}', token: token);
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: AppColors.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Member Administration'),
        centerTitle: true,
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _createOrEdit(),
        child: const Icon(Icons.person_add_alt_1_rounded),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _members.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final m = _members[index];
                    return Card(
                      child: ListTile(
                        title: Text(m.name),
                        subtitle: Text(
                          '${m.mobile} • ${m.memberId}\n'
                          '${m.roleLabel} • ${m.propertyName.isEmpty ? 'No property' : m.propertyName}\n'
                          '${m.isActivated ? 'Activated' : 'Pending activation'}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') _createOrEdit(existing: m);
                            if (v == 'delete') _delete(m);
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            const PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
