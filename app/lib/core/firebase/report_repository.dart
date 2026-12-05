import 'package:cloud_firestore/cloud_firestore.dart';

/// Learner-submitted content error reports (`reports/{id}`), handled in admin.
class ReportRepository {
  const ReportRepository(this._db);

  final FirebaseFirestore _db;

  Future<void> create({
    required String uid,
    required String groupId,
    int? questionNo,
    required String message,
  }) => _db.collection('reports').add({
    'groupId': groupId,
    'questionNo': questionNo,
    'message': message,
    'uid': uid,
    'status': 'open',
    'createdAt': FieldValue.serverTimestamp(),
  });
}
