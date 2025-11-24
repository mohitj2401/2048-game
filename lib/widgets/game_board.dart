import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_2048_game/providers/game_provider.dart';
import 'package:flutter_2048_game/widgets/tile_widget.dart';

class GameBoard extends StatelessWidget {
  const GameBoard({super.key});

  @override
  Widget build(BuildContext context) {
    final gameProvider = Provider.of<GameProvider>(context);
    final size = MediaQuery.of(context).size;
    final gridSize = size.width - 32.0;
    final tileSize = (gridSize - 16.0 * 5) / 4;

    return GestureDetector(
      onVerticalDragEnd: (details) {
        if (details.primaryVelocity! < 0) {
          gameProvider.move(SwipeDirection.up);
        } else if (details.primaryVelocity! > 0) {
          gameProvider.move(SwipeDirection.down);
        }
      },
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity! < 0) {
          gameProvider.move(SwipeDirection.left);
        } else if (details.primaryVelocity! > 0) {
          gameProvider.move(SwipeDirection.right);
        }
      },
      child: Container(
        width: gridSize,
        height: gridSize,
        padding: const EdgeInsets.all(16.0),
        decoration: BoxDecoration(
          color: const Color(0xFFBBADA0),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: 16.0,
            crossAxisSpacing: 16.0,
          ),
          itemCount: 16,
          itemBuilder: (context, index) {
            int row = index ~/ 4;
            int col = index % 4;
            return TileWidget(
              value: gameProvider.grid[row][col],
              size: tileSize,
            );
          },
        ),
      ),
    );
  }
}
