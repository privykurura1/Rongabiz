import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';
import 'services/firebase_service.dart';
import 'services/revenuecat_service.dart';

class AppState extends ChangeNotifier {
  AppState({
    required this.revenueCat,
    required this.firebase,
  });

  final RevenueCatService revenueCat;
  final FirebaseService firebase;

  final List<ActivityEntry> entries = [];
  final List<Supplier> suppliers = [];
  final List<Rfq> rfqs = [];

  List<Supplier> remoteNetworkSuppliers = [];
  List<Rfq> remoteNetworkRfqs = [];

  bool isPro = false;
  bool firebaseReady = false;
  String? firebaseError;

  StreamSubscription<List<Supplier>>? _supplierSubscription;
  StreamSubscription<List<Rfq>>? _rfqSubscription;

  static const _entriesKey = 'bizpilot_entries';
  static const _suppliersKey = 'bizpilot_suppliers';
  static const _rfqsKey = 'bizpilot_rfqs';

  Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    _loadJsonList(
      prefs.getString(_entriesKey),
          (json) => entries.add(ActivityEntry.fromJson(json)),
    );

    _loadJsonList(
      prefs.getString(_suppliersKey),
          (json) => suppliers.add(Supplier.fromJson(json)),
    );

    _loadJsonList(
      prefs.getString(_rfqsKey),
          (json) => rfqs.add(Rfq.fromJson(json)),
    );

    firebaseReady = await firebase.initialize();
    firebaseError = firebase.lastError;

    try {
      await revenueCat.initialize();

      // Keep AppState synchronized with RevenueCat.
      // This fires whenever CustomerInfo changes after purchase,
      // restore, login, renewal, cancellation, etc.
      revenueCat.listenForProChanges((active) {
        if (isPro != active) {
          isPro = active;

          debugPrint(
            'AppState: RevenueCat Pro changed -> $isPro',
          );

          notifyListeners();
        }
      });

      // Initial entitlement check.
      isPro = await revenueCat.isPro();

      debugPrint(
        'AppState: initial RevenueCat Pro status -> $isPro',
      );
    } catch (e) {
      debugPrint(
        'RevenueCat initialization/check error: $e',
      );

      isPro = false;
    }

    notifyListeners();
  }

  void startNetworkListeners() {
    _supplierSubscription?.cancel();
    _rfqSubscription?.cancel();

    if (!firebase.signedIn) return;

    _supplierSubscription =
        firebase.publicSuppliersStream().listen(
              (items) {
            remoteNetworkSuppliers = items;
            notifyListeners();
          },
          onError: (Object error) {
            firebaseError = error.toString();
            notifyListeners();
          },
        );

    _rfqSubscription =
        firebase.publicRfqsStream().listen(
              (items) {
            remoteNetworkRfqs = items;
            notifyListeners();
          },
          onError: (Object error) {
            firebaseError = error.toString();
            notifyListeners();
          },
        );
  }

  void stopNetworkListeners() {
    _supplierSubscription?.cancel();
    _rfqSubscription?.cancel();

    remoteNetworkSuppliers = [];
    remoteNetworkRfqs = [];
  }

  void _loadJsonList(
      String? raw,
      void Function(Map<String, dynamic>) onItem,
      ) {
    if (raw == null || raw.isEmpty) return;

    try {
      final list = jsonDecode(raw) as List<dynamic>;

      for (final item in list) {
        onItem(
          Map<String, dynamic>.from(item as Map),
        );
      }
    } catch (_) {}
  }

  Future<void> addEntry(
      ActivityEntry entry,
      ) async {
    entries.insert(0, entry);

    await _saveEntries();

    notifyListeners();
  }

  Future<void> addSupplier(
      Supplier supplier,
      ) async {
    suppliers.insert(0, supplier);

    await _saveSuppliers();

    if (firebase.signedIn) {
      try {
        await firebase.saveSupplier(supplier);
      } catch (e) {
        firebaseError = e.toString();
      }
    }

    notifyListeners();
  }

  Future<void> addRfq(
      Rfq rfq,
      ) async {
    rfqs.insert(0, rfq);

    await _saveRfqs();

    if (firebase.signedIn) {
      try {
        await firebase.saveRfq(rfq);
      } catch (e) {
        firebaseError = e.toString();
      }
    }

    notifyListeners();
  }

  Future<void> submitQuote({
    required Rfq rfq,
    required double price,
    required String supplierName,
    required String note,
  }) async {
    if (!firebase.signedIn) {
      throw StateError(
        'Sign in to send a quotation.',
      );
    }

    await firebase.submitQuote(
      rfq: rfq,
      price: price,
      supplierName: supplierName,
      note: note,
    );
  }

  /// Manually set Pro status from a purchase/paywall screen.
  ///
  /// The RevenueCat listener will also keep this synchronized automatically.
  void setPro(bool value) {
    if (isPro == value) return;

    isPro = value;
    notifyListeners();
  }

  /// Useful after returning from a paywall or Restore Purchases button.
  Future<bool> refreshProStatus() async {
    try {
      final active =
      await revenueCat.refreshProStatus();

      setPro(active);

      return active;
    } catch (e) {
      debugPrint(
        'AppState: refresh Pro status failed: $e',
      );

      return isPro;
    }
  }

  Future<void> _saveEntries() async {
    final prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _entriesKey,
      jsonEncode(
        entries
            .map(
              (entry) => entry.toJson(),
        )
            .toList(),
      ),
    );
  }

  Future<void> _saveSuppliers() async {
    final prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _suppliersKey,
      jsonEncode(
        suppliers
            .map(
              (supplier) => supplier.toJson(),
        )
            .toList(),
      ),
    );
  }

  Future<void> _saveRfqs() async {
    final prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _rfqsKey,
      jsonEncode(
        rfqs
            .map(
              (rfq) => rfq.toJson(),
        )
            .toList(),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();

    return now.year == date.year &&
        now.month == date.month &&
        now.day == date.day;
  }

  double get todayRevenue => entries
      .where(
        (entry) =>
    entry.type == EntryType.sale &&
        _isToday(entry.createdAt),
  )
      .fold(
    0,
        (sum, entry) => sum + entry.amount,
  );

  double get todayExpenses => entries
      .where(
        (entry) =>
    entry.type == EntryType.expense &&
        _isToday(entry.createdAt),
  )
      .fold(
    0,
        (sum, entry) => sum + entry.amount,
  );

  double get todayProfit =>
      todayRevenue - todayExpenses;

  double get outstanding => entries
      .where(
        (entry) =>
    entry.type == EntryType.sale &&
        !entry.paid,
  )
      .fold(
    0,
        (sum, entry) => sum + entry.amount,
  );

  int get networkSupplierCount =>
      remoteNetworkSuppliers.isNotEmpty
          ? remoteNetworkSuppliers.length
          : suppliers
          .where(
            (supplier) => supplier.isNetwork,
      )
          .length;

  @override
  void dispose() {
    stopNetworkListeners();

    // RevenueCatService.dispose() is async, but ChangeNotifier.dispose()
    // cannot await. unawaited safely starts the cleanup.
    unawaited(
      revenueCat.dispose(),
    );

    super.dispose();
  }
}
