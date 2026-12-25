import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class DetailInfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final double labelWidth;

  const DetailInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
    this.labelWidth = 108,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxW = constraints.maxWidth;
          final effectiveWidth = maxW.isFinite
              ? labelWidth.clamp(72.0, maxW * 0.44)
              : labelWidth;

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: effectiveWidth,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Colors.grey.shade700,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: Colors.grey.shade600,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: highlight ? FontWeight.bold : FontWeight.w600,
                    color: highlight
                        ? AppTheme.primaryGreen
                        : Colors.grey.shade900,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
