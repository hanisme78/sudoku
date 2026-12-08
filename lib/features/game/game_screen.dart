import '../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'game_controller.dart';
import 'sudoku_difficulty.dart';
import 'layouts/mobile_game_layout.dart';
import 'layouts/tablet_game_layout.dart';
import 'widgets/new_game_dialog.dart';
import 'widgets/pause_dialog.dart';
final gameControllerProvider = ChangeNotifierProvider<GameController>((ref) => GameController()..load());
class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});
  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  bool _completionScheduled = false;
  bool _failureScheduled = false;

  Future<void> _showFailure(GameController game) async {
    if (!mounted || !game.isFailed) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    final retry = await showDialog<bool>(
      context: context, barrierDismissible: false,
      builder: (ctx) => PopScope(canPop: false, child: Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: Color(0xFFF1F5F9), shape: BoxShape.circle),
                child: const Icon(Icons.sentiment_dissatisfied_rounded, size: 44, color: Color(0xFF64748B))),
              const SizedBox(height: 20),
              const Text('게임 실패', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF172B49))),
              const SizedBox(height: 8),
              const Text('아쉽네요! 다시 한번 도전해 보세요.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B), fontSize: 16)),
              const SizedBox(height: 24),
              Container(padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
                child: Column(children: [
                  _resultRow('난이도', game.difficulty.title),
                  const SizedBox(height: 12),
                  _resultRow('소요 시간', game.elapsed),
                  const SizedBox(height: 12),
                  _resultRow('남은 기회', '0/3'),
                ])),
              const SizedBox(height: 24),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => Navigator.of(ctx).pop(true),
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)), child: const Text('다시 하기'))),
                const SizedBox(width: 8),
                Expanded(child: FilledButton(onPressed: () => Navigator.of(ctx).pop(false),
                  style: FilledButton.styleFrom(backgroundColor: appBlue, minimumSize: const Size(0, 50)), child: const Text('새 게임 하기'))),
              ]),
            ]),
          ),
        ),
      )),
    );
    if (!mounted || !game.isFailed || retry == null) return;
    if (retry) { game.retryGame(); } else { game.startNewGame(); }
  }

  Future<void> _showCompletion(GameController game) async {
    if (!mounted || !game.isCompleted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: const BoxDecoration(color: Color(0xFFEAF2FF), shape: BoxShape.circle),
                  child: const Icon(Icons.emoji_events_rounded, size: 44, color: appBlue),
                ),
                const SizedBox(height: 20),
                const Text('축하합니다!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Color(0xFF172B49))),
                const SizedBox(height: 8),
                const Text('스도쿠를 완성하셨습니다.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B), fontSize: 16)),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
                  child: Column(children: [
                    _resultRow('난이도', game.difficulty.title),
                    const SizedBox(height: 12),
                    _resultRow('소요 시간', game.elapsed),
                    const SizedBox(height: 12),
                    _resultRow('실수', '${game.mistakes}회'),
                    const SizedBox(height: 12),
                    _resultRow('힌트', '${game.hintsUsed}회'),
                  ]),
                ),
                const SizedBox(height: 24),
                SizedBox(width: double.infinity, child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: appBlue, minimumSize: const Size(0, 50)),
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: const Text('홈으로 돌아가기'),
                )),
              ]),
            ),
          ),
        ),
      ),
    );
    if (mounted && confirmed == true && route.isCurrent) navigator.pop();
  }

  Widget _resultRow(String label, String value) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [Text(label, style: const TextStyle(color: Color(0xFF64748B))), Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF172B49)))],
  );

  @override
  Widget build(BuildContext context) {
    final game = ref.watch(gameControllerProvider);
    if (game.isFailed && !_failureScheduled) {
      _failureScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showFailure(game);
      });
    } else if (!game.isFailed) {
      _failureScheduled = false;
    }
    if (game.isCompleted && !_completionScheduled) {
      _completionScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletion(game);
      });
    } else if (!game.isCompleted) {
      _completionScheduled = false;
    }
    return Scaffold(backgroundColor: Colors.white, appBar: AppBar(elevation: 0, scrolledUnderElevation: 0, surfaceTintColor: Colors.transparent, backgroundColor: Colors.white, centerTitle: true, title: const Text('Sudoku'),
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        icon: const BackButtonIcon(),
        iconSize: 28,
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        onPressed: () => Navigator.maybePop(context),
      ),
      actions: [
      IconButton(
        tooltip: '일시정지',
        iconSize: 28,
        constraints: const BoxConstraints(minWidth: 56, minHeight: 56),
        icon: const Icon(Icons.pause_rounded),
        color: const Color(0xFF506A8A),
        onPressed: !game.isReady || game.isPaused || game.isCompleted || game.isFailed
            ? null : () => showPauseDialog(context, game),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4),
        child: Center(child: SizedBox(width: 1, height: 24,
          child: ColoredBox(color: Color(0xFFCBD5E1)))),
      ),
      IconButton(tooltip: '새로고침', iconSize: 28, constraints: const BoxConstraints(minWidth: 56, minHeight: 56), icon: const Icon(Icons.refresh), onPressed: !game.isReady || game.isPaused || game.isCompleted || game.isFailed ? null : () async {
      final ok = await confirmNewGame(context, game.difficulty);
      if (context.mounted && ok == true) game.startNewGame();
    })]), body: SafeArea(child: !game.isReady ? const Center(child: CircularProgressIndicator()) : LayoutBuilder(builder: (context, size) => size.maxWidth >= 800 && size.maxWidth > size.maxHeight ? TabletGameLayout(game: game) : MobileGameLayout(game: game))));
  }
}
