import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../widgets/auth/email_verify_dialog.dart';
import 'package:flutter/material.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../core/locations/locations_loader.dart';
import '../../../core/locations/state_centers.dart';
import '../../../di.dart' as di;
import '../../../domain/usecases/profile_use_case.dart';
import '../../widgets/maps/location_map_preview.dart';
import '../../widgets/setting/profile_body.dart' show ProfileLocalData;
import 'location_picker_page.dart';

import '../../../core/notifications/visible_screen.dart';
import '../../../domain/entities/blood_request.dart';
import '../../../domain/entities/blood_types.dart';
import '../../blocs/blood_request/blood_request_bloc.dart';
import '../../blocs/blood_request/blood_request_scope.dart';
import '../../resources/color_manageer.dart';
import '../../widgets/blood_request/hospital_form.dart';
import '../../widgets/blood_request/urgency_selector.dart';
import '../../widgets/forms/my_button.dart';
import '../../widgets/locations/state_district_picker.dart';
import 'blood_request_detail_page.dart';
import '../../widgets/common/loading.dart';

class CreateBloodRequestPage extends StatelessWidget {
  const CreateBloodRequestPage({super.key});

  static const String routeName = '/blood-request/create';

  @override
  Widget build(BuildContext context) {
    return const BloodRequestScope(child: _CreateBloodRequestView());
  }
}

class _CreateBloodRequestView extends StatefulWidget {
  const _CreateBloodRequestView();

  @override
  State<_CreateBloodRequestView> createState() =>
      _CreateBloodRequestViewState();
}

class _CreateBloodRequestViewState extends State<_CreateBloodRequestView> {
  final _formKey = GlobalKey<FormState>();
  final _hospitalController = TextEditingController();
  final _patientController = TextEditingController();

  String? _bloodType;
  String? _urgency = 'NORMAL';
  bool _sharePhone = true;
  bool _urgencyMissing = false;
  int? _stateId;
  int? _districtId;
  double? _lat;
  double? _lon;
  bool _locating = false;
  bool _phoneHiddenInProfile = false;
  String _placeName = '';
  StateCenters? _centers;
  Key _pickerKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    VisibleScreen.enterCreate();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
      _autoLocate();
    });
    StateCenters.load().then((c) {
      if (mounted) setState(() => _centers = c);
    });
  }

  @override
  void dispose() {
    VisibleScreen.leaveCreate();
    _hospitalController.dispose();
    _patientController.dispose();
    super.dispose();
  }

  /// Fills the governorate and district from the donor's profile, and starts
  /// the phone switch off when the donor hid the number there.
  Future<void> _loadProfile() async {
    if (!di.gi.isRegistered<ProfileUseCase>()) return;
    final result = await di.gi<ProfileUseCase>().call();
    if (!mounted) return;
    result.fold((_) {}, (donor) {
      setState(() {
        if (_stateId == null && _districtId == null) {
          _stateId = ProfileLocalData.parseId(donor.state);
          _districtId = ProfileLocalData.parseId(donor.district);
          // Rebuilds the pickers with the profile's values.
          _pickerKey = UniqueKey();
        }
        if (donor.isShownPhone == '0') {
          _phoneHiddenInProfile = true;
          _sharePhone = false;
        }
      });
      _refreshPlaceName();
    });
  }

  /// "District, Governorate" for the card, from the cached locations.
  Future<void> _refreshPlaceName() async {
    final stateId = _stateId;
    if (stateId == null) {
      if (_placeName.isNotEmpty) setState(() => _placeName = '');
      return;
    }
    final loader = di.gi<LocationsLoader>();
    try {
      final states = await loader.loadStates();
      final districts = await loader.loadDistricts(stateId);
      final state = states.where((s) => s.stateId == stateId).firstOrNull;
      final district = districts
          .where((d) => d.districtId == _districtId)
          .firstOrNull;
      if (!mounted || stateId != _stateId) return;
      setState(() {
        _placeName = [
          if (district != null) district.nameAr,
          if (state != null) state.nameAr,
        ].join('، ');
      });
    } catch (_) {}
  }

  /// On opening: when the permission is already given, take the position
  /// silently. When it was never asked, explain once and ask. Without it the
  /// user picks the place on the map; sending is never blocked.
  Future<void> _autoLocate() async {
    setState(() => _locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        final agree = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('موقع المريض'),
            content: const Text(
              'نحتاج موقعك الحالي لنصل بالطلب إلى المتبرعين القريبين. '
              'يمكنك رفض ذلك وتحديد المكان من الخريطة.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('ليس الآن'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('متابعة'),
              ),
            ],
          ),
        );
        if (agree != true) return;
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (!mounted) return;
      setState(() {
        _lat ??= position.latitude;
        _lon ??= position.longitude;
      });
    } catch (_) {
      // The map picker is still there.
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _pickOnMap() async {
    final LatLng start;
    if (_lat != null && _lon != null) {
      start = LatLng(_lat!, _lon!);
    } else {
      start = _centers?.of(_stateId) ?? StateCenters.yemen;
    }
    final picked = await Navigator.push<LatLng>(
      context,
      MaterialPageRoute<LatLng>(
        builder: (_) => LocationPickerPage(
          start: start,
          zoom: _lat != null ? 15 : (_stateId != null ? 9 : 5.5),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _lat = picked.latitude;
      _lon = picked.longitude;
    });
  }

  void _submit() {
    final valid = _formKey.currentState!.validate();
    setState(() => _urgencyMissing = _urgency == null);
    if (!valid || _urgency == null) return;
    if (_bloodType == null) {
      Fluttertoast.showToast(msg: 'اختر فصيلة الدم');
      return;
    }
    if (_districtId == null) {
      Fluttertoast.showToast(msg: 'اختر المحافظة والمديرية');
      return;
    }
    if (_lat == null || _lon == null || _lat == 0 || _lon == 0) {
      Fluttertoast.showToast(msg: 'حدّد الموقع على الخريطة أولًا');
      _pickOnMap();
      return;
    }
    context.read<BloodRequestBloc>().add(
      BloodRequestCreateSubmitted(
        BloodRequestCreateParams(
          bloodType: _bloodType!,
          locationId: _districtId!,
          hospitalName: _hospitalController.text.trim(),
          lat: _lat!,
          lon: _lon!,
          patientName: _patientController.text.trim().isEmpty
              ? null
              : _patientController.text.trim(),
          urgency: _urgency!,
          sharePhone: _sharePhone,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        title: const Text('طلب استغاثة'),
        backgroundColor: ColorManager.primaryBg,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: ColorManager.primaryBg,
        ),
      ),
      body: BlocConsumer<BloodRequestBloc, BloodRequestState>(
        listener: (context, state) {
          if (state is BloodRequestSuccess && state.createdId != null) {
            Navigator.pushReplacement<void, void>(
              context,
              MaterialPageRoute<void>(
                builder: (_) =>
                    BloodRequestDetailPage(requestId: state.createdId!),
              ),
            );
          }
          if (state is BloodRequestFailure) {
            Fluttertoast.showToast(msg: state.message);
            if (state.needsEmailVerification) {
              final auth = context.read<AuthBloc>().state;
              showEmailVerifyDialog(
                context,
                email: auth is AuthAuthenticated ? auth.session.email : null,
              );
            }
          }
        },
        builder: (context, state) {
          final loading = state is BloodRequestLoading;
          return Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<String>(
                        // Items grow with the text size instead of clipping it.
                        itemHeight: null,
                        borderRadius: kDropdownRadius,
                        elevation: 3,
                        menuMaxHeight: 320,
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        // ignore: deprecated_member_use
                        value: _bloodType,
                        decoration: const InputDecoration(
                          labelText: 'فصيلة الدم المطلوبة *',
                          border: OutlineInputBorder(),
                        ),
                        items: BloodTypes.bloodTypes
                            .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)),
                            )
                            .toList(growable: false),
                        onChanged: loading
                            ? null
                            : (v) => setState(() => _bloodType = v),
                        validator: (v) => v == null ? 'اختر الفصيلة' : null,
                      ),
                      const SizedBox(height: 16),
                      StateDistrictPicker(
                        key: _pickerKey,
                        initialStateId: _stateId,
                        initialDistrictId: _districtId,
                        onStateChanged: (id) {
                          setState(() => _stateId = id);
                          _refreshPlaceName();
                        },
                        onDistrictChanged: (id) {
                          setState(() => _districtId = id);
                          _refreshPlaceName();
                        },
                      ),
                      const SizedBox(height: 16),
                      HospitalFormFields(
                        hospitalController: _hospitalController,
                        patientController: _patientController,
                      ),
                      const SizedBox(height: 16),
                      UrgencySelector(
                        value: _urgency,
                        errorText: _urgencyMissing && _urgency == null
                            ? 'اختر نوع الطلب'
                            : null,
                        onChanged: loading
                            ? (_) {}
                            : (v) => setState(() {
                                _urgency = v;
                                _urgencyMissing = false;
                              }),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('أظهر رقمي لمن يصله الطلب ليتصل بي'),
                        subtitle: _phoneHiddenInProfile
                            ? const Text(
                                'أخفيت رقمك في ملفك الشخصي. اختيارك هنا هو الذي يسري على هذا الطلب.',
                              )
                            : null,
                        value: _sharePhone,
                        onChanged: loading
                            ? null
                            : (v) => setState(() => _sharePhone = v),
                      ),
                      const SizedBox(height: 16),
                      _LocationCard(
                        lat: _lat,
                        lon: _lon,
                        fallback: _centers?.of(_stateId) ?? StateCenters.yemen,
                        placeName: _placeName,
                        locating: _locating,
                        onPick: loading ? null : _pickOnMap,
                      ),
                      const SizedBox(height: 24),
                      MyButton(
                        title: 'إرسال طلب الاستغاثة',
                        onPressed: loading ? () {} : _submit,
                      ),
                    ],
                  ),
                ),
              ),
              if (loading)
                const Positioned.fill(
                  child: AbsorbPointer(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Where the patient is: a small map and the names of the chosen district and
/// governorate, never the numbers.
class _LocationCard extends StatelessWidget {
  const _LocationCard({
    required this.lat,
    required this.lon,
    required this.fallback,
    required this.placeName,
    required this.locating,
    required this.onPick,
  });

  final double? lat;
  final double? lon;
  final LatLng fallback;
  final String placeName;
  final bool locating;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    final known = lat != null && lon != null;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('الموقع *', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (known)
              LocationMapPreview(at: LatLng(lat!, lon!))
            else
              Container(
                height: 100,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: ColorManager.grey1,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: locating
                    ? const InlineSpinner(size: 24)
                    : const Text('لم يُحدَّد الموقع بعد'),
              ),
            if (placeName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(placeName),
              ),
            const SizedBox(height: 8),
            MyButton(
              title: known ? 'تعديل من الخريطة' : 'تحديد من الخريطة',
              variant: MyButtonVariant.secondary,
              icon: Icons.map_outlined,
              onPressed: onPick ?? () {},
            ),
          ],
        ),
      ),
    );
  }
}
