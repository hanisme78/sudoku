// Candidate analysis is independent of player notes and the stored solution.
class SudokuHint {
  final String title;
  final List<String> steps;
  final List<int> focus;
  final int? answer;
  final List<int> related;
  final List<int> targets;
  final String? identity;
  const SudokuHint(this.title, this.steps, this.focus, {this.answer, this.related = const [], this.targets = const [], this.identity});
}

class SudokuHintEngine {
  const SudokuHintEngine();
  static const digits = <int>{1,2,3,4,5,6,7,8,9};
  static bool peers(int a, int b) => a ~/ 9 == b ~/ 9 || a % 9 == b % 9 ||
      (a ~/ 27 == b ~/ 27 && a % 9 ~/ 3 == b % 9 ~/ 3);
  static String nums(Set<int> s) => (s.toList()..sort()).join(', ');
  static final _ids = List<int>.generate(81, (i) => i);
  static final _peerIds = [
    for (final i in _ids)
      List<int>.unmodifiable(_ids.where((j) => j != i && peers(i, j))),
  ];
  static final _units = <List<int>>[
      for (var r=0;r<9;r++) [for (var c=0;c<9;c++) r*9+c],
      for (var c=0;c<9;c++) [for (var r=0;r<9;r++) r*9+c],
      for (var b=0;b<9;b++) [for (var k=0;k<9;k++) (b~/3*3+k~/3)*9+b%3*3+k%3],
  ];
  SudokuHint? find(List<List<int>> board, {Set<String> excluded = const {}}) {
    final v = board.expand((r) => r).toList();
    final ids = _ids;
    final units = _units;
    final candidates = [
      for (final i in ids)
        if (v[i] != 0)
          <int>{}
        else
          digits.difference({for (final j in _peerIds[i]) v[j]}),
    ];
    for (final i in ids) {
      if (candidates[i].length != 1) continue;
      final key = 'answer:$i:${candidates[i].single}';
      if (excluded.contains(key)) continue;
      return SudokuHint('힌트', ['강조된 칸을 살펴보세요.', '가로줄, 세로줄, 3×3 영역에 이미 있는 숫자를 제외해 보세요.', '가능한 숫자는 ${candidates[i].single} 하나뿐입니다.'], [i], answer: candidates[i].single, related: _peerIds[i].toList(), identity: key);
    }
    for (var u=0;u<27;u++) {
      for (final n in digits) {
        final hits = units[u].where((i)=>candidates[i].contains(n)).toList();
        if (hits.length != 1) continue;
        final key = 'answer:${hits.single}:$n';
        if (excluded.contains(key)) continue;
        return SudokuHint('힌트', ['강조된 칸과 주변 영역을 살펴보세요.', '이 영역에서 $n이 들어갈 수 있는 칸을 찾아보세요.', '$n은 강조된 칸에만 들어갈 수 있습니다.'], hits, answer: n, related: units[u].toList(), identity: key);
      }
    }
    for (var u=0;u<27;u++) {
      final pairs = units[u].where((i)=>candidates[i].length==2).toList();
      for (final a in pairs) {
        final same = pairs.where((b)=>candidates[a].containsAll(candidates[b])).toList();
        if (same.length!=2 || same.first!=a) continue;
        final s = candidates[a];
        final targets = units[u].where((i)=>!same.contains(i)&&s.any(candidates[i].contains)).toList();
        if (targets.isEmpty) continue;
        final key = 'pair:$u:${same.join(',')}:${nums(s)}:${targets.join(',')}';
        if (excluded.contains(key)) continue;
        return SudokuHint('힌트', ['강조된 두 칸의 후보 숫자를 살펴보세요.', '파란색 칸의 후보는 ${nums(s)}로 같습니다.', '두 숫자는 이 두 칸에 배정됩니다. 주황색 칸에서 해당 후보를 제외할 수 있습니다.'], same, related: units[u].toList(), targets: targets, identity: key);
      }
    }
    for (var u=18;u<27;u++) {
      for (final n in digits) {
        final hits = units[u].where((i)=>candidates[i].contains(n)).toList();
        if (hits.length<2 || hits.length>3) continue;
        for (final row in [true,false]) {
          final line = row ? hits.first~/9 : hits.first%9;
          if (!hits.every((i)=>(row?i~/9:i%9)==line)) continue;
          final targets = units[row?line:line+9].where((i)=>!units[u].contains(i)&&candidates[i].contains(n)).toList();
          if (targets.isEmpty) continue;
          final key = 'point:$u:$row:$line:$n:${hits.join(',')}:${targets.join(',')}';
          if (excluded.contains(key)) continue;
          return SudokuHint('힌트', ['강조된 영역에서 후보의 위치를 살펴보세요.', '$n의 후보가 파란색으로 강조된 같은 줄의 칸에만 있습니다.', '따라서 주황색 칸에서 $n을 제외할 수 있습니다.'], hits, related: units[u].toList(), targets: targets, identity: key);
        }
      }
    }
    return null;
  }
}
