import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show WidgetsBinding, WidgetsBindingObserver, AppLifecycleState;
import 'sudoku_engine.dart';
import 'sudoku_hint_engine.dart';
import 'sudoku_difficulty.dart';

class GameController extends ChangeNotifier with WidgetsBindingObserver {
  GameController() {
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      persist();
    }
  }
  final _engine = SudokuEngine();
  SudokuDifficulty difficulty = SudokuDifficulty.medium;
  SudokuPuzzle? puzzle;
  late List<List<int>> board;
  late List<List<Set<int>>> notes;
  int? selectedRow, selectedCol;
  bool noteMode = false;
  int mistakes = 0, hintsUsed = 0;
  final _shownHints = <String>{};
  final _clock = Stopwatch();
  final _timeChanges = ValueNotifier<int>(0);
  ValueListenable<int> get timeChanges => _timeChanges;
  static const _checkpointInterval = 5;
  int _lastCheckpoint = 0;
  void _tick(Timer timer) {
    final elapsed = seconds;
    _timeChanges.value = elapsed;
    if (elapsed - _lastCheckpoint >= _checkpointInterval) {
      persist();
    }
  }
  int _offset = 0;
  bool _isPaused = false;
  bool get isPaused => _isPaused;
  static const mistakeLimit = 3;
  bool get isFailed => isReady && !isCompleted && mistakes >= mistakeLimit;
  int get remainingChances => (mistakeLimit - mistakes).clamp(0, mistakeLimit).toInt();

  void pauseGame() {
    if (!isReady || isCompleted || isFailed || _isPaused) return;
    _isPaused = true;
    pause();
  }

  void resumeGame() {
    if (!_isPaused) return;
    _isPaused = false;
    resume();
    notifyListeners();
  }
  final List<Map<String, dynamic>> _results = [];
  List<Map<String, dynamic>> get results => List.unmodifiable(
    _results.map((r) => Map<String, dynamic>.unmodifiable(r)));
  static const _statisticsKey = 'sudoku.statistics.v2';
  static const _recentLimit = 10;
  final Map<String, Map<String, int>> _totals = {};
  Map<String, Map<String, int>> get totals => {
    for (final entry in _totals.entries)
      entry.key: Map<String, int>.unmodifiable(entry.value),
  };
  void _accumulate(Map<String, dynamic> result) {
    final t = _totals.putIfAbsent(result['difficulty'] as String, () => {
      'count': 0, 'seconds': 0, 'best': 0, 'perfect': 0,
      'mistakes': 0, 'hints': 0,
    });
    final time = result['seconds'] as int;
    if (t['count'] == 0 || time < t['best']!) {
      t['best'] = time;
    }
    t['count'] = t['count']! + 1;
    t['seconds'] = t['seconds']! + time;
    t['mistakes'] = t['mistakes']! + (result['mistakes'] as int);
    t['hints'] = t['hints']! + (result['hints'] as int);
    if (result['mistakes'] == 0) {
      t['perfect'] = t['perfect']! + 1;
    }
  }
  void _recordFailure() {
    final t = _totals.putIfAbsent(difficulty.name, () => {
      'count': 0, 'seconds': 0, 'best': 0, 'perfect': 0,
      'mistakes': 0, 'hints': 0,
    });
    t['failed'] = (t['failed'] ?? 0) + 1;
    final snapshot = _statisticsSnapshot();
    _writes = _writes.then((_) => _saveStatistics(snapshot))
        .catchError((Object e) { debugPrint('Sudoku history save failed: $e'); });
  }
  void _trimResults() {
    if (_results.length > _recentLimit) {
      _results.removeRange(_recentLimit, _results.length);
    }
  }
  Future<void> _saveStatistics(String snapshot) async {
    final prefs = _prefs;
    if (prefs == null) return;
    if (!await prefs.setString(_statisticsKey, snapshot)) {
      throw StateError('Statistics save failed');
    }
    await prefs.remove('sudoku.results.v1');
  }
  String _statisticsSnapshot() => jsonEncode({
    'totals': _totals, 'recent': _results,
  });
  Future<void> resetStatistics() async {
    if (_prefs == null) throw StateError('Statistics storage unavailable');
    // Serialize the reset after all previously queued saves.
    final reset = _writes.then((_) async {
      await _saveStatistics(jsonEncode({'totals': {}, 'recent': []}));
      _totals.clear();
      _results.clear();
      notifyListeners();
    });
    _writes = reset.catchError((Object e) {
      debugPrint('Sudoku statistics reset failed: $e');
    });
    await reset;
  }
  bool _recorded = false;
  bool loaded = false;
  SharedPreferences? _prefs;
  Future<void> _writes = Future.value();
  bool get hasSavedGame => isReady && !isCompleted;
  Future<void> load() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      try {
        final saved = _prefs!.getString(_statisticsKey);
        if (saved != null) {
          final data = jsonDecode(saved) as Map<String, dynamic>;
          for (final entry in (data['totals'] as Map).entries) {
            _totals[entry.key as String] = Map<String, int>.from(entry.value as Map);
          }
          _results.addAll((data['recent'] as List)
              .map((r) => Map<String, dynamic>.from(r as Map)));
          _trimResults();
        } else {
          final rawResults = _prefs!.getString('sudoku.results.v1');
          if (rawResults != null) {
            _results.addAll((jsonDecode(rawResults) as List)
                .map((r) => Map<String, dynamic>.from(r as Map)));
            for (final result in _results) {
              _accumulate(result);
            }
            _trimResults();
            await _saveStatistics(_statisticsSnapshot());
          }
        }
      } catch (e) { debugPrint('Sudoku history load failed: $e'); }
      final raw = _prefs!.getString('sudoku.active.v1');
      if (raw != null) {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        List<List<int>> grid(dynamic v) => (v as List).map((r) => List<int>.from(r as List)).toList();
        difficulty = SudokuDifficulty.values.byName(m['difficulty'] as String);
        puzzle = SudokuPuzzle(puzzle: grid(m['puzzle']), solution: grid(m['solution']), difficulty: difficulty);
        board = grid(m['board']);
        notes = (m['notes'] as List).map((r) => (r as List).map((v) => Set<int>.from(v as List)).toList()).toList();
        mistakes = m['mistakes'] as int; hintsUsed = m['hints'] as int;
        _shownHints.clear();
        final shown = m['shownHints'];
        if (shown is List) _shownHints.addAll(shown.whereType<String>());
        _offset = m['seconds'] as int;
        selectedRow = m['row'] as int?; selectedCol = m['col'] as int?;
        noteMode = m['noteMode'] as bool;
      }
    } catch (_) { puzzle = null; }
    loaded = true; persist(); notifyListeners();
  }
  int get seconds => _offset + _clock.elapsed.inSeconds;
  void persist() {
    if (!isReady || _prefs == null) return;
    final value = isCompleted ? null : jsonEncode({'difficulty':difficulty.name,'puzzle':puzzle!.puzzle,'solution':puzzle!.solution,'board':board,'notes':notes.map((r)=>r.map((v)=>v.toList()).toList()).toList(),'mistakes':mistakes,'hints':hintsUsed,'shownHints':_shownHints.toList(),'seconds':seconds,'row':selectedRow,'col':selectedCol,'noteMode':noteMode});
    _lastCheckpoint = seconds;
    final prefs = _prefs!;
    _writes = _writes.then((_) async {
      final saved = value == null
          ? await prefs.remove('sudoku.active.v1')
          : await prefs.setString('sudoku.active.v1', value);
      if (!saved) {
        throw StateError('Active game save failed');
      }
    }).catchError((Object e) {
      debugPrint('Sudoku save failed: $e');
    });
  }
  Future<void> flushPendingWrites() async {
    persist();
    await _writes;
  }
  void resume() { if (!hasSavedGame || isFailed || _isPaused) return; _clock.start(); _timer?.cancel(); _timer = Timer.periodic(const Duration(seconds:1), _tick); }
  void pause() { _clock.stop(); _timer?.cancel(); persist(); _timeChanges.value = seconds; notifyListeners(); }
  bool isWrong(int r,int c) => board[r][c] != 0 && board[r][c] != puzzle!.solution[r][c];
  int? _wrongRow, _wrongCol;
  void _clearConflict() { _wrongRow = _wrongCol = null; }
  bool conflicts(int r, int c) {
    final wr = _wrongRow, wc = _wrongCol;
    if (wr == null || wc == null || !isWrong(wr, wc)) return false;
    if (r == wr && c == wc) return false;
    return board[r][c] == board[wr][wc] &&
        (r == wr || c == wc || (r ~/ 3 == wr ~/ 3 && c ~/ 3 == wc ~/ 3));
  }

  Timer? _timer;
  final _history = <({int index, int value, int noteMask, List<int> removedPeers, int placedNumber})>[];
  bool get isReady => puzzle != null;
  bool get canUndo => _history.isNotEmpty && !isCompleted && !isFailed;
  bool get isCompleted {
    final solution = puzzle?.solution;
    if (solution == null) return false;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        if (board[r][c] != solution[r][c]) return false;
      }
    }
    return true;
  }
  String get elapsed { final s = seconds; return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}'; }
  List<int> remainingCounts() {
    final counts = List<int>.filled(10, 9);
    final solution = puzzle?.solution;
    if (solution == null) return counts;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        final n = board[r][c];
        if (n >= 1 && n <= 9 && n == solution[r][c]) {
          counts[n]--;
        }
      }
    }
    return counts;
  }
  int remaining(int n) => n >= 1 && n <= 9 ? remainingCounts()[n] : 9;
  void startNewGame({SudokuDifficulty? newDifficulty}) {
    if (_isPaused) return;
    difficulty = newDifficulty ?? difficulty;
    puzzle = _engine.generate(difficulty: difficulty);
    _resetAttempt();
  }
  void retryGame() {
    if (!isFailed) return;
    _resetAttempt();
  }
  void _resetAttempt() {
    _recorded = false;
    _isPaused = false;
    board = puzzle!.puzzle.map((r) => List<int>.from(r)).toList();
    notes = List.generate(9, (_) => List.generate(9, (_) => <int>{}));
    selectedRow = selectedCol = null;
    _clearConflict();
    noteMode = false; mistakes = hintsUsed = 0; _history.clear(); _shownHints.clear();
    _offset = 0; _clock..reset()..start();
    _timeChanges.value = seconds;
    _timer?.cancel(); _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    persist(); notifyListeners();
  }
  void selectCell(int r, int c) { if (_isPaused || isFailed) return; selectedRow = r; selectedCol = c; persist(); notifyListeners(); }
  bool isFixed(int r, int c) => puzzle!.puzzle[r][c] != 0;
  void toggleNoteMode() { if (_isPaused || isFailed) return; noteMode = !noteMode; persist(); notifyListeners(); }
  void _save(int r, int c, {int placedNumber = 0}) {
    var mask = 0;
    for (final n in notes[r][c]) {
      mask |= 1 << n;
    }
    final removedPeers = <int>[];
    if (placedNumber != 0) {
      for (var i = 0; i < 9; i++) {
        for (var j = 0; j < 9; j++) {
          if (i == r && j == c) continue;
          if ((i == r || j == c ||
              (i ~/ 3 == r ~/ 3 && j ~/ 3 == c ~/ 3)) &&
              notes[i][j].contains(placedNumber)) {
            removedPeers.add(i * 9 + j);
          }
        }
      }
    }
    _history.add((index: r * 9 + c, value: board[r][c],
      noteMask: mask, removedPeers: removedPeers, placedNumber: placedNumber));
  }
  void undo() {
    if (_isPaused || !canUndo) return;
    _clearConflict();
    final old = _history.removeLast();
    final r = old.index ~/ 9, c = old.index % 9;
    board[r][c] = old.value;
    notes[r][c] = {for (var n = 1; n <= 9; n++)
      if ((old.noteMask & (1 << n)) != 0) n};
    for (final i in old.removedPeers) {
      notes[i ~/ 9][i % 9].add(old.placedNumber);
    }
    persist(); notifyListeners();
  }
  void _place(int r, int c, int n) {
    board[r][c] = n; notes[r][c].clear();
    for (var i = 0; i < 9; i++) { for (var j = 0; j < 9; j++) { if (i == r || j == c || (i ~/ 3 == r ~/ 3 && j ~/ 3 == c ~/ 3)) notes[i][j].remove(n); } }
    if (isCompleted) {
      _clock.stop(); _timer?.cancel();
      if (!_recorded) {
        _recorded = true;
        _results.insert(0, {'difficulty': difficulty.name, 'seconds': seconds,
          'mistakes': mistakes, 'hints': hintsUsed,
          'completedAt': DateTime.now().toIso8601String()});
        _accumulate(_results.first);
        _trimResults();
        final snapshot = _statisticsSnapshot();
        _writes = _writes.then((_) => _saveStatistics(snapshot))
            .catchError((Object e) { debugPrint('Sudoku history save failed: $e'); });
      }
    }
  }
  void enterNumber(int n) {
    if (_isPaused || !isReady || isCompleted || isFailed || selectedRow == null || selectedCol == null || n < 0 || n > 9) return;
    final r = selectedRow!, c = selectedCol!;
    if (isFixed(r,c)) return;
    _clearConflict();
    if (n == 0) { _save(r, c); board[r][c] = 0; notes[r][c].clear(); }
    else if (noteMode) { if (board[r][c] != 0) { notifyListeners(); return; } _save(r, c); if (!notes[r][c].add(n)) notes[r][c].remove(n); }
    else if (n != puzzle!.solution[r][c]) { if (board[r][c] == n) { notifyListeners(); return; } _save(r, c); mistakes++; _wrongRow = r; _wrongCol = c; board[r][c] = n; notes[r][c].clear(); }
    else { if (board[r][c] == n) { notifyListeners(); return; } _save(r, c, placedNumber: n); _place(r,c,n); }
    if (isFailed) {
      _clock.stop();
      _timer?.cancel();
      _timeChanges.value = seconds;
      _recordFailure();
    }
    persist(); notifyListeners();
  }
  SudokuHint? requestHint() {
    if (_isPaused || !isReady || isCompleted || isFailed) return null;
    for (var r = 0; r < 9; r++) {
      for (var c = 0; c < 9; c++) {
        if (isWrong(r,c)) {
          return SudokuHint('오답 확인', ['강조된 칸에 잘못 입력된 숫자가 있습니다. 먼저 확인해 주세요.'], [r*9+c]);
        }
      }
    }
    final hint = const SudokuHintEngine().find(board, excluded: _shownHints, notes: notes,
        selected: selectedRow == null || selectedCol == null
            ? null : selectedRow! * 9 + selectedCol!);
    if (hint != null) {
      final identity = hint.identity;
      if (identity != null) _shownHints.add(identity);
      hintsUsed++; persist(); notifyListeners();
    }
    return hint;
  }
  void applyHint(SudokuHint hint) {
    if (_isPaused || !isReady || isCompleted || isFailed || hint.focus.isEmpty) return;
    final i = hint.focus.first;
    final r = i ~/ 9, c = i % 9;
    final n = hint.answer;
    if (hint.removeNotes.isNotEmpty) {
      if (isFixed(r,c) || board[r][c] != 0) return;
      final invalid = hint.removeNotes.where((n) =>
          notes[r][c].contains(n) && List.generate(81, (j) => j).any((j) =>
              j != i && SudokuHintEngine.peers(i,j) && board[j~/9][j%9] == n)).toSet();
      if (invalid.isEmpty) return;
      _save(r,c);
      notes[r][c].removeAll(invalid);
      selectedRow = r; selectedCol = c;
      persist(); notifyListeners();
      return;
    }
    if (n == null) { selectCell(r, c); return; }
    if (isFixed(r,c) || board[r][c] != 0 || puzzle!.solution[r][c] != n) return;
    _save(r, c, placedNumber: n);
    _clearConflict();
    selectedRow = r; selectedCol = c;
    _place(r,c,n);
    persist(); notifyListeners();
  }
  void changeDifficulty(SudokuDifficulty value) => startNewGame(newDifficulty: value);
  @override void dispose() { WidgetsBinding.instance.removeObserver(this); _timer?.cancel(); _clock.stop(); _timeChanges.dispose(); super.dispose(); }
}
