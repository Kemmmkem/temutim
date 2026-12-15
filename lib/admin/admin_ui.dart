import 'package:flutter/material.dart';

import '../widgets/student_navigation.dart';
import '../widgets/temutim_design_system.dart';
import '../widgets/authenticated_brand_header.dart';

const adminRed = homeRed;
const adminInk = homeInk;
const adminMuted = homeMuted;
const adminSurface = homeSurface;
const adminBorder = homeBorder;
const adminPink = homePink;
const adminRedGradient = temutimWarmRedGradient;
const adminCardShadowColor = temutimCardShadowColor;

BoxDecoration adminCardDecoration({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
}) => temutimCardDecoration(
  compact: compact,
  large: large,
  borderColor: borderColor,
);

RoundedRectangleBorder adminCardShape({
  bool compact = false,
  bool large = false,
  Color borderColor = temutimCardBorderColor,
}) =>
    temutimCardShape(compact: compact, large: large, borderColor: borderColor);

TextStyle adminText(
  double size,
  double height, {
  Color color = adminInk,
  FontWeight weight = FontWeight.w400,
}) => TextStyle(
  fontFamily: 'Manrope',
  fontSize: size,
  height: height / size,
  color: color,
  fontWeight: weight,
);

class AdminPageHeader extends StatelessWidget {
  const AdminPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: authenticatedPageInsets.copyWith(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthenticatedBrandHeader(role: AuthenticatedHeaderRole.admin),
        const SizedBox(height: authenticatedHeaderContentGap),
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: adminText(
                  24,
                  30,
                  weight: FontWeight.w700,
                ).copyWith(fontFamily: 'Inter'),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
        if (subtitle?.isNotEmpty ?? false) ...[
          const SizedBox(height: 4),
          Text(subtitle!, style: adminText(12, 18, color: adminMuted)),
        ],
      ],
    ),
  );
}

class AdminAsyncMessage extends StatelessWidget {
  const AdminAsyncMessage({
    super.key,
    required this.title,
    required this.description,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });
  final String title;
  final String description;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 36, color: adminMuted),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: adminText(17, 24, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: adminText(13, 20, color: adminMuted),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    ),
  );
}
