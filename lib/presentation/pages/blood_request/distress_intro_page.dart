import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/auth/auth_state.dart';
import '../../resources/color_manageer.dart';
import '../../../di.dart' as di;
import '../../../domain/usecases/blood_request_use_case.dart';
import '../sign_in_page.dart';
import 'my_distress_requests_page.dart';
import 'create_blood_request_page.dart';

const _introSeenKey = 'distress_intro_seen_v1';

/// Explains what a distress call is, asks for sign-in when needed, then opens
/// the create form. Use this instead of pushing the form directly.
Future<void> startDistressFlow(BuildContext context) async {
  // A signed-in user who already has requests sees them first: only one can
  // be open at a time, and this is where they are cancelled or completed.
  if (context.read<AuthBloc>().state is AuthAuthenticated) {
    final mine = await di.gi<BloodRequestUseCase>().loadMine();
    if (!context.mounted) return;
    final hasRequests = mine.fold((_) => false, (list) => list.isNotEmpty);
    if (hasRequests) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute<void>(builder: (_) => const MyDistressRequestsPage()),
      );
      return;
    }
  }
  await startNewDistressRequest(context);
}

/// The intro (once), sign-in when needed, then the create form.
Future<void> startNewDistressRequest(BuildContext context) async {
  // The explanation is shown once; after that the flow goes straight on.
  final prefs = await SharedPreferences.getInstance();
  if (!context.mounted) return;
  if (!(prefs.getBool(_introSeenKey) ?? false)) {
    final proceed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const DistressIntroPage()),
    );
    if (proceed != true || !context.mounted) return;
    await prefs.setBool(_introSeenKey, true);
    if (!context.mounted) return;
  }

  if (context.read<AuthBloc>().state is! AuthAuthenticated) {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const SignInPage()),
    );
    // Back from sign-in: continue only if it actually succeeded.
    if (!context.mounted ||
        context.read<AuthBloc>().state is! AuthAuthenticated) {
      return;
    }
  }
  await Navigator.push<void>(
    context,
    MaterialPageRoute<void>(builder: (_) => const CreateBloodRequestPage()),
  );
}

class DistressIntroPage extends StatelessWidget {
  const DistressIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    final signedIn = context.watch<AuthBloc>().state is AuthAuthenticated;
    return Scaffold(
      backgroundColor: ColorManager.primaryBg,
      appBar: AppBar(
        title: const Text('نداء الاستغاثة'),
        backgroundColor: ColorManager.primaryBg,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: ColorManager.primaryBg,
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 36,
                      backgroundColor: ColorManager.primary,
                      child: Icon(
                        Icons.emergency_outlined,
                        size: 38,
                        color: ColorManager.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'ما هو نداء الاستغاثة؟',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.displayLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'طلب عاجل تنشره عندما يحتاج مريض إلى دم، فيصل إلى المتبرعين المناسبين لفصيلته القريبين من المستشفى.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  const _Point(
                    icon: Icons.notifications_active_outlined,
                    title: 'من يراه؟',
                    body:
                        'يصل إشعار إلى المتبرعين المسجلين، ويظهر الطلب في قائمة طلبات الاستغاثة.',
                  ),
                  const _Point(
                    icon: Icons.visibility_outlined,
                    title: 'ما الذي يُنشر؟',
                    body:
                        'الفصيلة ونوع الطلب (عاجل أو تعويض) والمستشفى والموقع، واسم المريض إن كتبته. وإن سمحت، يظهر رقمك لمن وصله الطلب ليتصل بك. ويُنسب الطلب إلى حسابك.',
                  ),
                  const _Point(
                    icon: Icons.verified_user_outlined,
                    title: 'لماذا يلزم تسجيل الدخول؟',
                    body:
                        'لحماية المتبرعين من الطلبات الوهمية ولتتمكن من متابعة طلبك وإغلاقه عند اكتمال الحاجة.',
                  ),
                  const _Point(
                    icon: Icons.info_outline,
                    title: 'تنبيه',
                    body:
                        'استخدمه للحالات الحقيقية فقط. الطلبات المبلّغ عنها قد تُحذف ويُقيَّد حسابك.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: Icon(signedIn ? Icons.arrow_back : Icons.login),
                  label: Text(signedIn ? 'متابعة' : 'سجّل الدخول للمتابعة'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this.icon, required this.title, required this.body});

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ColorManager.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: ColorManager.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 4),
                Text(body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
