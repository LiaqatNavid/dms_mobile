import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/order_model.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;

  const OrderDetailScreen({super.key, required this.orderId});

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  final _apiService = ApiService();
  OrderModel? _order;
  bool _isLoading = true;
  bool _isApproving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetchDetails();
  }

  Future<void> _fetchDetails() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final order = await _apiService.fetchOrderDetails(widget.orderId);
      setState(() {
        _order = order;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _error = "Could not load order details: $e";
        _isLoading = false;
      });
    }
  }

  Future<void> _approveOrder() async {
    if (_order == null) return;
    setState(() => _isApproving = true);
    try {
      final res = await _apiService.approveOrder(_order!.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? ''),
          backgroundColor: res['success'] == true ? Colors.green : Colors.red,
        ),
      );
      if (res['success'] == true) {
        await _fetchDetails();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isApproving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_order?.code ?? "Order Details", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: "Refresh Details",
            onPressed: _fetchDetails,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.red)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _fetchDetails, child: const Text("Retry")),
                    ],
                  ),
                )
              : _order == null
                  ? const Center(child: Text("Order not found."))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Header Card
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        _order!.code,
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
                                      ),
                                      AppTheme.statusBadge(_order!.status),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    "Date: ${AppTheme.formatDate(_order!.orderDate)}",
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                  ),
                                  Text(
                                    "Booked by: ${_order!.bookedBy == 'mobile_app' ? 'Mobile App' : _order!.bookedBy}",
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Customer Card
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Row(
                                    children: [
                                      Icon(Icons.storefront, color: AppTheme.accentOrange, size: 20),
                                      SizedBox(width: 8),
                                      Text("Customer Information", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Text(_order!.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark)),
                                  if (_order!.dealerName != _order!.displayName)
                                    Text("Proprietor: ${_order!.dealerName}", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                  const SizedBox(height: 4),
                                  if (_order!.dealerPhone != null && _order!.dealerPhone!.isNotEmpty)
                                    Row(
                                      children: [
                                        const Icon(Icons.phone, size: 14, color: AppTheme.textMuted),
                                        const SizedBox(width: 4),
                                        Text(_order!.dealerPhone!, style: const TextStyle(fontSize: 12)),
                                      ],
                                    ),
                                  if (_order!.dealerAddress != null && _order!.dealerAddress!.isNotEmpty)
                                    Row(
                                      children: [
                                        const Icon(Icons.location_on, size: 14, color: AppTheme.textMuted),
                                        const SizedBox(width: 4),
                                        Expanded(child: Text(_order!.dealerAddress!, style: const TextStyle(fontSize: 12))),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Items List Card
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(Icons.shopping_bag_outlined, color: AppTheme.primaryPurple, size: 20),
                                          SizedBox(width: 8),
                                          Text("Order Items", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                        ],
                                      ),
                                      Text("${_order!.items.length} Lines", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  if (_order!.items.isEmpty)
                                    const Text("No items listed.", style: TextStyle(color: AppTheme.textMuted))
                                  else
                                    ListView.separated(
                                      shrinkWrap: true,
                                      physics: const NeverScrollableScrollPhysics(),
                                      itemCount: _order!.items.length,
                                      separatorBuilder: (_, _) => const Divider(height: 14),
                                      itemBuilder: (ctx, idx) {
                                        final item = _order!.items[idx];
                                        return Row(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text("${idx + 1}.", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textMuted)),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    "Qty: ${item.quantity.toStringAsFixed(0)} ${item.unitSymbol}${item.bonusQuantity > 0 ? " + Bonus: ${item.bonusQuantity.toStringAsFixed(0)}" : ""} @ ${AppTheme.formatCurrency(item.unitRate)}",
                                                    style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                                  ),
                                                  if (item.discountAmount > 0)
                                                    Text(
                                                      "Discount: -${AppTheme.formatCurrency(item.discountAmount)} (${item.discountVal})",
                                                      style: const TextStyle(fontSize: 11, color: Colors.green),
                                                    ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              AppTheme.formatCurrency(item.lineTotal),
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.accentOrange),
                                            ),
                                          ],
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          // Remarks Card
                          if (_order!.remarks != null && _order!.remarks!.isNotEmpty)
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("Remarks & Notes:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.textMuted)),
                                    const SizedBox(height: 4),
                                    Text(_order!.remarks!, style: const TextStyle(fontSize: 13, color: AppTheme.textDark)),
                                  ],
                                ),
                              ),
                            ),

                          const SizedBox(height: 12),

                          // Bill Summary
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("Financial Summary", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                  const Divider(height: 16),
                                  _row("Gross Amount:", AppTheme.formatCurrency(_order!.totalAmount)),
                                  _row("Total Discounts:", "-${AppTheme.formatCurrency(_order!.discountAmount)}", isDiscount: true),
                                  const Divider(height: 14),
                                  _row("Net Amount:", AppTheme.formatCurrency(_order!.netAmount), isBold: true),
                                  _row("Payment Mode:", _order!.paymentMode.toUpperCase()),
                                  _row("Paid Amount:", AppTheme.formatCurrency(_order!.paidAmount)),
                                  _row("Credit / Balance:", AppTheme.formatCurrency(_order!.creditAmount), isBold: true),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          if ((_apiService.currentUser?.hasPermission('orders.approve') ?? false) &&
                              _order!.status.toLowerCase() == 'submitted')
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.green.shade700,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 14),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                ),
                                onPressed: _isApproving ? null : _approveOrder,
                                icon: _isApproving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.check_circle_outline),
                                label: Text(
                                  _isApproving ? "APPROVING..." : "APPROVE & CONVERT TO SALES BILL",
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
    );
  }

  Widget _row(String label, String value, {bool isDiscount = false, bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 13, color: isBold ? AppTheme.textDark : AppTheme.textMuted, fontWeight: isBold ? FontWeight.bold : FontWeight.normal)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
              color: isDiscount ? Colors.green.shade700 : (isBold ? AppTheme.accentOrange : AppTheme.textDark),
            ),
          ),
        ],
      ),
    );
  }
}
