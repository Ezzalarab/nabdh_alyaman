import 'package:flutter/material.dart';

import '../../resources/font_manager.dart';

class DonerCardDetails extends StatelessWidget {
  final String donerName;
  final String donerCity;
  final String donerPhone;

  /// An open card shows the whole name, on two lines if it needs them.
  final bool isExpanded;

  const DonerCardDetails({
    super.key,
    this.isExpanded = false,
    required this.donerName,
    required this.donerCity,
    required this.donerPhone,
  });

  @override
  Widget build(BuildContext context) {
    final city = donerCity.trim();
    // A step below the list title size, so that longer names fit on one line.
    const style = TextStyle(fontSize: FontSize.s14);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              children: [
                const TextSpan(text: 'الاسم: '),
                TextSpan(text: donerName),
              ],
            ),
            key: const Key('donor_name'),
            style: style,
            maxLines: isExpanded ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            softWrap: isExpanded,
          ),
          // The list endpoint does not always return a region; an empty
          // "المنطقة:" line looked like a bug.
          if (city.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'المنطقة: '),
                  TextSpan(text: city),
                ],
              ),
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
          ],
        ],
      ),
    );
  }
}
