import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';

class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  String _typeFilter = 'ALL';
  List<Map<String, dynamic>> _vouchers = [];

  @override
  void initState() {
    super.initState();
    _loadVouchers();
  }

  Future<void> _loadVouchers() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _api.fetchVouchers(type: _typeFilter);
      if (mounted) {
        setState(() {
          _vouchers = list;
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

  Future<void> _openCreateReceiptDialog() async {
    final customers = await _api.fetchCustomers();
    final accounts = await _api.fetchCashBankAccounts();
    if (!mounted) return;

    CustomerModel? selectedDealer;
    String paymentMode = 'cash';
    final amountCtrl = TextEditingController();
    final narrationCtrl = TextEditingController();
    final List cashAccounts = accounts['cash_accounts'] ?? [];
    final List bankAccounts = accounts['bank_accounts'] ?? [];
    int? selectedCashId = cashAccounts.isNotEmpty ? int.tryParse(cashAccounts.first['id'].toString()) : null;
    int? selectedBankId = bankAccounts.isNotEmpty ? int.tryParse(bankAccounts.first['id'].toString()) : null;
    bool submitting = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'New Receipt Voucher (Recovery)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<CustomerModel>(
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Select Dealer / Customer', border: OutlineInputBorder()),
                  items: customers
                      .map((c) => DropdownMenuItem(
                            value: c,
                            child: Text('${c.displayName} (Bal: ${c.currentBalance.toStringAsFixed(0)})', overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => setModalState(() => selectedDealer = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: amountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Received Amount (PKR)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'cash', label: Text('Cash'), icon: Icon(Icons.money)),
                    ButtonSegment(value: 'bank', label: Text('Bank'), icon: Icon(Icons.account_balance)),
                  ],
                  selected: {paymentMode},
                  onSelectionChanged: (s) => setModalState(() => paymentMode = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: narrationCtrl,
                  decoration: const InputDecoration(labelText: 'Remarks / Narration (Optional)', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accentOrange,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: submitting
                      ? null
                      : () async {
                          final amt = double.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (selectedDealer == null || amt <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please select a customer and enter amount > 0')),
                            );
                            return;
                          }
                          setModalState(() => submitting = true);
                          final res = await _api.createReceipt(
                            dealerId: selectedDealer!.id,
                            amount: amt,
                            paymentMode: paymentMode,
                            cashAccountId: selectedCashId,
                            bankAccountId: selectedBankId,
                            narration: narrationCtrl.text.trim(),
                          );
                          if (context.mounted) Navigator.pop(context);
                          if (!mounted) return;
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content: Text(res['message'] ?? ''),
                              backgroundColor: res['success'] == true ? Colors.green : Colors.red,
                            ),
                          );
                          if (res['success'] == true) _loadVouchers();
                        },
                  child: submitting
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('SAVE RECEIPT VOUCHER', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreateReceipt = _api.currentUser?.hasPermission('vouchers.receipt') ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Vouchers & Recoveries'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadVouchers),
        ],
      ),
      floatingActionButton: canCreateReceipt
          ? FloatingActionButton.extended(
              onPressed: _openCreateReceiptDialog,
              backgroundColor: AppTheme.accentOrange,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add),
              label: const Text('New Receipt'),
            )
          : null,
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: ['ALL', 'RV', 'PV', 'JV'].map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(t),
                    selected: _typeFilter == t,
                    onSelected: (_) {
                      setState(() => _typeFilter = t);
                      _loadVouchers();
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
                    : _vouchers.isEmpty
                        ? const Center(child: Text('No vouchers found.'))
                        : RefreshIndicator(
                            onRefresh: _loadVouchers,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(12),
                              itemCount: _vouchers.length,
                              itemBuilder: (ctx, i) {
                                final v = _vouchers[i];
                                final amt = double.tryParse(v['amount']?.toString() ?? '0') ?? 0;
                                final party = v['dealer_shop'] ?? v['dealer_name'] ?? v['party_type'] ?? '';
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: ListTile(
                                    title: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(v['code']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        Chip(
                                          label: Text(v['voucher_type']?.toString() ?? '', style: const TextStyle(fontSize: 11)),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ],
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        if (party.toString().isNotEmpty) Text(party.toString()),
                                        Text(v['narration']?.toString() ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                        Text(AppTheme.formatDateShort(v['voucher_date']?.toString()), style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
                                      ],
                                    ),
                                    trailing: Text(
                                      AppTheme.formatCurrencyInt(amt),
                                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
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
