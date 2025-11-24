import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_2048_game/services/database_service.dart';

enum SwipeDirection { left, right, up, down }

class GameProvider with ChangeNotifier {
  int _score = 0;
  int _bestScore = 0;
  List<List<int>> _grid = [];
  bool _isGameOver = false;
  User? _user;
  final DatabaseService _dbService;

  int get score => _score;
  int get bestScore => _bestScore;
  List<List<int>> get grid => _grid;
  bool get isGameOver => _isGameOver;

  @visibleForTesting
  void setGridForTesting(List<List<int>> newGrid) {
    _grid = newGrid;
    notifyListeners();
  }

  GameProvider({DatabaseService? dbService})
    : _dbService = dbService ?? DatabaseService() {
    _loadBestScore();
    _initGame();
  }

  void _initGame() {
    // Try to load saved state synchronously
    SharedPreferences.getInstance().then((prefs) {
      final savedScore = prefs.getInt('game_score');
      final savedIsGameOver = prefs.getBool('game_is_over');
      final savedGridString = prefs.getString('game_grid');

      if (savedScore != null &&
          savedIsGameOver != null &&
          savedGridString != null &&
          !savedIsGameOver) {
        // Restore saved state
        _score = savedScore;
        _isGameOver = savedIsGameOver;

        // Reconstruct grid from flat list
        final flatGrid = savedGridString.split(',').map(int.parse).toList();
        _grid = List.generate(4, (i) => flatGrid.sublist(i * 4, (i + 1) * 4));

        notifyListeners();
      } else {
        // No valid saved state, start new game
        startGame();
      }
    });
  }

  void updateUser(User? user) {
    _user = user;
  }

  Future<void> _loadBestScore() async {
    final prefs = await SharedPreferences.getInstance();
    _bestScore = prefs.getInt('best_score') ?? 0;
    notifyListeners();
  }

  Future<void> _updateBestScore() async {
    if (_score > _bestScore) {
      _bestScore = _score;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('best_score', _bestScore);

      // Only save to leaderboard if user is authenticated and NOT anonymous
      if (_user != null && !(_user!.isAnonymous)) {
        await _dbService.saveScore(
          _user!.uid,
          _user!.displayName ?? 'Anonymous',
          _bestScore,
        );
      }

      notifyListeners();
    }
  }

  Future<void> _saveGameState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('game_score', _score);
    await prefs.setBool('game_is_over', _isGameOver);
    // Flatten grid to a list of integers for storage
    final flatGrid = _grid.expand((row) => row).toList();
    await prefs.setString('game_grid', flatGrid.join(','));
  }

  Future<void> _clearGameState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('game_score');
    await prefs.remove('game_is_over');
    await prefs.remove('game_grid');
  }

  void startGame({bool clearSavedState = false}) {
    _score = 0;
    _isGameOver = false;
    _grid = List.generate(4, (_) => List.filled(4, 0));
    spawnTile();
    spawnTile();
    if (clearSavedState) {
      _clearGameState(); // Only clear saved state when explicitly requested
    }
    notifyListeners();
  }

  void spawnTile() {
    List<Point<int>> emptySpots = [];
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        if (_grid[i][j] == 0) {
          emptySpots.add(Point(i, j));
        }
      }
    }

    if (emptySpots.isNotEmpty) {
      final random = Random();
      final spot = emptySpots[random.nextInt(emptySpots.length)];
      _grid[spot.x][spot.y] = random.nextInt(10) == 0 ? 4 : 2;
    }
  }

  bool _canMove() {
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        if (_grid[i][j] == 0) return true;
        if (i < 3 && _grid[i][j] == _grid[i + 1][j]) return true;
        if (j < 3 && _grid[i][j] == _grid[i][j + 1]) return true;
      }
    }
    return false;
  }

  void _checkGameOver() {
    if (!_canMove()) {
      _isGameOver = true;
      _updateBestScore();
      _clearGameState(); // Clear saved state when game is over
    }
  }

  void move(SwipeDirection direction) {
    if (_isGameOver) return;

    List<List<int>> workingGrid;

    if (direction == SwipeDirection.left) {
      workingGrid = _copyGrid(_grid);
    } else if (direction == SwipeDirection.right) {
      workingGrid = _copyGrid(
        _grid,
      ).map((row) => row.reversed.toList()).toList();
    } else if (direction == SwipeDirection.up) {
      workingGrid = _transpose(_grid);
    } else {
      // Down
      workingGrid = _transpose(
        _grid,
      ).map((row) => row.reversed.toList()).toList();
    }

    bool moveChanged = false;
    int scoreToAdd = 0;

    for (int i = 0; i < 4; i++) {
      List<int> row = workingGrid[i];
      List<int> newRow = [];

      // 1. Remove zeros
      for (int val in row) {
        if (val != 0) newRow.add(val);
      }

      // 2. Merge
      for (int j = 0; j < newRow.length - 1; j++) {
        if (newRow[j] == newRow[j + 1]) {
          newRow[j] *= 2;
          scoreToAdd += newRow[j];
          newRow[j + 1] = 0; // Mark for removal
          j++; // Skip next
        }
      }

      // 3. Remove zeros again (from merges) and pad
      newRow.removeWhere((element) => element == 0);
      while (newRow.length < 4) {
        newRow.add(0);
      }

      if (!_listsEqual(row, newRow)) {
        moveChanged = true;
      }
      workingGrid[i] = newRow;
    }

    if (moveChanged) {
      _score += scoreToAdd;
      _updateBestScore();

      // Transform back
      if (direction == SwipeDirection.left) {
        _grid = workingGrid;
      } else if (direction == SwipeDirection.right) {
        _grid = workingGrid.map((row) => row.reversed.toList()).toList();
      } else if (direction == SwipeDirection.up) {
        _grid = _transpose(workingGrid);
      } else {
        // Down
        _grid = _transpose(
          workingGrid.map((row) => row.reversed.toList()).toList(),
        );
      }

      spawnTile();
      _checkGameOver();
      _saveGameState(); // Save game state after each move
      notifyListeners();
    }
  }

  List<List<int>> _copyGrid(List<List<int>> grid) {
    return grid.map((row) => List<int>.from(row)).toList();
  }

  List<List<int>> _transpose(List<List<int>> grid) {
    List<List<int>> newGrid = List.generate(4, (_) => List.filled(4, 0));
    for (int i = 0; i < 4; i++) {
      for (int j = 0; j < 4; j++) {
        newGrid[j][i] = grid[i][j];
      }
    }
    return newGrid;
  }

  bool _listsEqual(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
