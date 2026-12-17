import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/global_app_data.dart';
import '../../blocs/app_config/app_config_bloc.dart';

/// The map style the dashboard sets, or the built-in one.
String mapStyleUrl(BuildContext context) {
  try {
    final url = context.read<AppConfigBloc>().data.mapStyleUrl;
    if (url.isNotEmpty) return url;
  } catch (_) {}
  return GlobalAppData.defaultMapStyleUrl;
}
