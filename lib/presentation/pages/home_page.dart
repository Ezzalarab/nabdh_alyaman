import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/datasources/local/preferences_local_datasource.dart';
import '../../core/notifications/fcm_service.dart';
import '../../core/notifications/notification_router.dart';
import '../../core/update.dart';
import '../../core/urls.dart';
import '../../di.dart' as di;
import '../blocs/app_config/app_config_bloc.dart';
import '../cubit/unread_count_cubit.dart';
import '../widgets/notifications/push_permission_gate.dart';
import '../resources/color_manageer.dart';
import '../resources/values_manager.dart';
import '../widgets/home/events_cards.dart';
import '../widgets/home/home_carousel/home_carousel.dart';
import '../widgets/home/home_drawer/home_drawer.dart';
import '../widgets/home/home_info.dart';
import '../widgets/home/home_welcome.dart';
import 'introduction_page.dart';
import 'notfication_page.dart';
import 'search_page.dart';
import 'sign_in_page.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  static const String routeName = '/home';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final AppUpdateDialog _updateDialog = AppUpdateDialog();

  final NotificationRouter _notificationRouter = NotificationRouter();

  bool _onboardingChecked = false;
  bool _showIntro = true;

  @override
  void initState() {
    super.initState();
    context.read<AppConfigBloc>().add(AppVersionCheckRequested());
    _openLaunchNotification();
    _loadOnboarding();
  }

  Future<void> _loadOnboarding() async {
    final done = await di.gi<PreferencesLocalDataSource>().isOnboardingDone();
    if (!mounted) return;
    setState(() {
      _showIntro = !done;
      _onboardingChecked = true;
    });
  }

  /// The notification that launched the app; FCM hands it out only once.
  /// Later messages are handled app-wide by [PushMessageListener].
  void _openLaunchNotification() {
    di.gi<FcmService>().initialMessage().then((message) {
      if (message == null || !mounted) return;
      _notificationRouter.handleData(context, message.data);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_onboardingChecked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return BlocListener<AppConfigBloc, AppConfigState>(
      listener: (context, state) {
        if (state is AppUpdateRequired) {
          _updateDialog.showIfNeeded(context, state.policy);
        }
      },
      child: _showIntro
          ? const IntroductionPage()
          : PushPermissionGate(child: Scaffold(
              backgroundColor: ColorManager.primaryBg,
              appBar: AppBar(
                centerTitle: true,
                elevation: AppSize.s0,
                backgroundColor: ColorManager.primaryBg,
                surfaceTintColor: Colors.transparent,
                systemOverlayStyle: const SystemUiOverlayStyle(
                  statusBarColor: ColorManager.primaryBg,
                ),
                leadingWidth: 90,
                actions: [
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, auth) {
                      final authed = auth is AuthAuthenticated;
                      return IconButton(
                        onPressed: () {
                          if (!authed) {
                            Navigator.push<void>(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => const SignInPage(),
                              ),
                            );
                            return;
                          }
                          final unread = context.read<UnreadCountCubit>();
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const NotificationPage(),
                            ),
                          ).then((_) => unread.refresh());
                        },
                        icon: BlocBuilder<UnreadCountCubit, int>(
                          builder: (context, count) => Badge(
                            isLabelVisible: authed && count > 0,
                            label: Text(count > 99 ? '99+' : '$count'),
                            child: const Icon(Icons.notifications_outlined),
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    onPressed: () async {
                      const appUrl = Urls.googleStoreAppLink;
                      const message =
                          'مع تطبيق «نبض اليمن» قد تكون سببًا في إنقاذ حياة\n\n$appUrl';
                      await SharePlus.instance.share(ShareParams(text: message));
                    },
                    icon: const Icon(Icons.share),
                  ),
                  const SizedBox(width: 20),
                ],
              ),
              body: const SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HomeWelcome(),
                    HomeCarousel(),
                    SizedBox(height: AppSize.s10),
                    HomeInfo(),
                    EventsCards(),
                    SizedBox(height: 96),
                  ],
                ),
              ),
              drawer: const HomeDrower(),
              floatingActionButton: FloatingActionButton(
                backgroundColor: ColorManager.primary,
                onPressed: () {
                  Navigator.push<void>(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const SearchPage()),
                  );
                },
                child: const Icon(Icons.search_rounded),
              ),
            )),
    );
  }
}
