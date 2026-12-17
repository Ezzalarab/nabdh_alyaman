import 'package:flutter/material.dart';

class DonerCardDetails extends StatelessWidget {
  final String donerName;
  final String donerCity;
  final String donerPhone;
  const DonerCardDetails({
    super.key,
    required this.donerName,
    required this.donerCity,
    required this.donerPhone,
  });

  @override
  Widget build(BuildContext context) {
    final city = donerCity.trim();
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
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            softWrap: false,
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
