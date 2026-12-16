import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'update.dart';

Future<StoreBindings> buildStoreBindings() async {
  if (Platform.isAndroid) {
    return StoreBindings(
      lookup: PlayLookup(),
      opener: StoreOpener(
        launch: (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
        immediate: () async {
          final result = await InAppUpdate.performImmediateUpdate();
          return result == AppUpdateResult.success;
        },
      ),
    );
  }
  if (Platform.isIOS || Platform.isMacOS) {
    final info = await PackageInfo.fromPlatform();
    return StoreBindings(lookup: AppleLookup(info.version));
  }
  return const StoreBindings(lookup: NoUpdateLookup());
}

class PlayLookup implements StoreLookup {
  @override
  Future<UpdateOffer?> check() async {
    try {
      final info = await InAppUpdate.checkForUpdate().timeout(
        const Duration(seconds: 4),
      );
      // "In progress" is an update someone started and then backed out of.
      if (info.updateAvailability != UpdateAvailability.updateAvailable &&
          info.updateAvailability !=
              UpdateAvailability.developerTriggeredUpdateInProgress) {
        return null;
      }
      return UpdateOffer(
        playImmediate: info.immediateUpdateAllowed,
        storeUrl: playListing,
      );
    } catch (e) {
      debugPrint('update: ${e.runtimeType}');
      return null;
    }
  }
}

class AppleLookup implements StoreLookup {
  AppleLookup(this.installed);
  final String installed;

  @override
  Future<UpdateOffer?> check() async {
    final client = HttpClient();
    try {
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client
          .getUrl(appleLookupUri)
          .timeout(const Duration(seconds: 4));
      req.followRedirects = false;
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode != 200) return null;
      final buffer = StringBuffer();
      await for (final chunk in res.transform(utf8.decoder)) {
        final room = 65536 - buffer.length;
        if (room <= 0) break;
        buffer.write(chunk.length <= room ? chunk : chunk.substring(0, room));
        if (buffer.length >= 65536) break;
      }
      return offerFromAppleBody(
        installed,
        buffer.toString(),
        // "Version 17.4 (Build 21E213)"
        os: Platform.isIOS
            ? RegExp(
                r'\d+(\.\d+)*',
              ).stringMatch(Platform.operatingSystemVersion)
            : null,
      );
    } catch (e) {
      debugPrint('update: ${e.runtimeType}');
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
