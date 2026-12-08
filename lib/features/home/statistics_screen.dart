import '../../core/app_colors.dart';
import 'package:material_ui/material_ui.dart';
import '../game/sudoku_difficulty.dart';
import '../game/game_controller.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.game});
  final GameController game;
  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  SudokuDifficulty? _filter;
  bool _resetting = false;

  Future<void> _confirmReset() async {
    if (_resetting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        icon: const Icon(Icons.refresh_rounded, color: Color(0xFFDC2626), size: 32),
        title: const Text('통계 초기화', textAlign: TextAlign.center),
        content: const Text('모든 게임 기록과 통계를 초기화하시겠습니까?\n초기화된 기록은 복구할 수 없습니다.', textAlign: TextAlign.center),
        actionsPadding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF475569),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('취소'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('초기화'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _resetting = true);
    try {
      await widget.game.resetStatistics();
      if (!mounted) return;
      setState(() => _filter = null);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('통계가 초기화되었습니다.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('통계 초기화에 실패했습니다. 다시 시도해 주세요.')));
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  String _time(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
  String _date(String raw) {
    final d = DateTime.tryParse(raw)?.toLocal();
    if (d == null) return raw;
    return '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  @override
  Widget build(BuildContext context) {
    final hasRecords = widget.game.results.isNotEmpty || widget.game.totals.isNotEmpty;
    final rows = widget.game.results.where((r) => _filter == null || r['difficulty'] == _filter!.name).toList();
    final groups = widget.game.totals.entries
        .where((e) => _filter == null || e.key == _filter!.name)
        .map((e) => e.value).toList();
    int sum(String key) => groups.fold<int>(0, (a, t) => a + (t[key] ?? 0));
    final count = sum('count');
    final completedGroups = groups.where((t) => (t['count'] ?? 0) > 0);
    final best = count == 0 ? 0 : completedGroups.map((t) => t['best']!).reduce((a,b) => a < b ? a : b);
    final failed = sum('failed');
    final attempts = count + failed;
    final totalCount = widget.game.totals.values.fold<int>(0, (a,t) => a + (t['count'] ?? 0));
    int difficultyCount(SudokuDifficulty d) => widget.game.totals[d.name]?['count'] ?? 0;
    final metrics = <(String,String)>[
      ('전체 도전', '$attempts회'),
      ('완료 게임', '$count회'),
      ('실패 게임', '$failed회'),
      ('성공률', attempts == 0 ? '-' : '${(100 * count / attempts).toStringAsFixed(1)}%'),
      ('평균 시간', count == 0 ? '-' : _time((sum('seconds') / count).round())),
      ('최고 기록', count == 0 ? '-' : _time(best)),
      ('실수 없는 게임', "${sum('perfect')}회"),
      ('총 실수', "${sum('mistakes')}회"),
      ('총 힌트', "${sum('hints')}회"),
    ];
    return Scaffold(backgroundColor: Colors.white,
      appBar: AppBar(title: const Text('기록 및 통계'), centerTitle: true,
        backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChoiceChip(label: const Text('전체'), selected: _filter == null, onSelected: (_) => setState(() => _filter = null)),
            for (final d in SudokuDifficulty.values)
              ChoiceChip(label: Text(d.title), selected: _filter == d, onSelected: (_) => setState(() => _filter = d)),
          ]),
          const SizedBox(height: 20),
          LayoutBuilder(builder: (context, size) => GridView.count(
            crossAxisCount: size.maxWidth >= 700 ? 3 : 2,
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 2,
            children: [for (final m in metrics) Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFF1F5F9), borderRadius: BorderRadius.circular(16)),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(m.$1, style: const TextStyle(color: Color(0xFF64748B))),
                const SizedBox(height: 4),
                Text(m.$2, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF172B49))),
              ]),
            )],
          )),
          const SizedBox(height: 28),
          const Text('난이도별 완료 횟수', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          for (final d in SudokuDifficulty.values) Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(children: [
              SizedBox(width: 65, child: Text(d.title)),
              Expanded(child: LinearProgressIndicator(
                value: totalCount == 0 ? 0 : difficultyCount(d) / totalCount,
                color: appBlue, backgroundColor: const Color(0xFFE2E8F0))),
              const SizedBox(width: 12),
              Text('${difficultyCount(d)}회'),
            ])),
          const SizedBox(height: 28),
          const Text('최근 완료 이력 (최대 10개)', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          if (rows.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: Text('최근 완료 이력이 없습니다.'))),
          for (final r in rows) ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.check_circle_outline, color: appBlue),
            title: Text(SudokuDifficulty.values.byName(r['difficulty'] as String).title),
            subtitle: Text('${_date(r['completedAt'] as String)} · 실수 ${r['mistakes']}회 · 힌트 ${r['hints']}회'),
            trailing: Text(_time(r['seconds'] as int), style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 28),
          const Text('통계 관리', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.refresh_rounded, color: Color(0xFF475569), size: 26),
              const SizedBox(width: 12),
              const Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('통계 초기화', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF172B49))),
                  SizedBox(height: 4),
                  Text('누적 통계 및 게임 기록 삭제', style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
                ],
              )),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: hasRecords && !_resetting ? _confirmReset : null,
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFFDC2626),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  minimumSize: const Size(76, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(_resetting ? '처리 중' : '초기화'),
              ),
            ]),
          ),
        ]),
      ))));
  }
}
