import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/content/slide_image_resolver.dart';
import '../../../core/content/tap_link.dart';
import '../../../domain/entities/event_card_data.dart';
import '../../resources/color_manageer.dart';
import '../../resources/values_manager.dart';
import '../common/loading.dart';

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.eventData});

  final EventCardData eventData;

  static const _resolver = SlideImageResolver();

  /// The link of the card, or a WhatsApp chat with its phone.
  Uri? get _target {
    if (eventData.link.trim().isNotEmpty) return tapLink(eventData.link);
    final phone = eventData.phone.replaceAll(RegExp(r'[^0-9]'), '');
    return phone.isEmpty ? null : Uri.parse('https://wa.me/$phone');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final target = _target;
    return Card(
      margin: const EdgeInsets.symmetric(
        horizontal: AppPadding.p20,
        vertical: AppPadding.p8,
      ),
      elevation: AppSize.s2,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r14),
      ),
      child: InkWell(
        onTap: target == null
            ? null
            : () => launchUrl(target, mode: LaunchMode.externalApplication),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (eventData.image.isNotEmpty) _buildImage(),
            Padding(
              padding: const EdgeInsets.all(AppPadding.p14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    eventData.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.headlineLarge?.copyWith(
                      color: ColorManager.darkGrey,
                      height: 1.4,
                    ),
                  ),
                  if (eventData.desc.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSize.s6),
                    Text(eventData.desc, style: theme.textTheme.bodyMedium),
                  ],
                  _detail(context, Icons.access_time_outlined, eventData.date),
                  _detail(context, Icons.place_outlined, eventData.place),
                  if (target != null) ...[
                    const SizedBox(height: AppSize.s8),
                    const Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Icon(
                        Icons.open_in_new,
                        size: AppSize.s18,
                        color: ColorManager.grey,
                        semanticLabel: 'فتح الرابط',
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detail(BuildContext context, IconData icon, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSize.s6),
      child: Row(
        children: [
          Icon(icon, size: AppSize.s18, color: ColorManager.grey),
          const SizedBox(width: AppSize.s8),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    const height = AppSize.s200;
    const missing = SizedBox(
      height: height,
      child: ColoredBox(
        color: ColorManager.grey1,
        child: Icon(Icons.image_not_supported_outlined),
      ),
    );
    final image = eventData.image;
    if (_resolver.isNetworkUrl(image)) {
      // Kept on the phone after the first load, so it also shows offline.
      return CachedNetworkImage(
        imageUrl: image,
        height: height,
        fit: BoxFit.contain,
        progressIndicatorBuilder: (_, _, _) =>
            const Skeleton(height: height, radius: 0),
        errorWidget: (_, _, _) => missing,
      );
    }
    return Image.asset(
      image,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => missing,
    );
  }
}
