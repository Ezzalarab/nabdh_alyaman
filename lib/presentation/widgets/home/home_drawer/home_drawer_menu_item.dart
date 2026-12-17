import 'package:flutter/material.dart';

import '../../common/app_list_tile.dart';

class HomeDrawerMenuItem extends StatelessWidget {
  const HomeDrawerMenuItem({
    required this.title,
    required this.icon,
    required this.onTap,
    this.destructive = false,
    super.key,
  });

  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    return AppListTile(
      title: title,
      icon: icon,
      onTap: onTap,
      destructive: destructive,
    );
  }
}
