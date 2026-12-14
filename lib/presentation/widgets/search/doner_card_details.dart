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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 15),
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
            ),
          ],
        ],
      ),
    );
  }
}
