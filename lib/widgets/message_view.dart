import 'package:flutter/material.dart';

import '../common.dart';

/// Алдаа эсвэл хоосон төлөвийг харуулна. onRetry өгвөл товч гарна.
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.message,
    this.icon = Icons.info_outline,
    this.onRetry,
  });

  final String message;
  final IconData icon;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 44, color: context.faint),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const Text('Дахин оролдох'),
            ),
          ],
        ],
      ),
    );
  }
}
