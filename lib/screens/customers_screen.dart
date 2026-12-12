import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/customer_model.dart';
import 'new_order_screen.dart';

class CustomersScreen extends StatefulWidget {
  const CustomersScreen({super.key});

  @override
  State<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends State<CustomersScreen> {
  final _apiService = ApiService();
  final _searchController = TextEditingController();

  List<CustomerModel> _allCustomers = [];
  List<CustomerModel> _filteredCustomers = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchCustomers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _apiService.fetchCustomers();
      setState(() {
        _allCustomers = list;
        _filteredCustomers = list;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Failed to load customers: $e";
        _isLoading = false;
      });
    }
  }

  void _onSearch(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      _filteredCustomers = _allCustomers.where((c) {
        return c.displayName.toLowerCase().contains(q) ||
            c.name.toLowerCase().contains(q) ||
            c.code.toLowerCase().contains(q) ||
            c.phone.toLowerCase().contains(q) ||
            c.city.toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Customers & Retailers", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: Column(
        children: [
          // Search Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: "Search customer, shop or phone...",
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _onSearch('');
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onChanged: _onSearch,
            ),
          ),

          // Customers List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchCustomers,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(_error!, style: const TextStyle(color: Colors.red)),
                              const SizedBox(height: 12),
                              ElevatedButton(onPressed: _fetchCustomers, child: const Text("Retry")),
                            ],
                          ),
                        )
                      : _filteredCustomers.isEmpty
                          ? const Center(child: Text("No customers found.", style: TextStyle(color: AppTheme.textMuted)))
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredCustomers.length,
                              separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                              itemBuilder: (ctx, idx) {
                                final c = _filteredCustomers[idx];
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.1),
                                              child: const Icon(Icons.store, color: AppTheme.primaryPurple),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    c.displayName,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                                                  ),
                                                  if (c.name != c.displayName && c.name.isNotEmpty)
                                                    Text("Contact: ${c.name}", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                                ],
                                              ),
                                            ),
                                            Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade100,
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                c.code,
                                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.textMuted),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 10),
                                        if (c.phone.isNotEmpty) ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.phone, size: 14, color: AppTheme.textMuted),
                                              const SizedBox(width: 6),
                                              Text(c.phone, style: const TextStyle(fontSize: 12)),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                        ],
                                        if (c.address.isNotEmpty || c.areaName.isNotEmpty) ...[
                                          Row(
                                            children: [
                                              const Icon(Icons.location_on, size: 14, color: AppTheme.textMuted),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  "${c.address.isNotEmpty ? c.address : ''}${c.areaName.isNotEmpty ? ' (${c.areaName})' : ''}",
                                                  style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                        ],
                                        const Divider(height: 14),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                const Text("Current Ledger Balance", style: TextStyle(fontSize: 10, color: AppTheme.textMuted)),
                                                Text(
                                                  AppTheme.formatCurrency(c.currentBalance),
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 13,
                                                    color: c.currentBalance > 0 ? Colors.red.shade700 : Colors.green.shade700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            ElevatedButton.icon(
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: AppTheme.accentOrange,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                              ),
                                              icon: const Icon(Icons.add_shopping_cart, size: 15),
                                              label: const Text("Book Order", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                              onPressed: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) => NewOrderScreen(preselectedCustomer: c),
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ),
                                      ],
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
