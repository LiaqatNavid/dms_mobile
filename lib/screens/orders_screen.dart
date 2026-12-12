import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/order_model.dart';
import 'order_detail_screen.dart';
import 'new_order_screen.dart';

class OrdersScreen extends StatefulWidget {
  final String initialStatus;

  const OrdersScreen({super.key, this.initialStatus = 'all'});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> with SingleTickerProviderStateMixin {
  final _apiService = ApiService();
  final _searchController = TextEditingController();

  late TabController _tabController;
  final List<String> _statuses = ['all', 'submitted', 'approved', 'dispatched', 'rejected'];

  List<OrderModel> _allOrders = [];
  List<OrderModel> _filteredOrders = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    int initialIdx = _statuses.indexOf(widget.initialStatus.toLowerCase());
    if (initialIdx < 0) initialIdx = 0;
    _tabController = TabController(length: _statuses.length, vsync: this, initialIndex: initialIdx);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        _applyFilters();
      }
    });
    _fetchOrders();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrders() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final list = await _apiService.fetchOrders();
      setState(() {
        _allOrders = list;
        _isLoading = false;
      });
      _applyFilters();
    } catch (e) {
      setState(() {
        _error = "Failed to load orders: $e";
        _isLoading = false;
      });
    }
  }

  void _applyFilters() {
    final selectedStatus = _statuses[_tabController.index];
    final query = _searchController.text.trim().toLowerCase();

    setState(() {
      _filteredOrders = _allOrders.where((o) {
        final matchesStatus = selectedStatus == 'all' || o.status.toLowerCase() == selectedStatus;
        final matchesQuery = query.isEmpty ||
            o.code.toLowerCase().contains(query) ||
            o.displayName.toLowerCase().contains(query) ||
            o.dealerName.toLowerCase().contains(query);
        return matchesStatus && matchesQuery;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Customer Orders & Dispatch", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: AppTheme.accentOrange,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          tabs: const [
            Tab(text: "ALL ORDERS"),
            Tab(text: "SUBMITTED"),
            Tab(text: "APPROVED"),
            Tab(text: "DISPATCHED"),
            Tab(text: "REJECTED"),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.accentOrange,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("Book Order", style: TextStyle(fontWeight: FontWeight.bold)),
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const NewOrderScreen()),
          );
          _fetchOrders();
        },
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
                hintText: "Search by Order # or Shop Name...",
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          _applyFilters();
                        },
                      )
                    : null,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onChanged: (_) => _applyFilters(),
            ),
          ),

          // Orders List
          Expanded(
            child: RefreshIndicator(
              onRefresh: _fetchOrders,
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(_error!, style: const TextStyle(color: Colors.red), textAlign: TextAlign.center),
                                const SizedBox(height: 12),
                                ElevatedButton(onPressed: _fetchOrders, child: const Text("Retry")),
                              ],
                            ),
                          ),
                        )
                      : _filteredOrders.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.inbox_outlined, size: 48, color: Colors.grey.shade400),
                                  const SizedBox(height: 10),
                                  const Text("No orders found in this category.", style: TextStyle(color: AppTheme.textMuted)),
                                ],
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredOrders.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (ctx, idx) {
                                final order = _filteredOrders[idx];
                                return Card(
                                  margin: EdgeInsets.zero,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(14),
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
                                      );
                                      _fetchOrders();
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.all(14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Row(
                                                children: [
                                                  const Icon(Icons.receipt, color: AppTheme.primaryPurple, size: 18),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    order.code,
                                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                                                  ),
                                                ],
                                              ),
                                              AppTheme.statusBadge(order.status),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            order.displayName,
                                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textDark),
                                          ),
                                          const SizedBox(height: 2),
                                          Row(
                                            children: [
                                              const Icon(Icons.location_on, size: 13, color: AppTheme.textMuted),
                                              const SizedBox(width: 4),
                                              Expanded(
                                                child: Text(
                                                  order.dealerAddress ?? order.areaName ?? "General Route",
                                                  style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const Divider(height: 16),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "${order.itemsCount} Items | ${order.paymentMode.toUpperCase()}",
                                                style: const TextStyle(fontSize: 11, color: AppTheme.textMuted, fontWeight: FontWeight.w600),
                                              ),
                                              Text(
                                                AppTheme.formatCurrency(order.totalAmount),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.accentOrange),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Booked: ${AppTheme.formatDate(order.orderDate)}",
                                                style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                              ),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade100,
                                                  borderRadius: BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  order.bookedBy == 'mobile_app' ? "Mobile App" : order.bookedBy,
                                                  style: const TextStyle(fontSize: 10, color: AppTheme.textMuted),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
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
