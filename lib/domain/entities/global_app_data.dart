import 'dart:convert';

import 'event_card_data.dart';

class GlobalAppData {
  String appName;
  String aboutApp;
  String homeHeader;
  String infoTitle;
  String eventsTitle;
  String reportLink;
  List<String> infoList;
  List<String> homeSlides;

  /// What a tap on a slide opens, by the slide's resolved path; app-config key
  /// `home_slide_links`.
  Map<String, String> slideLinks;
  List<EventCardData> eventsCardsData;

  /// MapLibre style URL for the map screen; switchable from the backend
  /// app-config key `map_style_url` without an app update.
  String mapStyleUrl;

  /// Text of the share button; app-config key `share_message` (the store
  /// link is added after it).
  String shareMessage;

  /// Link the medical-center sign-up button opens (`center_signup_link`);
  /// empty falls back to the developer chat.
  String centerSignupLink;

  static const String defaultShareMessage =
      'مع تطبيق «نبض اليمن» قد تكون سببًا في إنقاذ حياة';

  /// Default vector tiles: OpenFreeMap (free, no API key).
  static const String defaultMapStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';

  GlobalAppData({
    required this.appName,
    required this.aboutApp,
    required this.homeHeader,
    required this.infoTitle,
    required this.eventsTitle,
    required this.reportLink,
    required this.infoList,
    required this.homeSlides,
    required this.eventsCardsData,
    this.mapStyleUrl = defaultMapStyleUrl,
    this.shareMessage = defaultShareMessage,
    this.centerSignupLink = '',
    this.slideLinks = const {},
    this.googleSignInEnabled = false,
    this.creditText = defaultCreditText,
    this.creditUrl = defaultCreditUrl,
  });

  /// Shows «المتابعة بجوجل»; app-config key `google_signin_enabled`.
  bool googleSignInEnabled;

  /// Line at the bottom of the drawer and the link it opens; app-config keys
  /// `credit_text` (spaces only hide it) and `credit_url`.
  String creditText;
  String creditUrl;

  static const String defaultCreditText = 'بواسطة عزالعرب';
  static const String defaultCreditUrl = 'https://wa.me/967714296685';

  static String creditTextOrDefault(dynamic raw) {
    final value = raw?.toString() ?? '';
    return value.isEmpty ? defaultCreditText : value.trim();
  }

  static String creditUrlOrDefault(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    return value.startsWith('https://') ? value : defaultCreditUrl;
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      GlobalAppDataFields.appName: appName,
      GlobalAppDataFields.aboutApp: aboutApp,
      GlobalAppDataFields.homeHeader: homeHeader,
      GlobalAppDataFields.infoTitile: infoTitle,
      GlobalAppDataFields.eventsTitile: eventsTitle,
      GlobalAppDataFields.reportLink: reportLink,
      GlobalAppDataFields.infoList: infoList,
      GlobalAppDataFields.homeSlides: homeSlides,
      GlobalAppDataFields.slideLinks: slideLinks,
      GlobalAppDataFields.eventsCardsData: eventsCardsData,
      GlobalAppDataFields.mapStyleUrl: mapStyleUrl,
      GlobalAppDataFields.shareMessage: shareMessage,
      GlobalAppDataFields.centerSignupLink: centerSignupLink,
      GlobalAppDataFields.creditText: creditText.isEmpty ? ' ' : creditText,
      GlobalAppDataFields.creditUrl: creditUrl,
      GlobalAppDataFields.googleSignInEnabled: '$googleSignInEnabled',
    };
  }

  factory GlobalAppData.fromMap(Map<String, dynamic> map) {
    List<String> newInfoList =
        (jsonDecode(map[GlobalAppDataFields.infoList] ?? '[]') as List<dynamic>)
            .map((e) => e.toString())
            .toList();

    List<String> homeSileds =
        (map[GlobalAppDataFields.homeSlides] as List<dynamic>)
            .map((e) => e.toString())
            .toList();

    List<EventCardData> eventCardsData =
        (jsonDecode(map[GlobalAppDataFields.eventsCardsData] ?? "[]") as List)
            .map((cardMap) => EventCardData.fromMap(cardMap))
            .toList();
    return GlobalAppData(
      appName: map[GlobalAppDataFields.appName]?.toString() ?? "",
      aboutApp: map[GlobalAppDataFields.aboutApp]?.toString() ?? "",
      homeHeader: map[GlobalAppDataFields.homeHeader]?.toString() ?? "",
      infoTitle: map[GlobalAppDataFields.infoTitile]?.toString() ?? "",
      eventsTitle: map[GlobalAppDataFields.eventsTitile]?.toString() ?? "",
      reportLink: map[GlobalAppDataFields.reportLink]?.toString() ?? "",
      infoList: newInfoList,
      homeSlides: homeSileds,
      slideLinks:
          (map[GlobalAppDataFields.slideLinks] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v.toString()),
          ) ??
          const {},
      eventsCardsData: eventCardsData,
      mapStyleUrl: mapStyleUrlOrDefault(map[GlobalAppDataFields.mapStyleUrl]),
      shareMessage: shareMessageOrDefault(
        map[GlobalAppDataFields.shareMessage],
      ),
      centerSignupLink:
          map[GlobalAppDataFields.centerSignupLink]?.toString().trim() ?? '',
      creditText: creditTextOrDefault(map[GlobalAppDataFields.creditText]),
      creditUrl: creditUrlOrDefault(map[GlobalAppDataFields.creditUrl]),
      googleSignInEnabled:
          map[GlobalAppDataFields.googleSignInEnabled]?.toString() == 'true',
    );
  }

  static String shareMessageOrDefault(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    return value.isEmpty ? defaultShareMessage : value;
  }

  static String mapStyleUrlOrDefault(dynamic raw) {
    final value = raw?.toString().trim() ?? '';
    return value.startsWith('https://') ? value : defaultMapStyleUrl;
  }

  String toJson() => json.encode(toMap());

  factory GlobalAppData.fromJson(String source) =>
      GlobalAppData.fromMap(json.decode(source) as Map<String, dynamic>);
}

class GlobalAppDataFields {
  static const String collectionName = "global_app_data";
  static const String homeSliderImagesFolderName = "home_slider_images";
  static const String eventsImagesFolderName = "events_images";
  static const String appName = "app_name";
  static const String aboutApp = "about_app";
  static const String homeHeader = "home_header";
  static const String infoTitile = "info_titile";
  static const String eventsTitile = "events_title";
  static const String reportLink = "report_link";
  static const String infoList = "info_list";
  static const String homeSlides = "home_slides";
  static const String slideLinks = "home_slide_links";
  static const String eventsCardsData = "events_cards_data";
  static const String mapStyleUrl = "map_style_url";
  static const String shareMessage = "share_message";
  static const String centerSignupLink = "center_signup_link";
  static const String creditText = "credit_text";
  static const String creditUrl = "credit_url";
  static const String googleSignInEnabled = "google_signin_enabled";
}
