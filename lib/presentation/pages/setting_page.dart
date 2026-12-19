import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/files/file_url_resolver.dart';
import '../../core/utils.dart';
import '../../di.dart' as di;
import '../../domain/entities/donor.dart';
import '../blocs/profile/profile_bloc.dart';
import '../resources/color_manageer.dart';
import '../resources/strings_manager.dart';
import '../resources/values_manager.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/setting/display_image.dart';
import '../widgets/setting/email_verification_section.dart';
import '../widgets/setting/pending_email_change_list.dart';
import '../widgets/setting/profile_body.dart';
import '../widgets/setting/select_photo_options_screen.dart';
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
  File? _pickedImage;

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

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(source: source);
      if (image == null) return;
      final file = File(image.path);
      if (!mounted) return;
      setState(() => _pickedImage = file);
      Navigator.of(context).pop();
      context.read<ProfileBloc>().add(ProfileImageUploadRequested(file));
    } on Exception catch (e) {
      if (kDebugMode) {
        print(e);
      }
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _showSelectPhotoOptions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.28,
        maxChildSize: 0.4,
        minChildSize: 0.28,
        expand: false,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: SelectPhotoOptionsScreen(onTap: _pickImage),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resolver = di.gi<FileUrlResolver>();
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
          } else if (state is ProfileGetData && _pickedImage != null) {
            setState(() => _pickedImage = null);
          }
        },
        builder: (context, state) {
          if (state is ProfileGetData) _donor = state.donors;
          final donor = _donor;
          final imageUrl = donor != null && donor.image.isNotEmpty
              ? resolver.resolve(donor.image)
              : null;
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
                    GestureDetector(
                      onTap: () => _showSelectPhotoOptions(context),
                      child: DisplayImage(
                        imageFile: _pickedImage,
                        imageUrl: imageUrl,
                        onPressed: () => _showSelectPhotoOptions(context),
                      ),
                    ),
                    const SizedBox(height: AppSize.s10),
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
