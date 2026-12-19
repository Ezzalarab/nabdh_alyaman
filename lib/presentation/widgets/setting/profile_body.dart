import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/notifications/fcm_service.dart';
import '../../../core/utils.dart';
import '../../../di.dart' as di;
import '../../../domain/entities/donor.dart';
import '../../blocs/profile/profile_bloc.dart';
import '../../pages/edit_main_data_page.dart';
import '../../pages/notification_settings_page.dart';
import '../../resources/color_manageer.dart';
import '../../resources/strings_manager.dart';
import '../common/app_list_tile.dart';

/// Basic data, notifications and the visibility switches. Every switch is
/// saved the moment it is flipped, and goes back if the save fails.
class ProfileBody extends StatefulWidget {
  const ProfileBody({super.key, required this.donor});
  final Donor donor;

  @override
  State<ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<ProfileBody> {
  /// Values shown while a save is on its way.
  final Map<String, bool> _pending = {};

  bool _value(String field, String stored) => _pending[field] ?? stored == '1';

  bool get _shown => _value('isShown', widget.donor.isShown);
  bool get _phoneShown => _value('isPhoneShown', widget.donor.isShownPhone);
  bool get _gpsOn => _value('isGpsOn', widget.donor.isGpsOn);

  Future<void> _change(String field, bool value) async {
    if (field == 'isShown' && !value && !await _confirmHide()) return;
    if (!mounted) return;
    setState(() => _pending[field] = value);
    context.read<ProfileBloc>().add(ProfileSettingsChanged({field: value}));
  }

  Future<bool> _confirmHide() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إيقاف الظهور؟'),
        content: const Text(
          'لن يجدك الباحثون في قائمة المتبرعين، وسيعود ظهورك تلقائياً بعد 6 أشهر. '
          'يمكنك تشغيله في أي وقت.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إيقاف الظهور'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final autoShowAt = widget.donor.autoShowAt;
    return BlocListener<ProfileBloc, ProfileState>(
      // The reply (new data, or a failure) ends every pending value: what is
      // shown is then what the server has.
      listener: (context, state) {
        if (state is ProfileGetData || state is ProfileFailure) {
          if (_pending.isNotEmpty) setState(_pending.clear);
        }
      },
      child: Column(
        children: [
          AppListTile(
            icon: Icons.edit_outlined,
            title: AppStrings.profileEditMainDataPageTitle,
            onTap: () {
              context.read<ProfileBloc>().add(ProfileLoadRequested());
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EditMainDataPage(),
                ),
              );
            },
          ),
          AppListTile(
            icon: Icons.notifications_outlined,
            title: 'الإشعارات',
            onTap: () => Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const NotificationSettingsPage(),
              ),
            ),
          ),
          AppListSection(
            title: 'الظهور',
            children: [
              _SwitchTile(
                title: AppStrings.profileSwitchSubTitle1,
                subtitle: !_shown && autoShowAt != null
                    ? 'سيعود ظهورك تلقائياً في ${Utils.formatOnlyDate(autoShowAt)}'
                    : null,
                value: _shown,
                saving: _pending.containsKey('isShown'),
                onChanged: (v) => _change('isShown', v),
              ),
              _SwitchTile(
                title: 'إظهار رقم هاتفي للباحثين',
                subtitle: _phoneShown
                    ? null
                    : 'لن يظهر رقمك في البحث، وتصلك طلبات الاستغاثة إشعاراتٍ في التطبيق',
                value: _phoneShown,
                saving: _pending.containsKey('isPhoneShown'),
                // Nothing to show while the donor is hidden altogether.
                onChanged: _shown ? (v) => _change('isPhoneShown', v) : null,
              ),
              if (!_phoneShown) const _UnreachableWarning(),
              _SwitchTile(
                title: AppStrings.profileSwitchSubTitle3,
                value: _gpsOn,
                saving: _pending.containsKey('isGpsOn'),
                onChanged: (v) => _change('isGpsOn', v),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    this.subtitle,
    required this.value,
    required this.saving,
    required this.onChanged,
  });

  final String title;
  final String? subtitle;
  final bool value;
  final bool saving;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      value: value,
      // Held while the save is on its way, so two taps cannot cross.
      onChanged: saving ? null : onChanged,
      secondary: saving
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : null,
    );
  }
}

/// With the number hidden and the phone's notifications off, nobody can reach
/// the donor.
class _UnreachableWarning extends StatelessWidget {
  const _UnreachableWarning();

  @override
  Widget build(BuildContext context) {
    if (!di.gi.isRegistered<FcmService>()) return const SizedBox.shrink();
    return FutureBuilder<bool>(
      future: di.gi<FcmService>().needsPermission(),
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return const ListTile(
          leading: Icon(Icons.warning_amber_rounded, color: ColorManager.error),
          title: Text('لن يستطيع أحد الوصول إليك'),
          subtitle: Text(
            'رقمك مخفي وإشعارات الهاتف موقوفة. فعّل الإشعارات من إعدادات الهاتف.',
          ),
        );
      },
    );
  }
}

class ProfileLocalData {
  String? date;
  String? name;
  String? bloodType;
  String? neighborhood;
  String? gender;
  String? areaText;

  /// Empty clears the saved number; null leaves it.
  String? secondaryPhone;
  int? stateId;
  int? districtId;
  int? locationId;

  ProfileLocalData({
    this.name,
    this.bloodType,
    this.neighborhood,
    this.gender,
    this.areaText,
    this.secondaryPhone,
    this.stateId,
    this.districtId,
    this.locationId,
    this.date,
  });

  static int? parseId(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    return int.tryParse(raw.trim());
  }
}
