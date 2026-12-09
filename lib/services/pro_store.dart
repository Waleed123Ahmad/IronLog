import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../l10n/l10n.dart';

/// The one-time "IronLog Pro" purchase ($9.99, non-consumable).
///
/// The product must be created in App Store Connect and Google Play Console
/// with the id [productId]. There is no server, so a purchase reported by
/// the store is trusted on the device (fine for a one-time unlock).
class ProStore extends ChangeNotifier {
  ProStore({required this.onUnlocked});

  static const productId = 'ironlog_pro';
  static const fallbackPrice = r'$9.99';

  /// Called once the store confirms a purchase or restore.
  final void Function() onUnlocked;

  final _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool available = false;
  bool busy = false;
  String? message;
  ProductDetails? product;

  bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  String get price => product?.price ?? fallbackPrice;

  Future<void> init() async {
    if (!supported) return;
    try {
      available = await _iap.isAvailable();
      if (!available) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (Object e) {
        _finish(t('The store reported an error: {0}', [e]));
      });
      final r = await _iap.queryProductDetails({productId});
      product = r.productDetails.where((p) => p.id == productId).firstOrNull;
    } catch (e) {
      debugPrint('IronLog: store unavailable: $e');
      available = false;
    }
    notifyListeners();
  }

  Future<void> buy() async {
    if (!available || product == null) {
      _finish(supported
          ? t("The store isn't reachable right now. Check your connection and try again.")
          : t('Pro is bought in the iPhone and Android apps.'));
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product!));
    } catch (e) {
      _finish(t("Couldn't start the purchase: {0}", [e]));
    }
  }

  Future<void> restore() async {
    if (!available) {
      _finish(t('Restoring works in the iPhone and Android apps.'));
      return;
    }
    busy = true;
    message = null;
    notifyListeners();
    try {
      await _iap.restorePurchases();
      // If nothing was bought before, the store sends no event; stop spinning.
      Future.delayed(const Duration(seconds: 6), () {
        if (busy) _finish(t('No earlier purchase was found for this account.'));
      });
    } catch (e) {
      _finish(t("Couldn't restore: {0}", [e]));
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> list) async {
    for (final p in list) {
      if (p.productID != productId) continue;
      switch (p.status) {
        case PurchaseStatus.pending:
          busy = true;
          notifyListeners();
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          onUnlocked();
          _finish(null);
        case PurchaseStatus.error:
          _finish(p.error?.message ?? t('The purchase failed.'));
        case PurchaseStatus.canceled:
          _finish(null);
      }
      if (p.pendingCompletePurchase) {
        try {
          await _iap.completePurchase(p);
        } catch (_) {}
      }
    }
  }

  void _finish(String? msg) {
    busy = false;
    message = msg;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
