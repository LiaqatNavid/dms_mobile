import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import 'transaction_form_screen.dart';

class PurchaseReturnsScreen extends StatefulWidget {
  const PurchaseReturnsScreen({super.key});

  @override
  State<PurchaseReturnsScreen> createState() => _PurchaseReturnsScreenState();
}

class _PurchaseReturnsScreenState extends State<PurchaseReturnsScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rows = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _api.fetchPurchaseReturns();
      if (mounted) {
        setState(() {
          _rows = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loading = false;
        });
      }
    }
  }

  void _showDetail(int id, String code) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => FutureBuilder<Map<String, dynamic>>(
        future: _api.fetchPurchaseReturnDetails(id),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
          }
          final data = snap.data ?? {};
          final List items = data['items'] ?? [];
          final net = double.tryParse(data['net_amount']?.toString() ?? '0') ?? 0;
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Purchase Return $code', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(data['vendor_name'] ?? 'Vendor', style: const TextStyle(color: AppTheme.textMuted)),
                const Divider(height: 20),
                ...items.map((it) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(it['product_name'] ?? ''),
                      subtitle: Text('Qty: ${it['quantity']} @ ${it['unit_cost']}'),
                      trailing: Text(AppTheme.formatCurrencyInt(double.tryParse(it['total_amount']?.toString() ?? '0') ?? 0)),
                    )),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Net Return', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text(AppTheme.formatCurrency(net), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _api.currentUser?.hasPermission('purchase_returns.create') ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Purchase Returns'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.accentOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('New Return'),
              onPressed: () async {
                final created = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TransactionFormScreen(type: TransactionType.purchaseReturn)),
                );
                if (created == true) _load();
              },
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!)))
              : _rows.isEmpty
                  ? const Center(child: Text('No purchase returns found.'))
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: _rows.length,
                        itemBuilder: (ctx, i) {
                          final r = _rows[i];
                          final net = double.tryParse(r['net_amount']?.toString() ?? '0') ?? 0;
                          final code = r['code']?.toString() ?? '';
                          final id = int.tryParse(r['id']?.toString() ?? '0') ?? 0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              onTap: () => _showDetail(id, code),
                              title: Text(code, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('${r['vendor_name'] ?? 'Vendor'}\n${AppTheme.formatDateShort(r['return_date']?.toString())}'),
                              trailing: Text(AppTheme.formatCurrencyInt(net), style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange)),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
