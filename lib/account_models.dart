class WorkerPermission {
  const WorkerPermission._();

  static const viewProducts = 'viewProducts';
  static const sellProducts = 'sellProducts';
  static const addProducts = 'addProducts';
  static const receiveStock = 'receiveStock';
  static const viewShiftSales = 'viewShiftSales';
  static const manageShifts = 'manageShifts';

  static const all = <String>{
    viewProducts,
    sellProducts,
    addProducts,
    receiveStock,
    viewShiftSales,
    manageShifts,
  };

  static Set<String> defaultsForRole(String role) {
    if (role == 'manager') return {...all};
    return {
      viewProducts,
      sellProducts,
      viewShiftSales,
      manageShifts,
    };
  }
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    this.businessId,
    this.ownerId,
    this.shopIds = const [],
    this.permissions = const {},
    this.mustChangePassword = false,
  });

  final String uid;
  final String name;
  final String email;
  final String role;
  final bool active;
  final String? businessId;
  final String? ownerId;
  final List<String> shopIds;
  final Set<String> permissions;
  final bool mustChangePassword;

  bool get isOwner => role == 'owner';
  bool get isManager => role == 'manager';
  bool get isCashier => role == 'cashier';

  bool can(String permission) => isOwner || permissions.contains(permission);

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    final role = (data['role'] ?? 'cashier') as String;
    final rawPermissions = data['permissions'];
    final permissions = rawPermissions is Iterable
        ? rawPermissions.map((e) => e.toString()).toSet()
        : WorkerPermission.defaultsForRole(role);

    return UserProfile(
      uid: uid,
      name: (data['name'] ?? '') as String,
      email: (data['email'] ?? '') as String,
      role: role,
      active: (data['active'] ?? true) as bool,
      businessId: data['businessId'] as String?,
      ownerId: data['ownerId'] as String?,
      shopIds: List<String>.from(data['shopIds'] ?? const []),
      permissions: permissions,
      mustChangePassword: (data['mustChangePassword'] ?? false) as bool,
    );
  }
}

class Business {
  const Business({
    required this.id,
    required this.name,
    required this.ownerId,
  });

  final String id;
  final String name;
  final String ownerId;

  factory Business.fromMap(String id, Map<String, dynamic> data) {
    return Business(
      id: id,
      name: (data['name'] ?? '') as String,
      ownerId: (data['ownerId'] ?? '') as String,
    );
  }
}

class Shop {
  const Shop({
    required this.id,
    required this.businessId,
    required this.name,
    required this.location,
    this.active = true,
  });

  final String id;
  final String businessId;
  final String name;
  final String location;
  final bool active;

  factory Shop.fromMap(
    String id,
    String businessId,
    Map<String, dynamic> data,
  ) {
    return Shop(
      id: id,
      businessId: businessId,
      name: (data['name'] ?? '') as String,
      location: (data['location'] ?? '') as String,
      active: (data['active'] ?? true) as bool,
    );
  }
}

class WorkShift {
  const WorkShift({
    required this.id,
    required this.shopId,
    required this.workerId,
    required this.workerName,
    this.shopName = '',
    required this.status,
    required this.openedAt,
    this.closedAt,
    this.totalSales = 0,
    this.grossProfit = 0,
    this.expenses = 0,
    this.cashVariance = 0,
  });

  final String id;
  final String shopId;
  final String workerId;
  final String workerName;
  final String shopName;
  final String status;
  final DateTime openedAt;
  final DateTime? closedAt;
  final double totalSales;
  final double grossProfit;
  final double expenses;
  final double cashVariance;

  factory WorkShift.fromMap(String id, Map<String, dynamic> data) {
    DateTime parse(dynamic value) {
      if (value == null) return DateTime.now();
      try {
        return value.toDate() as DateTime;
      } catch (_) {
        return DateTime.tryParse(value.toString()) ?? DateTime.now();
      }
    }

    return WorkShift(
      id: id,
      shopId: (data['shopId'] ?? '') as String,
      workerId: (data['workerId'] ?? '') as String,
      workerName: (data['workerName'] ?? '') as String,
      shopName: (data['shopName'] ?? '') as String,
      status: (data['status'] ?? 'open') as String,
      openedAt: parse(data['openedAt']),
      closedAt: data['closedAt'] == null ? null : parse(data['closedAt']),
      totalSales: (data['totalSales'] as num?)?.toDouble() ?? 0,
      grossProfit: (data['grossProfit'] as num?)?.toDouble() ?? 0,
      expenses: (data['expenses'] as num?)?.toDouble() ?? 0,
      cashVariance: (data['cashVariance'] as num?)?.toDouble() ?? 0,
    );
  }
}
