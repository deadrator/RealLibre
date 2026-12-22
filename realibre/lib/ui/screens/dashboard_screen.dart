import 'package:flutter/material.dart' hide ConnectionState;
import 'package:flutter/services.dart';

import '../../core/platform/method_channels.dart';
import '../../state/bud_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/liquid_glass.dart';
import '../widgets/noise_control_selector.dart';
import '../widgets/sound_effects_card.dart';

/// Dashboard: a compact liquid glass earbud status bar pinned at ~1/4 of
/// screen height showing live ANC mode + battery; tapping it expands the
/// full settings sheet below with an animated crossfade.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.controller});

  final BudController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.state;
        final connected = state == ConnectionState.connected;
        final accent = AppTheme.noiseAccent(controller.noiseMode);

        return Scaffold(
          extendBodyBehindAppBar: true,
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text(
              'RealiBre',
              style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            actions: [
              _ConnectionBadge(state: state),
              IconButton(
                tooltip: 'Debug log',
                icon: const Icon(Icons.bug_report_outlined),
                onPressed: () => _showDebugLog(context, controller),
              ),
              if (!connected)
                IconButton(
                  tooltip: 'Reconnect',
                  icon: const Icon(Icons.bluetooth_searching_rounded),
                  onPressed: controller.reconnect,
                ),
              if (connected)
                IconButton(
                  tooltip: 'Disconnect',
                  icon: const Icon(Icons.bluetooth_disabled_rounded),
                  onPressed: controller.disconnect,
                ),
            ],
          ),
          body: LiquidGlassBackdrop(
            accent: accent,
            child: SafeArea(
              child: _DashboardBody(controller: controller, state: state),
            ),
          ),
        );
      },
    );
  }

  /// Live wire log from the native stack: every frame sent/received (hex),
  /// every dial attempt and handshake step. This is how we find out whether
  /// the documented protocol actually matches the real buds.
  void _showDebugLog(BuildContext context, BudController controller) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return AnimatedBuilder(
          animation: controller,
          builder: (context, _) => DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.6,
            maxChildSize: 0.9,
            builder: (context, scrollController) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      Icon(
                        Icons.terminal_rounded,
                        size: 18,
                        color: Theme.of(sheetContext).colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Wire debug — RFCOMM frames',
                          style: Theme.of(sheetContext).textTheme.titleSmall,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                if (controller.lastError != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      controller.lastError!,
                      style: Theme.of(sheetContext)
                          .textTheme
                          .bodySmall
                          ?.copyWith(color: Theme.of(sheetContext).colorScheme.error),
                    ),
                  ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Theme.of(sheetContext).colorScheme.surfaceContainerHighest.withAlpha(128),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: controller.debugLines.isEmpty
                        ? Center(
                            child: Text(
                              'No wire traffic yet — reconnect to capture frames',
                              style: Theme.of(sheetContext).textTheme.bodySmall,
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: controller.debugLines.length,
                            itemBuilder: (context, i) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: SelectableText(
                                controller.debugLines[i],
                                style: Theme.of(sheetContext).textTheme.bodySmall?.copyWith(
                                      fontFamily: 'monospace',
                                      height: 1.3,
                                    ),
                              ),
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ConnectionBadge extends StatelessWidget {
  const _ConnectionBadge({required this.state});

  final ConnectionState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final (label, color) = switch (state) {
      ConnectionState.connected => ('Connected', theme.colorScheme.secondary),
      ConnectionState.connecting => ('Connecting…', theme.colorScheme.tertiary),
      ConnectionState.authenticating => ('Authenticating…', theme.colorScheme.tertiary),
      ConnectionState.failed => ('Failed', theme.colorScheme.error),
      ConnectionState.disconnected => ('Offline', theme.colorScheme.onSurfaceVariant),
    };
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          color: isDark ? Colors.white.withAlpha(18) : Colors.white.withAlpha(165),
          border: Border.all(
            color: isDark ? Colors.white.withAlpha(42) : Colors.white.withAlpha(220),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                boxShadow: [
                  BoxShadow(color: color.withAlpha(160), blurRadius: 6),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardBody extends StatefulWidget {
  const _DashboardBody({required this.controller, required this.state});

  final BudController controller;
  final ConnectionState state;

  @override
  State<_DashboardBody> createState() => _DashboardBodyState();
}

class _DashboardBodyState extends State<_DashboardBody> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);
    final size = MediaQuery.sizeOf(context);
    final connected = widget.state == ConnectionState.connected;

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              children: [
                // ── The 1/4-screen liquid glass status bar ─────────────
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (!connected) {
                      controller.reconnect();
                      return;
                    }
                    setState(() => _expanded = !_expanded);
                  },
                  child: _BudStatusBar(
                    height: (size.height * 0.20).clamp(132.0, 180.0),
                    controller: controller,
                    expanded: _expanded,
                  ),
                ),
                // ── Expandable liquid glass controls ───────────────────
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 380),
                  sizeCurve: Curves.easeOutCubic,
                  crossFadeState:
                      _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    child: Column(
                      children: [
                        NoiseControlSelector(
                          mode: controller.noiseMode,
                          ancCycleMode: controller.ancCycleMode,
                          onModeChanged: controller.setNoiseMode,
                          onCycleModeChanged: controller.setAncCycleMode,
                          enabled: connected,
                        ),
                        const SizedBox(height: 14),
                        _DeviceFeaturesCard(controller: controller, connected: connected),
                        const SizedBox(height: 14),
                        SoundEffectsCard(controller: controller),
                        const SizedBox(height: 14),
                        LiquidGlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Keep connection in background',
                                      style: theme.textTheme.bodyLarge,
                                    ),
                                    Text(
                                      'Stay paired when the app is hidden',
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              LiquidSwitch(
                                value: controller.keepAlive,
                                onChanged: connected ? controller.setKeepAlive : null,
                                activeColor: theme.colorScheme.secondary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!_expanded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 24, top: 12),
                    child: Text(
                      connected
                          ? 'Tap the bar for noise, EQ & effects'
                          : 'Tap the bar to reconnect to your buds',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Device features card (realme Link style): multipoint, game mode,
/// and find-my-buds actions with liquid glass switches.
class _DeviceFeaturesCard extends StatelessWidget {
  const _DeviceFeaturesCard({required this.controller, required this.connected});

  final BudController controller;
  final bool connected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dividerColor = theme.colorScheme.onSurface.withAlpha(24);
    return LiquidGlassCard(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Device features',
                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: theme.colorScheme.secondary.withAlpha(32),
                  border: Border.all(color: theme.colorScheme.secondary.withAlpha(80)),
                ),
                child: Text(
                  'Live',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.secondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _FeatureTile(
            icon: Icons.devices_rounded,
            title: 'Dual-device connection',
            subtitle: 'Connect 2 devices at the same time and switch between them easily.',
            value: controller.multipoint,
            onChanged: connected ? controller.setMultipoint : null,
          ),
          Divider(height: 1, indent: 44, color: dividerColor),
          _FeatureTile(
            icon: Icons.videogame_asset_rounded,
            title: 'Game mode',
            subtitle: 'Provides a seamless gaming experience with reduced latency.',
            value: controller.gameMode,
            onChanged: connected ? controller.setGameMode : null,
          ),
          Divider(height: 1, indent: 44, color: dividerColor),
          _ActionTile(
            icon: Icons.location_searching_rounded,
            title: 'Find my buds',
            subtitle: 'Play locator tone to find your earbuds.',
            onTap: connected ? controller.findDevice : null,
          ),
        ],
      ),
    );
  }
}

class _FeatureTile extends StatelessWidget {
  const _FeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.bodyLarge),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LiquidSwitch(
            value: value,
            onChanged: onChanged,
            activeColor: theme.colorScheme.secondary,
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: InkWell(
        onTap: enabled
            ? () {
                HapticFeedback.lightImpact();
                onTap!();
              }
            : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.bodyLarge),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.secondary.withAlpha(28),
                  border: Border.all(color: theme.colorScheme.secondary.withAlpha(70)),
                ),
                child: Icon(
                  Icons.volume_up_rounded,
                  size: 16,
                  color: enabled ? theme.colorScheme.secondary : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The compact liquid glass bar: earbud art + current ANC mode + mini battery.
class _BudStatusBar extends StatelessWidget {
  const _BudStatusBar({
    required this.height,
    required this.controller,
    required this.expanded,
  });

  final double height;
  final BudController controller;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final battery = controller.battery;
    final mode = controller.noiseMode;
    final accent = AppTheme.noiseAccent(mode);
    final connected = controller.isConnected;

    return LiquidGlassCard(
      height: height,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      tintColor: connected ? accent : null,
      borderRadius: 28,
      child: Row(
        children: [
          // Earbud art with connection-state animation.
          AnimatedRotation(
            turns: connected ? 0 : 0.08,
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeOutCubic,
            child: AnimatedScale(
              scale: connected ? 1.0 : 0.92,
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeOutCubic,
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withAlpha(connected ? 120 : 38),
                      accent.withAlpha(connected ? 40 : 18),
                    ],
                  ),
                  border: Border.all(
                    color: connected ? accent : theme.colorScheme.onSurface.withAlpha(60),
                    width: 1.5,
                  ),
                  boxShadow: [
                    if (connected)
                      BoxShadow(
                        color: accent.withAlpha(90),
                        blurRadius: 16,
                      ),
                  ],
                ),
                child: Icon(
                  Icons.headphones_rounded,
                  size: 30,
                  color: connected ? Colors.white : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'Realme Buds T310',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  child: Text(
                    connected ? '${mode.label} mode' : 'Tap to reconnect',
                    key: ValueKey(connected ? mode.label : 'offline'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: connected ? accent : theme.colorScheme.onSurfaceVariant,
                      fontWeight: connected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Mini liquid battery pills.
          _MiniBattery(label: 'L', value: battery.left, accent: accent),
          const SizedBox(width: 8),
          _MiniBattery(label: 'R', value: battery.right, accent: accent),
          const SizedBox(width: 8),
          _MiniBattery(label: 'C', value: battery.caseLevel, accent: theme.colorScheme.primary),
          const SizedBox(width: 6),
          AnimatedRotation(
            turns: expanded ? 0.5 : 0,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniBattery extends StatelessWidget {
  const _MiniBattery({required this.label, required this.value, required this.accent});

  final String label;
  final int value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 30,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 24,
                height: 32,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: isDark ? Colors.white.withAlpha(14) : Colors.black.withAlpha(12),
                  border: Border.all(
                    color: Colors.white.withAlpha(isDark ? 70 : 180),
                  ),
                ),
                alignment: Alignment.bottomCenter,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 450),
                    curve: Curves.easeOutCubic,
                    heightFactor: value.clamp(0, 100) / 100,
                    alignment: Alignment.bottomCenter,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [accent, accent.withAlpha(175)],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Text(
                '$value',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                  color: value > 40 ? Colors.white : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
