class OrderItemModel {
  final int? id;
  final int productId;
  final String productName;
  final String productCode;
  final String unitSymbol;
  final double quantity;
  final double bonusQuantity;
  final double unitRate;
  final double grossAmount;
  final String discountVal;
  final double discountAmount;
  final double lineTotal;

  OrderItemModel({
    this.id,
    required this.productId,
    required this.productName,
    required this.productCode,
    required this.unitSymbol,
    required this.quantity,
    this.bonusQuantity = 0.0,
    required this.unitRate,
    required this.grossAmount,
    this.discountVal = "0",
    this.discountAmount = 0.0,
    required this.lineTotal,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: json['id'] != null ? int.tryParse(json['id'].toString()) : null,
      productId: int.tryParse(json['product_id']?.toString() ?? '0') ?? 0,
      productName: json['product_name']?.toString() ?? 'Product',
      productCode: json['product_code']?.toString() ?? '',
      unitSymbol: json['unit_symbol']?.toString() ?? '',
      quantity: double.tryParse(json['quantity']?.toString() ?? '0') ?? 0.0,
      bonusQuantity: double.tryParse(json['bonus_quantity']?.toString() ?? '0') ?? 0.0,
      unitRate: double.tryParse(json['unit_rate']?.toString() ?? '0') ?? 0.0,
      grossAmount: double.tryParse(json['gross_amount']?.toString() ?? '0') ?? 0.0,
      discountVal: json['discount_val']?.toString() ?? '0',
      discountAmount: double.tryParse(json['discount_amount']?.toString() ?? '0') ?? 0.0,
      lineTotal: double.tryParse(json['line_total']?.toString() ?? '0') ?? 0.0,
    );
  }

  Map<String, dynamic> toOrderPayload() {
    return {
      'product_id': productId,
      'quantity': quantity,
      'bonus_quantity': bonusQuantity,
      'unit_rate': unitRate,
      'discount': discountVal,
    };
  }
}

class OrderModel {
  final int id;
  final String code;
  final int dealerId;
  final String dealerName;
  final String shopName;
  final String? dealerPhone;
  final String? dealerAddress;
  final String? salesmanName;
  final String? areaName;
  final String orderDate;
  final double totalAmount;
  final double discountAmount;
  final double netAmount;
  final String paymentMode;
  final double paidAmount;
  final double creditAmount;
  final String status;
  final String? remarks;
  final String bookedBy;
  final String createdAt;
  final int itemsCount;
  final List<OrderItemModel> items;

  OrderModel({
    required this.id,
    required this.code,
    required this.dealerId,
    required this.dealerName,
    required this.shopName,
    this.dealerPhone,
    this.dealerAddress,
    this.salesmanName,
    this.areaName,
    required this.orderDate,
    required this.totalAmount,
    required this.discountAmount,
    required this.netAmount,
    required this.paymentMode,
    required this.paidAmount,
    required this.creditAmount,
    required this.status,
    this.remarks,
    required this.bookedBy,
    required this.createdAt,
    this.itemsCount = 0,
    this.items = const [],
  });

  String get displayName => shopName.isNotEmpty ? shopName : dealerName;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    double total = double.tryParse(json['total_amount']?.toString() ?? '0') ?? 0.0;
    double disc = double.tryParse(json['discount_amount']?.toString() ?? '0') ?? 0.0;
    double net = double.tryParse(json['net_amount']?.toString() ?? '') ?? (total - disc);

    List<OrderItemModel> itemsList = [];
    if (json['items'] != null && json['items'] is List) {
      itemsList = (json['items'] as List)
          .map((i) => OrderItemModel.fromJson(i as Map<String, dynamic>))
          .toList();
    }

    return OrderModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      code: json['code']?.toString() ?? '',
      dealerId: int.tryParse(json['dealer_id']?.toString() ?? '0') ?? 0,
      dealerName: json['dealer_name']?.toString() ?? '',
      shopName: json['shop_name']?.toString() ?? '',
      dealerPhone: json['dealer_phone']?.toString(),
      dealerAddress: json['dealer_address']?.toString(),
      salesmanName: json['salesman_name']?.toString(),
      areaName: json['area_name']?.toString(),
      orderDate: json['order_date']?.toString() ?? '',
      totalAmount: total,
      discountAmount: disc,
      netAmount: net < 0 ? 0 : net,
      paymentMode: json['payment_mode']?.toString() ?? 'credit',
      paidAmount: double.tryParse(json['paid_amount']?.toString() ?? '0') ?? 0.0,
      creditAmount: double.tryParse(json['credit_amount']?.toString() ?? '0') ?? 0.0,
      status: json['status']?.toString() ?? 'submitted',
      remarks: json['remarks']?.toString(),
      bookedBy: json['booked_by']?.toString() ?? 'mobile_app',
      createdAt: json['created_at']?.toString() ?? '',
      itemsCount: int.tryParse(json['items_count']?.toString() ?? '0') ?? itemsList.length,
      items: itemsList,
    );
  }
}
