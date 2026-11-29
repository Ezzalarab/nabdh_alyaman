// ignore_for_file: depend_on_referenced_packages

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class DonerCardBody extends StatelessWidget {
  final String phone;
  const DonerCardBody({super.key, required this.phone});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.8,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          InkWell(
            onTap: () async {
              final Uri launchUri = Uri(scheme: 'tel', path: phone);
              // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
              await launchUrl(launchUri);
            },
            child: Container(
              height: 50,
              width: 120,
              decoration: const BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                  topLeft: Radius.circular(0),
                  topRight: Radius.circular(0),
                ),
              ),
              child: const Icon(Icons.phone, color: Colors.white, size: 30),
            ),
          ),
          SizedBox(width: MediaQuery.of(context).size.width * 0.05),
          InkWell(
            onTap: () async {
              final Uri launchUri = Uri(scheme: 'sms', path: phone);
              // universalLinksOnly broke tel:/sms: on iOS; plain launchUrl works.
              await launchUrl(launchUri);
            },
            child: Container(
              height: 50,
              width: 120,
              decoration: const BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(10),
                  bottomRight: Radius.circular(10),
                  topLeft: Radius.circular(0),
                  topRight: Radius.circular(0),
                ),
              ),
              child: const Icon(Icons.message, color: Colors.white, size: 30),
            ),
          ),
        ],
      ),
    );
  }
}
