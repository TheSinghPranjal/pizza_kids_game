import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Checked once per process. The default, and every test, reports no update.
abstract interface class StoreLookup {
  Future<UpdateOffer?> check();
}

class NoUpdateLookup implements StoreLookup {
  const NoUpdateLookup();
  @override
  Future<UpdateOffer?> check() async => null;
}

/// In memory only. Never written to the save, so a bad reply cannot lock the next launch.
class UpdateOffer {
  const UpdateOffer({this.storeUrl, this.playImmediate = false});
  final Uri? storeUrl;
  final bool playImmediate;
}

class StoreBindings {
  const StoreBindings({required this.lookup, this.opener});
  final StoreLookup lookup;
  final StoreOpener? opener;
}

const appleBundleId = 'com.thelazybearclub.pizzaKidsGame';
const androidApplicationId = 'com.the_lazy_bear_club.pizza_kids_game';

final appleLookupUri = Uri.https('itunes.apple.com', '/lookup', {
  'bundleId': appleBundleId,
});
final playListing = Uri.https('play.google.com', '/store/apps/details', {
  'id': androidApplicationId,
});

/// A version we do not understand is not newer. A bad reply must not block play.
List<int>? versionParts(String raw) {
  final s = raw.trim();
  if (s.isEmpty || s.length > 32) return null;
  final bits = s.split('.');
  if (bits.length > 4) return null;
  final out = <int>[];
  for (final bit in bits) {
    if (!RegExp(r'^[0-9]+$').hasMatch(bit)) return null;
    final n = int.tryParse(bit);
    if (n == null) return null;
    out.add(n);
  }
  return out;
}

bool storeVersionIsNewer(String installed, String store) {
  final have = versionParts(installed);
  final live = versionParts(store);
  if (have == null || live == null) return false;
  final n = have.length > live.length ? have.length : live.length;
  for (var i = 0; i < n; i++) {
    final d = (i < live.length ? live[i] : 0) - (i < have.length ? have[i] : 0);
    if (d != 0) return d > 0;
  }
  return false;
}

bool allowedStoreUrl(Uri uri) {
  if (uri.userInfo.isNotEmpty) return false;
  final host = uri.host.toLowerCase();
  if (uri.scheme == 'https' && (host == 'apps.apple.com' || host == 'itunes.apple.com')) {
    return true;
  }
  if (uri.scheme == 'itms-apps' && host == 'apps.apple.com') return true;
  final id = uri.queryParameters['id'];
  if (uri.scheme == 'https' &&
      host == 'play.google.com' &&
      uri.path == '/store/apps/details' &&
      id == androidApplicationId) {
    return true;
  }
  if (uri.scheme == 'market' && host == 'details' && id == androidApplicationId) {
    return true;
  }
  return false;
}

/// Reads only the version and the store page. Release notes and artwork are ignored.
/// [os] is the device's iOS version: a build it cannot install is not offered,
/// or an older iPad would be locked out of the game for good.
UpdateOffer? offerFromAppleBody(String installed, String body, {String? os}) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is! Map) return null;
    final results = decoded['results'];
    if (results is! List || results.isEmpty || results.first is! Map) {
      return null;
    }
    final first = results.first as Map;
    final version = first['version'];
    final raw = first['trackViewUrl'];
    if (version is! String || raw is! String) return null;
    if (!storeVersionIsNewer(installed, version)) return null;
    final needs = first['minimumOsVersion'];
    if (os != null && needs is String && storeVersionIsNewer(os, needs)) {
      return null;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null || !allowedStoreUrl(uri)) return null;
    return UpdateOffer(storeUrl: uri);
  } catch (e) {
    debugPrint('update: ${e.runtimeType}');
    return null;
  }
}

class StoreOpener {
  const StoreOpener({required this.launch, this.immediate});

  /// Called only after [allowedStoreUrl] passes.
  final Future<bool> Function(Uri uri) launch;
  final Future<bool> Function()? immediate;

  Future<bool> open(UpdateOffer offer) async {
    if (offer.playImmediate && immediate != null) {
      try {
        if (await immediate!()) return true;
      } catch (e) {
        debugPrint('update: ${e.runtimeType}');
      }
    }
    final uri = offer.storeUrl;
    if (uri == null || !allowedStoreUrl(uri)) return false;
    try {
      return await launch(uri);
    } catch (e) {
      debugPrint('update: ${e.runtimeType}');
      return false;
    }
  }
}

final storeLookupProvider = Provider<StoreLookup>(
  (_) => const NoUpdateLookup(),
);

final storeOpenerProvider = Provider<StoreOpener>(
  (ref) => StoreOpener(
    launch: (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
  ),
);

/// One look at the store, capped at 4 seconds. Offline, errors and timeouts play on.
final updateGateProvider = FutureProvider<UpdateOffer?>((ref) async {
  try {
    return await ref
        .watch(storeLookupProvider)
        .check()
        .timeout(const Duration(seconds: 4));
  } catch (e) {
    debugPrint('update: ${e.runtimeType}');
    return null;
  }
});
