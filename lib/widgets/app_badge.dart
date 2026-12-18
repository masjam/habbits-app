import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

enum AppBadgeVariant { primary, neutral, success, warning, danger, info }

class AppBadge extends StatelessWidget {
  const AppBadge(
    this.label, {
    super.key,
    this.variant = AppBadgeVariant.neutral,
    this.icon,
  });

  final String label;
  final AppBadgeVariant variant;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = AppThemeTokens.of(context);
    final (bg, fg) = switch (variant) {
      AppBadgeVariant.primary => (tokens.primarySoft, tokens.primary),
      AppBadgeVariant.neutral => (tokens.bgCardSubtle, tokens.textSecondary),
      AppBadgeVariant.success => (tokens.success.withOpacity(0.14), tokens.success),
      AppBadgeVariant.warning => (tokens.warning.withOpacity(0.16), tokens.warning),
      AppBadgeVariant.danger => (tokens.danger.withOpacity(0.14), tokens.danger),
      AppBadgeVariant.info => (Colors.blue.withOpacity(0.14), Colors.blue.shade600),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
