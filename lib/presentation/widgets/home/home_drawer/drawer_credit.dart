import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../blocs/app_config/app_config_bloc.dart';

/// «By …» link under the drawer; text and link come from the dashboard.
class DrawerCredit extends StatelessWidget {
  const DrawerCredit({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, state) {
        final data = context.read<AppConfigBloc>().data;
        if (data.creditText.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: TextButton(
            key: const Key('drawer_credit'),
            onPressed: () => launchUrl(
              Uri.parse(data.creditUrl),
              mode: LaunchMode.externalApplication,
            ),
            child: Text(
              data.creditText,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF1565C0),
                decoration: TextDecoration.underline,
                decorationColor: Color(0xFF1565C0),
              ),
            ),
          ),
        );
      },
    );
  }
}
