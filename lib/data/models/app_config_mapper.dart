import 'dart:convert';

import '../../core/content/slide_image_resolver.dart';
import '../../core/files/file_url_resolver.dart';
import '../../core/content/tap_link.dart';
import '../../core/urls.dart';
import '../../domain/entities/app_update_policy.dart';
import '../../domain/entities/event_card_data.dart';
import '../../domain/entities/global_app_data.dart';

/// Maps `GET /app-config` (legacy Firestore keys + new API keys) to [GlobalAppData].
class AppConfigMapper {
  AppConfigMapper({
    SlideImageResolver? slideResolver,
    FileUrlResolver? fileUrlResolver,
  }) : _slideResolver =
           slideResolver ??
           SlideImageResolver(fileUrlResolver: fileUrlResolver);

  final SlideImageResolver _slideResolver;

  GlobalAppData toGlobalAppData(Map<String, dynamic> raw) {
    final map = Map<String, dynamic>.from(raw);
    // New keys are seeded as '[]'; migrated data keeps the legacy keys, so an
    // empty new list falls back to the legacy value.
    var slides = _parseStringList(map['home_slider']);
    if (slides.isEmpty) {
      slides = _parseStringList(map[GlobalAppDataFields.homeSlides]);
    }
    final resolvedSlides = _slideResolver.resolveAll(slides);

    var events = _parseEvents(map['home_events'] ?? '[]');
    if (events.isEmpty) {
      events = _parseEvents(map[GlobalAppDataFields.eventsCardsData] ?? '[]');
    }

    return GlobalAppData(
      appName: _string(map, GlobalAppDataFields.appName),
      aboutApp: _string(map, GlobalAppDataFields.aboutApp),
      homeHeader: _string(map, GlobalAppDataFields.homeHeader),
      infoTitle: _string(map, GlobalAppDataFields.infoTitile),
      eventsTitle: _string(map, GlobalAppDataFields.eventsTitile),
      reportLink: _string(map, GlobalAppDataFields.reportLink),
      infoList: _parseStringList(map[GlobalAppDataFields.infoList]),
      homeSlides: resolvedSlides,
      slideLinks: _parseSlideLinks(map[GlobalAppDataFields.slideLinks]),
      eventsCardsData: events,
      mapStyleUrl: GlobalAppData.mapStyleUrlOrDefault(
        map[GlobalAppDataFields.mapStyleUrl],
      ),
      shareMessage: GlobalAppData.shareMessageOrDefault(
        map[GlobalAppDataFields.shareMessage],
      ),
      centerSignupLink: _string(map, GlobalAppDataFields.centerSignupLink),
      creditText: GlobalAppData.creditTextOrDefault(
        map[GlobalAppDataFields.creditText],
      ),
      creditUrl: GlobalAppData.creditUrlOrDefault(
        map[GlobalAppDataFields.creditUrl],
      ),
      googleSignInEnabled:
          _string(map, GlobalAppDataFields.googleSignInEnabled) == 'true',
    );
  }

  /// `[{slide, link}]`, keyed by the path the slide is shown with.
  Map<String, String> _parseSlideLinks(dynamic raw) {
    try {
      final list = raw is String ? jsonDecode(raw) : raw;
      if (list is! List) return const {};
      return {
        for (final item in list)
          if (item is Map && tapLink(item['link']?.toString()) != null)
            _slideResolver.resolve(item['slide']?.toString() ?? ''):
                item['link'].toString().trim(),
      };
    } catch (_) {
      return const {};
    }
  }

  AppUpdatePolicy parseUpdatePolicy(
    Map<String, dynamic> raw, {
    required String currentVersion,
  }) {
    final map = Map<String, dynamic>.from(raw);
    var target = _string(map, 'min_app_version');
    var message = _string(map, 'force_update_message');
    var showDialog = _string(map, 'force_update_enabled');
    var blocking = false;
    var storeUrl = _string(map, 'store_url_android');

    if (target.isEmpty) {
      for (final entry in map.entries) {
        final key = entry.key;
        if (!key.startsWith('updating__')) continue;
        if (key.endsWith('__new_version')) {
          target = entry.value?.toString() ?? target;
        } else if (key.endsWith('__message')) {
          message = entry.value?.toString() ?? message;
        } else if (key.endsWith('__show_dialog')) {
          showDialog = entry.value?.toString() ?? showDialog;
        } else if (key.endsWith('__waring_degree')) {
          blocking = entry.value?.toString() == '1';
        } else if (key.endsWith('__update_link')) {
          final link = entry.value?.toString() ?? '';
          if (link.isNotEmpty) storeUrl = link;
        }
      }
    }

    if (storeUrl.isEmpty) storeUrl = Urls.googleStoreAppLink;
    if (message.isEmpty) message = 'يتوفر إصدار جديد من التطبيق';

    final minSet = _string(map, 'min_app_version').isNotEmpty;
    final enabled = showDialog == '1' || showDialog.toLowerCase() == 'true';
    final forced =
        showDialog.toLowerCase() == 'true' &&
        _string(map, 'min_app_version').isNotEmpty;

    var shouldPrompt =
        (enabled || minSet) &&
        target.isNotEmpty &&
        _isVersionLower(currentVersion, target);
    // `force_update_enabled=true` with `min_app_version` blocks old versions.
    if (forced && shouldPrompt) blocking = true;

    // Soft notice: a newer release exists (`latest_app_version`) but the
    // installed version is still allowed; the user may dismiss it.
    final latest = _string(map, 'latest_app_version');
    if (!shouldPrompt &&
        latest.isNotEmpty &&
        _isVersionLower(currentVersion, latest)) {
      shouldPrompt = true;
      target = latest;
      blocking = false;
    }

    return AppUpdatePolicy(
      shouldPrompt: shouldPrompt,
      targetVersion: target,
      message: message,
      isBlocking: blocking,
      storeUrl: storeUrl,
    );
  }

  List<String> _parseStringList(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList(growable: false);
    }
    final text = raw.toString().trim();
    if (text.isEmpty) return [];
    try {
      final decoded = jsonDecode(text);
      if (decoded is List) {
        return decoded.map((e) => e.toString()).toList(growable: false);
      }
    } catch (_) {}
    return [text];
  }

  List<EventCardData> _parseEvents(dynamic raw) {
    List<dynamic> list;
    if (raw is List) {
      list = raw;
    } else {
      final text = raw?.toString().trim() ?? '[]';
      if (text.isEmpty) return [];
      try {
        final decoded = jsonDecode(text);
        if (decoded is! List) return [];
        list = decoded;
      } catch (_) {
        return [];
      }
    }

    return list
        .whereType<Map>()
        .map((e) {
          final map = Map<String, dynamic>.from(e);
          // Same rules as the slides: a link stays as it is, a number is an
          // uploaded file, anything else is a bundled image.
          final raw = map[EventsCardDataFields.image]?.toString().trim() ?? '';
          final image = raw.isEmpty ? '' : _slideResolver.resolve(raw);
          return EventCardData(
            id: map[EventsCardDataFields.id]?.toString() ?? '',
            title: map[EventsCardDataFields.title]?.toString() ?? '',
            desc: map[EventsCardDataFields.desc]?.toString() ?? '',
            image: image,
            date: map[EventsCardDataFields.date]?.toString() ?? '',
            place: map[EventsCardDataFields.place]?.toString() ?? '',
            link: map[EventsCardDataFields.link]?.toString() ?? '',
            phone: map[EventsCardDataFields.phone]?.toString() ?? '',
          );
        })
        .toList(growable: false);
  }

  String _string(Map<String, dynamic> map, String key) =>
      map[key]?.toString().trim() ?? '';

  bool _isVersionLower(String current, String minimum) {
    final c = _parseVersion(current);
    final m = _parseVersion(minimum);
    for (var i = 0; i < 3; i++) {
      if (c[i] < m[i]) return true;
      if (c[i] > m[i]) return false;
    }
    return false;
  }

  List<int> _parseVersion(String version) {
    final parts = version.split('.');
    return [
      int.tryParse(parts.elementAtOrNull(0) ?? '0') ?? 0,
      int.tryParse(parts.elementAtOrNull(1) ?? '0') ?? 0,
      int.tryParse(parts.elementAtOrNull(2) ?? '0') ?? 0,
    ];
  }
}
