import 'package:flutter/material.dart';

class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    this.message,
    this.error,
  });

  final String? message;
  final String? error;

  @override
  Widget build(BuildContext context) {
    if (message == null && error == null) {
      return const SizedBox.shrink();
    }

    final bool isError = error != null;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? scheme.errorContainer : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        error ?? message!,
        style: TextStyle(
          color: isError ? scheme.onErrorContainer : scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

