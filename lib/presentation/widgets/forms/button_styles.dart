import 'package:flutter/material.dart';

/// Styles for actions that remove or cancel something.
ButtonStyle destructiveOutlinedStyle(BuildContext context) {
  final error = Theme.of(context).colorScheme.error;
  return OutlinedButton.styleFrom(
    foregroundColor: error,
    side: BorderSide(color: error),
  );
}

ButtonStyle destructiveTextStyle(BuildContext context) =>
    TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error);
