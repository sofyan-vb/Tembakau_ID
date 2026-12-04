import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';

class LiveClockBadge extends StatefulWidget {
  final bool onDarkHero;
  final String? prefixLabel;

  const LiveClockBadge({
    super.key,
    this.onDarkHero = true,
    this.prefixLabel,
  });

  @override
  State<LiveClockBadge> createState() => _LiveClockBadgeState();
}

class _LiveClockBadgeState extends State<LiveClockBadge> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    AuthProvider? auth;
    try {
      auth = context.watch<AuthProvider>();
    } catch (_) {
      auth = null;
    }
    final wib = auth?.currentWibTime ?? AppFormatters.nowWib();
    final dateText = AppFormatters.formatIndoDateWib(wib);
    final clockText = AppFormatters.formatClockWib(wib);

    final textColor = widget.onDarkHero
        ? Colors.white.withValues(alpha: 0.92)
        : AppTheme.primaryGreenDark;

    final clockBgColor = widget.onDarkHero
        ? Colors.white.withValues(alpha: 0.16)
        : AppTheme.primaryGreen.withValues(alpha: 0.1);

    final clockBorderColor = widget.onDarkHero
        ? Colors.white.withValues(alpha: 0.24)
        : AppTheme.primaryGreen.withValues(alpha: 0.22);

    return SizedBox(
      width: double.infinity,
      child: Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: [
            if (widget.prefixLabel != null)
              Text(
                widget.prefixLabel!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: textColor.withValues(alpha: 0.85),
                ),
              ),
            Text(
              dateText,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: clockBgColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: clockBorderColor),
              ),
              child: Text(
                clockText,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: widget.onDarkHero ? Colors.white : AppTheme.primaryGreen,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
