import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api_service.dart';
import '../widgets/app_theme.dart';
import '../models/customer_model.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';
import 'order_detail_screen.dart';

class NewOrderScreen extends StatefulWidget {
  final CustomerModel? preselectedCustomer;

  const NewOrderScreen({super.key, this.preselectedCustomer});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final _apiService = ApiService();

  CustomerModel? _selectedCustomer;
  DateTime _orderDate = DateTime.now();
  String _paymentMode = "credit";
  final _remarksController = TextEditingController();
  final _paidAmountController = TextEditingController(text: "0");
  final _extraDiscountController = TextEditingController(text: "0");

  final List<OrderItemModel> _items = [];

  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedCustomer != null) {
      _selectedCustomer = widget.preselectedCustomer;
    }
  }

  // Calculate Totals
  double get _totalGross => _items.fold(0.0, (sum, item) => sum + item.grossAmount);
  double get _totalItemDiscounts => _items.fold(0.0, (sum, item) => sum + item.discountAmount);
  double get _extraDiscount => double.tryParse(_extraDiscountController.text) ?? 0.0;
  double get _finalDiscount => _totalItemDiscounts + _extraDiscount;
  double get _netAmount => (_totalGross - _finalDiscount) > 0 ? (_totalGross - _finalDiscount) : 0.0;
  double get _paidAmount => double.tryParse(_paidAmountController.text) ?? 0.0;
  double get _creditAmount => (_netAmount - _paidAmount) > 0 ? (_netAmount - _paidAmount) : 0.0;

  void _openCustomerPicker() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _CustomerSearchModal(
        onSelect: (customer) {
          setState(() => _selectedCustomer = customer);
          Navigator.pop(ctx);
        },
      ),
    );
  }

  void _openProductPicker() async {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => _ProductSearchModal(
        addedProductIds: _items.map((i) => i.productId).toSet(),
        onSelect: (product) {
          Navigator.pop(ctx);
          // Check if item is already added (One-time item enforcement)
          final existingIdx = _items.indexWhere((i) => i.productId == product.id);
          if (existingIdx != -1) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text("${product.name} is already added in order. Opening to update."),
                backgroundColor: AppTheme.accentOrange,
                duration: const Duration(seconds: 2),
              ),
            );
            _showAddItemDialog(product, _items[existingIdx], existingIdx);
          } else {
            _showAddItemDialog(product);
          }
        },
      ),
    );
  }

  void _showAddItemDialog(ProductModel product, [OrderItemModel? existingItem, int? editIndex]) {
    final qtyController = TextEditingController(text: existingItem != null ? existingItem.quantity.toStringAsFixed(0) : "1");
    final bonusController = TextEditingController(text: existingItem != null ? existingItem.bonusQuantity.toStringAsFixed(0) : "0");
    final rateController = TextEditingController(text: existingItem != null ? existingItem.unitRate.toStringAsFixed(2) : product.saleRate.toStringAsFixed(2));
    final discController = TextEditingController(text: existingItem != null ? existingItem.discountVal : "0");

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          double qty = double.tryParse(qtyController.text) ?? 0.0;
          double rate = double.tryParse(rateController.text) ?? 0.0;
          String discRaw = discController.text.trim();
          double gross = qty * rate;
          double discAmount = 0.0;
          if (discRaw.isNotEmpty && discRaw != '0') {
            if (discRaw.endsWith('%')) {
              double pct = double.tryParse(discRaw.replaceAll('%', '')) ?? 0.0;
              discAmount = (gross * pct) / 100;
            } else {
              discAmount = double.tryParse(discRaw) ?? 0.0;
            }
          }
          double lineTotal = (gross - discAmount) > 0 ? (gross - discAmount) : 0.0;

          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    editIndex != null ? "Edit ${product.name}" : "Add ${product.name}",
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                if (editIndex != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.orange.shade50, borderRadius: BorderRadius.circular(4), border: Border.all(color: Colors.orange.shade200)),
                    child: const Text("1-Time Item", style: TextStyle(fontSize: 10, color: AppTheme.accentOrange, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Code: ${product.code} | Pack: ${product.packSize ?? 'N/A'}", style: const TextStyle(fontSize: 12, color: AppTheme.textMuted)),
                  if (editIndex != null) ...[
                    const SizedBox(height: 6),
                    Text("Note: This product is already in your order. Updating existing line.", style: TextStyle(fontSize: 11, color: Colors.green.shade800, fontWeight: FontWeight.w600)),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Quantity *"),
                          onChanged: (_) => setDlgState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: bonusController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: "Bonus Qty"),
                          onChanged: (_) => setDlgState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: rateController,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(labelText: "Unit Price (PKR)"),
                          onChanged: (_) => setDlgState(() {}),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: discController,
                          decoration: const InputDecoration(labelText: "Discount (e.g. 5% or 50)"),
                          onChanged: (_) => setDlgState(() {}),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.backgroundLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Line Subtotal:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        Text(
                          AppTheme.formatCurrency(lineTotal),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.accentOrange),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryPurple, foregroundColor: Colors.white),
                onPressed: () {
                  if (qty <= 0 && (double.tryParse(bonusController.text) ?? 0.0) <= 0) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Quantity must be greater than zero.")),
                    );
                    return;
                  }

                  final newItem = OrderItemModel(
                    productId: product.id,
                    productName: product.name,
                    productCode: product.code,
                    unitSymbol: product.unitSymbol,
                    quantity: qty,
                    bonusQuantity: double.tryParse(bonusController.text) ?? 0.0,
                    unitRate: rate,
                    grossAmount: gross,
                    discountVal: discRaw,
                    discountAmount: discAmount,
                    lineTotal: lineTotal,
                  );

                  setState(() {
                    if (editIndex != null) {
                      _items[editIndex] = newItem;
                    } else {
                      // One-time item safety check
                      final existingIdx = _items.indexWhere((i) => i.productId == product.id);
                      if (existingIdx != -1) {
                        _items[existingIdx] = newItem;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text("Updated existing ${product.name} (item can only be added once)."),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } else {
                        _items.add(newItem);
                      }
                    }
                  });

                  Navigator.pop(ctx);
                },
                child: Text(editIndex != null ? "Update Item" : "Add to Order (1-Time)"),
              ),
            ],
          );
        },
      ),
    );
  }

  void _handleSubmitOrder() async {
    if (_selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a Customer / Retailer."), backgroundColor: Colors.red),
      );
      return;
    }

    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please add at least one product item to book."), backgroundColor: Colors.red),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Confirm Order Booking"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Customer: ${_selectedCustomer!.displayName}", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text("Items Count: ${_items.length}"),
            Text("Net Payable: ${AppTheme.formatCurrency(_netAmount)}", style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange)),
            Text("Payment Terms: ${_paymentMode.toUpperCase()}"),
            const SizedBox(height: 8),
            const Text("This order will be immediately recorded and visible on the Web Portal for approval and dispatch.", style: TextStyle(fontSize: 12, color: AppTheme.textMuted)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accentOrange, foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Confirm & Submit"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSubmitting = true);

    final res = await _apiService.submitOrder(
      dealerId: _selectedCustomer!.id,
      paymentMode: _paymentMode,
      paidAmount: _paymentMode == 'cash' ? _netAmount : (_paymentMode == 'partial' ? _paidAmount : 0.0),
      discountAmount: _extraDiscount,
      remarks: _remarksController.text.trim(),
      orderDate: DateFormat('yyyy-MM-dd HH:mm:ss').format(_orderDate),
      items: _items,
    );

    setState(() => _isSubmitting = false);

    if (res['success'] == true) {
      final code = res['order_code'] ?? 'DO';
      final orderId = res['order_id'];

      if (!mounted) return;

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircleAvatar(
                radius: 30,
                backgroundColor: Color(0xFFD1FAE5),
                child: Icon(Icons.check_circle, color: Color(0xFF059669), size: 40),
              ),
              const SizedBox(height: 14),
              const Text("Order Booked Successfully!", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                "Order #$code",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple),
              ),
              const SizedBox(height: 8),
              const Text(
                "The order is posted to the DMS Web Portal and is now pending dispatch.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pop(context); // Back to dashboard
              },
              child: const Text("Back to Dashboard"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryPurple, foregroundColor: Colors.white),
              onPressed: () {
                Navigator.pop(ctx);
                if (orderId != null) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId)),
                  );
                } else {
                  Navigator.pop(context);
                }
              },
              child: const Text("View Order Details"),
            ),
          ],
        ),
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: ${res['message']}"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("New Customer Order Booking", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // STEP 1: Select Customer
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.storefront, color: AppTheme.primaryPurple, size: 20),
                        SizedBox(width: 8),
                        Text("1. Customer / Dealer", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_selectedCustomer == null)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 48),
                          side: const BorderSide(color: AppTheme.primaryPurple),
                        ),
                        icon: const Icon(Icons.person_search, color: AppTheme.primaryPurple),
                        label: const Text("Select Customer / Retailer *", style: TextStyle(fontWeight: FontWeight.bold)),
                        onPressed: _openCustomerPicker,
                      )
                    else
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.backgroundLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _selectedCustomer!.displayName,
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Code: ${_selectedCustomer!.code} | Area: ${_selectedCustomer!.areaName.isNotEmpty ? _selectedCustomer!.areaName : 'General'}",
                                    style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Current Balance: ${AppTheme.formatCurrency(_selectedCustomer!.currentBalance)}",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: _selectedCustomer!.currentBalance > 0 ? Colors.red.shade700 : Colors.green.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit, color: AppTheme.primaryPurple),
                              onPressed: _openCustomerPicker,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // STEP 2: Order Terms & Date
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.calendar_month, color: AppTheme.accentOrange, size: 20),
                        SizedBox(width: 8),
                        Text("2. Booking Details & Terms", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: _orderDate,
                                firstDate: DateTime.now().subtract(const Duration(days: 30)),
                                lastDate: DateTime.now().add(const Duration(days: 30)),
                              );
                              if (picked != null) setState(() => _orderDate = picked);
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppTheme.borderSubtle),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today, size: 16, color: AppTheme.textMuted),
                                  const SizedBox(width: 8),
                                  Text(DateFormat('dd MMM yyyy').format(_orderDate), style: const TextStyle(fontSize: 13)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _paymentMode,
                            decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
                            items: const [
                              DropdownMenuItem(value: "credit", child: Text("Credit Terms")),
                              DropdownMenuItem(value: "cash", child: Text("Cash Payment")),
                              DropdownMenuItem(value: "partial", child: Text("Partial Payment")),
                            ],
                            onChanged: (val) {
                              if (val != null) setState(() => _paymentMode = val);
                            },
                          ),
                        ),
                      ],
                    ),
                    if (_paymentMode == 'partial') ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _paidAmountController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: "Immediate Cash Advance / Paid Amount",
                          prefixText: "PKR ",
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            // STEP 3: Order Items
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.shopping_cart, color: Color(0xFF10B981), size: 20),
                            SizedBox(width: 8),
                            Text("3. Order Items", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                          ],
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryPurple,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          ),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text("Add Product", style: TextStyle(fontSize: 12)),
                          onPressed: _openProductPicker,
                        ),
                      ],
                    ),
                    const Divider(height: 20),

                    if (_items.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Column(
                            children: [
                              Icon(Icons.add_box_outlined, size: 40, color: AppTheme.textMuted),
                              SizedBox(height: 8),
                              Text("No items added yet. Click '+ Add Product' to start booking.", style: TextStyle(color: AppTheme.textMuted, fontSize: 12)),
                            ],
                          ),
                        ),
                      )
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (ctx, idx) {
                          final item = _items[idx];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CircleAvatar(
                                radius: 14,
                                backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.1),
                                child: Text("${idx + 1}", style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryPurple)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.textDark)),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Qty: ${item.quantity.toStringAsFixed(0)} ${item.unitSymbol}${item.bonusQuantity > 0 ? " + Bonus: ${item.bonusQuantity.toStringAsFixed(0)}" : ""} @ ${AppTheme.formatCurrency(item.unitRate)}",
                                      style: const TextStyle(fontSize: 11, color: AppTheme.textMuted),
                                    ),
                                    if (item.discountAmount > 0)
                                      Text("Discount: -${AppTheme.formatCurrency(item.discountAmount)} (${item.discountVal})", style: const TextStyle(fontSize: 11, color: Colors.green)),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    AppTheme.formatCurrency(item.lineTotal),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppTheme.accentOrange),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                    onPressed: () {
                                      setState(() => _items.removeAt(idx));
                                    },
                                  ),
                                ],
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

            // Remarks field
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: TextField(
                  controller: _remarksController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: "Booking Remarks / Delivery Instructions (Optional)",
                    hintText: "Urgent dispatch, delivery timings, contact person etc.",
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // STEP 4: Financial Summary Card
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Order Bill Summary", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textDark)),
                    const Divider(height: 16),
                    _summaryRow("Gross Total:", AppTheme.formatCurrency(_totalGross)),
                    _summaryRow("Item Discounts:", "-${AppTheme.formatCurrency(_totalItemDiscounts)}", isDiscount: true),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text("Net Payable:", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textDark)),
                        Text(
                          AppTheme.formatCurrency(_netAmount),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppTheme.accentOrange),
                        ),
                      ],
                    ),
                    if (_paymentMode == 'partial') ...[
                      const SizedBox(height: 6),
                      _summaryRow("Advance Paid:", AppTheme.formatCurrency(_paidAmount)),
                      _summaryRow("Credit Due:", AppTheme.formatCurrency(_creditAmount), isBold: true),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Submit Button
            Container(
              height: 54,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: AppTheme.orangeButtonGradient,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accentOrange.withValues(alpha: 0.35),
                    offset: const Offset(0, 4),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: _isSubmitting ? null : _handleSubmitOrder,
                child: _isSubmitting
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.send, color: Colors.white, size: 20),
                          SizedBox(width: 8),
                          Text(
                            "SUBMIT & BOOK ORDER",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool isDiscount = false, bool isBold = false}) {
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
              color: isDiscount ? Colors.green.shade700 : (isBold ? AppTheme.textDark : AppTheme.textDark),
            ),
          ),
        ],
      ),
    );
  }
}

// Modal for Customer Search
class _CustomerSearchModal extends StatefulWidget {
  final ValueChanged<CustomerModel> onSelect;

  const _CustomerSearchModal({required this.onSelect});

  @override
  State<_CustomerSearchModal> createState() => _CustomerSearchModalState();
}

class _CustomerSearchModalState extends State<_CustomerSearchModal> {
  final _apiService = ApiService();
  final _searchController = TextEditingController();
  List<CustomerModel> _allCustomers = [];
  List<CustomerModel> _filteredCustomers = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() async {
    try {
      final list = await _apiService.fetchCustomers();
      setState(() {
        _allCustomers = list;
        _filteredCustomers = list;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _onSearch(String q) {
    q = q.trim().toLowerCase();
    setState(() {
      _filteredCustomers = _allCustomers.where((c) {
        return c.displayName.toLowerCase().contains(q) ||
            c.name.toLowerCase().contains(q) ||
            c.code.toLowerCase().contains(q) ||
            c.phone.toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          const Text("Select Customer / Retailer", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: "Search by shop, name, phone or code...",
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onChanged: _onSearch,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredCustomers.isEmpty
                    ? const Center(child: Text("No customers found", style: TextStyle(color: AppTheme.textMuted)))
                    : ListView.separated(
                        itemCount: _filteredCustomers.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final c = _filteredCustomers[idx];
                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: AppTheme.primaryPurple.withValues(alpha: 0.1),
                              child: const Icon(Icons.store, color: AppTheme.primaryPurple, size: 20),
                            ),
                            title: Text(c.displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            subtitle: Text("Code: ${c.code} | Area: ${c.areaName.isNotEmpty ? c.areaName : 'N/A'}\nBal: ${AppTheme.formatCurrency(c.currentBalance)}", style: const TextStyle(fontSize: 12)),
                            onTap: () => widget.onSelect(c),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

// Modal for Product Search (Supports One-Time item indication)
class _ProductSearchModal extends StatefulWidget {
  final ValueChanged<ProductModel> onSelect;
  final Set<int> addedProductIds;

  const _ProductSearchModal({
    required this.onSelect,
    this.addedProductIds = const {},
  });

  @override
  State<_ProductSearchModal> createState() => _ProductSearchModalState();
}

class _ProductSearchModalState extends State<_ProductSearchModal> {
  final _apiService = ApiService();
  final _searchController = TextEditingController();
  List<ProductModel> _allProducts = [];
  List<ProductModel> _filteredProducts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  void _fetch() async {
    try {
      final list = await _apiService.fetchProducts();
      setState(() {
        _allProducts = list;
        _filteredProducts = list;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  void _onSearch(String q) {
    q = q.trim().toLowerCase();
    setState(() {
      _filteredProducts = _allProducts.where((p) {
        return p.name.toLowerCase().contains(q) ||
            p.code.toLowerCase().contains(q) ||
            (p.company ?? '').toLowerCase().contains(q);
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: 16,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 12),
          const Text("Select Product from Catalog", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text("Each product can only be added 1 time to an order", style: TextStyle(fontSize: 11, color: AppTheme.textMuted)),
          const SizedBox(height: 10),
          TextField(
            controller: _searchController,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: "Search by product name, code or brand...",
              contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            onChanged: _onSearch,
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredProducts.isEmpty
                    ? const Center(child: Text("No products found", style: TextStyle(color: AppTheme.textMuted)))
                    : ListView.separated(
                        itemCount: _filteredProducts.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, idx) {
                          final p = _filteredProducts[idx];
                          final bool isAlreadyAdded = widget.addedProductIds.contains(p.id);

                          return ListTile(
                            leading: CircleAvatar(
                              backgroundColor: isAlreadyAdded
                                  ? Colors.green.shade50
                                  : AppTheme.accentOrange.withValues(alpha: 0.1),
                              child: Icon(
                                isAlreadyAdded ? Icons.check_circle : Icons.shopping_bag_outlined,
                                color: isAlreadyAdded ? Colors.green.shade700 : AppTheme.accentOrange,
                                size: 20,
                              ),
                            ),
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    p.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isAlreadyAdded ? Colors.green.shade900 : AppTheme.textDark,
                                    ),
                                  ),
                                ),
                                if (isAlreadyAdded)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade100,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      "✓ Added (Tap to Edit)",
                                      style: TextStyle(fontSize: 10, color: Colors.green, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                              ],
                            ),
                            subtitle: Text("Code: ${p.code} | Pack: ${p.packSize ?? 'N/A'}", style: const TextStyle(fontSize: 12)),
                            trailing: Text(
                              AppTheme.formatCurrency(p.saleRate),
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.accentOrange, fontSize: 13),
                            ),
                            onTap: () => widget.onSelect(p),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
