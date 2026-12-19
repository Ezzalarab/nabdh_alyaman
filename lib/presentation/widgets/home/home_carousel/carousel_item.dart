import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/content/slide_image_resolver.dart';
import '../../../../core/content/tap_link.dart';
import '../../../resources/color_manageer.dart';
import '../../common/loading.dart';

class CarouselItem extends StatelessWidget {
  const CarouselItem({required this.item, this.link, super.key});

  final String item;

  /// Set from the dashboard; without it the picture does nothing.
  final String? link;

  static const _resolver = SlideImageResolver();

  @override
  Widget build(BuildContext context) {
    final target = tapLink(link);
    final picture = _picture(context);
    if (target == null) return picture;
    return GestureDetector(
      onTap: () => launchUrl(target, mode: LaunchMode.externalApplication),
      child: Stack(
        fit: StackFit.expand,
        children: [
          picture,
          // A quiet hint that the picture opens something.
          const PositionedDirectional(
            bottom: 18,
            end: 28,
            child: CircleAvatar(
              radius: 13,
              backgroundColor: Colors.black38,
              child: Icon(Icons.open_in_new, size: 15, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _picture(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: ColorManager.grey2.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(2, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        child: _resolver.isNetworkUrl(item)
            ? CachedNetworkImage(
                imageUrl: item,
                fit: BoxFit.fill,
                width: 900,
                progressIndicatorBuilder: (context, url, progress) =>
                    const Skeleton(
                      width: 900,
                      height: double.infinity,
                      radius: 20,
                    ),
              )
            : Image.asset(
                item,
                fit: BoxFit.fill,
                width: 900,
                errorBuilder: (_, _, _) => Image.asset(
                  SlideImageResolver.knownAssets['blood_heart.png']!,
                  fit: BoxFit.fill,
                  width: 900,
                ),
              ),
      ),
    );
  }
}
