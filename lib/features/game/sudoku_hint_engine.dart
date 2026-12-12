// Candidate validity is independent of player notes and the stored solution.
class SudokuHint {
  final String title;
  final List<String> steps;
  final List<int> focus;
  final int? answer;
  final List<int> related;
  final List<int> targets;
  final String? identity;
  final Set<int> removeNotes;
  const SudokuHint(this.title, this.steps, this.focus, {this.answer, this.related = const [], this.targets = const [], this.identity, this.removeNotes = const {}});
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
  static Iterable<List<int>> _choose(List<int> items, int count, [int start = 0]) sync* {
    if (count == 0) { yield <int>[]; return; }
    for (var i = start; i <= items.length - count; i++) {
      for (final tail in _choose(items, count - 1, i + 1)) {
        yield [items[i], ...tail];
      }
    }
  }

  SudokuHint? find(List<List<int>> board, {Set<String> excluded = const {}, List<List<Set<int>>>? notes, int? selected}) {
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
    final memo = notes?.expand((r) => r).toList();
    final order = [...ids]..sort((a,b) {
      int score(int i) => (i == selected ? 100 : 0) +
          ((memo?[i].isNotEmpty ?? false) ? 10 : 0);
      final cmp = score(b).compareTo(score(a));
      return cmp == 0 ? a.compareTo(b) : cmp;
    });
    // Only remove notes contradicted by placed digits. Missing notes are
    // not assumed to be errors: the player may have eliminated them logically.
    for (final i in order) {
      if (v[i] != 0 || memo == null) continue;
      final invalid = memo[i].difference(candidates[i]);
      if (invalid.isEmpty) continue;
      final key = 'memo:$i:${nums(invalid)}';
      if (excluded.contains(key)) continue;
      final blockers = _peerIds[i].where((j) => invalid.contains(v[j])).toList();
      return SudokuHint('메모 확인', [
        '파란색 칸에 작성하신 메모를 확인해 보세요.',
        '연한 파란색으로 표시된 칸에 ${nums(invalid)}이(가) 이미 있습니다. 같은 가로줄, 세로줄 또는 3×3 영역에서는 숫자가 중복될 수 없습니다.',
        '따라서 이 칸의 메모에서 ${nums(invalid)}을(를) 지울 수 있습니다.'
      ], [i], related: blockers, identity: key, removeNotes: invalid);
    }
    for (final i in order) {
      if (candidates[i].length != 1) continue;
      final key = 'answer:$i:${candidates[i].single}';
      if (excluded.contains(key)) continue;
      return SudokuHint('힌트', [if (memo?[i].isNotEmpty ?? false) '강조된 칸에 작성하신 메모(${nums(memo![i])})를 확인해 보세요.' else '강조된 칸을 살펴보세요.', '가로줄, 세로줄, 3×3 영역에 이미 입력된 숫자를 제외해 보세요.', '가능한 숫자는 ${candidates[i].single} 하나뿐입니다.'], [i], answer: candidates[i].single, related: _peerIds[i].where((j) => v[j] != 0).toList(), identity: key);
    }
    String unitName(int u) => u < 9 ? '가로줄' : u < 18 ? '세로줄' : '3×3 영역';
    final unitOrder = List<int>.generate(27, (i) => i)..sort((a,b) {
      final x = selected != null && units[a].contains(selected) ? 0 : 1;
      final y = selected != null && units[b].contains(selected) ? 0 : 1;
      return x == y ? a.compareTo(b) : x.compareTo(y);
    });
    for (final u in unitOrder) {
      for (final n in digits) {
        final hits = units[u].where((i)=>candidates[i].contains(n)).toList();
        if (hits.length != 1) continue;
        final key = 'answer:${hits.single}:$n';
        if (excluded.contains(key)) continue;
        final blockers = <int>{for (final i in units[u]) if (v[i] == 0 && i != hits.single) for (final j in _peerIds[i]) if (v[j] == n) j};
        return SudokuHint('힌트', ['파란색 칸이 속한 ${unitName(u)}에서 $n의 위치를 찾아보세요.', '연한 파란색으로 표시된 $n 때문에 이 ${unitName(u)}의 다른 빈칸에는 $n을 넣을 수 없습니다.', '따라서 파란색 칸에 $n을 입력할 수 있습니다.'], hits, answer: n, related: blockers.toList(), identity: key);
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
    // All deductions use legal candidates, never unverified player notes.
    SudokuHint? elimination(String kind, List<int> focus, List<int> targets,
        Set<int> removed, List<String> steps) {
      if (targets.isEmpty) return null;
      final key = '$kind:${focus.join(',')}:${targets.join(',')}:${nums(removed)}';
      if (excluded.contains(key)) return null;
      return SudokuHint('힌트', steps, focus, targets: targets, identity: key);
    }
    for (final size in [2, 3, 4]) {
      for (final u in unitOrder) {
        final unit = units[u];
        if (size > 2) {
          final eligible = unit.where((i) => candidates[i].length >= 2 && candidates[i].length <= size).toList();
          for (final cells in _choose(eligible, size)) {
            final union = <int>{for (final i in cells) ...candidates[i]};
            if (union.length != size) continue;
            final targets = unit.where((i) => !cells.contains(i) && union.any(candidates[i].contains)).toList();
            final hint = elimination('subset', cells, targets, union, [
              '파란색으로 표시된 $size개의 칸을 살펴보세요.',
              '같은 ${unitName(u)}에 있는 이 칸들의 가능한 숫자를 모두 합하면 ${nums(union)}뿐입니다.',
              '이 숫자들은 파란색 칸에 배정되므로 주황색 칸의 후보에서 제외할 수 있습니다.'
            ]);
            if (hint != null) return hint;
          }
        }
        if (size == 4) continue;
        for (final group in _choose(digits.toList(), size)) {
          final set = group.toSet();
          if (group.any((n) => !unit.any((i) => candidates[i].contains(n)))) continue;
          final cells = unit.where((i) => set.any(candidates[i].contains)).toList();
          if (cells.length != size) continue;
          final targets = cells.where((i) => candidates[i].difference(set).isNotEmpty).toList();
          final removed = <int>{for (final i in targets) ...candidates[i].difference(set)};
          final hint = elimination('hidden', cells, targets, removed, [
            '같은 ${unitName(u)}에서 ${nums(set)}이 들어갈 위치를 찾아보세요.',
            '이 숫자들은 표시된 $size개의 칸에만 들어갈 수 있습니다.',
            '따라서 표시된 칸에서는 ${nums(set)} 이외의 후보를 제외할 수 있습니다.'
          ]);
          if (hint != null) return hint;
        }
      }
    }
    for (var u = 0; u < 18; u++) {
      for (final n in digits) {
        final hits = units[u].where((i) => candidates[i].contains(n)).toList();
        if (hits.length < 2 || hits.length > 3) continue;
        int box(int i) => i ~/ 27 * 3 + i % 9 ~/ 3;
        final b = box(hits.first);
        if (!hits.every((i) => box(i) == b)) continue;
        final targets = units[18+b].where((i) => !units[u].contains(i) && candidates[i].contains(n)).toList();
        final hint = elimination('claim', hits, targets, {n}, [
          '강조된 줄에서 $n이 들어갈 수 있는 위치를 확인하세요.',
          '가능한 위치가 모두 같은 3×3 영역 안에 있습니다.',
          '따라서 주황색 칸에서는 $n을 제외할 수 있습니다.'
        ]);
        if (hint != null) return hint;
      }
    }
    for (final size in [2, 3]) {
      for (final row in [true, false]) {
        int base(int i) => row ? i ~/ 9 : i % 9;
        int cross(int i) => row ? i % 9 : i ~/ 9;
        for (final n in digits) {
          final hits = [for (var l=0;l<9;l++) units[row?l:l+9].where((i)=>candidates[i].contains(n)).toList()];
          final eligible = [for (var l=0;l<9;l++) if (hits[l].length>=2 && hits[l].length<=size) l];
          for (final lines in _choose(eligible, size)) {
            final cells = [for (final l in lines) ...hits[l]];
            final crosses = cells.map(cross).toSet();
            if (crosses.length != size) continue;
            final targets = ids.where((i)=>!lines.contains(base(i)) && crosses.contains(cross(i)) && candidates[i].contains(n)).toList();
            final hint = elimination('fish$size', cells, targets, {n}, [
              '파란색으로 표시된 $size개의 ${row ? '가로줄' : '세로줄'}에서 $n의 위치를 비교하세요.',
              '가능한 위치는 서로 교차하는 $size개의 줄에만 모여 있습니다.',
              '이 교차하는 줄의 나머지 주황색 칸에서는 $n을 제외할 수 있습니다.'
            ]);
            if (hint != null) return hint;
          }
        }
      }
    }
    final bivalue = order.where((i)=>candidates[i].length==2).toList();
    for (final pivot in bivalue) {
      final wings = bivalue.where((i)=>i!=pivot && peers(i,pivot) && candidates[i].intersection(candidates[pivot]).length==1).toList();
      for (final pair in _choose(wings, 2)) {
        final a = pair[0], b = pair[1];
        if (candidates[a].intersection(candidates[pivot]).single == candidates[b].intersection(candidates[pivot]).single) continue;
        final z = candidates[a].difference(candidates[pivot]);
        if (!candidates[b].contains(z.single)) continue;
        final targets = ids.where((i)=>i!=pivot && i!=a && i!=b && peers(i,a) && peers(i,b) && candidates[i].contains(z.single)).toList();
        final hint = elimination('wing', [pivot,a,b], targets, z, [
          '파란색 세 칸의 후보를 비교하세요. 가운데 역할을 하는 칸의 후보는 ${nums(candidates[pivot])}입니다.',
          '나머지 두 칸의 후보는 각각 ${nums(candidates[a])}, ${nums(candidates[b])}입니다. 첫 칸에 어느 숫자가 들어가더라도 두 칸 중 하나에는 ${z.single}이 들어갑니다.',
          '두 칸 모두와 같은 줄 또는 영역을 공유하는 주황색 칸에서는 ${z.single}을 제외할 수 있습니다.'
        ]);
        if (hint != null) return hint;
      }
    }
    // Offer a missing memo only when the number is logically forced.
    // Forced answers above already cover that case; do not restore arbitrary
    // candidates that the player may have eliminated intentionally.
    return null;
  }
}
