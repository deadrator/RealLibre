import 'package:flutter/material.dart';

import '../../core/constants/bud_enums.dart';
import '../theme/app_theme.dart';
import 'liquid_glass.dart';

/// Noise control card with a fluid drag/tap [LiquidModeSlider] for Off /
/// Noise cancellation / Transparency and a compact depth slider while ANC is
/// active.
class NoiseControlSelector extends StatelessWidget {
  const NoiseControlSelector({
    super.key,
    required this.mode,
    required this.ancCycleMode,
    required this.onModeChanged,
    required this.onCycleModeChanged,
    this.enabled = true,
  });

  final NoiseMode mode;
  final AncCycleMode ancCycleMode;
  final ValueChanged<NoiseMode> onModeChanged;
  final ValueChanged<AncCycleMode> onCycleModeChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = AppTheme.noiseAccent(mode);

    return LiquidGlassCard(
      tintColor: accent,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Noise control',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: accent.withAlpha(38),
                  border: Border.all(color: accent.withAlpha(90)),
                ),
                child: Text(
                  mode.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Slide or tap to switch mode · live over Bluetooth',
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          LiquidModeSlider<NoiseMode>(
            value: mode,
            onChanged: enabled ? onModeChanged : null,
            height: 62,
            options: [
              LiquidModeOption(
                value: NoiseMode.off,
                label: 'Off',
                icon: Icons.music_off_rounded,
                accent: AppTheme.noiseAccent(NoiseMode.off),
              ),
              LiquidModeOption(
                value: NoiseMode.anc,
                label: 'ANC',
                icon: Icons.headphones_rounded,
                accent: AppTheme.noiseAccent(NoiseMode.anc),
              ),
              LiquidModeOption(
                value: NoiseMode.transparency,
                label: 'Aware',
                icon: Icons.hearing_rounded,
                accent: AppTheme.noiseAccent(NoiseMode.transparency),
              ),
            ],
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 300),
            sizeCurve: Curves.easeOutCubic,
            crossFadeState: mode == NoiseMode.anc
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cancellation depth',
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Local preview only — wire value not discovered yet',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  LiquidModeSlider<AncCycleMode>(
                    value: ancCycleMode,
                    onChanged: enabled ? onCycleModeChanged : null,
                    accentColor: accent,
                    height: 44,
                    compact: true,
                    options: [
                      for (final level in AncCycleMode.values)
                        LiquidModeOption(
                          value: level,
                          label: level.label,
                          accent: accent,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
