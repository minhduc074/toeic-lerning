import 'package:flutter/material.dart';

import '../../core/models/exam.dart';
import 'main_shell.dart';

/// Route-compatible wrapper for the Blue Study learner shell.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.setupPart, this.setupExam});

  /// Open the session setup for this part on arrival ("Phiên mới" on Result).
  final int? setupPart;

  /// Open the exam picker on arrival ("Đề mới" on an exam Result).
  final ExamSection? setupExam;

  @override
  Widget build(BuildContext context) =>
      MainShell(setupPart: setupPart, setupExam: setupExam);
}
