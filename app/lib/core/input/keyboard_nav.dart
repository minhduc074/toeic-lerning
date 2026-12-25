import 'package:flutter/services.dart';

enum TabNavDirection { previous, next }

enum PracticeKeyAction {
  previousGroup,
  nextGroup,
  toggleAudio,
  seekBack,
  seekForward,
  primaryNext,
  answerA,
  answerB,
  answerC,
  answerD,
}

bool _cleanModifiers({
  required bool control,
  required bool shift,
  required bool alt,
  required bool meta,
}) => !control && !shift && !alt && !meta;

TabNavDirection? shellTabDirection(
  LogicalKeyboardKey key, {
  bool control = false,
  bool shift = false,
  bool alt = false,
  bool meta = false,
}) {
  if (!_cleanModifiers(control: control, shift: shift, alt: alt, meta: meta)) {
    return null;
  }
  if (key == LogicalKeyboardKey.arrowLeft ||
      key == LogicalKeyboardKey.arrowUp ||
      key == LogicalKeyboardKey.keyA ||
      key == LogicalKeyboardKey.keyW) {
    return TabNavDirection.previous;
  }
  if (key == LogicalKeyboardKey.arrowRight ||
      key == LogicalKeyboardKey.arrowDown ||
      key == LogicalKeyboardKey.keyD ||
      key == LogicalKeyboardKey.keyS) {
    return TabNavDirection.next;
  }
  return null;
}

PracticeKeyAction? practiceKeyAction(
  LogicalKeyboardKey key, {
  required bool wideWeb,
  required bool review,
  required bool audioAvailable,
  required bool audioCanSeek,
  bool control = false,
  bool shift = false,
  bool alt = false,
  bool meta = false,
}) {
  if (alt || meta || shift) return null;

  if (key == LogicalKeyboardKey.space) {
    if (control || !audioAvailable) return null;
    return PracticeKeyAction.toggleAudio;
  }

  if (control) {
    if (!audioAvailable || !audioCanSeek) return null;
    if (key == LogicalKeyboardKey.arrowLeft) return PracticeKeyAction.seekBack;
    if (key == LogicalKeyboardKey.arrowRight) {
      return PracticeKeyAction.seekForward;
    }
    return null;
  }

  if (wideWeb) {
    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      return PracticeKeyAction.previousGroup;
    }
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD) {
      return PracticeKeyAction.nextGroup;
    }
  } else if (key == LogicalKeyboardKey.arrowLeft ||
      key == LogicalKeyboardKey.arrowRight) {
    final back = key == LogicalKeyboardKey.arrowLeft;
    if (audioAvailable && audioCanSeek) {
      return back ? PracticeKeyAction.seekBack : PracticeKeyAction.seekForward;
    }
    if (review) {
      return back
          ? PracticeKeyAction.previousGroup
          : PracticeKeyAction.nextGroup;
    }
    return null;
  }

  if (key == LogicalKeyboardKey.enter ||
      key == LogicalKeyboardKey.numpadEnter) {
    return PracticeKeyAction.primaryNext;
  }
  if (review) return null;

  final digit = switch (key) {
    LogicalKeyboardKey.digit1 ||
    LogicalKeyboardKey.numpad1 => PracticeKeyAction.answerA,
    LogicalKeyboardKey.digit2 ||
    LogicalKeyboardKey.numpad2 => PracticeKeyAction.answerB,
    LogicalKeyboardKey.digit3 ||
    LogicalKeyboardKey.numpad3 => PracticeKeyAction.answerC,
    LogicalKeyboardKey.digit4 ||
    LogicalKeyboardKey.numpad4 => PracticeKeyAction.answerD,
    _ => null,
  };
  if (digit != null) return digit;
  if (wideWeb) return null;

  return switch (key) {
    LogicalKeyboardKey.keyA => PracticeKeyAction.answerA,
    LogicalKeyboardKey.keyB => PracticeKeyAction.answerB,
    LogicalKeyboardKey.keyC => PracticeKeyAction.answerC,
    LogicalKeyboardKey.keyD => PracticeKeyAction.answerD,
    _ => null,
  };
}
