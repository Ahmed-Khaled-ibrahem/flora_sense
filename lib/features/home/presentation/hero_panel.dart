import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_version.dart';
import '../../../core/config/mqtt_config.dart';
import '../../../core/i18n/strings.dart';
import '../../../core/settings/settings_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../units/application/units_controller.dart';
import '../../units/data/plant_bus.dart';
import 'flora_logo.dart';

/// Welcome section: logo, title, live connection and garden summary.
/// Left column on wide screens, top of the page on phones.
class HeroPanel extends ConsumerWidget {
  const HeroPanel({super.key, required this.compact});

  /// True on phones / narrow windows.
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final text = Theme.of(context).textTheme;
    final dash = ref.watch(unitsProvider);
    final now = ref.watch(clockProvider);
    final units = dash.units.values;
    final online = units
        .where((u) => u.isAlive(now, MqttConfig.staleAfter))
        .length;
    final lowTanks = units.where((u) => u.tankIsLow).length;

    final align = compact
        ? CrossAxisAlignment.center
        : CrossAxisAlignment.start;
    final textAlign = compact ? TextAlign.center : TextAlign.start;

    return Padding(
      padding: EdgeInsets.fromLTRB(28, compact ? 12 : 28, 28, compact ? 8 : 28),
      child: Column(
        crossAxisAlignment: align,
        mainAxisSize: MainAxisSize.min,
        children: [
          const _TopActions(),
          SizedBox(height: compact ? 8 : 36),
          FadeSlideIn(child: FloraLogo(size: compact ? 120 : 170)),
          const SizedBox(height: 20),
          FadeSlideIn(order: 1, child: _GradientTitle(size: compact ? 40 : 54)),
          const SizedBox(height: 8),
          FadeSlideIn(
            order: 2,
            child: Text(
              s.tagline,
              textAlign: textAlign,
              style: text.titleLarge?.copyWith(
                color: p.text,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 12),
          FadeSlideIn(
            order: 3,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Text(
                s.heroBody,
                textAlign: textAlign,
                style: text.bodyLarge?.copyWith(color: p.muted, height: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 20),
          FadeSlideIn(order: 4, child: _ConnectionPill(status: dash.status)),
          const SizedBox(height: 20),
          FadeSlideIn(
            order: 5,
            child: Wrap(
              alignment: compact ? WrapAlignment.center : WrapAlignment.start,
              spacing: 12,
              runSpacing: 12,
              children: [
                _StatTile(
                  icon: Icons.local_florist_rounded,
                  label: s.plants,
                  value: units.length,
                  color: p.leaf,
                ),
                _StatTile(
                  icon: Icons.wifi_rounded,
                  label: s.onlineCount,
                  value: online,
                  color: p.water,
                ),
                _StatTile(
                  icon: Icons.water_drop_outlined,
                  label: s.alerts,
                  value: lowTanks,
                  color: lowTanks > 0 ? p.coral : p.muted,
                ),
              ],
            ),
          ),
          SizedBox(height: compact ? 16 : 28),
          const _VersionLabel(),
        ],
      ),
    );
  }
}

/// "FloraSense v1.0.0 (1)", read from pubspec.yaml. Hidden until loaded, and
/// stays hidden if the version can't be read.
class _VersionLabel extends ConsumerWidget {
  const _VersionLabel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final version = ref.watch(appVersionProvider).value;
    return AnimatedOpacity(
      opacity: version == null ? 0 : 1,
      duration: const Duration(milliseconds: 400),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.info_outline_rounded, size: 13, color: p.muted),
            const SizedBox(width: 6),
            Text(
              '${s.appName} ${s.versionLabel(version ?? '')}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopActions extends ConsumerWidget {
  const _TopActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final brightness = Theme.of(context).brightness;
    final settings = ref.read(settingsProvider.notifier);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _GlassButton(
          tooltip: s.toggleTheme,
          onTap: () => settings.toggleTheme(brightness),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 400),
            transitionBuilder: (child, a) => RotationTransition(
              turns: Tween(begin: 0.5, end: 1.0).animate(a),
              child: FadeTransition(opacity: a, child: child),
            ),
            child: Icon(
              brightness == Brightness.dark
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              key: ValueKey(brightness),
              color: p.text,
              size: 20,
            ),
          ),
        ),
        const SizedBox(width: 10),
        _GlassButton(
          tooltip: s.language,
          onTap: settings.toggleLanguage,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.translate_rounded, color: p.text, size: 18),
                const SizedBox(width: 6),
                Text(
                  s.language,
                  style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.child,
    required this.onTap,
    required this.tooltip,
  });

  final Widget child;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return Tooltip(
      message: tooltip,
      child: Material(
        color: p.card,
        shape: StadiumBorder(side: BorderSide(color: p.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// "FloraSense" with a slowly moving gradient shine.
class _GradientTitle extends StatefulWidget {
  const _GradientTitle({required this.size});

  final double size;

  @override
  State<_GradientTitle> createState() => _GradientTitleState();
}

class _GradientTitleState extends State<_GradientTitle>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (rect) {
          final shift = rect.width * (_c.value * 2 - 0.5);
          return LinearGradient(
            colors: [p.leaf, p.mint, p.water, p.leaf],
            stops: const [0, 0.35, 0.65, 1],
          ).createShader(Rect.fromLTWH(-shift, 0, rect.width * 2, rect.height));
        },
        child: child,
      ),
      child: Text(
        'FloraSense',
        style: TextStyle(
          fontSize: widget.size,
          fontWeight: FontWeight.w800,
          letterSpacing: -1,
          height: 1.05,
        ),
      ),
    );
  }
}

class _ConnectionPill extends StatelessWidget {
  const _ConnectionPill({required this.status});

  final BusStatus status;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final (color, label) = switch (status) {
      BusStatus.connected => (p.mint, s.connected),
      BusStatus.connecting => (p.sun, s.connecting),
      BusStatus.disconnected => (p.coral, s.disconnected),
    };
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      padding: const EdgeInsets.fromLTRB(6, 4, 16, 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PulseDot(color: color, size: 9),
          Text(
            'HiveMQ · $label',
            style: TextStyle(color: p.text, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = FloraPalette.of(context);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      width: 128,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutCubic,
            builder: (context, v, _) => Text(
              '${v.round()}',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: p.text,
              ),
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: p.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
