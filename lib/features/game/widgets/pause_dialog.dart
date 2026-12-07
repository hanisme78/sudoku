import '../../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';

Future<void> showPauseDialog(BuildContext context, GameController game) async {
  if (game.isPaused || game.isCompleted || !game.isReady) return;
  game.pauseGame();
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        backgroundColor: Colors.white,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: const BoxDecoration(color: Color(0xFFEAF2FF), shape: BoxShape.circle),
                child: const Icon(Icons.pause_rounded, size: 32, color: appBlue),
              ),
              const SizedBox(height: 20),
              const Text('일시정지', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF172B49))),
              const SizedBox(height: 12),
              const Text('게임이 일시정지되었습니다.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B))),
              const SizedBox(height: 16),
              Text(game.elapsed, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: Color(0xFF172B49))),
              const SizedBox(height: 26),
              SizedBox(width: double.infinity, child: FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: FilledButton.styleFrom(backgroundColor: appBlue, minimumSize: const Size(0, 50)),
                child: const Text('다시 시작하기'),
              )),
            ]),
          ),
        ),
      ),
    ),
  );
  if (context.mounted) game.resumeGame();
}
