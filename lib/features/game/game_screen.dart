import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'game_controller.dart';
import 'layouts/mobile_game_layout.dart';
import 'layouts/tablet_game_layout.dart';
import 'widgets/new_game_dialog.dart';
import 'widgets/pause_dialog.dart';
final gameControllerProvider = ChangeNotifierProvider<GameController>((ref) => GameController()..load());
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider);
    return Scaffold(backgroundColor: Colors.white, appBar: AppBar(elevation: 0, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent, backgroundColor: Colors.white, centerTitle: true, title: const Text('Sudoku'), actions: [
      IconButton(
        tooltip: '일시정지',
        icon: const Icon(Icons.pause_rounded),
        color: const Color(0xFF506A8A),
        onPressed: !game.isReady || game.isPaused || game.isCompleted
            ? null : () => showPauseDialog(context, game),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Center(child: SizedBox(width: 1, height: 24,
          child: ColoredBox(color: Color(0xFFCBD5E1)))),
      ),
      IconButton(tooltip: '새로고침', icon: const Icon(Icons.refresh), onPressed: !game.isReady || game.isPaused ? null : () async {
      final ok = await confirmNewGame(context, game.difficulty);
      if (context.mounted && ok == true) game.startNewGame();
    })]), body: SafeArea(child: !game.isReady ? const Center(child: CircularProgressIndicator()) : LayoutBuilder(builder: (context, size) => size.maxWidth >= 800 && size.maxWidth > size.maxHeight ? TabletGameLayout(game: game) : MobileGameLayout(game: game))));
  }
}
