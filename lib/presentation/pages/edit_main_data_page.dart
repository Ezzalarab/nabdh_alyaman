// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/utils.dart';
import '../../core/phone.dart';
import '../../domain/entities/blood_types.dart';
import '../../domain/entities/donor.dart';
import '../../presentation/blocs/profile/profile_bloc.dart';
import '../../presentation/resources/color_manageer.dart';
import '../../presentation/resources/strings_manager.dart';
import '../../presentation/resources/values_manager.dart';
import '../../presentation/widgets/setting/profile_body.dart';
import '../widgets/common/error_retry_view.dart';
import '../widgets/forms/my_button.dart';
import '../widgets/forms/my_dropdown_button_form_field.dart';
import '../widgets/forms/my_text_form_field.dart';
import '../widgets/locations/state_district_picker.dart';
import '../widgets/setting/phone_edit_section.dart';
import '../widgets/common/loading.dart';

class EditMainDataPage extends StatefulWidget {
  const EditMainDataPage({super.key});
  static const String routeName = "edit_main_data";

  @override
  State<EditMainDataPage> createState() => _EditMainDataPageState();
}

class _EditMainDataPageState extends State<EditMainDataPage> {
  final GlobalKey<FormState> _formState = GlobalKey<FormState>();
  final GlobalKey<FormState> _formStatePhone = GlobalKey<FormState>();
  final GlobalKey<FormState> _formStateBloodType = GlobalKey<FormState>();
  String? bloodType;

  /// Form data, filled once from the loaded donor. Rebuilding it on every
  /// build reset the user's choices (blood type, state, district).
  ProfileLocalData? profileLocalData;

  /// Latest loaded donor, for the phone number (saved on its own, with a code).
  Donor? _donor;

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    var initial = DateTime.tryParse(profileLocalData!.date ?? '') ?? now;
    if (initial.isAfter(now)) initial = now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked == null || !mounted) return;
    setState(() => profileLocalData!.date = Utils.formatOnlyDate(picked));
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileBloc>().add(ProfileLoadRequested());
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.profileEditMainDataPageTitle),
      ),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<ProfileBloc, ProfileState>(
        listener: (context, state) {
          if (ModalRoute.of(context)?.isCurrent != true) return;
          if (state is ProfileSuccess) {
            Utils.showSnackBar(
              context: context,
              msg: AppStrings.profileSuccesMess,
              color: ColorManager.success,
            );
            Navigator.of(context).maybePop();
          } else if (state is ProfileFailure && profileLocalData != null) {
            Utils.showSnackBar(
              context: context,
              msg: state.error,
              color: ColorManager.error,
            );
          }
        },
        buildWhen: (previous, current) => current is! ProfileSuccess,
        builder: (context, state) {
          if (state is ProfileGetData) _donor = state.donors;
          if (state is ProfileGetData && profileLocalData == null) {
            final donor = state.donors;
            profileLocalData = ProfileLocalData(
              name: donor.name,
              bloodType: donor.bloodType,
              date: donor.brithDate,
              stateId: ProfileLocalData.parseId(donor.state),
              districtId: ProfileLocalData.parseId(donor.district),
              locationId: ProfileLocalData.parseId(donor.neighborhood),
              gender: donor.gender.isEmpty ? null : donor.gender,
              areaText: donor.areaText,
              secondaryPhone:
                  yemenLocalPhone(donor.secondaryPhone) ?? donor.secondaryPhone,
              neighborhood: ProfileLocalData.parseId(donor.neighborhood) == null
                  ? donor.neighborhood
                  : null,
            );
            bloodType = profileLocalData!.bloodType;
          }
          if (profileLocalData == null) {
            if (state is ProfileFailure) {
              return ErrorRetryView(
                message: state.error,
                onRetry: () =>
                    context.read<ProfileBloc>().add(ProfileLoadRequested()),
              );
            }
            return const SkeletonList();
          }
          return BusyOverlay(
            busy: state is ProfileLoading || state is ProfileLoadingBeforFetch,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppPadding.p20),
              // Not a lazy list: the forms must still be there at Save.
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppPadding.p10,
                        vertical: AppPadding.p10,
                      ),
                      child: Text(
                        AppStrings.editMainDataTextName,
                        style: TextStyle(color: ColorManager.black),
                      ),
                    ),
                    Form(
                      key: _formState,
                      child: MyTextFormField(
                        blurrBorderColor: ColorManager.lightGrey,
                        focusBorderColor: ColorManager.lightSecondary,
                        fillColor: ColorManager.white,
                        initialValue: profileLocalData!.name,
                        validator: (value) {
                          if (value!.length < 2) {
                            return AppStrings.editMainDataTextNameValidator;
                          }
                          return null;
                        },
                        onSave: ((newValue) {
                          profileLocalData!.name = newValue;
                        }),
                      ),
                    ),
                    const SizedBox(height: AppSize.s14),
                    if (_donor case final donor?)
                      PhoneEditSection(donor: donor),
                    Form(
                      key: _formStatePhone,
                      child: TextFormField(
                        key: const Key('profile_second_phone'),
                        initialValue: profileLocalData!.secondaryPhone,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        autovalidateMode: AutovalidateMode.onUserInteraction,
                        decoration: const InputDecoration(
                          labelText: 'رقم هاتف آخر (اختياري)',
                          helperText: 'يظهر للباحثين مع رقمك الأساسي',
                          prefixIcon: Icon(Icons.phone_forwarded_outlined),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return null;
                          final typed = yemenLocalPhone(v);
                          if (typed == null) {
                            return 'أدخل رقماً يمنياً صحيحاً (مثل 771234567)';
                          }
                          if (typed == yemenLocalPhone(_donor?.phone ?? '')) {
                            return 'يجب أن يختلف عن رقمك الأساسي';
                          }
                          return null;
                        },
                        onChanged: (v) => profileLocalData!.secondaryPhone = v,
                      ),
                    ),
                    const SizedBox(height: AppSize.s14),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppPadding.p10,
                        vertical: AppPadding.p10,
                      ),
                      child: Text(
                        AppStrings.profileBloodTypeTitle,
                        style: TextStyle(color: ColorManager.black),
                      ),
                    ),
                    MyDropdownButtonFormField(
                      hint: AppStrings.profileBloodTypeHint,
                      style: Theme.of(context).textTheme.bodyLarge,
                      validator: (value) {
                        return (value == null)
                            ? AppStrings.profileValidatorCheckBloodType
                            : null;
                      },
                      value: bloodType,
                      items: BloodTypes.bloodTypes,
                      blurrBorderColor: ColorManager.lightGrey,
                      focusBorderColor: ColorManager.lightSecondary,
                      fillColor: ColorManager.white,
                      icon: const Icon(Icons.bloodtype_outlined),
                      onChange: (value) => setState(() {
                        bloodType = value;
                        profileLocalData!.bloodType = bloodType;
                      }),
                    ),
                    const SizedBox(height: AppSize.s14),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppPadding.p10,
                        vertical: AppPadding.p10,
                      ),
                      child: Text(
                        AppStrings.profileAdressTitle,
                        style: TextStyle(color: ColorManager.black),
                      ),
                    ),
                    Form(
                      key: _formStateBloodType,
                      child: Column(
                        children: [
                          StateDistrictPicker(
                            initialStateId: profileLocalData!.stateId,
                            initialDistrictId: profileLocalData!.districtId,
                            onStateChanged: (id) {
                              profileLocalData!.stateId = id;
                            },
                            onDistrictChanged: (id) {
                              profileLocalData!.districtId = id;
                              // Same as sign-up: the location is the district.
                              profileLocalData!.locationId = id;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSize.s14),
                    MyTextFormField(
                      key: const Key('profile_area'),
                      hint: 'المنطقة أو الحي (تظهر في بطاقتك)',
                      initialValue: profileLocalData!.areaText,
                      blurrBorderColor: ColorManager.lightGrey,
                      focusBorderColor: ColorManager.lightSecondary,
                      fillColor: ColorManager.white,
                      icon: const Icon(Icons.place_outlined),
                      onChange: (v) => profileLocalData!.areaText = v,
                    ),
                    const SizedBox(height: AppSize.s14),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppPadding.p10,
                        vertical: AppPadding.p10,
                      ),
                      child: Text(
                        AppStrings.profileDataBrithday,
                        style: TextStyle(color: ColorManager.black),
                      ),
                    ),
                    MyTextFormField(
                      key: ValueKey(profileLocalData!.date),
                      hint: AppStrings.profileDataBrithday,
                      initialValue: profileLocalData!.date,
                      suffixIcon: true,
                      icon: const Icon(
                        Icons.calendar_month,
                        color: ColorManager.grey,
                      ),
                      readOnly: true,
                      onTap: _pickBirthDate,
                    ),
                    const SizedBox(height: AppSize.s14),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: AppPadding.p10,
                        vertical: AppPadding.p10,
                      ),
                      child: Text(
                        'الجنس',
                        style: TextStyle(color: ColorManager.black),
                      ),
                    ),
                    DropdownButtonFormField<String>(
                      // Items grow with the text size instead of clipping it.
                      itemHeight: null,
                      key: const Key('profile_gender'),
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      initialValue: profileLocalData!.gender,
                      hint: const Text('اختر الجنس'),
                      items: const [
                        DropdownMenuItem(value: 'MALE', child: Text('ذكر')),
                        DropdownMenuItem(value: 'FEMALE', child: Text('أنثى')),
                      ],
                      onChanged: (v) =>
                          setState(() => profileLocalData!.gender = v),
                    ),
                    const SizedBox(height: AppSize.s30),
                    MyButton(
                      title: AppStrings.profileButtonSave,
                      onPressed: (() {
                        if (_formState.currentState!.validate() &&
                            _formStateBloodType.currentState!.validate() &&
                            _formStatePhone.currentState!.validate()) {
                          _formState.currentState!.save();
                          _formStateBloodType.currentState!.save();
                          profileLocalData!.bloodType =
                              bloodType ?? profileLocalData!.bloodType;
                          if (profileLocalData!.stateId == null ||
                              profileLocalData!.districtId == null) {
                            Utils.showSnackBar(
                              context: context,
                              msg: 'يُرجى اختيار المحافظة والمديرية',
                              color: ColorManager.error,
                            );
                            return;
                          }
                          context.read<ProfileBloc>().add(
                            ProfileBasicDataUpdateSubmitted(profileLocalData!),
                          );
                        }
                      }),
                    ),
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
