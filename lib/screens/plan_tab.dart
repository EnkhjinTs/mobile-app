import 'package:flutter/material.dart';

import '../common.dart';

class PlanTab extends StatelessWidget {
  const PlanTab({super.key, required this.active, required this.onBuy});

  final bool active;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: context.card,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                heading(context, 'KinoGo Plus'),
                const SizedBox(height: 8),
                Text(
                  '₮9,900 / 30 хоног',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 10),
                const Text('★ 7.0 ба түүнээс дээш үнэлгээтэй бүх кино багцад багтана.'),
                const Text('Бусад киног ₮2,900-өөр 48 цаг түрээслэнэ.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: active ? null : onBuy,
                  child: Text(active ? 'Демо багц идэвхтэй' : 'Демо багц авах'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
