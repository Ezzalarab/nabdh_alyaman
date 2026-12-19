import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/auth/auth_bloc.dart';
import '../../../blocs/auth/auth_state.dart';
import '../../../../presentation/widgets/home/home_drawer/home_drawer_center_body.dart';
import '../../../../presentation/widgets/home/home_drawer/home_drawer_donor_body.dart';
import 'drawer_credit.dart';
import 'home_drawer_header.dart';
import 'home_drower_body.dart';
import '../../../resources/color_manageer.dart';

class HomeDrower extends StatelessWidget {
  const HomeDrower({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      backgroundColor: ColorManager.primaryBg,
      // The credit line stays at the bottom of the screen; the menu scrolls
      // above it.
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  const HomeDrawerHeader(),
                  BlocBuilder<AuthBloc, AuthState>(
                    builder: (context, authState) {
                      if (authState is AuthAuthenticated) {
                        if (authState.session.role == 'CENTER') {
                          return const HomeDrawerCenterBody();
                        }
                        return const HomeDrawerDonorBody();
                      }
                      return const HomeDrawerBody();
                    },
                  ),
                ],
              ),
            ),
          ),
          const SafeArea(top: false, child: DrawerCredit()),
        ],
      ),
    );
  }
}
