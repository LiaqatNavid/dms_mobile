import 'package:flutter/material.dart';
import '../models/product_model.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';

enum TransactionType { sale, saleReturn, purchase, purchaseReturn }

class TransactionFormScreen extends StatefulWidget {
  final TransactionType type;
  const TransactionFormScreen({super.key, required this.type});

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _api = ApiService();
  bool _loading = true;
  bool _submitting = false;
  List<Map<String, dynamic>> _parties = [];
  List<ProductModel> _products = [];
  int? _selectedPartyId;
  final List<_CartLine> _lines = [];
  final _paidCtrl = TextEditingController(text: '0');
  final _remarksCtrl = TextEditingController();

  bool get _isPurchase =>
      widget.type == TransactionType.purchase || widget.type == TransactionType.purchaseReturn;

  bool get _isReturn =>
      widget.type == TransactionType.saleReturn || widget.type == TransactionType.purchaseReturn;

  String get _title {
    switch (widget.type) {
      case TransactionType.sale:
        return 'New Sale Invoice';
      case TransactionType.saleReturn:
        return 'New Sale Return';
      case TransactionType.purchase:
        return 'New Purchase Bill';
      case TransactionType.purchaseReturn:
        return 'New Purchase Return';
    }
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final prods = await _api.fetchProducts();
      final parties = _isPurchase
          ? await _api.fetchVendors()
          : (await _api.fetchCustomers())
              .map((c) => {'id': c.id, 'name': c.displayName})
              .toList();
      if (mounted) {
        setState(() {
          _products = prods;
          _parties = parties;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load form data: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  double get _totalAmount =>
      _lines.fold(0.0, (sum, l) => sum + (l.qty * l.rate));

  void _addProductLine() {
    if (_products.isEmpty) return;
    ProductModel? picked = _products.first;
    final qtyCtrl = TextEditingController(text: '1');
    final rateCtrl = TextEditingController(
      text: (_isPurchase ? picked.purchaseRate : picked.saleRate).toStringAsFixed(2),
    );

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlg) => AlertDialog(
          title: const Text('Add Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<ProductModel>(
                initialValue: picked,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Product', border: OutlineInputBorder()),
                items: _products
                    .map((p) => DropdownMenuItem(value: p, child: Text(p.name, overflow: TextOverflow.ellipsis)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setDlg(() {
                      picked = v;
                      rateCtrl.text = (_isPurchase ? v.purchaseRate : v.saleRate).toStringAsFixed(2);
                    });
                  }
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Quantity', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: rateCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: _isPurchase ? 'Unit Cost (PKR)' : 'Unit Rate (PKR)',
                  border: const OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                final q = double.tryParse(qtyCtrl.text.trim()) ?? 0;
                final r = double.tryParse(rateCtrl.text.trim()) ?? 0;
                if (picked != null && q > 0) {
                  setState(() => _lines.add(_CartLine(product: picked!, qty: q, rate: r)));
                  Navigator.pop(ctx);
                }
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_selectedPartyId == null || _lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Select a ${_isPurchase ? 'Vendor' : 'Customer'} and add at least one item.'),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      late Map<String, dynamic> res;
      if (widget.type == TransactionType.sale) {
        res = await _api.createSale(
          dealerId: _selectedPartyId!,
          paidAmount: double.tryParse(_paidCtrl.text.trim()) ?? 0,
          remarks: _remarksCtrl.text.trim(),
          items: _lines
              .map((l) => {'product_id': l.product.id, 'quantity': l.qty, 'unit_rate': l.rate})
              .toList(),
        );
      } else if (widget.type == TransactionType.saleReturn) {
        res = await _api.createSalesReturn(
          dealerId: _selectedPartyId!,
          remarks: _remarksCtrl.text.trim(),
          items: _lines
              .map((l) => {'product_id': l.product.id, 'quantity': l.qty, 'unit_rate': l.rate})
              .toList(),
        );
      } else if (widget.type == TransactionType.purchase) {
        res = await _api.createPurchase(
          vendorId: _selectedPartyId!,
          paidAmount: double.tryParse(_paidCtrl.text.trim()) ?? 0,
          remarks: _remarksCtrl.text.trim(),
          items: _lines
              .map((l) => {'product_id': l.product.id, 'quantity': l.qty, 'unit_cost': l.rate})
              .toList(),
        );
      } else {
        res = await _api.createPurchaseReturn(
          vendorId: _selectedPartyId!,
          remarks: _remarksCtrl.text.trim(),
          items: _lines
              .map((l) => {'product_id': l.product.id, 'quantity': l.qty, 'unit_cost': l.rate})
              .toList(),
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? ''),
          backgroundColor: res['success'] == true ? Colors.green : Colors.red,
        ),
      );
      if (res['success'] == true) {
        Navigator.pop(context, true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_title)),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                DropdownButtonFormField<int>(
                  initialValue: _selectedPartyId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: _isPurchase ? 'Select Vendor / Supplier' : 'Select Customer / Dealer',
                    border: const OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: _parties
                      .map((p) => DropdownMenuItem(
                            value: int.tryParse(p['id'].toString()),
                            child: Text(p['name']?.toString() ?? '', overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedPartyId = v),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Line Items', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ElevatedButton.icon(
                      onPressed: _addProductLine,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Item'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_lines.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No items added yet. Tap "Add Item".'),
                    ),
                  )
                else
                  ..._lines.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final l = entry.value;
                    return Card(
                      child: ListTile(
                        title: Text(l.product.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${l.qty.toStringAsFixed(0)} x ${l.rate.toStringAsFixed(2)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(AppTheme.formatCurrencyInt(l.qty * l.rate), style: const TextStyle(fontWeight: FontWeight.bold)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, color: Colors.red),
                              onPressed: () => setState(() => _lines.removeAt(idx)),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 12),
                if (!_isReturn)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: _paidCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Paid Amount (PKR)',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                    ),
                  ),
                TextField(
                  controller: _remarksCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Remarks (Optional)',
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryPurple.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Amount:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(
                        AppTheme.formatCurrency(_totalAmount),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.primaryPurple),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text('SAVE ${_title.toUpperCase()}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
    );
  }
}

class _CartLine {
  final ProductModel product;
  final double qty;
  final double rate;
  _CartLine({required this.product, required this.qty, required this.rate});
}
