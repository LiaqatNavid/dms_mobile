import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import 'transaction_form_screen.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  String _statusFilter = 'all';
  List<Map<String, dynamic>> _sales = [];

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _api.fetchSales(status: _statusFilter);
      if (mounted) {
        setState(() {
          _sales = list;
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

  Future<void> _showSaleDetail(int saleId, String code) async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => FutureBuilder<Map<String, dynamic>>(
        future: _api.fetchSaleDetails(saleId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasError) {
            return SizedBox(
              height: 200,
              child: Center(child: Text('Error: ${snapshot.error}')),
            );
          }
          final sale = snapshot.data ?? {};
          final List items = sale['items'] ?? [];
          final net = double.tryParse(sale['net_receivable']?.toString() ?? '0') ?? 0;
          final paid = double.tryParse(sale['paid_amount']?.toString() ?? '0') ?? 0;

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.92,
            builder: (_, ctrl) => Padding(
              padding: const EdgeInsets.all(16),
              child: ListView(
                controller: ctrl,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Invoice $code',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      AppTheme.statusBadge(sale['document_status']?.toString() ?? 'draft'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    sale['shop_name'] ?? sale['dealer_name'] ?? 'Customer',
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                  ),
                  Text(
                    'Date: ${AppTheme.formatDateShort(sale['sale_date']?.toString())}',
                    style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const Divider(height: 24),
                  const Text('Line Items', style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  ...items.map((it) {
                    final qty = double.tryParse(it['quantity']?.toString() ?? '0') ?? 0;
                    final bonus = double.tryParse(it['free_quantity']?.toString() ?? '0') ?? 0;
                    final rate = double.tryParse(it['unit_rate']?.toString() ?? '0') ?? 0;
                    final lineNet = double.tryParse(it['net_amount']?.toString() ?? '0') ?? 0;
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(it['product_name'] ?? 'Product', style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text('Qty: ${qty.toStringAsFixed(0)}${bonus > 0 ? ' + ${bonus.toStringAsFixed(0)} bonus' : ''} @ ${rate.toStringAsFixed(2)}'),
                      trailing: Text(AppTheme.formatCurrency(lineNet), style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  }),
                  const Divider(height: 24),
                  _row('Net Receivable', AppTheme.formatCurrency(net), bold: true),
                  _row('Paid Amount', AppTheme.formatCurrency(paid)),
                  _row('Balance Due', AppTheme.formatCurrency((net - paid).clamp(0, double.infinity)), color: AppTheme.accentOrange),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _row(String label, String val, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(val, style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate = _api.currentUser?.hasPermission('sales.create') ?? false;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sales Invoices'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadSales),
        ],
      ),
      floatingActionButton: canCreate
          ? FloatingActionButton.extended(
              backgroundColor: AppTheme.accentOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('New Sale'),
              onPressed: () async {
                final created = await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const TransactionFormScreen(type: TransactionType.sale)),
                );
                if (created == true) _loadSales();
              },
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: ['all', 'posted', 'draft', 'canceled'].map((s) {
                final selected = _statusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s.toUpperCase()),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _statusFilter = s);
                      _loadSales();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center)))
                    : _sales.isEmpty
                        ? const Center(child: Text('No sales invoices found.'))
                        : RefreshIndicator(
                            onRefresh: _loadSales,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _sales.length,
                              itemBuilder: (ctx, i) {
                                final s = _sales[i];
                                final net = double.tryParse(s['net_receivable']?.toString() ?? '0') ?? 0;
                                final code = s['code']?.toString() ?? '';
                                final id = int.tryParse(s['id']?.toString() ?? '0') ?? 0;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    onTap: () => _showSaleDetail(id, code),
                                    title: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(code, style: const TextStyle(fontWeight: FontWeight.bold)),
                                        AppTheme.statusBadge(s['document_status']?.toString() ?? 'draft'),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        const SizedBox(height: 4),
                                        Text(s['shop_name'] ?? s['dealer_name'] ?? 'Customer'),
                                        Text(
                                          '${AppTheme.formatDateShort(s['sale_date']?.toString())} • ${s['sale_type']?.toString().toUpperCase() ?? ''}',
                                          style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                        ),
                                      ],
                                    ),
                                    trailing: Text(
                                      AppTheme.formatCurrencyInt(net),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
