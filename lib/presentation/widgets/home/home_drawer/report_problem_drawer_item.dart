import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/content/developer_contact.dart';
import '../../../../data/data_sources/local_data.dart';
import '../../../blocs/app_config/app_config_bloc.dart';
import 'home_drawer_menu_item.dart';

/// Opens the chat with the developer; the dashboard controls the link.
class ReportProblemDrawerItem extends StatelessWidget {
  const ReportProblemDrawerItem({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, state) {
        final link = switch (state) {
          AppConfigLoaded(:final data) => data.reportLink,
          AppUpdateRequired(:final data) => data.reportLink,
          AppConfigFailure(:final data) => data.reportLink,
          _ => context.read<AppConfigBloc>().data.reportLink,
        };
        final url = link.isNotEmpty
            ? link.replaceAll('\\n', '\n')
            : LocalData.initialAppData.reportLink;
        return HomeDrawerMenuItem(
          title: 'التواصل مع المطوّر',
          icon: Icons.chat_outlined,
          onTap: () => launchUrl(
            developerContactUri(url),
            mode: LaunchMode.externalApplication,
          ),
        );
      },
    );
  }
}
