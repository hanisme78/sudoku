import '../../../core/app_colors.dart';
import 'package:flutter/foundation.dart' show ValueNotifier, kIsWeb, defaultTargetPlatform, TargetPlatform, debugPrint;
import 'package:flutter/gestures.dart' show kPrimaryButton, PointerDeviceKind;
import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';
import 'hint_panel.dart';
import 'sudoku_grid_painter.dart';
import '../sudoku_difficulty.dart';
const blue = appBlue;

bool _useDirectTouch(BuildContext context) => kIsWeb &&
    defaultTargetPlatform == TargetPlatform.iOS &&
    MediaQuery.of(context).orientation == Orientation.landscape &&
    MediaQuery.of(context).size.width >= 800;

// Opt-in diagnostics, including release builds with --dart-define.
const _touchTrace = bool.fromEnvironment('SUDOKU_TOUCH_TRACE');

class _DirectTap extends StatefulWidget {
  final VoidCallback? onTap;
  final String label;
  final Widget child;
  const _DirectTap({required this.onTap, required this.label, required this.child});
  @override
  State<_DirectTap> createState() => _DirectTapState();
}

class _DirectTapState extends State<_DirectTap> {
  int? _pointer;
  Offset? _origin;
  bool _moved = false;
  bool _acceptedOnDown = false;
  void _trace(String event, int pointer) {
    if (_touchTrace) debugPrint('Sudoku touch ${widget.label}: $event #$pointer');
  }
  void _reset() { _pointer = null; _origin = null; _moved = false; _acceptedOnDown = false; }
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: widget.onTap != null,
    onTap: widget.onTap,
    child: Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) {
        _trace('down ${event.kind}', event.pointer);
        if (_pointer != null) { _moved = true; return; }
        if (widget.onTap == null || event.buttons != kPrimaryButton) return;
        _pointer = event.pointer;
        _origin = event.position;
        _moved = false;
        if (event.kind == PointerDeviceKind.stylus ||
            event.kind == PointerDeviceKind.invertedStylus) {
          _acceptedOnDown = true;
          _trace('accepted stylus down', event.pointer);
          widget.onTap!();
        }
      },
      onPointerMove: (event) {
        if (_pointer == event.pointer &&
            (event.position - _origin!).distance > 12) {
          _moved = true;
        }
      },
      onPointerCancel: (event) {
        _trace('cancel', event.pointer);
        if (_pointer == event.pointer) _reset();
      },
      onPointerUp: (event) {
        _trace('up', event.pointer);
        if (_pointer != event.pointer) return;
        final size = context.size;
        final inside = size != null && (Offset.zero & size).contains(event.localPosition);
        final accept = !_acceptedOnDown && !_moved && inside &&
            (event.position - _origin!).distance <= 12;
        _reset();
        if (accept && widget.onTap != null) {
          _trace('accepted', event.pointer);
          widget.onTap!();
        }
      },
      child: widget.child,
    ),
  );
}

Widget _cellTap(BuildContext context, String label, VoidCallback tap, Widget child) =>
    _useDirectTouch(context)
        ? _DirectTap(label: label, onTap: tap, child: child)
        : GestureDetector(onTap: tap, child: child);

Widget _numberTap(BuildContext context, String label, VoidCallback? tap, Widget child) =>
    _useDirectTouch(context)
        ? _DirectTap(label: label, onTap: tap, child: child)
        : InkWell(borderRadius: BorderRadius.circular(12), onTap: tap, child: child);

class GameStatus extends StatelessWidget {
  final GameController game;
  const GameStatus({super.key, required this.game});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final item in [('난이도', game.difficulty.title), ('남은 기회', '${game.remainingChances}/${GameController.mistakeLimit}'), ('힌트', '${game.hintsUsed}')])
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(item.$1, style: const TextStyle(color: Colors.blueGrey)),
          Text(item.$2, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: item.$1 == '남은 기회' && game.remainingChances <= 1 ? const Color(0xFFDC2626) : null)),
        ])),
      Expanded(child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('시간', style: TextStyle(color: Colors.blueGrey)),
        ValueListenableBuilder<int>(
          valueListenable: game.timeChanges,
          builder: (context, value, child) => Text(game.elapsed,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ),
      ])),
    ],
  );
}
typedef _CellVisual = ({bool paused, int value, int notes, int highlight,
  Color background, Color foreground});

class SudokuBoard extends StatefulWidget {
  final GameController game;
  const SudokuBoard({super.key, required this.game});
  @override
  State<SudokuBoard> createState() => _SudokuBoardState();
}

class _SudokuBoardState extends State<SudokuBoard> {
  final _cells = <ValueNotifier<_CellVisual>>[];
  GameController get game => widget.game;

  _CellVisual _visual(int i, int selectedValue) {
    if (game.isPaused) {
      return (paused: true, value: 0, notes: 0,
      highlight: 0, background: Colors.white, foreground: blue);
    }
    final r = i ~/ 9, c = i % 9, v = game.board[r][c];
    final sr = game.selectedRow, sc = game.selectedCol;
    final selected = r == sr && c == sc;
    final same = v != 0 && v == selectedValue;
    final related = sr != null && sc != null && (r == sr || c == sc ||
        (r ~/ 3 == sr ~/ 3 && c ~/ 3 == sc ~/ 3));
    var mask = 0;
    if (v == 0) {
      for (final n in game.notes[r][c]) { mask |= 1 << n; }
    }
    return (paused: false, value: v, notes: mask,
      highlight: selectedValue > 0 && (mask & (1 << selectedValue)) != 0 ? selectedValue : 0,
      background: game.conflicts(r,c) ? const Color(0xFFFFDCE5) : selected ? const Color(0xFFA9CBF5) : same ? const Color(0xFFCEDFF6) : related ? const Color(0xFFEAF0F8) : Colors.white,
      foreground: v == 0 ? blue : game.isWrong(r,c) ? const Color(0xFFD32F2F) : game.isFixed(r,c) ? const Color(0xFF29384E) : blue);
  }

  int get _selectedValue {
    final r = game.selectedRow, c = game.selectedCol;
    return !game.isPaused && r != null && c != null ? game.board[r][c] : 0;
  }

  void _refresh() {
    if (!game.isReady) return;
    final selectedValue = _selectedValue;
    for (var i = 0; i < 81; i++) { _cells[i].value = _visual(i, selectedValue); }
  }
  @override
  void initState() {
    super.initState();
    final selectedValue = _selectedValue;
    for (var i = 0; i < 81; i++) { _cells.add(ValueNotifier(_visual(i, selectedValue))); }
    game.addListener(_refresh);
  }
  @override
  void didUpdateWidget(covariant SudokuBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.game != game) {
      oldWidget.game.removeListener(_refresh);
      game.addListener(_refresh);
      _refresh();
    }
  }
  @override
  void dispose() {
    game.removeListener(_refresh);
    for (final cell in _cells) { cell.dispose(); }
    super.dispose();
  }
  Widget? _cachedBoard;
  @override
  Widget build(BuildContext context) => _cachedBoard ??= AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(builder: (context, size) {
      final cell = size.maxWidth / 9;
      return Stack(fit: StackFit.expand, children: [
        GridView.builder(
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 9),
          itemCount: 81,
          itemBuilder: (context, i) => ValueListenableBuilder<_CellVisual>(
            valueListenable: _cells[i],
            builder: (context, visual, child) {
              if (visual.paused) return const ColoredBox(color: Colors.white);
              final r = i ~/ 9, c = i % 9, v = visual.value;
            return _cellTap(context, 'cell $r,$c', () => game.selectCell(r, c), ColoredBox(
                color: visual.background,
                child: v != 0 ? Center(child: Text('$v', style: TextStyle(
                  fontSize: cell * .58,
                  height: 1.0,
                  leadingDistribution: TextLeadingDistribution.even,
                  color: visual.foreground,
                  fontWeight: FontWeight.w400,
                ))) : visual.notes == 0 ? const SizedBox.expand() : Padding(
                  padding: EdgeInsets.all(cell * .05),
                  child: Column(children: List.generate(3, (a) => Expanded(
                    child: Row(children: List.generate(3, (b) {
                      final n = a * 3 + b + 1;
                      if ((visual.notes & (1 << n)) == 0) {
                        return const Expanded(child: SizedBox.expand());
                      }
                      final highlighted = n == visual.highlight;
                      return Expanded(child: Center(child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$n',
                          style: TextStyle(
                            fontSize: cell * .26,
                            height: 1.0,
                            leadingDistribution: TextLeadingDistribution.even,
                            color: highlighted ? Colors.black : Colors.blueGrey,
                            fontWeight: highlighted ? FontWeight.w700 : FontWeight.w400,
                          ),
                        ),
                      )));
                    })),
                  ))),
                ),
              ),
            );
            },
          ),
        ),
        IgnorePointer(child: RepaintBoundary(child: CustomPaint(
          painter: SudokuGridPainter(MediaQuery.of(context).devicePixelRatio),
        ))),
      ]);
    }),
  );
}

class GameActions extends StatelessWidget {
  final GameController game;
  final double iconSize;
  const GameActions({super.key, required this.game, this.iconSize = 24});

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceAround,
    children: [
      _action(Icons.undo, '실행 취소', game.canUndo ? game.undo : null, custom: true),
      _action(Icons.backspace_outlined, '지우기', () => game.enterNumber(0), custom: true, eraser: true),
      _action(Icons.edit_outlined, '메모', game.toggleNoteMode, active: game.noteMode, showState: true),
      _action(Icons.lightbulb_outline, '힌트', game.isCompleted || game.isFailed ? null : () => showSudokuHint(context, game)),
    ],
  );

  Widget _action(IconData icon, String label, VoidCallback? tap,
      {bool active = false, bool custom = false, bool eraser = false, bool showState = false}) {
    final color = tap == null ? Colors.grey : active ? blue : const Color(0xFF506A8A);
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Semantics(
          button: true,
          enabled: tap != null,
          selected: active,
          toggled: showState ? active : null,
          child: Material(
            color: showState && active ? const Color(0xFFDBEAFE) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              onTap: tap,
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 60),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (custom)
                        SizedBox(width: iconSize, height: iconSize,
                          child: RepaintBoundary(
                            child: CustomPaint(painter: _ActionIconPainter(color, eraser: eraser)),
                          ),
                        )
                      else if (showState)
                        SizedBox(
                          height: iconSize,
                          width: iconSize + 44,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: SizedBox(
                              width: iconSize + 44,
                              height: iconSize,
                              child: Stack(
                                alignment: Alignment.center,
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(icon, size: iconSize, color: color),
                                  Positioned(
                                    left: iconSize + 14,
                                    top: 0,
                                    child: Container(
                                      width: 26,
                                      height: 16,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: active ? blue : const Color(0xFFCBD5E1),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: active ? const Color(0xFFDBEAFE) : Colors.white,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(active ? 'ON' : 'OFF',
                                        style: TextStyle(fontSize: 9, height: 1,
                                          fontWeight: FontWeight.w600,
                                          color: active ? Colors.white : const Color(0xFF475569))),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      else
                        Icon(icon, size: iconSize, color: color),
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown,
                        child: Text(label, maxLines: 1,
                          style: TextStyle(fontSize: 11, color: color)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
class NumberPad extends StatelessWidget {
  final GameController game;
  final bool wide;
  const NumberPad({super.key, required this.game, required this.wide});

  @override
  Widget build(BuildContext context) {
    final remaining = game.remainingCounts();
    return GridView.count(
    crossAxisCount: wide ? 3 : 9,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: wide ? 8 : 2,
    mainAxisSpacing: 8,
    childAspectRatio: wide ? 1.0 : .85,
    padding: EdgeInsets.zero,
    children: List.generate(9, (i) {
      final n = i + 1;
      final completed = remaining[n] <= 0;
      final enabled = !game.isPaused && !completed;
      return Material(
        color: wide ? const Color(0xFFEDF3FB) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: _numberTap(context, 'number $n', enabled ? () => game.enterNumber(n) : null, LayoutBuilder(builder: (context, constraints) {
            final size = wide
                ? (constraints.maxWidth * .32).clamp(24.0, 48.0).toDouble()
                : 28.0;
            return Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: completed
                    ? Icon(Icons.check, size: size, color: Colors.grey,
                        semanticLabel: '$n 입력 완료')
                    : Text('$n', style: TextStyle(
                        fontSize: size,
                        color: enabled ? blue : Colors.grey,
                      )),
              ),
            );
          }),
        ),
      );
    }),
  );
  }
}

class _ActionIconPainter extends CustomPainter {
  final Color color;
  final bool eraser;
  const _ActionIconPainter(this.color, {required this.eraser});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true
      ..strokeWidth = 1.8
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    if (eraser) {
      final outline = Path()
        ..moveTo(3.5, 13.5)
        ..lineTo(13.5, 3.5)
        ..quadraticBezierTo(15, 2, 16.5, 3.5)
        ..lineTo(21, 8)
        ..quadraticBezierTo(22.5, 9.5, 21, 11)
        ..lineTo(12, 20)
        ..lineTo(8, 20)
        ..lineTo(3.5, 15.5)
        ..quadraticBezierTo(2.5, 14.5, 3.5, 13.5)
        ..close();
      canvas.drawPath(outline, paint);
      canvas.drawLine(const Offset(8, 9), const Offset(15.5, 16.5), paint);
      canvas.drawLine(const Offset(12, 20), const Offset(22, 20), paint);
    } else {
      // One continuous arc with a rounded arrowhead, inside the icon bounds.
      final curve = Path()
        ..moveTo(4.5, 10.5)
        ..cubicTo(5.5, 5.5, 9.0, 3.0, 13.0, 3.0)
        ..cubicTo(18.0, 3.0, 21.0, 7.0, 21.0, 12.0)
        ..cubicTo(21.0, 17.0, 17.0, 21.0, 12.0, 21.0)
        ..cubicTo(9.0, 21.0, 6.5, 19.5, 5.0, 17.5);
      final arrow = Path()
        ..moveTo(2.8, 5.5)
        ..lineTo(4.5, 10.5)
        ..lineTo(9.5, 9.0);
      canvas.drawPath(curve, paint);
      canvas.drawPath(arrow, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ActionIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.eraser != eraser;
}
