import 'package:material_ui/material_ui.dart';
import '../game_controller.dart';
import '../widgets/game_widgets.dart';
class MobileGameLayout extends StatelessWidget {
  final GameController game;
  const MobileGameLayout({super.key,required this.game});
  @override Widget build(BuildContext context)=>Center(child:SingleChildScrollView(padding:const EdgeInsets.all(16),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560),child:Column(mainAxisSize:MainAxisSize.min,children:[GameStatus(game:game),const SizedBox(height:16),SudokuBoard(game:game),const SizedBox(height:20),GameActions(game:game),const SizedBox(height:16),NumberPad(game:game,wide:false),if(game.isCompleted) const Text('축하합니다! 퍼즐을 완성했습니다!')]))));
}
