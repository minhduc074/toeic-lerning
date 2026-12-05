import 'package:cloud_firestore/cloud_firestore.dart';

/// Learner-submitted content problem report (`reports/{id}`).
class ContentReport {
  const ContentReport({
    required this.id,
    required this.groupId,
    required this.message,
    required this.uid,
    required this.status,
    this.questionNo,
    this.createdAt,
    this.resolutionNote,
  });

  final String id;
  final String groupId;
  final int? questionNo;
  final String message;
  final String uid;
  final String status; // open | resolved
  final DateTime? createdAt;
  final String? resolutionNote;

  bool get isOpen => status == 'open';

  factory ContentReport.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final created = data['createdAt'];
    return ContentReport(
      id: doc.id,
      groupId: data['groupId'] as String? ?? '',
      questionNo: (data['questionNo'] as num?)?.toInt(),
      message: data['message'] as String? ?? '',
      uid: data['uid'] as String? ?? '',
      status: data['status'] as String? ?? 'open',
      createdAt: created is Timestamp ? created.toDate() : null,
      resolutionNote: data['resolutionNote'] as String?,
    );
  }
}
