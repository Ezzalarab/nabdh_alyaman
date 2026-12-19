import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils.dart';
import '../../domain/entities/donor.dart';
import '../blocs/profile/profile_bloc.dart';
import '../resources/color_manageer.dart';
import '../resources/strings_manager.dart';
import '../resources/values_manager.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/setting/email_verification_section.dart';
import '../widgets/setting/pending_email_change_list.dart';
import '../widgets/setting/profile_body.dart';
import 'delete_account_page.dart';
import '../widgets/common/app_list_tile.dart';
import '../widgets/common/loading.dart';

class SettingPage extends StatefulWidget {
  static const String routeName = "setting";
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  /// Last donor data shown, kept on screen when a save or reload fails.
  Donor? _donor;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<ProfileBloc>();
    // What was loaded before stays on screen while it is refreshed.
    _donor = bloc.lastDonor;
    bloc.add(ProfileLoadRequested());
  }

  Future<void> _refresh() async {
    final bloc = context.read<ProfileBloc>();
    final done = bloc.stream.firstWhere(
      (s) => s is ProfileGetData || s is ProfileFailure,
      orElse: () => bloc.state,
    );
    bloc.add(ProfileLoadRequested());
    await done;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profileAppBarTitle),
        elevation: 0,
      ),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          // The edit page above shares this bloc and shows its own messages.
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is ProfileFailure) {
            Utils.showSnackBar(
              context: context,
              msg: state.error,
              color: ColorManager.error,
            );
          } else if (state is ProfileSuccess) {
            Utils.showSnackBar(
              context: context,
              msg: AppStrings.profileSuccesMess,
              color: ColorManager.success,
            );
          }
        },
        builder: (context, state) {
          if (state is ProfileGetData) _donor = state.donors;
          final donor = _donor;
          // A refresh leaves the page usable; only an upload or a save of the
          // whole profile holds it.
          return BusyOverlay(
            busy:
                state is ProfileLoading ||
                (state is ProfileLoadingBeforFetch && donor != null),
            blocking: state is ProfileLoading,
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(bottom: AppPadding.p10),
                    ),
                    if (donor != null) ...[
                      EmailVerificationSection(donor: donor),
                      const PendingEmailChangeList(),
                      ProfileBody(donor: donor),
                    ] else if (state is ProfileFailure)
                      ErrorRetryView(
                        message: state.error,
                        onRetry: () => context.read<ProfileBloc>().add(
                          ProfileLoadRequested(),
                        ),
                      )
                    else
                      const SkeletonList(items: 4),
                    AppListSection(
                      title: 'الحساب',
                      children: [
                        AppListTile(
                          icon: Icons.person_remove_outlined,
                          title: 'حذف الحساب',
                          destructive: true,
                          onTap: () => Navigator.push<void>(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const DeleteAccountPage(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSize.s20),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
