class ProductModel {
  final int id;
  final String code;
  final String? barcode;
  final String name;
  final String? description;
  final String? company;
  final String? packSize;
  final double saleRate;
  final double purchaseRate;
  final double minStock;
  final String unitSymbol;
  final String? manufacturerName;
  final String? categoryName;
  final double stockQty;

  ProductModel({
    required this.id,
    required this.code,
    this.barcode,
    required this.name,
    this.description,
    this.company,
    this.packSize,
    required this.saleRate,
    required this.purchaseRate,
    required this.minStock,
    required this.unitSymbol,
    this.manufacturerName,
    this.categoryName,
    this.stockQty = 0.0,
  });

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      code: json['code']?.toString() ?? '',
      barcode: json['barcode']?.toString(),
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      company: json['company']?.toString(),
      packSize: json['pack_size']?.toString(),
      saleRate: double.tryParse(json['sale_rate']?.toString() ?? '0') ?? 0.0,
      purchaseRate: double.tryParse(json['purchase_rate']?.toString() ?? '0') ?? 0.0,
      minStock: double.tryParse(json['min_stock']?.toString() ?? '0') ?? 0.0,
      unitSymbol: json['unit_symbol']?.toString() ?? 'pcs',
      manufacturerName: json['manufacturer_name']?.toString(),
      categoryName: json['category_name']?.toString(),
      stockQty: double.tryParse(json['stock_qty']?.toString() ?? '0') ?? 0.0,
    );
  }
}
