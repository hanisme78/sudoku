import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';
import '../widgets/game_widgets.dart';

class TabletGameLayout extends StatelessWidget {
  final GameController game;
  const TabletGameLayout({super.key, required this.game});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final shortSide = math.min(size.maxWidth, size.maxHeight);
      final gap = (shortSide * 0.025).clamp(12.0, 40.0).toDouble();
      final horizontalPadding = (shortSide * 0.02).clamp(8.0, 32.0).toDouble();
      final verticalPadding = horizontalPadding;
      final scale = MediaQuery.of(context).textScaler.scale(14) / 14;
      final statusHeight = 52.0 * math.max(1.0, scale);
      final actionsHeight = 88.0 * math.max(1.0, scale);
      final headerHeight = statusHeight + 24 + actionsHeight + 20;
      final availableWidth = size.maxWidth - horizontalPadding * 2 - gap;
      final side = math.max(180.0, math.min(size.maxHeight - verticalPadding * 2,
          (availableWidth + headerHeight) / 2));
      final panelWidth = math.max(240.0, side - headerHeight);
      final panelHeight = headerHeight + panelWidth;
      final contentHeight = panelHeight + (game.isCompleted ? 32 : 0);
      final needsVerticalScroll = side + verticalPadding * 2 > size.maxHeight + 0.01;
      final needsHorizontalScroll = side + gap + panelWidth > size.maxWidth - horizontalPadding * 2 + 0.01;
      final needsPanelScroll = contentHeight > side + 0.01;
      return Center(
        child: SingleChildScrollView(
          physics: needsVerticalScroll ? null : const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: verticalPadding),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: needsHorizontalScroll ? null : const NeverScrollableScrollPhysics(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: side, child: SudokuBoard(game: game)),
                SizedBox(width: gap),
                SizedBox(
                  width: panelWidth,
                  height: side,
                  child: SingleChildScrollView(
                    physics: needsPanelScroll ? null : const NeverScrollableScrollPhysics(),
                    child: SizedBox(
                      height: contentHeight,
                      child: Column(
                        children: [
                          SizedBox(height: statusHeight,
                            child: GameStatus(game: game)),
                          const SizedBox(height: 24),
                          SizedBox(height: actionsHeight,
                            child: GameActions(game: game, iconSize: (side / 620 * 28).clamp(28.0, 36.0).toDouble())),
                          const SizedBox(height: 20),
                          SizedBox(width: panelWidth, height: panelWidth,
                            child: MediaQuery(
                              data: MediaQuery.of(context).copyWith(
                                textScaler: TextScaler.linear(
                                  scale * (side / 620).clamp(1.0, 1.25).toDouble(),
                                ),
                              ),
                              child: NumberPad(game: game, wide: true),
                            )),
                          if (game.isCompleted)
                            const Text('축하합니다! 퍼즐을 완성했습니다!'),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
