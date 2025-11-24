import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_2048_game/providers/game_provider.dart';
import 'package:flutter_2048_game/services/database_service.dart';

@GenerateMocks([DatabaseService, User])
import 'game_provider_test.mocks.dart';

void main() {
  late GameProvider gameProvider;
  late MockDatabaseService mockDatabaseService;
  late MockUser mockUser;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockDatabaseService = MockDatabaseService();
    mockUser = MockUser();

    // Stubbing void methods to do nothing
    when(mockDatabaseService.saveScore(any, any, any)).thenAnswer((_) async {});

    gameProvider = GameProvider(dbService: mockDatabaseService);
  });

  group('GameProvider Tests', () {
    test('Initial state is correct', () {
      expect(gameProvider.score, 0);
      expect(gameProvider.isGameOver, false);

      // Count non-zero tiles
      int tileCount = 0;
      for (var row in gameProvider.grid) {
        for (var val in row) {
          if (val != 0) tileCount++;
        }
      }
      expect(tileCount, 2); // Should start with 2 tiles
    });

    test('Move Left merges tiles correctly', () {
      // Setup a specific grid for testing
      // [2, 2, 0, 0] -> [4, 0, 0, 0]
      gameProvider.setGridForTesting([
        [2, 2, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ]);

      gameProvider.move(SwipeDirection.left);

      expect(gameProvider.grid[0][0], 4);
      expect(gameProvider.grid[0][1], 0); // Merged
      // Note: A new tile will spawn, so we can't assert everything is 0,
      // but we know [0][0] should be 4.
    });

    test('Score updates on merge', () {
      gameProvider.setGridForTesting([
        [2, 2, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
        [0, 0, 0, 0],
      ]);

      int initialScore = gameProvider.score;
      gameProvider.move(SwipeDirection.left);
      expect(gameProvider.score, initialScore + 4);
    });
  });
}
