import '../../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import '../sudoku_difficulty.dart';

Future<bool> confirmNewGame(BuildContext context, SudokuDifficulty difficulty) async {
  return await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.all(18), decoration: const BoxDecoration(color: Color(0xFFEAF2FF), shape: BoxShape.circle), child: const Icon(Icons.refresh_rounded, size: 32, color: appBlue)),
            const SizedBox(height: 20),
            const Text('새 게임 시작', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF172B49))),
            const SizedBox(height: 12),
            Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(20)), child: Text(difficulty.title, style: const TextStyle(color: appBlue, fontWeight: FontWeight.bold))),
            const SizedBox(height: 16),
            const Text('새 퍼즐을 시작하면 기존 게임의\n진행 기록이 삭제됩니다.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF64748B), height: 1.6)),
            const SizedBox(height: 26),
            Row(children: [
              Expanded(child: FilledButton(onPressed: () => Navigator.pop(ctx, true), style: FilledButton.styleFrom(backgroundColor: appBlue, minimumSize: const Size(0, 50)), child: const Text('시작'))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(ctx, false), style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)), child: const Text('취소'))),
            ]),
          ]),
        ),
      ),
    ),
  ) ?? false;
}
