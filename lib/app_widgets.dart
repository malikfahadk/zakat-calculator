import 'package:flutter/material.dart';

import 'app_theme.dart';

/// Soft raised "3D" card: light from the top-left, shadow at the
/// bottom-right, so it looks lifted off the background.
class Soft3DCard extends StatelessWidget {
  const Soft3DCard({
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.selected = false,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: selected
              ? const [AppColors.emeraldBright, AppColors.emerald]
              : const [Colors.white, Color(0xFFEAF1EC)],
        ),
        borderRadius: BorderRadius.circular(AppSpace.radius),
        border: Border.all(
          color: selected ? AppColors.goldBright : Colors.white,
          width: selected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: selected
                ? AppColors.emerald.withValues(alpha: 0.40)
                : const Color(0xFF9DB4A8).withValues(alpha: 0.35),
            offset: const Offset(6, 10),
            blurRadius: 18,
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.90),
            offset: const Offset(-4, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpace.radius),
        child: card,
      ),
    );
  }
}

/// Raised gradient tile that holds one big icon.
class IconBadge extends StatelessWidget {
  const IconBadge({
    required this.icon,
    this.colors = const [AppColors.emeraldBright, AppColors.emerald],
    this.iconColor = Colors.white,
    this.size = 52,
    super.key,
  });

  final IconData icon;
  final List<Color> colors;
  final Color iconColor;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: Colors.white.withValues(alpha: 0.65)),
        boxShadow: [
          BoxShadow(
            color: colors.last.withValues(alpha: 0.45),
            offset: const Offset(4, 6),
            blurRadius: 12,
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.80),
            offset: const Offset(-2, -2),
            blurRadius: 6,
          ),
        ],
      ),
      child: Icon(icon, color: iconColor, size: size * 0.55),
    );
  }
}

class AppHeader extends StatelessWidget {
  const AppHeader({required this.step, required this.subtitle, super.key});

  final int step;
  final String subtitle;

  static const _stepIcons = [AppIcons.nisab, AppIcons.assets, AppIcons.review];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const IconBadge(
              icon: AppIcons.result,
              colors: [AppColors.goldBright, AppColors.gold],
              size: 46,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Zakat Calculator',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: AppColors.goldBright.withValues(alpha: 0.7),
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.cloud_done_rounded,
                    size: 16,
                    color: AppColors.goldBright,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'AUTO RATE',
                    style: TextStyle(
                      color: AppColors.goldBright,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: List.generate(3, (index) {
            final active = index < step;
            return Expanded(
              child: Container(
                margin: EdgeInsets.only(right: index == 2 ? 0 : 8),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  gradient: active
                      ? const LinearGradient(
                          colors: [AppColors.goldBright, AppColors.gold],
                        )
                      : null,
                  color: active ? null : Colors.white.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: active
                      ? [
                          BoxShadow(
                            color: AppColors.gold.withValues(alpha: 0.45),
                            offset: const Offset(0, 5),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _stepIcons[index],
                      size: 18,
                      color: active ? Colors.white : Colors.white54,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${index + 1}',
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white54,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class StepTitle extends StatelessWidget {
  const StepTitle({
    required this.icon,
    required this.title,
    this.description,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconBadge(icon: icon),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (description != null)
                Text(
                  description!,
                  style: const TextStyle(color: AppColors.helper),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class ActionRow extends StatelessWidget {
  const ActionRow({
    required this.primaryLabel,
    required this.onPrimary,
    this.primaryIcon = Icons.arrow_forward_rounded,
    this.secondaryLabel,
    this.onSecondary,
    super.key,
  });

  final String primaryLabel;
  final VoidCallback onPrimary;
  final IconData primaryIcon;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (secondaryLabel != null) ...[
          Expanded(
            child: OutlinedButton.icon(
              onPressed: onSecondary,
              icon: const Icon(Icons.arrow_back_rounded),
              label: Text(secondaryLabel!),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: onPrimary,
            icon: Icon(primaryIcon),
            label: Text(primaryLabel),
          ),
        ),
      ],
    );
  }
}
