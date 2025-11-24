import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> saveScore(String userId, String name, int score) async {
    try {
      // Check if user already has a score
      final querySnapshot = await _db
          .collection('scores')
          .where('userId', isEqualTo: userId)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        // Update if new score is higher
        final docId = querySnapshot.docs.first.id;
        final currentHighScore = querySnapshot.docs.first['score'] as int;
        if (score > currentHighScore) {
          await _db.collection('scores').doc(docId).update({
            'score': score,
            'name': name, // Update name in case it changed
            'timestamp': FieldValue.serverTimestamp(),
          });
        }
      } else {
        // Create new score entry
        await _db.collection('scores').add({
          'userId': userId,
          'name': name,
          'score': score,
          'timestamp': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      print('Error saving score: $e');
      // Handle error (e.g., offline support)
    }
  }

  Stream<List<Map<String, dynamic>>> getLeaderboard() {
    return _db
        .collection('scores')
        .orderBy('score', descending: true)
        .limit(10)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) {
            return {
              'name': doc.data().containsKey('name')
                  ? doc['name']
                  : 'Anonymous',
              'score': doc['score'],
            };
          }).toList();
        });
  }
}
