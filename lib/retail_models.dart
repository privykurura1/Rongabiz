class RetailProduct {
  const RetailProduct({
    required this.id,
    required this.name,
    required this.barcode,
    required this.costPrice,
    required this.sellingPrice,
    required this.reorderLevel,
  });

  final String id;
  final String name;
  final String barcode;
  final double costPrice;
  final double sellingPrice;
  final int reorderLevel;

  double get unitGrossProfit => sellingPrice - costPrice;

  factory RetailProduct.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return RetailProduct(
      id: id,
      name: (data['name'] ?? '') as String,
      barcode: (data['barcode'] ?? '') as String,
      costPrice: (data['costPrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (data['sellingPrice'] as num?)?.toDouble() ?? 0,
      reorderLevel: (data['reorderLevel'] as num?)?.toInt() ?? 0,
    );
  }
}

class StockItem {
  const StockItem({
    required this.productId,
    required this.name,
    required this.barcode,
    required this.onHand,
    required this.costPrice,
    required this.sellingPrice,
    required this.reorderLevel,
  });

  final String productId;
  final String name;
  final String barcode;
  final int onHand;
  final double costPrice;
  final double sellingPrice;
  final int reorderLevel;

  bool get lowStock => onHand <= reorderLevel;

  factory StockItem.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    return StockItem(
      productId: (data['productId'] ?? id) as String,
      name: (data['name'] ?? '') as String,
      barcode: (data['barcode'] ?? '') as String,
      onHand: (data['onHand'] as num?)?.toInt() ?? 0,
      costPrice: (data['costPrice'] as num?)?.toDouble() ?? 0,
      sellingPrice: (data['sellingPrice'] as num?)?.toDouble() ?? 0,
      reorderLevel: (data['reorderLevel'] as num?)?.toInt() ?? 0,
    );
  }
}

class SaleRecord {
  const SaleRecord({
    required this.id,
    required this.shiftId,
    required this.productName,
    required this.barcode,
    required this.quantity,
    required this.unitPrice,
    required this.total,
    required this.grossProfit,
    required this.workerName,
    required this.createdAt,
  });

  final String id;
  final String shiftId;
  final String productName;
  final String barcode;
  final int quantity;
  final double unitPrice;
  final double total;
  final double grossProfit;
  final String workerName;
  final DateTime createdAt;

  factory SaleRecord.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      try {
        return value.toDate() as DateTime;
      } catch (_) {
        return DateTime.tryParse(value.toString()) ?? DateTime.now();
      }
    }

    return SaleRecord(
      id: id,
      shiftId: (data['shiftId'] ?? '') as String,
      productName: (data['productName'] ?? '') as String,
      barcode: (data['barcode'] ?? '') as String,
      quantity: (data['quantity'] as num?)?.toInt() ?? 0,
      unitPrice: (data['unitPrice'] as num?)?.toDouble() ?? 0,
      total: (data['total'] as num?)?.toDouble() ?? 0,
      grossProfit: (data['grossProfit'] as num?)?.toDouble() ?? 0,
      workerName: (data['workerName'] ?? '') as String,
      createdAt: parseDate(data['createdAt']),
    );
  }
}


class ShiftReport {
  const ShiftReport({
    required this.id,
    required this.shopId,
    required this.shopName,
    required this.shiftId,
    required this.workerId,
    required this.workerName,
    required this.totalSales,
    required this.grossProfit,
    required this.expenses,
    required this.expectedCash,
    required this.cashDeclared,
    required this.cashVariance,
    required this.openedAt,
    required this.closedAt,
  });

  final String id;
  final String shopId;
  final String shopName;
  final String shiftId;
  final String workerId;
  final String workerName;
  final double totalSales;
  final double grossProfit;
  final double expenses;
  final double expectedCash;
  final double cashDeclared;
  final double cashVariance;
  final DateTime openedAt;
  final DateTime closedAt;

  factory ShiftReport.fromFirestore(
    String id,
    Map<String, dynamic> data,
  ) {
    DateTime parseDate(dynamic value) {
      if (value == null) return DateTime.now();
      try {
        return value.toDate() as DateTime;
      } catch (_) {
        return DateTime.tryParse(value.toString()) ?? DateTime.now();
      }
    }

    return ShiftReport(
      id: id,
      shopId: (data['shopId'] ?? '') as String,
      shopName: (data['shopName'] ?? 'Shop') as String,
      shiftId: (data['shiftId'] ?? id) as String,
      workerId: (data['workerId'] ?? '') as String,
      workerName: (data['workerName'] ?? 'Worker') as String,
      totalSales: (data['totalSales'] as num?)?.toDouble() ?? 0,
      grossProfit: (data['grossProfit'] as num?)?.toDouble() ?? 0,
      expenses: (data['expenses'] as num?)?.toDouble() ?? 0,
      expectedCash: (data['expectedCash'] as num?)?.toDouble() ?? 0,
      cashDeclared: (data['cashDeclared'] as num?)?.toDouble() ?? 0,
      cashVariance: (data['cashVariance'] as num?)?.toDouble() ?? 0,
      openedAt: parseDate(data['openedAt']),
      closedAt: parseDate(data['closedAt'] ?? data['createdAt']),
    );
  }

  double get netAfterExpenses => grossProfit - expenses;
}
