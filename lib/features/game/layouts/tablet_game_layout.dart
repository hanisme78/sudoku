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
      const gap = 24.0;
      const padding = 16.0;
      final scale = MediaQuery.of(context).textScaler.scale(14) / 14;
      final statusHeight = 52.0 * math.max(1.0, scale);
      final actionsHeight = 68.0 * math.max(1.0, scale);
      final headerHeight = statusHeight + 24 + actionsHeight + 20;
      final availableWidth = size.maxWidth - padding * 2 - gap;
      final side = math.min(800.0, math.min(size.maxHeight - padding * 2,
          (availableWidth + headerHeight) / 2)).clamp(180.0, 800.0).toDouble();
      final panelWidth = math.max(240.0, side - headerHeight);
      final panelHeight = headerHeight + panelWidth;
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(padding),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: side, child: SudokuBoard(game: game)),
                const SizedBox(width: gap),
                SizedBox(
                  width: panelWidth,
                  height: side,
                  child: SingleChildScrollView(
                    child: SizedBox(
                      height: panelHeight + (game.isCompleted ? 32 : 0),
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
