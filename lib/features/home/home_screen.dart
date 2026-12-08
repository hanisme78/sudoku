import '../../core/pwa_update_stub.dart' if (dart.library.js_interop) '../../core/pwa_update_web.dart';
import '../../core/app_version.dart';
import '../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../game/game_screen.dart';
import 'statistics_screen.dart';
import '../game/sudoku_difficulty.dart';
import '../game/widgets/new_game_dialog.dart';

const _blue = appBlue;
const _ink = Color(0xFF172B49);
const _muted = Color(0xFF64748B);

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final game = ref.watch(gameControllerProvider);
    Future<void> open() async {
      game.resume();
      await Navigator.of(context).push(PageRouteBuilder<void>(
        pageBuilder: (_, _, _) => const GameScreen(),
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
      ));
      game.pause();
    }
    Future<void> start(SudokuDifficulty difficulty) async {
      if (game.hasSavedGame && !await confirmNewGame(context, difficulty)) return;
      if (!context.mounted) return;
      game.startNewGame(newDifficulty: difficulty);
      await open();
    }
    final hero = Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2459BD), Color(0xFF4989EF)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(28)),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
        const Text('Sudoku', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: -2)),
        const Text('하루의 작은 두뇌 운동', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16)),
        const SizedBox(height: 26),
        Center(child: SizedBox(width: 144, height: 144, child: GridView.count(padding: EdgeInsets.zero, physics: const NeverScrollableScrollPhysics(), crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4, children: List.generate(9, (i) => Container(decoration: BoxDecoration(color: i == 4 ? Colors.white : const Color(0x33FFFFFF), borderRadius: BorderRadius.circular(8)), alignment: Alignment.center, child: Text(['8','','3','','5','','2','','9'][i], style: TextStyle(color: i == 4 ? _blue : Colors.white, fontSize: 25, fontWeight: FontWeight.bold))))))),
        const SizedBox(height: 20),
        const Text('나만의 속도로, 언제 어디서나.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70)),
      ]),
    );
    final controls = Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      if (!game.loaded) const Center(child: CircularProgressIndicator()) else ...[
        if (game.hasSavedGame) ...[
          Material(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(20), child: InkWell(borderRadius: BorderRadius.circular(20), onTap: open, child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
            const CircleAvatar(backgroundColor: _blue, foregroundColor: Colors.white, child: Icon(Icons.play_arrow_rounded)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('계속하기', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: _ink)), const SizedBox(height: 4), ValueListenableBuilder<int>(valueListenable: game.timeChanges, builder: (context, value, child) => Text('${game.difficulty.title} · ${game.elapsed}', style: const TextStyle(color: _muted)))])),
            const Icon(Icons.chevron_right_rounded, color: _blue),
          ])))),
          const SizedBox(height: 28),
        ],
        const Text('새 게임', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: _ink)),
        const SizedBox(height: 4),
        const Text('원하는 난이도를 선택하세요.', style: TextStyle(color: _muted)),
        const SizedBox(height: 16),
        for (final d in SudokuDifficulty.values) ...[
          _DifficultyTile(difficulty: d, onTap: () => start(d)),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => StatisticsScreen(results: game.results, totals: game.totals),
          )),
          icon: const Icon(Icons.bar_chart_rounded),
          label: const Text('기록 및 통계'),
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
        ),
      ],
    ]);
    return Scaffold(bottomNavigationBar: _UpdateFooter(ready: game.loaded, save: game.flushPendingWrites), body: SafeArea(child: LayoutBuilder(builder: (context, size) {
      final wide = size.maxWidth >= 800;
      return Center(child: SingleChildScrollView(padding: EdgeInsets.all(wide ? 40 : 20), child: ConstrainedBox(constraints: BoxConstraints(maxWidth: wide ? 1000 : 460), child: wide ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: hero), const SizedBox(width: 40), Expanded(child: controls)]) : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [hero, const SizedBox(height: 28), controls]))));
    })));
  }
}

class _DifficultyTile extends StatelessWidget {
  const _DifficultyTile({required this.difficulty, required this.onTap});
  final SudokuDifficulty difficulty;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final level = difficulty.index + 1;
    const descriptions = ['가볍게 시작하기', '기본기를 다지는 퍼즐', '적당한 두뇌 운동', '집중력이 필요한 도전', '숙련자를 위한 도전'];
    return Material(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE2E8F0))), child: InkWell(borderRadius: BorderRadius.circular(16), onTap: onTap, child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14), child: Row(children: [
      SizedBox(width: 48, height: 38, child: Row(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: List.generate(5, (i) => Container(width: 5, height: 12.0 + i * 5, margin: const EdgeInsets.symmetric(horizontal: 2), decoration: BoxDecoration(color: i < level ? _blue : const Color(0xFFE2E8F0), borderRadius: BorderRadius.circular(3)))))),
      const SizedBox(width: 14),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(difficulty.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: _ink)), const SizedBox(height: 3), Text(descriptions[difficulty.index], style: const TextStyle(fontSize: 12, color: _muted))])),
      const Icon(Icons.chevron_right_rounded, color: _muted),
    ]))));
  }
}

class _UpdateFooter extends StatefulWidget {
  const _UpdateFooter({required this.ready, required this.save});
  final bool ready;
  final Future<void> Function() save;
  @override
  State<_UpdateFooter> createState() => _UpdateFooterState();
}

class _UpdateFooterState extends State<_UpdateFooter> {
  bool _busy = false;
  bool _checked = false;
  @override
  void initState() {
    super.initState();
    _schedule();
  }
  @override
  void didUpdateWidget(covariant _UpdateFooter oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }
  void _schedule() {
    if (!widget.ready || _checked) return;
    _checked = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _check(false);
    });
  }
  Future<void> _check(bool manual) async {
    if (_busy || !widget.ready) return;
    setState(() => _busy = true);
    try {
      final status = await checkPwaUpdate();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      if (status == 'available') {
        final accept = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
          title: const Text('새로운 버전이 있습니다'),
          content: const Text('최신 버전으로 업데이트하시겠습니까? 게임 및 통계 데이터는 유지됩니다.'),
          actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('나중에')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('업데이트'))],
        ));
        if (accept == true && mounted) {
          await widget.save();
          final ok = await applyPwaUpdate();
          if (mounted && !ok) _notice('업데이트를 적용하지 못했습니다. 다시 시도해 주세요.');
        }
      } else if (manual) {
        _notice(status == 'current' ? '현재 최신 버전입니다.' : status == 'unsupported' ? '배포된 웹 앱에서 업데이트를 확인할 수 있습니다.' : '업데이트 확인에 실패했습니다. 인터넷 연결을 확인해 주세요.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
  void _notice(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 20, 12),
    child: Align(alignment: Alignment.centerRight, heightFactor: 1, child: TextButton(
      onPressed: _busy || !widget.ready ? null : () => _check(true),
      child: Text(_busy ? '업데이트 확인 중…' : 'v$appVersion', style: const TextStyle(color: _muted, fontSize: 14)),
    )),
  ));
}
