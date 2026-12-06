enum SudokuDifficulty {
  beginner,
  easy,
  medium,
  hard,
  expert,
}

extension SudokuDifficultyInfo on SudokuDifficulty {
  String get title {
    switch (this) {
      case SudokuDifficulty.beginner:
        return '입문';
      case SudokuDifficulty.easy:
        return '쉬움';
      case SudokuDifficulty.medium:
        return '보통';
      case SudokuDifficulty.hard:
        return '어려움';
      case SudokuDifficulty.expert:
        return '전문가';
    }
  }

  String get englishTitle {
    switch (this) {
      case SudokuDifficulty.beginner:
        return 'Beginner';
      case SudokuDifficulty.easy:
        return 'Easy';
      case SudokuDifficulty.medium:
        return 'Medium';
      case SudokuDifficulty.hard:
        return 'Hard';
      case SudokuDifficulty.expert:
        return 'Expert';
    }
  }

  int get targetClues {
    switch (this) {
      case SudokuDifficulty.beginner:
        return 45;
      case SudokuDifficulty.easy:
        return 38;
      case SudokuDifficulty.medium:
        return 32;
      case SudokuDifficulty.hard:
        return 27;
      case SudokuDifficulty.expert:
        return 23;
    }
  }
}
