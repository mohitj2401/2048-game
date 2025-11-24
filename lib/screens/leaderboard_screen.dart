import 'package:flutter/material.dart';
import 'package:flutter_2048_game/services/database_service.dart';

class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        backgroundColor: const Color(0xFFFAF8EF),
        elevation: 0,
      ),
      backgroundColor: const Color(0xFFFAF8EF),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: DatabaseService().getLeaderboard(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final scores = snapshot.data ?? [];

          if (scores.isEmpty) {
            return const Center(child: Text('No scores yet!'));
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: scores.length,
            separatorBuilder: (context, index) => const Divider(),
            itemBuilder: (context, index) {
              final scoreData = scores[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEDC22E),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  scoreData['name'] ?? 'Unknown',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: Text(
                  '${scoreData['score']}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF776E65),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
