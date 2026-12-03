import 'package:flutter/material.dart';

import '../../theme.dart';

/// A small lime-outlined "Pro" label for locked features.
class ProChip extends StatelessWidget {
  const ProChip({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      border: Border.all(color: StickColors.lime),
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Text(
      'Pro',
      style: TextStyle(
        color: StickColors.lime,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        fontVariations: [FontVariation('wght', 600)],
      ),
    ),
  );
}
