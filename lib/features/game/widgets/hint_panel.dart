import '../../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';
import 'sudoku_grid_painter.dart';

Future<void> showSudokuHint(BuildContext context, GameController game) async {
  final hint = game.requestHint();
  final puzzle = game.puzzle;
  var stage = 0;
  final confirmed = await showDialog<bool>(context: context, barrierDismissible: false, builder: (ctx) => StatefulBuilder(
    builder: (context, setState) => PopScope(canPop: false, child: Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: Colors.white,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: SingleChildScrollView(child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(padding: const EdgeInsets.all(18), decoration: const BoxDecoration(color: Color(0xFFEAF2FF), shape: BoxShape.circle), child: const Icon(Icons.lightbulb_outline, size: 32, color: appBlue)),
            const SizedBox(height: 20),
            Text(hint?.title ?? '힌트', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Color(0xFF172B49))),
            if (hint != null) ...[
              const SizedBox(height: 12),
              Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(20)), child: Text('${stage+1} / ${hint.steps.length}', style: const TextStyle(color: appBlue, fontWeight: FontWeight.bold))),
              const SizedBox(height: 16),
              ConstrainedBox(constraints: const BoxConstraints(maxWidth: 288), child: AspectRatio(aspectRatio: 1, child: CustomPaint(
                foregroundPainter: SudokuGridPainter(MediaQuery.of(context).devicePixelRatio),
                child: GridView.count(
                crossAxisCount: 9, padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(),
                children: List.generate(81, (i) => Container(
                  decoration: BoxDecoration(color: stage == hint.steps.length - 1 && hint.targets.contains(i) ? const Color(0xFFFFD8A8) : hint.focus.contains(i) ? const Color(0xFFA9CBF5) : stage > 0 && hint.related.contains(i) ? const Color(0xFFEAF2FF) : Colors.white),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final value = game.board[i~/9][i%9];
                    if (value != 0) {
                      return Center(child: Text('$value', style: TextStyle(
                        fontSize: constraints.maxWidth * .55,
                        color: game.isWrong(i~/9,i%9) ? Colors.red : game.isFixed(i~/9,i%9) ? const Color(0xFF172B49) : appBlue,
                        fontWeight: game.isFixed(i~/9,i%9) ? FontWeight.w600 : FontWeight.w400,
                      )));
                    }
                    return const SizedBox.shrink();
                  }),
                )),
              )))),
              const SizedBox(height: 12),
              Wrap(alignment: WrapAlignment.center, spacing: 12, runSpacing: 6, children: [
                _hintLegend(const Color(0xFFA9CBF5), hint.answer != null ? '정답 대상' : '확인할 칸'),
                if (stage > 0 && hint.related.isNotEmpty) _hintLegend(const Color(0xFFEAF2FF), '풀이 근거'),
                if (stage == hint.steps.length - 1 && hint.targets.isNotEmpty) _hintLegend(const Color(0xFFFFD8A8), '후보 제거'),
              ]),
            ],
            const SizedBox(height: 16),
            if (hint != null) ...[
              Text(stage == 0 ? '관찰' : stage == hint.steps.length - 1 ? '결론' : '풀이 근거', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: appBlue)),
              const SizedBox(height: 8),
            ],
            Text(hint == null ? '현재 보드에서 새롭게 안내할 수 있는 힌트가 없습니다.' : hint.steps[stage], textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF64748B), height: 1.6)),
            const SizedBox(height: 26),
            Row(children: [
              Expanded(child: stage == 0
                ? const SizedBox(height: 50)
                : OutlinedButton(
                    onPressed: () => setState(() => stage--),
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 50)),
                    child: const Text('이전'),
                  )),
              const SizedBox(width: 12),
              Expanded(child: FilledButton(
                onPressed: () {
                  if (hint != null && stage < hint.steps.length - 1) {
                    setState(() => stage++);
                  } else {
                    Navigator.pop(ctx, true);
                  }
                },
                style: FilledButton.styleFrom(
                  backgroundColor: appBlue,
                  minimumSize: const Size(0, 50),
                ),
                child: Text(hint != null && stage < hint.steps.length - 1 ? '다음' : '닫기'),
              )),
            ]),
          ]),
        )),
      ),
    )),
  ));
  if (confirmed == true && hint != null && identical(puzzle, game.puzzle)) {
    game.applyHint(hint);
  }
}

Widget _hintLegend(Color color, String label) => Row(mainAxisSize: MainAxisSize.min, children: [
  Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
  const SizedBox(width: 5),
  Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF475569))),
]);
