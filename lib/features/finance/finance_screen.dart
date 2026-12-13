import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/storage_service.dart';

class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _subs = const [];
  List<Map<String, dynamic>> _pays = const [];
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
      final s = await _api.get('/subscriptions', token: token);
      final p = await _api.get('/payments', token: token);
      setState(() {
        _subs = (s['data'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
        _pays = (p['data'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
      });
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _recordPayment() async {
    final amtCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    String method = 'upi';
    String? subId;
    if (_subs.isNotEmpty) subId = _subs.first['id']?.toString();

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: const Text('Record Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Amount (₹)'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: method,
                decoration: const InputDecoration(labelText: 'Method'),
                items: const [
                  DropdownMenuItem(value: 'upi', child: Text('UPI')),
                  DropdownMenuItem(value: 'bank', child: Text('Bank')),
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                ],
                onChanged: (v) => setS(() => method = v ?? method),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: refCtrl,
                decoration: const InputDecoration(labelText: 'Reference'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Submit')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    try {
      final token = await _token();
      await _api.post('/payments', body: {
        'subscription_id': subId,
        'amount': int.tryParse(amtCtrl.text.trim()) ?? 0,
        'method': method,
        'reference': refCtrl.text.trim(),
      }, token: token);
      await _load();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment recorded.')));
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: AppColors.error));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Finance & Subscriptions'), actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)]),
      floatingActionButton: FloatingActionButton(onPressed: _recordPayment, child: const Icon(Icons.payments_rounded)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    const Text('Subscriptions', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    ..._subs.map((s) => Card(
                          child: ListTile(
                            title: Text(s['period']?.toString() ?? ''),
                            subtitle: Text('Amount: ₹${s['amount']} • Due: ${s['due_date']}'),
                            trailing: Chip(label: Text(s['status']?.toString() ?? '')),
                          ),
                        )),
                    const SizedBox(height: 16),
                    const Text('Payments', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    ..._pays.map((p) => Card(
                          child: ListTile(
                            title: Text('₹${p['amount']} • ${p['method']}'),
                            subtitle: Text('${p['reference']} • ${p['created_at']}'),
                            trailing: Chip(label: Text(p['status']?.toString() ?? '')),
                          ),
                        )),
                  ],
                ),
    );
  }
}
