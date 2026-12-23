// ignore_for_file: depend_on_referenced_packages

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/extensions/extension.dart';
import '../../../data/datasources/remote/search_remote_datasource.dart'
    show allowLocationPrompt;
import '../../../domain/entities/blood_center.dart';
import '../../../domain/entities/blood_types.dart';
import '../../../domain/entities/donor.dart';
import '../../../presentation/resources/color_manageer.dart';
import '../../../presentation/widgets/search/result_tabs.dart';
import '../../blocs/search/search_bloc.dart';
import '../../widgets/search/doner_card_details.dart';
import '../../widgets/search/my_expansion_panel.dart';
import '../../pages/blood_request/distress_intro_page.dart';
import '../forms/my_button.dart';
import 'doner_card_body.dart';
import '../common/app_list_tile.dart';
import '../common/loading.dart';

class SearchResult extends StatefulWidget {
  const SearchResult({super.key});

  @override
  State<SearchResult> createState() => _SearchResultState();
}

class _SearchResultState extends State<SearchResult>
    with TickerProviderStateMixin {
  bool onDonors = false;
  TabController? tabController;

  @override
  void initState() {
    tabController = TabController(vsync: this, length: 2);
    super.initState();
  }

  @override
  void dispose() {
    tabController!.dispose();
    super.dispose();
  }

  Widget _donorList(List<Donor> list, List<Donor> source) {
    return MyExpansionPanelList.radio(
      expansionCallback: (int index, bool isExpanded) {
        setState(() => list[index].isExpanded = !isExpanded);
      },
      expandedHeaderPadding: EdgeInsets.zero,
      elevation: 0,
      dividerColor: ColorManager.white,
      children: list.map<ExpansionPanel>((Donor donor) {
        return ExpansionPanelRadio(
          value: source.indexOf(donor),
          backgroundColor: const Color.fromARGB(0, 0, 0, 0),
          canTapOnHeader: true,
          headerBuilder: (BuildContext ctx, bool isExpanded) {
            return AppListTile(
              contentPadding: const EdgeInsetsDirectional.only(
                start: 12,
                end: 0,
              ),
              leading: CircleAvatar(
                backgroundColor: Theme.of(context).primaryColor,
                radius: 19,
                child: Text(
                  donor.bloodType.bloodLtr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              titleWidget: DonerCardDetails(
                donerName: donor.name,
                donerCity: donor.neighborhood,
                donerPhone: donor.phone,
                isExpanded: isExpanded,
              ),
            );
          },
          body: DonerCardBody(
            phone: donor.phone,
            secondaryPhone: donor.secondaryPhone,
            donorId: donor.id,
            phoneHiddenReason: donor.phoneHiddenReason,
          ),
        );
      }).toList(),
    );
  }

  /// Scrolled to the end: ask for the next page.
  bool _onScroll(ScrollNotification n, SearchSuccess state) {
    if (n.metrics.axis == Axis.vertical &&
        n.metrics.extentAfter < 240 &&
        state.nextCursor != null &&
        !state.loadingMore) {
      context.read<SearchBloc>().add(const SearchLoadMoreRequested());
    }
    return false;
  }

  Future<void> _enableLocation(SearchSuccess state) async {
    final permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      return;
    }
    if (!mounted) return;
    allowLocationPrompt();
    context.read<SearchBloc>().add(
      SearchRequested(
        bloodType: state.bloodType,
        stateId: state.stateId,
        districtIds: state.districtIds,
      ),
    );
  }

  bool _showNearby = false;

  /// Donors from neighbouring areas: a separate list the user opens on
  /// purpose, because the search may be for someone in another area.
  Widget _nearbySection(SearchSuccess state, List<Donor> nearby) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 4),
          child: OutlinedButton(
            key: const Key('nearby_donors_toggle'),
            onPressed: () => setState(() => _showNearby = !_showNearby),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    'متبرعون من مناطق قريبة (${nearby.length})',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Icon(_showNearby ? Icons.expand_less : Icons.expand_more),
              ],
            ),
          ),
        ),
        if (_showNearby) _donorList(nearby, nearby),
      ],
    );
  }

  Widget _locationHint(SearchSuccess state) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: OutlinedButton.icon(
        // Room for two lines when the system font is enlarged.
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
        onPressed: () => _enableLocation(state),
        icon: const Icon(Icons.my_location),
        label: const Text(
          'فعّل الموقع لرؤية المتبرعين القريبين',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: BlocBuilder<SearchBloc, SearchState>(
          builder: (context, state) {
            if (state is SearchSuccess) {
              List<String> compatibleBloodTypes = BloodTypes.canReceiveFrom(
                bloodType: state.bloodType,
              );
              List<Donor> compatibleDonors = state.donors
                  .where(
                    (donor) =>
                        donor.bloodType ==
                        compatibleBloodTypes[state.selectedTabIndex],
                  )
                  .toList();
              final nearbyDonors = state.nearby
                  .where(
                    (donor) =>
                        donor.bloodType ==
                        compatibleBloodTypes[state.selectedTabIndex],
                  )
                  .toList();
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.all(Radius.circular(30)),
                      ),
                      child: TabBar(
                        controller: tabController,
                        dividerColor: Colors.transparent,
                        indicatorSize: TabBarIndicatorSize.tab,
                        indicator: BoxDecoration(
                          color: Theme.of(context).primaryColor,
                          borderRadius: const BorderRadius.all(
                            Radius.circular(30),
                          ),
                        ),
                        labelStyle: Theme.of(context).textTheme.titleLarge,
                        unselectedLabelColor: Colors.black54,
                        tabs: const [
                          Tab(text: "المتبرعون"),
                          Tab(text: "المراكز الطبية"),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      // A floor so short screens scroll instead of clipping.
                      height: math.max(
                        MediaQuery.of(context).size.height * 0.57,
                        460,
                      ),
                      child: TabBarView(
                        physics: const NeverScrollableScrollPhysics(),
                        controller: tabController,
                        children: [
                          FutureBuilder(
                            future: null,
                            builder: (context, snapshot) {
                              return NotificationListener<ScrollNotification>(
                                onNotification: (n) => _onScroll(n, state),
                                child: SingleChildScrollView(
                                  child: Column(
                                    children: [
                                      const Align(
                                        alignment: Alignment.centerRight,
                                        child: Padding(
                                          padding: EdgeInsets.all(8.0),
                                          child: Text(
                                            "الفصائل التي يمكنها التبرع للفصيلة المختارة",
                                          ),
                                        ),
                                      ),
                                      MediaQuery.withClampedTextScaling(
                                        maxScaleFactor: 1.3,
                                        child: const ResultTabs(),
                                      ),
                                      // More of this type are on later pages.
                                      (compatibleDonors.isEmpty &&
                                              state.nextCursor != null)
                                          ? const SizedBox.shrink()
                                          : (compatibleDonors.isEmpty)
                                          ? SizedBox(
                                              height: 260,
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  const Icon(
                                                    Icons
                                                        .person_search_outlined,
                                                    size: 44,
                                                    color: ColorManager.grey,
                                                  ),
                                                  const SizedBox(height: 12),
                                                  const Text(
                                                    'لا يوجد متبرعون من هذه الفصيلة',
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    state.donors.isNotEmpty
                                                        ? 'جرّب فصيلة أخرى من القائمة أعلاه'
                                                        : 'وسّع البحث أو انشر نداء استغاثة ليصل إلى المتبرعين',
                                                    textAlign: TextAlign.center,
                                                    style: const TextStyle(
                                                      color: ColorManager.grey,
                                                    ),
                                                  ),
                                                  if (state.donors.isEmpty) ...[
                                                    const SizedBox(height: 8),
                                                    Wrap(
                                                      alignment:
                                                          WrapAlignment.center,
                                                      spacing: 8,
                                                      children: [
                                                        if (state
                                                            .districtIds
                                                            .isNotEmpty)
                                                          OutlinedButton(
                                                            onPressed: () => context
                                                                .read<
                                                                  SearchBloc
                                                                >()
                                                                .add(
                                                                  SearchRequested(
                                                                    bloodType: state
                                                                        .bloodType,
                                                                    stateId: state
                                                                        .stateId,
                                                                  ),
                                                                ),
                                                            child: const Text(
                                                              'ابحث في كل المحافظة',
                                                            ),
                                                          ),
                                                        ElevatedButton(
                                                          onPressed: () =>
                                                              startDistressFlow(
                                                                context,
                                                              ),
                                                          child: const Text(
                                                            'انشر نداء استغاثة',
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            )
                                          : _donorList(
                                              compatibleDonors,
                                              state.donors,
                                            ),
                                      if (state.loadingMore)
                                        const Padding(
                                          padding: EdgeInsets.all(12),
                                          child: Center(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (state.nextCursor != null &&
                                          !state.loadingMore)
                                        Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: OutlinedButton(
                                            key: const Key('load_more_donors'),
                                            onPressed: () =>
                                                context.read<SearchBloc>().add(
                                                  const SearchLoadMoreRequested(),
                                                ),
                                            child: const Text('عرض المزيد'),
                                          ),
                                        ),
                                      if (nearbyDonors.isNotEmpty)
                                        _nearbySection(state, nearbyDonors),
                                      if (!state.locationKnown &&
                                          state.donors.length < 5)
                                        _locationHint(state),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                          FutureBuilder(
                            future: null,
                            builder: (context, snapshot) =>
                                (state.centers.isEmpty)
                                ? const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.local_hospital_outlined,
                                          size: 44,
                                          color: ColorManager.grey,
                                        ),
                                        SizedBox(height: 12),
                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                            horizontal: 24,
                                          ),
                                          child: Text(
                                            'لا توجد مراكز طبية في هذه المنطقة لديها فصائل دم مناسبة',
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Text(
                                          'جرّب مديرية أخرى أو فصيلة أخرى',
                                          style: TextStyle(
                                            color: ColorManager.grey,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : SingleChildScrollView(
                                    child: SizedBox(
                                      height: 400,
                                      child: ListView.builder(
                                        itemCount: state.centers.length,
                                        itemBuilder: (context, index) =>
                                            buildCenterListTile(
                                              context,
                                              state.centers[index],
                                              state.bloodType,
                                            ),
                                      ),
                                    ),
                                    // MyExpansionPanelList.radio(
                                    //   expansionCallback:
                                    //       (int index, bool isExpanded) {
                                    //     setState(() => state
                                    //         .centers[index].isExpanded = !isExpanded);
                                    //   },
                                    //   expandedHeaderPadding: EdgeInsets.zero,
                                    //   elevation: 0,
                                    //   dividerColor: ColorManager.white,
                                    //   children: state.centers
                                    //       .map<ExpansionPanel>((BloodCenter center) {
                                    //     return ExpansionPanelRadio(
                                    //       value: state.centers.indexOf(center),
                                    //       backgroundColor:
                                    //           const Color.fromARGB(0, 0, 0, 0),
                                    //       // canTapOnHeader: true,
                                    //       headerBuilder:
                                    //           (BuildContext ctx, bool isExpanded) {
                                    //         print("center builder");
                                    //         return buildCenterListTile(
                                    //             context, center);
                                    //       },
                                    //       body: const DonerCardBody(),
                                    //     );
                                    //   }).toList(),
                                    // ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else if (state is SearchInitial) {
              return const SizedBox(
                height: 400,
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      'حدد المحافظة وفصيلة الدم التي تبحث عنها',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              );
            } else if (state is SearchLoading) {
              return const SizedBox(height: 400, child: SkeletonList(items: 5));
            } else if (state is SearchFailure) {
              if (kDebugMode) {
                print('state.error');
                print(state.error);
              }
              return SizedBox(
                height: 400,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 44,
                      color: ColorManager.grey,
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Text(state.error, textAlign: TextAlign.center),
                    ),
                    if (state.error.contains('إنترنت') ||
                        state.error.contains('اتصال'))
                      const Padding(
                        padding: EdgeInsets.only(top: 20.0),
                        child: Text(
                          'تحقّق من اتصالك بالإنترنت ثم حاول مرة أخرى',
                        ),
                      ),
                    const SizedBox(height: 20),
                    if (state.bloodType != null && state.stateId != null)
                      MyButton(
                        title: 'حاول مرة أخرى',
                        onPressed: () {
                          context.read<SearchBloc>().add(
                            SearchRequested(
                              bloodType: state.bloodType,
                              stateId: state.stateId,
                              districtIds: state.districtIds,
                            ),
                          );
                        },
                      ),
                  ],
                ),
              );
            } else {
              return const SizedBox(height: 400);
            }
          },
        ),
      ),
    );
  }

  Widget buildCenterListTile(
    BuildContext context,
    BloodCenter center,
    String bloodType,
  ) {
    final hasPhone = center.phone.trim().isNotEmpty;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.all(Radius.circular(20)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      center.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    if (center.neighborhood.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        center.neighborhood,
                        style: const TextStyle(color: ColorManager.grey),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (center.isFacility)
                Icon(
                  center.hasBloodBank == 'YES'
                      ? Icons.bloodtype
                      : Icons.local_hospital_outlined,
                  color: Theme.of(context).primaryColor,
                  size: 32,
                )
              else
                Column(
                  children: [
                    CircleAvatar(
                      backgroundColor: Theme.of(context).primaryColor,
                      radius: 24,
                      child: Text(
                        getCompatibleBloodAmount(
                          center: center,
                          bloodType: bloodType,
                        ),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'وحدات',
                      style: TextStyle(fontSize: 12, color: ColorManager.grey),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            center.isFacility
                ? 'اتصل بالمركز للتأكد من توفر الدم أو وجود بنك دم'
                : 'يُرجى التواصل مع المركز للتأكد من الكمية الفعلية',
            style: const TextStyle(fontSize: 13, color: ColorManager.grey),
          ),
          if (center.isFacility && center.phones.length > 1)
            for (final p in center.phones.skip(1))
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        p,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                    InkWell(
                      onTap: () => launchUrl(Uri(scheme: 'tel', path: p)),
                      child: const Padding(
                        padding: EdgeInsets.all(6),
                        child: Icon(Icons.phone, color: Colors.green, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
          if (hasPhone) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _centerActionButton(
                    color: Colors.green,
                    icon: Icons.phone,
                    scheme: 'tel',
                    phone: center.phone,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _centerActionButton(
                    color: Colors.amber,
                    icon: Icons.message,
                    scheme: 'sms',
                    phone: center.phone,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _centerActionButton({
    required Color color,
    required IconData icon,
    required String scheme,
    required String phone,
  }) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
        onTap: () => launchUrl(Uri(scheme: scheme, path: phone)),
        child: SizedBox(
          height: 48,
          child: Icon(icon, color: Colors.white, size: 28),
        ),
      ),
    );
  }

  String getCompatibleBloodAmount({
    required BloodCenter center,
    required String bloodType,
  }) {
    switch (bloodType) {
      case "A+":
        return (center.aPlus + center.aMinus + center.oPlus + center.oMinus)
            .toString();
      case "A-":
        return (center.aMinus + center.oMinus).toString();
      case "B+":
        return (center.bPlus + center.bMinus + center.oPlus + center.oMinus)
            .toString();
      case "B-":
        return (center.bMinus + center.oMinus).toString();
      case "O+":
        return (center.oPlus + center.oMinus).toString();
      case "O-":
        return (center.oMinus).toString();
      case "AB+":
        return (center.aPlus +
                center.aMinus +
                center.oPlus +
                center.oMinus +
                center.bPlus +
                center.bMinus +
                center.abPlus +
                center.abMinus)
            .toString();
      case "AB-":
        return (center.aMinus + center.oMinus + center.bMinus + center.abMinus)
            .toString();
      default:
        return (center.oMinus).toString();
    }
  }
}
