import 'core/app_colors.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'features/home/home_screen.dart';

void main() {
  runApp(
    const ProviderScope(
      child: SudokuApp(),
    ),
  );
}

class SudokuApp extends StatelessWidget {
  const SudokuApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sudoku',
      theme: ThemeData(
        fontFamily: 'Roboto',
        fontFamilyFallback: const ['SudokuKorean'],
        useMaterial3: true,
        scaffoldBackgroundColor:
            const Color(0xFFF8FAFC),
        colorScheme: ColorScheme.fromSeed(
          seedColor: appBlue,
          brightness: Brightness.light,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
