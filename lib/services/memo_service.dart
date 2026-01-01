import 'package:firebase_database/firebase_database.dart';

class MemoService {
  static final DatabaseReference _database = FirebaseDatabase.instance.ref();

  // Get reference to memos for a specific report
  static DatabaseReference getReportMemosRef(String reportId) {
    return _database.child('memos').child(reportId);
  }

  // Send a new memo message
  static Future<void> sendMemo({
    required String reportId,
    required String userName,
    required String userRole,
    required String message,
  }) async {
    try {
      final memoRef = getReportMemosRef(reportId).push();
      await memoRef.set({
        'userName': userName,
        'userRole': userRole,
        'message': message,
        'timestamp': ServerValue.timestamp,
      });
    } catch (e) {
      throw Exception('Failed to send memo: $e');
    }
  }

  // Get all memos for a report as a stream (real-time updates)
  static Stream<List<Map<String, dynamic>>> getMemosStream(String reportId) {
    return getReportMemosRef(reportId).orderByChild('timestamp').onValue.map((
      event,
    ) {
      final List<Map<String, dynamic>> memos = [];

      if (event.snapshot.value != null) {
        final data = event.snapshot.value as Map<dynamic, dynamic>;

        data.forEach((key, value) {
          if (value is Map) {
            memos.add({
              'id': key,
              'userName': value['userName'] ?? 'Unknown',
              'userRole': value['userRole'] ?? 'Member',
              'message': value['message'] ?? '',
              'timestamp': value['timestamp'] ?? 0,
            });
          }
        });

        // Sort by timestamp (oldest first)
        memos.sort(
          (a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int),
        );
      }

      return memos;
    });
  }

  // Get all memos for a report (one-time fetch)
  static Future<List<Map<String, dynamic>>> getMemos(String reportId) async {
    try {
      final snapshot = await getReportMemosRef(
        reportId,
      ).orderByChild('timestamp').get();

      final List<Map<String, dynamic>> memos = [];

      if (snapshot.value != null) {
        final data = snapshot.value as Map<dynamic, dynamic>;

        data.forEach((key, value) {
          if (value is Map) {
            memos.add({
              'id': key,
              'userName': value['userName'] ?? 'Unknown',
              'userRole': value['userRole'] ?? 'Member',
              'message': value['message'] ?? '',
              'timestamp': value['timestamp'] ?? 0,
            });
          }
        });

        // Sort by timestamp (oldest first)
        memos.sort(
          (a, b) => (a['timestamp'] as int).compareTo(b['timestamp'] as int),
        );
      }

      return memos;
    } catch (e) {
      throw Exception('Failed to fetch memos: $e');
    }
  }

  // Delete a specific memo
  static Future<void> deleteMemo({
    required String reportId,
    required String memoId,
  }) async {
    try {
      await getReportMemosRef(reportId).child(memoId).remove();
    } catch (e) {
      throw Exception('Failed to delete memo: $e');
    }
  }

  // Format timestamp to readable time
  static String formatTimestamp(int timestamp) {
    if (timestamp == 0) return 'Just now';

    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}