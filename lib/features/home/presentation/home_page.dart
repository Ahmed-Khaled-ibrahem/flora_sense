import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/i18n/strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/animated_backdrop.dart';
import '../../../core/widgets/covering_dialogs.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../units/application/units_controller.dart';
import '../../units/presentation/unit_card.dart';
import 'hero_panel.dart';

/// Wide screens: hero on the start side, plant grid scrolling beside it.
/// Narrow screens: hero on top, plants below, all in one scroll.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  static const wideBreakpoint = 1000.0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PauseWhenCovered(
        child: Stack(
          children: [
            const Positioned.fill(child: AnimatedBackdrop()),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  if (box.maxWidth >= wideBreakpoint) {
                    final heroWidth = (box.maxWidth * 0.36).clamp(380.0, 520.0);
                    return Row(
                      children: [
                        SizedBox(
                          width: heroWidth,
                          child: const SingleChildScrollView(
                            child: HeroPanel(compact: false),
                          ),
                        ),
                        const Expanded(
                          child: CustomScrollView(
                            slivers: [
                              SliverPadding(
                                padding: EdgeInsetsDirectional.fromSTEB(
                                  8,
                                  28,
                                  28,
                                  28,
                                ),
                                sliver: UnitsSliver(),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                  }
                  return const CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: HeroPanel(compact: true)),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(16, 8, 16, 28),
                        sliver: UnitsSliver(),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Section title + plant cards laid out in as many columns as fit.
class UnitsSliver extends ConsumerWidget {
  const UnitsSliver({super.key});

  static const _minCardWidth = 300.0;
  static const _gap = 18.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final p = FloraPalette.of(context);
    final units = ref.watch(unitsProvider).sortedUnits;

    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final columns = ((width + _gap) / (_minCardWidth + _gap)).floor().clamp(
          1,
          4,
        );
        final rows = <List<Widget>>[];
        for (var i = 0; i < units.length; i += columns) {
          rows.add([
            for (var j = i; j < i + columns; j++)
              j < units.length
                  ? FadeSlideIn(
                      key: ValueKey(units[j].id),
                      order: j,
                      child: UnitCard(unit: units[j]),
                    )
                  : const SizedBox.shrink(),
          ]);
        }

        return SliverList.list(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 16, top: 4),
              child: Row(
                children: [
                  Icon(Icons.yard_rounded, color: p.leaf),
                  const SizedBox(width: 10),
                  Text(
                    s.yourGarden,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: Container(
                      key: ValueKey(units.length),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.leaf.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${units.length}',
                        style: TextStyle(
                          color: p.leaf,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (units.isEmpty) const EmptyGarden(),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: _gap),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var k = 0; k < row.length; k++) ...[
                      if (k > 0) const SizedBox(width: _gap),
                      Expanded(child: row[k]),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
