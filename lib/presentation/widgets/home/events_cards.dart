import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/data_sources/local_data.dart';
import '../../../domain/entities/event_card_data.dart';
import '../../../domain/entities/global_app_data.dart';
import '../../blocs/app_config/app_config_bloc.dart';
import '../../resources/values_manager.dart';
import 'event_card.dart';

class EventsCards extends StatefulWidget {
  const EventsCards({super.key});

  @override
  State<EventsCards> createState() => _EventsCardsState();
}

class _EventsCardsState extends State<EventsCards> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Coming back from the background fetches the dashboard content again;
  /// the saved copy stays on screen until it arrives (or if offline).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      context.read<AppConfigBloc>().add(AppConfigLoadRequested());
    }
  }

  GlobalAppData _data(AppConfigState state, AppConfigBloc bloc) =>
      switch (state) {
        AppConfigLoaded(:final data) => data,
        AppUpdateRequired(:final data) => data,
        AppConfigFailure(:final data) => data,
        _ => bloc.data,
      };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppConfigBloc, AppConfigState>(
      builder: (context, state) {
        final bloc = context.read<AppConfigBloc>();
        final appData = _data(state, bloc);
        final eventsTitle = appData.eventsTitle.isNotEmpty
            ? appData.eventsTitle
            : LocalData.initialAppData.eventsTitle;
        final List<EventCardData> eventsCardsData = appData.eventsCardsData;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSize.s4),
            if (eventsCardsData.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppPadding.p20,
                  vertical: AppPadding.p8,
                ),
                child: Text(
                  eventsTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineLarge!.copyWith(height: 1.5),
                ),
              ),
            ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: eventsCardsData.length,
              itemBuilder: (context, index) =>
                  EventCard(eventData: eventsCardsData[index]),
            ),
          ],
        );
      },
    );
  }
}
