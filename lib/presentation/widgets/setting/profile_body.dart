import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils.dart';
import '../../../domain/entities/donor.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../pages/edit_main_data_page.dart';
import '../../resources/color_manageer.dart';
import '../../resources/strings_manager.dart';
import '../../resources/style.dart';
import '../../resources/values_manager.dart';
import '../forms/my_button.dart';
import '../forms/my_switchlist_tile.dart';
import '../forms/my_text_form_field.dart';

class ProfileBody extends StatefulWidget {
  const ProfileBody({super.key, required this.donor});
  final Donor? donor;
  @override
  State<ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<ProfileBody> {
  DateTime? newDate;
  String? selectedGender;
  ProfileLocalData? profileLocalData;
  final TextEditingController _dateController = TextEditingController();

  Future<String> showDateTimePicker(BuildContext context) async {
    final now = DateTime.now();
    var initDateTime = DateTime.tryParse(profileLocalData!.date ?? "") ?? now;
    if (initDateTime.isAfter(now)) initDateTime = now;
    newDate = await showDatePicker(
      context: context,
      initialDate: initDateTime,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (newDate == null) return AppStrings.profileNullValue;
    return Utils.formatOnlyDate(newDate!);
  }

  @override
  void dispose() {
    _dateController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.donor == null) {}
    fillProfileLocalData();
  }

  void fillProfileLocalData() {
    profileLocalData = ProfileLocalData(
      date: widget.donor!.brithDate,
      isShown: widget.donor!.isShown,
      isGpsOn: widget.donor!.isGpsOn,
      isShownPhone: widget.donor!.isShownPhone,
    );
    _dateController.text = profileLocalData!.date ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const SizedBox(height: 10),
          const EditBasicData(),
          valueListenableBuilder(widget.donor!),
        ],
      ),
    );
  }

  Column valueListenableBuilder(Donor donor) {
    return Column(
      children: [
        MySwitchListTile(
          title: AppStrings.profileSwitchSubTitle1,
          subTitle: "",
          style: Theme.of(
            context,
          ).textTheme.bodyLarge!.copyWith(fontSize: AppSize.s16),
          onChange: (val) {
            setState(() {
              profileLocalData!.isShown = val == true ? "1" : "0";
            });
          },
          onchangValue: (profileLocalData!.isShown == "1") ? true : false,
        ),
        // MySwitchListTile(
        //   title: AppStrings.profileSwitchListTile2,
        //   subTitle: AppStrings.profileSwitchSubTitle2,
        //   onChange: (val) {
        //     setState(() {
        //       profileLocalData!.isShownPhone = val == true ? "1" : "0";
        //     });
        //   },
        //   onchangValue: (profileLocalData!.isShownPhone == "1") ? true : false,
        // ),
        MySwitchListTile(
          title: AppStrings.profileSwitchSubTitle3,
          subTitle: "",
          style: Theme.of(
            context,
          ).textTheme.bodyLarge!.copyWith(fontSize: AppSize.s16),
          onChange: (val) {
            setState(() {
              profileLocalData!.isGpsOn = val == true ? "1" : "0";
            });
          },
          onchangValue: (profileLocalData!.isGpsOn == "1") ? true : false,
        ),
        const SizedBox(height: AppSize.s24),
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p30,
            vertical: AppPadding.p10,
          ),
          child: Column(
            children: [
              MyTextFormField(
                hint: AppStrings.profileDataBrithday,
                controller: _dateController,
                hintStyle: Theme.of(context).textTheme.bodyLarge!,
                suffixIcon: true,
                blurrBorderColor: ColorManager.grey,
                focusBorderColor: eSecondColor,
                icon: const Icon(Icons.calendar_month, color: eSecondColor),
                readOnly: true,
                onTap: () {
                  showDateTimePicker(context).then((value) {
                    if (value != "" && mounted) {
                      setState(() {
                        profileLocalData!.date = value;
                        _dateController.text = value;
                      });
                    }
                  });
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 50),
        MyButton(
          title: AppStrings.profileButtonSave,
          color: ColorManager.secondary,
          titleStyle: Theme.of(context).textTheme.titleLarge,
          minWidth: MediaQuery.of(context).size.width * 0.85,
          onPressed: (() {
            if (profileLocalData != null) {
              context.read<ProfileBloc>().add(
                ProfileSectionOneUpdateSubmitted(profileLocalData!),
              );
            } else {
              Utils.showSnackBar(
                context: context,
                msg: AppStrings.profileSuccesMess,
                color: ColorManager.success,
              );
            }
          }),
        ),
        const SizedBox(height: 50),
      ],
    );
  }
}

class EditBasicData extends StatelessWidget {
  const EditBasicData({super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      trailing: IconButton(
        onPressed: () {},
        icon: const Icon(Icons.keyboard_arrow_left, size: AppSize.s30),
      ),
      title: Text(
        AppStrings.profileEditMainDataPageTitle,
        style: Theme.of(context).textTheme.bodyLarge,
      ),
      onTap: () {
        // di.initProfile();
        context.read<ProfileBloc>().add(ProfileLoadRequested());
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (BuildContext context) => const EditMainDataPage(),
          ),
        );
      },
    );
  }
}

class ProfileLocalData {
  String? isShown;
  String? date;
  String? isGpsOn;
  String? isShownPhone;
  String? name;
  String? bloodType;
  String? neighborhood;
  int? stateId;
  int? districtId;
  int? locationId;

  ProfileLocalData({
    this.name,
    this.bloodType,
    this.neighborhood,
    this.stateId,
    this.districtId,
    this.locationId,
    this.isShown,
    this.date,
    this.isGpsOn,
    this.isShownPhone,
  });

  static int? parseId(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return int.tryParse(raw.trim());
  }
}
