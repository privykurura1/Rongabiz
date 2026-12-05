import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../account_models.dart';
import '../models.dart';
import '../retail_models.dart';

class WorkerCreationException implements Exception {
  WorkerCreationException(this.message);

  final String message;

  @override
  String toString() => message;
}

class FirebaseService {
  FirebaseFirestore? _db;
  FirebaseAuth? _auth;

  bool _initialized = false;
  String? _lastError;

  bool get initialized => _initialized;
  bool get signedIn => _auth?.currentUser != null;
  String? get uid => _auth?.currentUser?.uid;
  String? get lastError => _lastError;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? const Stream.empty();

  Future<bool> initialize() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _db = FirebaseFirestore.instance;
      _auth = FirebaseAuth.instance;
      _initialized = true;
      _lastError = null;
      return true;
    } catch (e) {
      _initialized = false;
      _lastError = e.toString();
      return false;
    }
  }

  Future<UserCredential> registerOwner({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth!.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user!;
    await user.updateDisplayName(name.trim());

    await _db!.collection('users').doc(user.uid).set({
      'uid': user.uid,
      'name': name.trim(),
      'email': email.trim().toLowerCase(),
      'role': 'owner',
      'active': true,
      'businessId': null,
      'ownerId': user.uid,
      'shopIds': <String>[],
      'mustChangePassword': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return credential;
  }

  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) {
    return _auth!.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _auth!.signOut();

  Future<void> changePassword(String newPassword) async {
    await _auth!.currentUser!.updatePassword(newPassword);
    await _db!.collection('users').doc(_auth!.currentUser!.uid).update({
      'mustChangePassword': false,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<UserProfile?> currentProfile() async {
    final current = _auth!.currentUser;
    if (current == null) return null;

    final snapshot = await _db!.collection('users').doc(current.uid).get();
    if (!snapshot.exists || snapshot.data() == null) return null;
    return UserProfile.fromMap(snapshot.id, snapshot.data()!);
  }

  Stream<UserProfile?> profileStream() {
    final current = _auth!.currentUser;
    if (current == null) return const Stream.empty();

    return _db!.collection('users').doc(current.uid).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return UserProfile.fromMap(doc.id, doc.data()!);
    });
  }

  Future<Business> createBusiness(String name) async {
    final current = _auth!.currentUser!;
    final businessRef = _db!.collection('businesses').doc();

    await _db!.runTransaction((transaction) async {
      transaction.set(businessRef, {
        'name': name.trim(),
        'ownerId': current.uid,
        'active': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.update(_db!.collection('users').doc(current.uid), {
        'businessId': businessRef.id,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });

    return Business(
      id: businessRef.id,
      name: name.trim(),
      ownerId: current.uid,
    );
  }

  Future<Business?> getBusiness(String businessId) async {
    final doc = await _db!.collection('businesses').doc(businessId).get();
    if (!doc.exists || doc.data() == null) return null;
    return Business.fromMap(doc.id, doc.data()!);
  }

  Stream<Business?> businessStream(String businessId) {
    return _db!.collection('businesses').doc(businessId).snapshots().map((doc) {
      if (!doc.exists || doc.data() == null) return null;
      return Business.fromMap(doc.id, doc.data()!);
    });
  }

  Future<Shop> createShop({
    required String businessId,
    required String name,
    required String location,
  }) async {
    final ref =
        _db!.collection('businesses').doc(businessId).collection('shops').doc();

    await ref.set({
      'businessId': businessId,
      'name': name.trim(),
      'location': location.trim(),
      'active': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return Shop(
      id: ref.id,
      businessId: businessId,
      name: name.trim(),
      location: location.trim(),
    );
  }

  Stream<List<Shop>> shopsStream(String businessId) {
    return _db!
        .collection('businesses')
        .doc(businessId)
        .collection('shops')
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => Shop.fromMap(
                  doc.id,
                  businessId,
                  doc.data(),
                ),
              )
              .toList(),
        );
  }

  Future<List<Shop>> getAssignedShops(UserProfile profile) async {
    if (profile.businessId == null || profile.shopIds.isEmpty) return [];

    final result = <Shop>[];
    for (final shopId in profile.shopIds) {
      final doc = await _db!
          .collection('businesses')
          .doc(profile.businessId)
          .collection('shops')
          .doc(shopId)
          .get();

      if (doc.exists && doc.data() != null) {
        result.add(
          Shop.fromMap(
            doc.id,
            profile.businessId!,
            doc.data()!,
          ),
        );
      }
    }
    return result;
  }

  Stream<List<UserProfile>> workersStream(String businessId) {
    return _db!
        .collection('users')
        .where('businessId', isEqualTo: businessId)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => UserProfile.fromMap(doc.id, doc.data()))
              .where((profile) => !profile.isOwner)
              .toList()
            ..sort((a, b) => a.name.compareTo(b.name)),
        );
  }

  Future<String> createWorkerAccount({
    required String name,
    required String email,
    required String temporaryPassword,
    required String role,
    required List<String> shopIds,
    required List<String> permissions,
  }) async {
    final owner = await currentProfile();

    if (owner == null ||
        !owner.isOwner ||
        !owner.active ||
        owner.businessId == null ||
        owner.businessId!.isEmpty) {
      throw WorkerCreationException(
        'Only an active owner with a business can create worker accounts.',
      );
    }

    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();

    if (cleanName.isEmpty) {
      throw WorkerCreationException('Enter the worker name.');
    }

    if (!cleanEmail.contains('@')) {
      throw WorkerCreationException('Enter a valid worker email address.');
    }

    if (temporaryPassword.length < 6) {
      throw WorkerCreationException(
        'Temporary password must have at least 6 characters.',
      );
    }

    if (role != 'cashier' && role != 'manager') {
      throw WorkerCreationException(
        'Worker role must be cashier or manager.',
      );
    }

    if (shopIds.isEmpty) {
      throw WorkerCreationException('Assign at least one shop.');
    }

    // Verify every selected shop belongs to this owner's business.
    for (final shopId in shopIds) {
      final shop = await _db!
          .collection('businesses')
          .doc(owner.businessId)
          .collection('shops')
          .doc(shopId)
          .get();

      if (!shop.exists) {
        throw WorkerCreationException(
          'One of the selected shops no longer exists.',
        );
      }
    }

    // IMPORTANT:
    // Do NOT call FirebaseAuth.instance.createUserWithEmailAndPassword here.
    // That would replace the owner's current login with the new worker login.
    //
    // We create the worker through Firebase Auth's official REST endpoint
    // instead. This creates the Auth account without touching the owner's
    // FirebaseAuth session in this app.
    final apiKey = Firebase.app().options.apiKey;

    if (apiKey.isEmpty) {
      throw WorkerCreationException(
        'Firebase API key is missing from the app configuration.',
      );
    }

    final client = HttpClient();
    String? workerUid;
    String? workerIdToken;

    try {
      final uri = Uri.https(
        'identitytoolkit.googleapis.com',
        '/v1/accounts:signUp',
        {'key': apiKey},
      );

      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.write(
        jsonEncode({
          'email': cleanEmail,
          'password': temporaryPassword,
          'returnSecureToken': true,
        }),
      );

      final response = await request.close();
      final responseText = await utf8.decoder.bind(response).join();

      Map<String, dynamic> payload = <String, dynamic>{};
      if (responseText.trim().isNotEmpty) {
        final decoded = jsonDecode(responseText);
        if (decoded is Map<String, dynamic>) {
          payload = decoded;
        } else if (decoded is Map) {
          payload = Map<String, dynamic>.from(decoded);
        }
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        final error = payload['error'];
        String code = 'UNKNOWN';

        if (error is Map) {
          final message = error['message'];
          if (message != null) code = message.toString();
        }

        throw WorkerCreationException(_workerAuthMessage(code));
      }

      workerUid = payload['localId']?.toString();
      workerIdToken = payload['idToken']?.toString();

      if (workerUid == null || workerUid.isEmpty) {
        throw WorkerCreationException(
          'Firebase created the account but did not return a worker ID.',
        );
      }

      try {
        // This write is performed by the OWNER'S existing signed-in
        // Firestore session. The Firestore rules included with this fix
        // explicitly allow an owner to create cashier/manager profiles for
        // their own business.
        await _db!.collection('users').doc(workerUid).set({
          'uid': workerUid,
          'name': cleanName,
          'email': cleanEmail,
          'role': role,
          'active': true,
          'businessId': owner.businessId,
          'ownerId': owner.uid,
          'shopIds': shopIds,
          'permissions': permissions.where((p) => WorkerPermission.all.contains(p)).toList(),
          'mustChangePassword': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        // If Firestore rejects the worker profile, remove the newly-created
        // Firebase Auth account so the email does not become an orphan.
        if (workerIdToken != null && workerIdToken.isNotEmpty) {
          await _deleteWorkerAuthAccount(
            client: client,
            apiKey: apiKey,
            idToken: workerIdToken,
          );
        }

        if (e is FirebaseException && e.code == 'permission-denied') {
          throw WorkerCreationException(
            'The worker Auth account was created, but Firestore blocked the '
            'worker profile. Publish the worker-enabled Firestore rules '
            'included with this fix and try again.',
          );
        }

        throw WorkerCreationException(
          'Could not save the worker profile: $e',
        );
      }

      return workerUid;
    } on WorkerCreationException {
      rethrow;
    } on SocketException {
      throw WorkerCreationException(
        'Could not reach Firebase. Check the phone internet connection and try again.',
      );
    } on FormatException {
      throw WorkerCreationException(
        'Firebase returned an unexpected response. Try again.',
      );
    } catch (e) {
      throw WorkerCreationException(
        'Could not create worker account: $e',
      );
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _deleteWorkerAuthAccount({
    required HttpClient client,
    required String apiKey,
    required String idToken,
  }) async {
    try {
      final uri = Uri.https(
        'identitytoolkit.googleapis.com',
        '/v1/accounts:delete',
        {'key': apiKey},
      );

      final request = await client.postUrl(uri);
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'idToken': idToken}));

      final response = await request.close();
      await response.drain<void>();
    } catch (_) {
      // Best-effort rollback only.
    }
  }

  String _workerAuthMessage(String code) {
    if (code.startsWith('EMAIL_EXISTS')) {
      return 'That email already has a Firebase account. Use another email or remove the old test worker in Firebase Authentication.';
    }

    if (code.startsWith('OPERATION_NOT_ALLOWED')) {
      return 'Email/Password sign-in is disabled. In Firebase Console open Authentication → Sign-in method and enable Email/Password.';
    }

    if (code.startsWith('WEAK_PASSWORD')) {
      return 'Firebase rejected the temporary password. Use at least 6 characters.';
    }

    if (code.startsWith('INVALID_EMAIL')) {
      return 'The worker email address is invalid.';
    }

    if (code.startsWith('TOO_MANY_ATTEMPTS_TRY_LATER')) {
      return 'Firebase temporarily blocked account creation after too many attempts. Wait a little and try again.';
    }

    if (code.startsWith('API_KEY_INVALID')) {
      return 'The Firebase API key in google-services.json is not valid for this project.';
    }

    return 'Firebase Authentication rejected the worker account: $code';
  }

  Future<void> setWorkerActive({
    required String workerUid,
    required bool active,
  }) async {
    final owner = await currentProfile();

    if (owner == null ||
        !owner.isOwner ||
        !owner.active ||
        owner.businessId == null) {
      throw StateError('Only an active owner can manage workers.');
    }

    final workerRef = _db!.collection('users').doc(workerUid);
    final workerSnapshot = await workerRef.get();

    if (!workerSnapshot.exists || workerSnapshot.data() == null) {
      throw StateError('Worker account was not found.');
    }

    final worker = UserProfile.fromMap(
      workerSnapshot.id,
      workerSnapshot.data()!,
    );

    if (worker.isOwner || worker.businessId != owner.businessId) {
      throw StateError('You cannot manage this account.');
    }

    // Firestore active=false is enough to block the worker from RongaBiz
    // because all protected Firestore rules require activeUser().
    await workerRef.update({
      'active': active,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateWorkerAccess({
    required String workerUid,
    required String role,
    required List<String> shopIds,
    required List<String> permissions,
  }) async {
    final owner = await currentProfile();
    if (owner == null ||
        !owner.isOwner ||
        !owner.active ||
        owner.businessId == null) {
      throw StateError('Only an active owner can manage worker access.');
    }

    if (role != 'cashier' && role != 'manager') {
      throw StateError('Worker role must be cashier or manager.');
    }
    if (shopIds.isEmpty) {
      throw StateError('Assign at least one shop.');
    }

    final workerRef = _db!.collection('users').doc(workerUid);
    final workerSnapshot = await workerRef.get();
    if (!workerSnapshot.exists || workerSnapshot.data() == null) {
      throw StateError('Worker account was not found.');
    }
    final worker = UserProfile.fromMap(workerSnapshot.id, workerSnapshot.data()!);
    if (worker.isOwner || worker.businessId != owner.businessId) {
      throw StateError('You cannot manage this account.');
    }

    for (final shopId in shopIds) {
      final shop = await _db!
          .collection('businesses')
          .doc(owner.businessId)
          .collection('shops')
          .doc(shopId)
          .get();
      if (!shop.exists) throw StateError('One of the selected shops no longer exists.');
    }

    await workerRef.update({
      'role': role,
      'shopIds': shopIds,
      'permissions': permissions.where((p) => WorkerPermission.all.contains(p)).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  void _requireWorkerPermission(UserProfile worker, String permission, String message) {
    if (!worker.can(permission)) throw StateError(message);
  }

  Future<WorkShift?> currentOpenShift({
    required UserProfile worker,
    required String shopId,
  }) async {
    final snapshot = await _db!
        .collection('businesses')
        .doc(worker.businessId)
        .collection('shops')
        .doc(shopId)
        .collection('shifts')
        .where('workerId', isEqualTo: worker.uid)
        .where('status', isEqualTo: 'open')
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;
    final doc = snapshot.docs.first;
    return WorkShift.fromMap(doc.id, doc.data());
  }

  Future<WorkShift> openShift({
    required UserProfile worker,
    required Shop shop,
  }) async {
    _requireWorkerPermission(worker, WorkerPermission.manageShifts,
        'You do not have permission to open shifts.');
    final ref = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('shops')
        .doc(shop.id)
        .collection('shifts')
        .doc();

    await ref.set({
      'businessId': shop.businessId,
      'shopId': shop.id,
      'shopName': shop.name,
      'workerId': worker.uid,
      'workerName': worker.name,
      'role': worker.role,
      'status': 'open',
      'openedAt': FieldValue.serverTimestamp(),
      'closedAt': null,
      'totalSales': 0.0,
      'grossProfit': 0.0,
      'expenses': 0.0,
      'cashVariance': 0.0,
    });

    return WorkShift(
      id: ref.id,
      shopId: shop.id,
      workerId: worker.uid,
      workerName: worker.name,
      shopName: shop.name,
      status: 'open',
      openedAt: DateTime.now(),
    );
  }

  Future<void> closeShift({
    required UserProfile worker,
    required Shop shop,
    required WorkShift shift,
    required double cashDeclared,
  }) async {
    _requireWorkerPermission(worker, WorkerPermission.manageShifts,
        'You do not have permission to close shifts.');
    final shiftRef = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('shops')
        .doc(shop.id)
        .collection('shifts')
        .doc(shift.id);

    // Sales/expenses will be summed into these fields by the retail engine.
    final snapshot = await shiftRef.get();
    final data = snapshot.data() ?? <String, dynamic>{};

    final totalSales = (data['totalSales'] as num?)?.toDouble() ?? 0;
    final expenses = (data['expenses'] as num?)?.toDouble() ?? 0;
    final expectedCash = totalSales - expenses;
    final variance = cashDeclared - expectedCash;

    await shiftRef.update({
      'status': 'closed',
      'closedAt': FieldValue.serverTimestamp(),
      'cashDeclared': cashDeclared,
      'expectedCash': expectedCash,
      'cashVariance': variance,
    });

    await _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('reports')
        .doc(shift.id)
        .set({
      'businessId': shop.businessId,
      'shopId': shop.id,
      'shopName': shop.name,
      'shiftId': shift.id,
      'workerId': worker.uid,
      'workerName': worker.name,
      'totalSales': totalSales,
      'grossProfit': (data['grossProfit'] as num?)?.toDouble() ?? 0,
      'expenses': expenses,
      'expectedCash': expectedCash,
      'cashDeclared': cashDeclared,
      'cashVariance': variance,
      'openedAt': data['openedAt'],
      'closedAt': FieldValue.serverTimestamp(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<WorkShift>> openShiftsStream(String businessId) {
    return _db!
        .collectionGroup('shifts')
        .where('businessId', isEqualTo: businessId)
        .where('status', isEqualTo: 'open')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => WorkShift.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }


  Stream<List<ShiftReport>> reportsStream(String businessId) {
    return _db!
        .collection('businesses')
        .doc(businessId)
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(60)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => ShiftReport.fromFirestore(doc.id, doc.data()))
          .toList();
    });
  }


  // ===============================================================
  // Retail engine: products, stock and shift sales
  // ===============================================================

  Stream<List<StockItem>> stockStream({
    required String businessId,
    required String shopId,
  }) {
    return _db!
        .collection('businesses')
        .doc(businessId)
        .collection('shops')
        .doc(shopId)
        .collection('stock')
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs
          .map((doc) => StockItem.fromFirestore(doc.id, doc.data()))
          .toList();

      items.sort((a, b) => a.name.toLowerCase().compareTo(
            b.name.toLowerCase(),
          ));
      return items;
    });
  }

  Stream<List<SaleRecord>> shiftSalesStream({
    required String businessId,
    required String shopId,
    required String shiftId,
  }) {
    return _db!
        .collection('businesses')
        .doc(businessId)
        .collection('shops')
        .doc(shopId)
        .collection('sales')
        .where('shiftId', isEqualTo: shiftId)
        .snapshots()
        .map((snapshot) {
      final sales = snapshot.docs
          .map((doc) => SaleRecord.fromFirestore(doc.id, doc.data()))
          .toList();

      sales.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return sales;
    });
  }

  Future<RetailProduct?> findProductByBarcode({
    required String businessId,
    required String barcode,
  }) async {
    final clean = barcode.trim();
    if (clean.isEmpty) return null;

    final snapshot = await _db!
        .collection('businesses')
        .doc(businessId)
        .collection('products')
        .where('barcode', isEqualTo: clean)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return null;

    final doc = snapshot.docs.first;
    return RetailProduct.fromFirestore(doc.id, doc.data());
  }

  Future<StockItem?> getStockItem({
    required String businessId,
    required String shopId,
    required String productId,
  }) async {
    final doc = await _db!
        .collection('businesses')
        .doc(businessId)
        .collection('shops')
        .doc(shopId)
        .collection('stock')
        .doc(productId)
        .get();

    if (!doc.exists || doc.data() == null) return null;
    return StockItem.fromFirestore(doc.id, doc.data()!);
  }

  Future<RetailProduct> addProductToShop({
    required UserProfile worker,
    required Shop shop,
    required String name,
    required String barcode,
    required double costPrice,
    required double sellingPrice,
    required int openingQuantity,
    required int reorderLevel,
  }) async {
    _requireWorkerPermission(worker, WorkerPermission.addProducts,
        'You do not have permission to add products.');
    if (worker.businessId == null ||
        worker.businessId != shop.businessId ||
        (!worker.shopIds.contains(shop.id) && !worker.isOwner)) {
      throw StateError('This account cannot add stock to this shop.');
    }

    if (name.trim().isEmpty) {
      throw StateError('Product name is required.');
    }

    if (costPrice < 0 || sellingPrice < 0 || openingQuantity < 0) {
      throw StateError('Price and stock values cannot be negative.');
    }

    final cleanBarcode = barcode.trim();
    final existing = cleanBarcode.isEmpty
        ? null
        : await findProductByBarcode(
            businessId: shop.businessId,
            barcode: cleanBarcode,
          );

    final productsRef = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('products');

    final productRef =
        existing == null ? productsRef.doc() : productsRef.doc(existing.id);

    final stockRef = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('shops')
        .doc(shop.id)
        .collection('stock')
        .doc(productRef.id);

    final currentStock = await stockRef.get();
    if (currentStock.exists) {
      throw StateError(
        'This product is already in ${shop.name}. Tap the product to receive more stock.',
      );
    }

    final batch = _db!.batch();

    if (existing == null) {
      batch.set(productRef, {
        'id': productRef.id,
        'businessId': shop.businessId,
        'name': name.trim(),
        'barcode': cleanBarcode,
        'costPrice': costPrice,
        'sellingPrice': sellingPrice,
        'reorderLevel': reorderLevel,
        'createdBy': worker.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    final productName = existing?.name ?? name.trim();
    final productBarcode = existing?.barcode ?? cleanBarcode;
    final productCost = existing?.costPrice ?? costPrice;
    final productSelling = existing?.sellingPrice ?? sellingPrice;
    final productReorder = existing?.reorderLevel ?? reorderLevel;

    batch.set(stockRef, {
      'productId': productRef.id,
      'businessId': shop.businessId,
      'shopId': shop.id,
      'name': productName,
      'barcode': productBarcode,
      'onHand': openingQuantity,
      'costPrice': productCost,
      'sellingPrice': productSelling,
      'reorderLevel': productReorder,
      'updatedBy': worker.uid,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    return existing ??
        RetailProduct(
          id: productRef.id,
          name: productName,
          barcode: productBarcode,
          costPrice: productCost,
          sellingPrice: productSelling,
          reorderLevel: productReorder,
        );
  }

  Future<void> receiveStock({
    required UserProfile worker,
    required Shop shop,
    required String productId,
    required int quantity,
  }) async {
    _requireWorkerPermission(worker, WorkerPermission.receiveStock,
        'You do not have permission to receive stock.');
    if (quantity <= 0) {
      throw StateError('Quantity must be greater than zero.');
    }

    if (worker.businessId != shop.businessId ||
        (!worker.shopIds.contains(shop.id) && !worker.isOwner)) {
      throw StateError('This account cannot receive stock for this shop.');
    }

    final stockRef = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('shops')
        .doc(shop.id)
        .collection('stock')
        .doc(productId);

    await _db!.runTransaction((transaction) async {
      final snapshot = await transaction.get(stockRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw StateError('The stock item could not be found.');
      }

      final current =
          (snapshot.data()!['onHand'] as num?)?.toInt() ?? 0;

      transaction.update(stockRef, {
        'onHand': current + quantity,
        'lastReceivedAt': FieldValue.serverTimestamp(),
        'updatedBy': worker.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<SaleRecord> recordSale({
    required UserProfile worker,
    required Shop shop,
    required WorkShift shift,
    required RetailProduct product,
    required int quantity,
  }) async {
    _requireWorkerPermission(worker, WorkerPermission.sellProducts,
        'You do not have permission to sell products.');
    if (quantity <= 0) {
      throw StateError('Quantity must be at least 1.');
    }

    if (worker.businessId == null ||
        worker.businessId != shop.businessId ||
        shift.workerId != worker.uid ||
        shift.shopId != shop.id) {
      throw StateError('The sale does not belong to this worker shift.');
    }

    final shopRef = _db!
        .collection('businesses')
        .doc(shop.businessId)
        .collection('shops')
        .doc(shop.id);

    final stockRef = shopRef.collection('stock').doc(product.id);
    final shiftRef = shopRef.collection('shifts').doc(shift.id);
    final saleRef = shopRef.collection('sales').doc();

    final now = DateTime.now();

    await _db!.runTransaction((transaction) async {
      final stockSnapshot = await transaction.get(stockRef);
      final shiftSnapshot = await transaction.get(shiftRef);

      if (!stockSnapshot.exists || stockSnapshot.data() == null) {
        throw StateError(
          '${product.name} is not stocked in ${shop.name}.',
        );
      }

      if (!shiftSnapshot.exists || shiftSnapshot.data() == null) {
        throw StateError('The active shift could not be found.');
      }

      final stockData = stockSnapshot.data()!;
      final shiftData = shiftSnapshot.data()!;

      if ((shiftData['status'] ?? '') != 'open') {
        throw StateError('This shift is already closed.');
      }

      if ((shiftData['workerId'] ?? '') != worker.uid) {
        throw StateError('This shift belongs to another worker.');
      }

      final currentStock = (stockData['onHand'] as num?)?.toInt() ?? 0;

      if (currentStock < quantity) {
        throw StateError(
          'Not enough stock. Available: $currentStock.',
        );
      }

      final unitPrice =
          (stockData['sellingPrice'] as num?)?.toDouble() ??
              product.sellingPrice;

      final unitCost =
          (stockData['costPrice'] as num?)?.toDouble() ??
              product.costPrice;

      final total = unitPrice * quantity;
      final grossProfit = (unitPrice - unitCost) * quantity;

      final currentSales =
          (shiftData['totalSales'] as num?)?.toDouble() ?? 0;
      final currentProfit =
          (shiftData['grossProfit'] as num?)?.toDouble() ?? 0;
      final currentItems =
          (shiftData['itemsSold'] as num?)?.toInt() ?? 0;

      transaction.update(stockRef, {
        'onHand': currentStock - quantity,
        'lastSoldAt': FieldValue.serverTimestamp(),
        'updatedBy': worker.uid,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      transaction.set(saleRef, {
        'id': saleRef.id,
        'businessId': shop.businessId,
        'shopId': shop.id,
        'shopName': shop.name,
        'shiftId': shift.id,
        'workerId': worker.uid,
        'workerName': worker.name,
        'productId': product.id,
        'productName': product.name,
        'barcode': product.barcode,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'costPrice': unitCost,
        'total': total,
        'grossProfit': grossProfit,
        'paymentMethod': 'cash',
        'createdAt': FieldValue.serverTimestamp(),
      });

      transaction.update(shiftRef, {
        'totalSales': currentSales + total,
        'grossProfit': currentProfit + grossProfit,
        'itemsSold': currentItems + quantity,
        'lastSaleAt': FieldValue.serverTimestamp(),
      });
    });

    return SaleRecord(
      id: saleRef.id,
      shiftId: shift.id,
      productName: product.name,
      barcode: product.barcode,
      quantity: quantity,
      unitPrice: product.sellingPrice,
      total: product.sellingPrice * quantity,
      grossProfit: product.unitGrossProfit * quantity,
      workerName: worker.name,
      createdAt: now,
    );
  }

  // -------- Existing supplier network --------

  Stream<List<Supplier>> publicSuppliersStream() {
    if (!signedIn) return const Stream.empty();

    return _db!
        .collection('supplier_network')
        .where('active', isEqualTo: true)
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Supplier.fromFirestore(doc.data()))
              .toList(),
        );
  }

  Stream<List<Rfq>> publicRfqsStream() {
    if (!signedIn) return const Stream.empty();

    return _db!
        .collection('rfqs')
        .where('status', isEqualTo: 'open')
        .limit(100)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => Rfq.fromFirestore(doc.data()))
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
        );
  }

  Future<void> saveSupplier(Supplier supplier) async {
    final current = _auth!.currentUser;
    if (current == null) return;

    final profile = await currentProfile();
    if (profile?.businessId == null) return;

    final privateData = {
      ...supplier.toJson(),
      'ownerUserId': current.uid,
      'businessId': profile!.businessId,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    await _db!
        .collection('businesses')
        .doc(profile.businessId)
        .collection('suppliers')
        .doc(supplier.id)
        .set(privateData, SetOptions(merge: true));

    final publicId = '${profile.businessId}_${supplier.id}';
    final publicRef = _db!.collection('supplier_network').doc(publicId);

    if (supplier.isNetwork) {
      await publicRef.set(
        {
          'id': publicId,
          'sourceSupplierId': supplier.id,
          'businessId': profile.businessId,
          'ownerUserId': current.uid,
          'name': supplier.name,
          'products': supplier.products,
          'location': supplier.location,
          'phone': supplier.phone,
          'deliveryArea': supplier.deliveryArea,
          'priceNote': supplier.priceNote,
          'rating': supplier.rating,
          'verified': supplier.verified,
          'isNetwork': true,
          'active': true,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } else {
      final existing = await publicRef.get();
      if (existing.exists) {
        await publicRef.set(
          {
            'active': false,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      }
    }
  }

  Future<void> saveRfq(Rfq rfq) async {
    final current = _auth!.currentUser;
    if (current == null) return;
    final profile = await currentProfile();
    if (profile?.businessId == null) return;

    final data = {
      ...rfq.toJson(),
      'businessId': profile!.businessId,
      'ownerUserId': current.uid,
      'status': 'open',
      'createdAtServer': FieldValue.serverTimestamp(),
    };

    await _db!
        .collection('businesses')
        .doc(profile.businessId)
        .collection('rfqs')
        .doc(rfq.id)
        .set(data);

    await _db!.collection('rfqs').doc(rfq.id).set(data);
  }

  Future<void> submitQuote({
    required Rfq rfq,
    required double price,
    required String supplierName,
    required String note,
  }) async {
    final current = _auth!.currentUser;
    if (current == null) return;
    final profile = await currentProfile();

    final quoteId =
        '${current.uid}_${DateTime.now().microsecondsSinceEpoch.toString()}';

    await _db!
        .collection('rfqs')
        .doc(rfq.id)
        .collection('quotes')
        .doc(quoteId)
        .set({
      'id': quoteId,
      'rfqId': rfq.id,
      'supplierUserId': current.uid,
      'supplierBusinessId': profile?.businessId,
      'supplierName': supplierName.trim(),
      'price': price,
      'note': note.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<SupplierQuote>> quotesForRfq(String rfqId) {
    if (!signedIn) return const Stream.empty();

    return _db!
        .collection('rfqs')
        .doc(rfqId)
        .collection('quotes')
        .limit(50)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs.map((doc) {
            final data = doc.data();
            return SupplierQuote(
              supplier:
                  (data['supplierName'] ?? 'RongaBiz supplier') as String,
              price: (data['price'] as num?)?.toDouble() ?? 0,
              delivery: (data['note'] ?? '') as String,
              rating: 0,
            );
          }).toList()
            ..sort((a, b) => a.price.compareTo(b.price)),
        );
  }
}
