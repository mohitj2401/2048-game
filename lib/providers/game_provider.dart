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
    startGame();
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

      if (_user != null) {
        await _dbService.saveScore(
          _user!.uid,
          _user!.displayName ?? 'Anonymous',
          _bestScore,
        );
      }

      notifyListeners();
    }
  }

  void startGame() {
    _score = 0;
    _isGameOver = false;
    _grid = List.generate(4, (_) => List.filled(4, 0));
    spawnTile();
    spawnTile();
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
