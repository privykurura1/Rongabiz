import 'models.dart';

class DemoData {
  static final networkSuppliers = <Supplier>[
    Supplier(
      id: 'demo_1',
      name: 'MetroPack Supplies',
      products: 'Take-away containers, cups, paper bags, packaging',
      location: 'Graniteside, Harare',
      phone: '+263 77 000 1001',
      deliveryArea: 'Harare, Chitungwiza, Ruwa',
      isNetwork: true,
      priceNote: 'Bulk pricing available',
      rating: 4.8,
      verified: true,
    ),
    Supplier(
      id: 'demo_2',
      name: 'Ruwa Office & Tech',
      products: 'Laptops, printers, stationery, networking accessories',
      location: 'Ruwa',
      phone: '+263 77 000 1002',
      deliveryArea: 'Ruwa, Harare East, Goromonzi',
      isNetwork: true,
      priceNote: 'Same-day quotes on common stock',
      rating: 4.6,
      verified: true,
    ),
    Supplier(
      id: 'demo_3',
      name: 'Southside BuildMart',
      products: 'Paint, tiles, plumbing fittings, electrical supplies',
      location: 'Highfield, Harare',
      phone: '+263 77 000 1003',
      deliveryArea: 'Highfield, Glen View, Budiriro, CBD',
      isNetwork: true,
      priceNote: 'Delivery from \$5',
      rating: 4.7,
      verified: false,
    ),
    Supplier(
      id: 'demo_4',
      name: 'Chitungwiza Wholesale Hub',
      products: 'Cooking oil, drinks, cleaning supplies, dry groceries',
      location: 'Chitungwiza',
      phone: '+263 77 000 1004',
      deliveryArea: 'Chitungwiza, Southlea Park, Waterfalls',
      isNetwork: true,
      priceNote: 'Wholesale cartons and mixed orders',
      rating: 4.5,
      verified: true,
    ),
  ];

  static const insights = <DemandInsight>[
    DemandInsight(
      area: 'Chitungwiza',
      category: 'Packaging & take-away supplies',
      demandScore: 88,
      supplierCount: 3,
      message:
          'Strong repeated demand with relatively few nearby suppliers. A delivery route or pickup point could serve this gap.',
    ),
    DemandInsight(
      area: 'Ruwa',
      category: 'Office equipment & IT supplies',
      demandScore: 79,
      supplierCount: 4,
      message:
          'Growing business demand outside the CBD suggests an opportunity for local stockholding and same-day delivery.',
    ),
    DemandInsight(
      area: 'Highfield',
      category: 'Construction finishing materials',
      demandScore: 73,
      supplierCount: 5,
      message:
          'Businesses are frequently sourcing paint, tiles and fittings from farther commercial zones.',
    ),
    DemandInsight(
      area: 'Epworth',
      category: 'Food wholesale & cleaning supplies',
      demandScore: 69,
      supplierCount: 3,
      message:
          'Low nearby supplier density creates room for mobile delivery, agents or neighborhood distribution.',
    ),
  ];
}
