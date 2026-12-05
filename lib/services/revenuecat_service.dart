import 'dart:async';
import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Result of a purchase attempt, so the UI can show the right message
/// instead of treating every `false` the same way.
enum PurchaseOutcome {
  /// Purchase (or automatic restore) succeeded and Pro is active.
  proActive,

  /// The user closed the Google Play sheet.
  cancelled,

  /// Google Play says the subscription is already owned, but restoring it
  /// did not produce an active Pro entitlement (often a different Google
  /// account owns it).
  ownedButNotRestored,

  /// Payment went through but RevenueCat returned no active entitlement.
  /// Usually a dashboard problem (product not attached / wrong identifier).
  noEntitlement,
}

class RevenueCatService {
  /// Must match the entitlement IDENTIFIER in the RevenueCat dashboard
  /// exactly (not the display name).
  static const String entitlementId = 'hireready_pro';

  static const String _apiKey = String.fromEnvironment('REVENUECAT_API_KEY');

  bool _configured = false;
  bool get configured => _configured;

  StreamSubscription<User?>? _authSubscription;
  CustomerInfoUpdateListener? _customerInfoListener;

  /// Firebase UID that RevenueCat was last synced to (null = anonymous).
  String? _lastSyncedUid;

  /// Prevents overlapping logIn calls for the same user.
  Future<bool>? _identifyInFlight;

  /// AppState registers here so the UI updates whenever Pro changes.
  void Function(bool isPro)? _onProChanged;

  /// Register BEFORE calling [initialize] so the first result isn't lost.
  void listenForProChanges(void Function(bool isPro) onChanged) {
    _onProChanged = onChanged;
  }

  void _emit(bool active) => _onProChanged?.call(active);

  // ---------------------------------------------------------------------------
  // Setup
  // ---------------------------------------------------------------------------

  Future<void> initialize() async {
    if (_configured) return;

    if (_apiKey.isEmpty) {
      debugPrint('RevenueCat: REVENUECAT_API_KEY was not supplied.');
      return;
    }

    // Platform throws on web, so check kIsWeb first.
    if (kIsWeb) return;
    if (!Platform.isAndroid && !Platform.isIOS && !Platform.isMacOS) return;

    if (kDebugMode) {
      await Purchases.setLogLevel(LogLevel.debug);
    }

    final firebaseUser = FirebaseAuth.instance.currentUser;
    final configuration = PurchasesConfiguration(_apiKey);

    // Start RevenueCat directly as the signed-in Firebase user if there is one.
    if (firebaseUser != null) {
      configuration.appUserID = firebaseUser.uid;
    }

    await Purchases.configure(configuration);
    _configured = true;

    // Fires after purchases, restores, renewals and entitlement changes.
    _customerInfoListener = (CustomerInfo info) {
      final active = _hasPro(info);
      debugPrint('RevenueCat CustomerInfo update: pro=$active');
      _emit(active);
    };
    Purchases.addCustomerInfoUpdateListener(_customerInfoListener!);

    // One initial sync.
    if (firebaseUser != null) {
      _emit(await identifyUser(firebaseUser.uid));
    } else {
      _lastSyncedUid = null;
      _emit(_hasPro(await Purchases.getCustomerInfo()));
    }

    // Keep RevenueCat identity in step with Firebase login/logout.
    // authStateChanges() fires immediately with the current user, so we skip
    // events for the user we just synced to avoid duplicate logIn calls.
    _authSubscription =
        FirebaseAuth.instance.authStateChanges().listen((User? user) async {
          if (!_configured) return;
          if (user?.uid == _lastSyncedUid) return;

          try {
            if (user != null) {
              _emit(await identifyUser(user.uid));
            } else {
              await _logOutIfIdentified();
              _emit(false);
            }
          } catch (e) {
            debugPrint('RevenueCat Firebase identity sync failed: $e');
          }
        });
  }

  Future<void> _logOutIfIdentified() async {
    _lastSyncedUid = null;
    try {
      // logOut errors if RevenueCat is already anonymous.
      if (!await Purchases.isAnonymous) {
        await Purchases.logOut();
      }
    } catch (e) {
      debugPrint('RevenueCat logOut skipped: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // Identity
  // ---------------------------------------------------------------------------

  /// Links RevenueCat to the Firebase account currently using RongaBiz.
  Future<bool> identifyUser(String firebaseUid) {
    if (!_configured) return Future.value(false);

    // Reuse an in-flight call instead of starting a second logIn.
    final pending = _identifyInFlight;
    if (pending != null) return pending;

    final future = _doIdentify(firebaseUid);
    _identifyInFlight = future;
    return future.whenComplete(() => _identifyInFlight = null);
  }

  Future<bool> _doIdentify(String firebaseUid) async {
    final currentId = await Purchases.appUserID;

    final CustomerInfo info;
    if (currentId == firebaseUid) {
      info = await Purchases.getCustomerInfo();
    } else {
      final result = await Purchases.logIn(firebaseUid);
      info = result.customerInfo;
    }

    _lastSyncedUid = firebaseUid;

    final active = _hasPro(info);
    debugPrint('RevenueCat identifyUser: firebaseUid=$firebaseUid, pro=$active');
    return active;
  }

  Future<void> _ensureIdentified() async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      await identifyUser(firebaseUser.uid);
    }
  }

  // ---------------------------------------------------------------------------
  // Status
  // ---------------------------------------------------------------------------

  Future<bool> isPro() async {
    if (!_configured) return false;
    await _ensureIdentified();
    return refreshProStatus();
  }

  /// Fresh entitlement check; also notifies the registered listener.
  Future<bool> refreshProStatus() async {
    if (!_configured) return false;
    final active = _hasPro(await Purchases.getCustomerInfo());
    _emit(active);
    return active;
  }

  bool _hasPro(CustomerInfo info) {
    final active = info.entitlements.all[entitlementId]?.isActive == true;

    if (kDebugMode && !active) {
      debugPrint(
        'RevenueCat: "$entitlementId" not active. '
            'entitlements.all=${info.entitlements.all.keys.toList()} '
            'activeSubscriptions=${info.activeSubscriptions}',
      );
    }
    return active;
  }

  // ---------------------------------------------------------------------------
  // Offerings & display helpers
  // ---------------------------------------------------------------------------

  Future<Offering?> currentOffering() async {
    if (!_configured) return null;
    final offerings = await Purchases.getOfferings();
    return offerings.current;
  }

  /// Google Play decides trial eligibility per Play account; returns null
  /// when the current account isn't eligible.
  SubscriptionOption? freeTrialOption(Package package) {
    if (kIsWeb || !Platform.isAndroid) return null;

    final options = package.storeProduct.subscriptionOptions;
    if (options == null || options.isEmpty) return null;

    for (final option in options) {
      if (option.freePhase != null) return option;
    }
    return null;
  }

  bool hasFreeTrial(Package package) => freeTrialOption(package) != null;

  /// Example: "1 month free".
  String? freeTrialText(Package package) {
    final phase = freeTrialOption(package)?.freePhase;
    if (phase == null) return null;

    final period = phase.billingPeriod;
    if (period == null) return 'Free trial';

    final value = period.value;
    final String unitText;

    switch (period.unit) {
      case PeriodUnit.day:
        unitText = value == 1 ? 'day' : 'days';
        break;
      case PeriodUnit.week:
        unitText = value == 1 ? 'week' : 'weeks';
        break;
      case PeriodUnit.month:
        unitText = value == 1 ? 'month' : 'months';
        break;
      case PeriodUnit.year:
        unitText = value == 1 ? 'year' : 'years';
        break;
      default:
        return 'Free trial';
    }

    return '$value $unitText free';
  }

  String priceText(Package package) => package.storeProduct.priceString;

  // ---------------------------------------------------------------------------
  // Purchase & restore
  // ---------------------------------------------------------------------------

  Future<PurchaseOutcome> purchase(Package package) async {
    if (!_configured) return PurchaseOutcome.noEntitlement;

    try {
      // Make sure the purchase is recorded under the Firebase user.
      await _ensureIdentified();

      final result = await Purchases.purchasePackage(package);
      var active = _hasPro(result.customerInfo);

      // One extra fetch in case of a short propagation delay.
      if (!active) {
        active = _hasPro(await Purchases.getCustomerInfo());
      }

      _emit(active);
      debugPrint('RevenueCat purchase completed: pro=$active');

      return active ? PurchaseOutcome.proActive : PurchaseOutcome.noEntitlement;
    } on PlatformException catch (e) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);

      if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
        return PurchaseOutcome.cancelled;
      }

      if (errorCode == PurchasesErrorCode.productAlreadyPurchasedError) {
        debugPrint('RevenueCat: product already owned; restoring purchases.');
        final restored = await restore();
        return restored
            ? PurchaseOutcome.proActive
            : PurchaseOutcome.ownedButNotRestored;
      }

      rethrow;
    }
  }

  Future<bool> restore() async {
    if (!_configured) return false;

    await _ensureIdentified();

    final info = await Purchases.restorePurchases();
    final active = _hasPro(info);
    _emit(active);

    debugPrint('RevenueCat restore completed: pro=$active');
    return active;
  }

  /// URL where the user can manage/cancel their subscription, if any.
  Future<String?> managementUrl() async {
    if (!_configured) return null;
    final info = await Purchases.getCustomerInfo();
    return info.managementURL;
  }

  // ---------------------------------------------------------------------------
  // Debug & cleanup
  // ---------------------------------------------------------------------------

  Future<void> printDebugStatus() async {
    if (!_configured) {
      debugPrint('RevenueCat: not configured');
      return;
    }

    final appUserId = await Purchases.appUserID;
    final info = await Purchases.getCustomerInfo();

    debugPrint('RevenueCat appUserID: $appUserId');
    debugPrint('RevenueCat pro active: ${_hasPro(info)}');
    debugPrint('RevenueCat all entitlements: '
        '${info.entitlements.all.keys.toList()}');
    debugPrint('RevenueCat active entitlements: '
        '${info.entitlements.active.keys.toList()}');
    debugPrint('RevenueCat activeSubscriptions: ${info.activeSubscriptions}');
  }

  Future<void> dispose() async {
    _onProChanged = null;

    final listener = _customerInfoListener;
    if (listener != null) {
      Purchases.removeCustomerInfoUpdateListener(listener);
      _customerInfoListener = null;
    }

    await _authSubscription?.cancel();
    _authSubscription = null;
  }
}