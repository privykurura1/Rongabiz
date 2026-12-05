enum EntryType { sale, expense }

class ActivityEntry {
  ActivityEntry({
    required this.id,
    required this.type,
    required this.amount,
    required this.note,
    required this.createdAt,
    this.customer = '',
    this.paid = true,
  });

  final String id;
  final EntryType type;
  final double amount;
  final String note;
  final DateTime createdAt;
  final String customer;
  final bool paid;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'amount': amount,
        'note': note,
        'createdAt': createdAt.toIso8601String(),
        'customer': customer,
        'paid': paid,
      };

  factory ActivityEntry.fromJson(Map<String, dynamic> json) => ActivityEntry(
        id: json['id'] as String,
        type: EntryType.values.firstWhere(
          (value) => value.name == json['type'],
          orElse: () => EntryType.sale,
        ),
        amount: (json['amount'] as num).toDouble(),
        note: (json['note'] ?? '') as String,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '') as String) ??
            DateTime.now(),
        customer: (json['customer'] ?? '') as String,
        paid: (json['paid'] ?? true) as bool,
      );
}

class Supplier {
  Supplier({
    required this.id,
    required this.name,
    required this.products,
    required this.location,
    required this.phone,
    required this.deliveryArea,
    required this.isNetwork,
    this.priceNote = '',
    this.rating = 0,
    this.verified = false,
  });

  final String id;
  final String name;
  final String products;
  final String location;
  final String phone;
  final String deliveryArea;
  final bool isNetwork;
  final String priceNote;
  final double rating;
  final bool verified;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'products': products,
        'location': location,
        'phone': phone,
        'deliveryArea': deliveryArea,
        'isNetwork': isNetwork,
        'priceNote': priceNote,
        'rating': rating,
        'verified': verified,
      };

  factory Supplier.fromJson(Map<String, dynamic> json) => Supplier(
        id: (json['id'] ?? '') as String,
        name: (json['name'] ?? '') as String,
        products: (json['products'] ?? '') as String,
        location: (json['location'] ?? '') as String,
        phone: (json['phone'] ?? '') as String,
        deliveryArea: (json['deliveryArea'] ?? '') as String,
        isNetwork: (json['isNetwork'] ?? false) as bool,
        priceNote: (json['priceNote'] ?? '') as String,
        rating: (json['rating'] as num?)?.toDouble() ?? 0,
        verified: (json['verified'] ?? false) as bool,
      );

  factory Supplier.fromFirestore(Map<String, dynamic> json) =>
      Supplier.fromJson(json);

}

class SupplierQuote {
  const SupplierQuote({
    required this.supplier,
    required this.price,
    required this.delivery,
    required this.rating,
  });

  final String supplier;
  final double price;
  final String delivery;
  final double rating;
}

class Rfq {
  Rfq({
    required this.id,
    required this.item,
    required this.quantity,
    required this.budget,
    required this.deliveryArea,
    required this.deadline,
    required this.createdAt,
  });

  final String id;
  final String item;
  final int quantity;
  final double budget;
  final String deliveryArea;
  final String deadline;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'item': item,
        'quantity': quantity,
        'budget': budget,
        'deliveryArea': deliveryArea,
        'deadline': deadline,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Rfq.fromJson(Map<String, dynamic> json) => Rfq(
        id: (json['id'] ?? '') as String,
        item: (json['item'] ?? '') as String,
        quantity: (json['quantity'] as num?)?.toInt() ?? 1,
        budget: (json['budget'] as num?)?.toDouble() ?? 0,
        deliveryArea: (json['deliveryArea'] ?? '') as String,
        deadline: (json['deadline'] ?? '') as String,
        createdAt: DateTime.tryParse((json['createdAt'] ?? '') as String) ??
            DateTime.now(),
      );

  factory Rfq.fromFirestore(Map<String, dynamic> json) => Rfq.fromJson(json);

}

class DemandInsight {
  const DemandInsight({
    required this.area,
    required this.category,
    required this.demandScore,
    required this.supplierCount,
    required this.message,
  });

  final String area;
  final String category;
  final int demandScore;
  final int supplierCount;
  final String message;
}
