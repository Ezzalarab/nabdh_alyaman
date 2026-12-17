import 'package:flutter/material.dart';

import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';

/// The one list row of the app: icon in a soft circle, title, optional
/// description and a forward chevron when it opens something.
class AppListTile extends StatelessWidget {
  const AppListTile({
    super.key,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.icon,
    this.leading,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.emphasized = false,
    this.tileColor,
    this.contentPadding,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? subtitle;
  final IconData? icon;

  /// Replaces the icon circle (an avatar, for example).
  final Widget? leading;

  /// Replaces the chevron.
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;

  /// Bold title, for unread items.
  final bool emphasized;
  final Color? tileColor;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = destructive
        ? theme.colorScheme.error
        : theme.colorScheme.primary;
    return ListTile(
      onTap: onTap,
      tileColor: tileColor,
      contentPadding: contentPadding,
      leading:
          leading ??
          (icon == null
              ? null
              : CircleAvatar(
                  radius: AppSize.s18,
                  backgroundColor: accent.withValues(alpha: 0.08),
                  child: Icon(icon, size: AppSize.s20, color: accent),
                )),
      title:
          titleWidget ??
          Text(
            title!,
            style: theme.textTheme.titleMedium?.copyWith(
              color: destructive ? accent : null,
              fontWeight: emphasized ? FontWeight.bold : null,
            ),
          ),
      subtitle: subtitle,
      trailing:
          trailing ??
          (onTap == null
              ? null
              // Mirrors itself in right-to-left layouts.
              : const Icon(Icons.chevron_right, color: ColorManager.grey)),
    );
  }
}

/// A titled card that groups related rows.
class AppListSection extends StatelessWidget {
  const AppListSection({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppPadding.p12,
        vertical: AppPadding.p8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppPadding.p8,
                vertical: AppSize.s4,
              ),
              child: Text(
                title!,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(color: ColorManager.grey),
              ),
            ),
          Card(
            margin: EdgeInsets.zero,
            elevation: AppSize.s0,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.r14),
              side: const BorderSide(color: ColorManager.grey1),
            ),
            child: Column(
              children: [
                for (var i = 0; i < children.length; i++) ...[
                  if (i > 0)
                    const Divider(
                      height: AppSize.s1,
                      color: ColorManager.grey1,
                    ),
                  children[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
