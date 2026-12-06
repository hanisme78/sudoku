import 'package:material_ui/material_ui.dart';

class SudokuGridPainter extends CustomPainter {
  final double dpr;
  const SudokuGridPainter(this.dpr);

  @override
  void paint(Canvas canvas, Size size) {
    // Filled strips avoid half-pixel stroke edges and doubled cell borders.
    for (final thick in [false, true]) {
      final pixels = ((thick ? 3.0 : 2.0) * dpr).round().clamp(1, 100).toInt();
      final width = pixels / dpr;
      final paint = Paint()
        ..color = thick ? const Color(0xFF34445B) : const Color(0xFFCBD5E1)
        ..isAntiAlias = false;
      double start(double extent, int i) {
        final raw = ((extent * i / 9 - width / 2) * dpr).round() / dpr;
        return raw.clamp(0.0, extent - width).toDouble();
      }
      for (var i = 0; i <= 9; i++) {
        if ((i % 3 == 0) != thick) continue;
        canvas.drawRect(Rect.fromLTWH(start(size.width, i), 0, width, size.height), paint);
        canvas.drawRect(Rect.fromLTWH(0, start(size.height, i), size.width, width), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant SudokuGridPainter oldDelegate) => oldDelegate.dpr != dpr;
}

