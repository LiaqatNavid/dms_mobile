import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final _api = ApiService();
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _data = {};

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
      final res = await _api.fetchReportsSummary();
      if (mounted) {
        setState(() {
          _data = res;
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

  @override
  Widget build(BuildContext context) {
    final List topReceivables = _data['top_receivables'] ?? [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Business Reports'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Padding(padding: const EdgeInsets.all(20), child: Text(_error!, textAlign: TextAlign.center)))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      _kpiCard(
                        'Today Sales (${_data['today_sales_count'] ?? 0} Bills)',
                        AppTheme.formatCurrencyInt(double.tryParse(_data['today_sales_amount']?.toString() ?? '0') ?? 0),
                        Icons.today,
                        AppTheme.primaryPurple,
                      ),
                      const SizedBox(height: 10),
                      _kpiCard(
                        'This Month Sales (${_data['month_sales_count'] ?? 0} Bills)',
                        AppTheme.formatCurrencyInt(double.tryParse(_data['month_sales_amount']?.toString() ?? '0') ?? 0),
                        Icons.calendar_month,
                        Colors.blue.shade700,
                      ),
                      const SizedBox(height: 10),
                      _kpiCard(
                        'This Month Recoveries (RV)',
                        AppTheme.formatCurrencyInt(double.tryParse(_data['month_receipts']?.toString() ?? '0') ?? 0),
                        Icons.payments_outlined,
                        Colors.green.shade700,
                      ),
                      const SizedBox(height: 10),
                      _kpiCard(
                        'Total Outstanding Receivables',
                        AppTheme.formatCurrencyInt(double.tryParse(_data['total_receivables']?.toString() ?? '0') ?? 0),
                        Icons.account_balance_wallet_outlined,
                        AppTheme.accentOrange,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Top Outstanding Dealers',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                      ),
                      const SizedBox(height: 8),
                      if (topReceivables.isEmpty)
                        const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No outstanding balances.')))
                      else
                        ...topReceivables.map((d) {
                          final bal = double.tryParse(d['current_balance']?.toString() ?? '0') ?? 0;
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              title: Text(d['shop_name'] ?? d['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(d['code']?.toString() ?? ''),
                              trailing: Text(
                                AppTheme.formatCurrencyInt(bal),
                                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange),
                              ),
                            ),
                          );
                        }),
                    ],
                  ),
                ),
    );
  }

  Widget _kpiCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderSubtle),
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
