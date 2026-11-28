import 'package:flutter/material.dart';

/// Root navigator of [MaterialApp]; lets listeners above the app navigate
/// (e.g. after the session expires) without a context below the navigator.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Root messenger, for app-wide SnackBars shown from outside any Scaffold.
final GlobalKey<ScaffoldMessengerState> appScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();
