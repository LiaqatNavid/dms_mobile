class CustomerModel {
  final int id;
  final String code;
  final String name;
  final String shopName;
  final String phone;
  final String city;
  final String address;
  final int? areaId;
  final String areaName;
  final double currentBalance;
  final double creditLimit;
  final int creditDays;
  final int? salesmanId;

  CustomerModel({
    required this.id,
    required this.code,
    required this.name,
    required this.shopName,
    required this.phone,
    required this.city,
    required this.address,
    this.areaId,
    required this.areaName,
    required this.currentBalance,
    required this.creditLimit,
    required this.creditDays,
    this.salesmanId,
  });

  String get displayName => shopName.isNotEmpty ? shopName : name;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    return CustomerModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      shopName: json['shop_name']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      areaId: json['area_id'] != null ? int.tryParse(json['area_id'].toString()) : null,
      areaName: json['area_name']?.toString() ?? '',
      currentBalance: double.tryParse(json['current_balance']?.toString() ?? '0') ?? 0.0,
      creditLimit: double.tryParse(json['credit_limit']?.toString() ?? '0') ?? 0.0,
      creditDays: int.tryParse(json['credit_days']?.toString() ?? '0') ?? 0,
      salesmanId: json['salesman_id'] != null ? int.tryParse(json['salesman_id'].toString()) : null,
    );
  }
}
