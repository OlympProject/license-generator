import 'dart:convert';

import 'package:flutter/material.dart';

class PrettyJsonCard extends StatelessWidget {
  const PrettyJsonCard({
    super.key,
    required this.title,
    required this.data,
  });

  final String title;
  final Object? data;

  @override
  Widget build(BuildContext context) {
    final String pretty = const JsonEncoder.withIndent('  ').convert(data);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SelectableText(
              pretty,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFamily: 'Consolas',
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

