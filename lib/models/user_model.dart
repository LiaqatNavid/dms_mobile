class UserModel {
  final int id;
  final String username;
  final String fullName;
  final String email;
  final int? roleId;
  final String roleKey;
  final String roleName;
  final bool isSuperAdmin;
  final bool isWarehouseOwner;
  final int? salesmanId;
  final int? dealerId;
  final int? employeeId;
  final List<String> permissions;

  UserModel({
    required this.id,
    required this.username,
    required this.fullName,
    required this.email,
    this.roleId,
    required this.roleKey,
    required this.roleName,
    required this.isSuperAdmin,
    this.isWarehouseOwner = false,
    this.salesmanId,
    this.dealerId,
    this.employeeId,
    this.permissions = const [],
  });

  bool hasPermission(dynamic keys) {
    if (isSuperAdmin || roleKey == 'super_admin') return true;
    final List<String> checkKeys = keys is List
        ? keys.map((e) => e.toString()).toList()
        : [keys.toString()];
    if (isWarehouseOwner) {
      return checkKeys.any((k) => k != 'warehouses.manage');
    }
    return checkKeys.any((k) => permissions.contains(k));
  }

  bool get hasAnyReportPermission {
    if (isSuperAdmin || roleKey == 'super_admin' || isWarehouseOwner) return true;
    return permissions.any((k) => k.startsWith('reports.') || k.startsWith('report.'));
  }

  UserModel copyWithPermissions(List<String> newPermissions) {
    return UserModel(
      id: id,
      username: username,
      fullName: fullName,
      email: email,
      roleId: roleId,
      roleKey: roleKey,
      roleName: roleName,
      isSuperAdmin: isSuperAdmin,
      isWarehouseOwner: isWarehouseOwner,
      salesmanId: salesmanId,
      dealerId: dealerId,
      employeeId: employeeId,
      permissions: newPermissions,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final rawPerms = json['permissions'];
    final List<String> perms = rawPerms is List
        ? rawPerms.map((e) => e.toString()).toList()
        : <String>[];

    return UserModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      username: json['username']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? json['name']?.toString() ?? 'User',
      email: json['email']?.toString() ?? '',
      roleId: json['role_id'] != null ? int.tryParse(json['role_id'].toString()) : null,
      roleKey: json['role_key']?.toString() ?? 'salesman',
      roleName: json['role_name']?.toString() ?? 'Salesman',
      isSuperAdmin: json['is_super_admin'] == true || json['is_super_admin'] == 1 || json['is_super_admin'] == '1',
      isWarehouseOwner: json['is_warehouse_owner'] == true || json['is_warehouse_owner'] == 1 || json['is_warehouse_owner'] == '1',
      salesmanId: json['salesman_id'] != null ? int.tryParse(json['salesman_id'].toString()) : null,
      dealerId: json['dealer_id'] != null ? int.tryParse(json['dealer_id'].toString()) : null,
      employeeId: json['employee_id'] != null ? int.tryParse(json['employee_id'].toString()) : null,
      permissions: perms,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'email': email,
      'role_id': roleId,
      'role_key': roleKey,
      'role_name': roleName,
      'is_super_admin': isSuperAdmin,
      'is_warehouse_owner': isWarehouseOwner,
      'salesman_id': salesmanId,
      'dealer_id': dealerId,
      'employee_id': employeeId,
      'permissions': permissions,
    };
  }
}
