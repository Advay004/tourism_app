import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/session_manager.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/services/api_service.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/admin_member.dart';
import '../../models/user.dart';

class AdminScreen extends ConsumerStatefulWidget {
  const AdminScreen({super.key});

  @override
  ConsumerState<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends ConsumerState<AdminScreen> {
  static const _roleOptions = <({String value, String label})>[
    (value: 'president', label: 'President'),
    (value: 'secretary', label: 'Secretary'),
    (value: 'member', label: 'Member'),
  ];
  final _api = ApiService();

  List<AdminMember> _members = const [];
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
      final membersRaw = membersRes['data'];
      setState(() {
        _members = (membersRaw is List)
            ? membersRaw
                .map((e) => AdminMember.fromJson(Map<String, dynamic>.from(e)))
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
    final isPresident =
        ref.read(currentUserProvider).role == UserRole.president;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final mobileCtrl = TextEditingController(text: existing?.mobile ?? '');
    final emailCtrl = TextEditingController(text: existing?.email ?? '');
    final memberCtrl = TextEditingController(text: existing?.memberId ?? '');
    final initialRole =
        _roleOptions.any((o) => o.value == existing?.role)
            ? existing!.role
            : 'member';
    var selectedRole = initialRole;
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
                if (isPresident) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Role'),
                    items: _roleOptions
                        .map(
                          (opt) => DropdownMenuItem<String>(
                            value: opt.value,
                            child: Text(opt.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() => selectedRole = value);
                      }
                    },
                  ),
                ],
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
      if (isPresident) 'role': selectedRole,
    };

    try {
      final token = await _token();
      if (existing == null) {
        await _api.post('/admin/members', body: body, token: token);
      } else {
        await _api.patch('/admin/members/${existing.id}', body: body, token: token);
        final currentId = ref.read(currentUserProvider).id;
        if (isPresident &&
            existing.id == currentId &&
            selectedRole != existing.role) {
          await AuthService().logout();
          SessionManager.instance.clear();
          if (mounted) context.go('/login');
          return;
        }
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
