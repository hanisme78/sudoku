
import 'dart:math';

import 'sudoku_difficulty.dart';

class SudokuPuzzle {
  final List<List<int>> puzzle;
  final List<List<int>> solution;
  final SudokuDifficulty difficulty;

  const SudokuPuzzle({
    required this.puzzle,
    required this.solution,
    required this.difficulty,
  });

  int get clueCount =>
      puzzle.expand((row) => row).where((n) => n != 0).length;
}

class SudokuEngine {
  final Random _random;

  SudokuEngine({Random? random})
      : _random = random ?? Random();

  SudokuPuzzle generate({
    SudokuDifficulty difficulty = SudokuDifficulty.medium,
  }) {
    final solution = _generateSolvedBoard();
    final puzzle = _copyBoard(solution);

    _removeNumbers(
      puzzle,
      targetClues: difficulty.targetClues,
    );

    return SudokuPuzzle(
      puzzle: puzzle,
      solution: solution,
      difficulty: difficulty,
    );
  }

  List<List<int>> _generateSolvedBoard() {
    const size = 9;

    final bands = _shuffle([0, 1, 2]);
    final stacks = _shuffle([0, 1, 2]);

    final rows = <int>[];
    final cols = <int>[];

    for (final band in bands) {
      for (final i in _shuffle([0, 1, 2])) {
        rows.add(band * 3 + i);
      }
    }

    for (final stack in stacks) {
      for (final i in _shuffle([0, 1, 2])) {
        cols.add(stack * 3 + i);
      }
    }

    final digits = _shuffle(
      List.generate(size, (i) => i + 1),
    );

    return List.generate(9, (r) {
      return List.generate(9, (c) {
        final pattern =
            (rows[r] * 3 + rows[r] ~/ 3 + cols[c]) % 9;

        return digits[pattern];
      });
    });
  }

  void _removeNumbers(
    List<List<int>> board, {
    required int targetClues,
  }) {
    final positions = _shuffle(
      List.generate(81, (i) => i),
    );

    var clues = 81;

    for (final position in positions) {
      if (clues <= targetClues) break;

      final row = position ~/ 9;
      final col = position % 9;

      final previous = board[row][col];
      board[row][col] = 0;

      final count = _countSolutions(
        _copyBoard(board),
        limit: 2,
      );

      if (count == 1) {
        clues--;
      } else {
        board[row][col] = previous;
      }
    }
  }

  int _countSolutions(
    List<List<int>> board, {
    int limit = 2,
  }) {
    var count = 0;

    void solve() {
      if (count >= limit) return;

      var bestRow = -1;
      var bestCol = -1;
      List<int>? bestCandidates;

      for (var r = 0; r < 9; r++) {
        for (var c = 0; c < 9; c++) {
          if (board[r][c] != 0) continue;

          final candidates = <int>[];

          for (var n = 1; n <= 9; n++) {
            if (_isSafe(board, r, c, n)) {
              candidates.add(n);
            }
          }

          if (candidates.isEmpty) return;

          if (bestCandidates == null ||
              candidates.length < bestCandidates.length) {
            bestRow = r;
            bestCol = c;
            bestCandidates = candidates;
          }
        }
      }

      if (bestCandidates == null) {
        count++;
        return;
      }

      for (final number in bestCandidates) {
        board[bestRow][bestCol] = number;
        solve();
        board[bestRow][bestCol] = 0;

        if (count >= limit) return;
      }
    }

    solve();
    return count;
  }

  bool _isSafe(
    List<List<int>> board,
    int row,
    int col,
    int number,
  ) {
    for (var i = 0; i < 9; i++) {
      if (board[row][i] == number ||
          board[i][col] == number) {
        return false;
      }
    }

    final startRow = (row ~/ 3) * 3;
    final startCol = (col ~/ 3) * 3;

    for (var r = startRow; r < startRow + 3; r++) {
      for (var c = startCol; c < startCol + 3; c++) {
        if (board[r][c] == number) return false;
      }
    }

    return true;
  }

  List<List<int>> _copyBoard(List<List<int>> board) =>
      board.map((row) => List<int>.from(row)).toList();

  List<T> _shuffle<T>(List<T> values) =>
      List<T>.from(values)..shuffle(_random);
}
