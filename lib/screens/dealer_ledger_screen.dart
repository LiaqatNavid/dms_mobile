import 'package:flutter/material.dart';
import '../models/customer_model.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';

class DealerLedgerScreen extends StatefulWidget {
  final int? initialDealerId;
  const DealerLedgerScreen({super.key, this.initialDealerId});

  @override
  State<DealerLedgerScreen> createState() => _DealerLedgerScreenState();
}

class _DealerLedgerScreenState extends State<DealerLedgerScreen> {
  final _api = ApiService();
  bool _loadingDealers = true;
  bool _loadingLedger = false;
  String? _error;

  List<CustomerModel> _dealers = [];
  CustomerModel? _selectedDealer;
  Map<String, dynamic>? _dealerInfo;
  List<Map<String, dynamic>> _entries = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final user = _api.currentUser;
      if (user?.roleKey == 'dealer' && user?.dealerId != null) {
        setState(() => _loadingDealers = false);
        await _loadLedger(user!.dealerId!);
        return;
      }

      final list = await _api.fetchCustomers();
      if (!mounted) return;
      setState(() {
        _dealers = list;
        _loadingDealers = false;
      });

      if (widget.initialDealerId != null) {
        final match = list.where((d) => d.id == widget.initialDealerId).toList();
        if (match.isNotEmpty) {
          _selectedDealer = match.first;
          await _loadLedger(match.first.id);
        }
      } else if (list.isNotEmpty) {
        _selectedDealer = list.first;
        await _loadLedger(list.first.id);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loadingDealers = false;
        });
      }
    }
  }

  Future<void> _loadLedger(int dealerId) async {
    setState(() {
      _loadingLedger = true;
      _error = null;
    });
    try {
      final res = await _api.fetchDealerLedger(dealerId);
      if (mounted) {
        setState(() {
          _dealerInfo = res['dealer'] as Map<String, dynamic>?;
          _entries = List<Map<String, dynamic>>.from(res['entries'] ?? []);
          _loadingLedger = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
          _loadingLedger = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bal = double.tryParse(_dealerInfo?['current_balance']?.toString() ?? '0') ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Ledger')),
      body: _loadingDealers
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                if (_dealers.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: DropdownButtonFormField<CustomerModel>(
                      initialValue: _selectedDealer,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Select Customer / Dealer',
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _dealers
                          .map((d) => DropdownMenuItem(value: d, child: Text(d.displayName, overflow: TextOverflow.ellipsis)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setState(() => _selectedDealer = v);
                          _loadLedger(v.id);
                        }
                      },
                    ),
                  ),
                if (_dealerInfo != null)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppTheme.headerGradient,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _dealerInfo!['shop_name'] ?? _dealerInfo!['name'] ?? '',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                              ),
                              Text(
                                _dealerInfo!['area_name']?.toString() ?? '',
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Current Balance', style: TextStyle(color: Colors.white70, fontSize: 11)),
                            Text(
                              AppTheme.formatCurrencyInt(bal),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _loadingLedger
                      ? const Center(child: CircularProgressIndicator())
                      : _error != null
                          ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center)))
                          : _entries.isEmpty
                              ? const Center(child: Text('No ledger transactions found.'))
                              : ListView.builder(
                                  padding: const EdgeInsets.all(12),
                                  itemCount: _entries.length,
                                  itemBuilder: (ctx, i) {
                                    final e = _entries[i];
                                    final dr = double.tryParse(e['debit']?.toString() ?? '0') ?? 0;
                                    final cr = double.tryParse(e['credit']?.toString() ?? '0') ?? 0;
                                    return Card(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      child: ListTile(
                                        title: Text(e['voucher_no']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                        subtitle: Text('${AppTheme.formatDateShort(e['entry_date']?.toString())} • ${e['narration'] ?? ''}'),
                                        trailing: Text(
                                          dr > 0 ? '+${AppTheme.formatCurrencyInt(dr)}' : '-${AppTheme.formatCurrencyInt(cr)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: dr > 0 ? Colors.red.shade700 : Colors.green.shade700,
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                ),
              ],
            ),
    );
  }
}
