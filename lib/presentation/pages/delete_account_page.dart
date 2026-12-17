import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/navigation/app_keys.dart';
import '../../core/urls.dart';
import '../../core/utils.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../resources/color_manageer.dart';
import 'home_page.dart';
import '../widgets/forms/button_styles.dart';
import '../resources/values_manager.dart';

/// حذف الحساب من داخل التطبيق (شرط Google Play وApple لأي تطبيق فيه تسجيل دخول).
class DeleteAccountPage extends StatelessWidget {
  const DeleteAccountPage({super.key});

  Future<void> _confirm(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تأكيد حذف الحساب'),
        content: const Text(
          'سيتم حذف حسابك وجميع بياناتك نهائيًا، ولا يمكن التراجع عن ذلك. هل أنت متأكد؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: destructiveTextStyle(dialogContext),
            child: const Text('حذف نهائيًا'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(AuthDeleteAccountRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حذف الحساب')),
      backgroundColor: ColorManager.white,
      body: BlocConsumer<AuthBloc, AuthState>(
        listenWhen: (_, current) =>
            current is AuthAccountDeleted ||
            current is AuthDeleteAccountFailure,
        listener: (context, state) {
          if (state is AuthDeleteAccountFailure) {
            Utils.showFalureSnackBar(context: context, msg: state.message);
            return;
          }
          appNavigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const HomePage()),
            (_) => false,
          );
          appScaffoldMessengerKey.currentState
            ?..hideCurrentSnackBar()
            ..showSnackBar(const SnackBar(content: Text('تم حذف حسابك بنجاح')));
        },
        builder: (context, state) {
          final loading = state is AuthLoading;
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Icon(
                  Icons.delete_forever_outlined,
                  size: 64,
                  color: ColorManager.error,
                ),
                const SizedBox(height: 16),
                Text(
                  'عند حذف حسابك:',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: ColorManager.darkGrey,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '• يُحذف حسابك وكلمة المرور وملفك الشخصي وفصيلة دمك وموقعك وصورتك.\n'
                  '• تُحذف طلبات الاستغاثة التي أنشأتها وسجل تبرعاتك وإشعاراتك.\n'
                  '• لن تظهر بعد الآن في نتائج البحث عن متبرعين.\n'
                  '• يتم تسجيل خروجك من جميع الأجهزة.\n'
                  '• لا يمكن استرجاع الحساب بعد الحذف.',
                  style: TextStyle(height: 1.8),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => launchUrl(
                    Uri.parse(Urls.deleteAccountInfo),
                    mode: LaunchMode.externalApplication,
                  ),
                  child: const Text('تفاصيل ما يُحذف وما يُحتفظ به مؤقتًا'),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  style: destructiveOutlinedStyle(context).copyWith(
                    minimumSize: const WidgetStatePropertyAll(
                      Size.fromHeight(AppSize.s48),
                    ),
                  ),
                  onPressed: loading ? null : () => _confirm(context),
                  icon: loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.delete_forever),
                  label: const Text('حذف حسابي نهائيًا'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
