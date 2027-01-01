// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'practice_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PracticeSession {

 String get id; int get part; SessionMode get mode;@SessionSourceConverter() SessionSource get source;/// For full-exam sessions: `listening`/`reading` and the source exam id
/// (e.g. `T01`). Null for ordinary part practice.
 String? get section; String? get testId;/// Question-number range of a partial exam session (null = whole section).
 int? get qStart; int? get qEnd; String? get studyGroupId; String? get roundId; String? get groupAudioRole;/// Parts actually represented in [groupIds] (normally just `[part]`).
 List<int> get parts; List<String> get groupIds;/// `groupId#questionNo` → chosen option key.
 Map<String, String> get answers; int get correct; int get total; int get durationSec;@TimestampConverter() DateTime? get startedAt;@TimestampConverter() DateTime? get finishedAt;
/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PracticeSessionCopyWith<PracticeSession> get copyWith => _$PracticeSessionCopyWithImpl<PracticeSession>(this as PracticeSession, _$identity);

  /// Serializes this PracticeSession to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PracticeSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PracticeSession&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.part, _this.part) || other.part == _this.part)&&(identical(other.mode, _this.mode) || other.mode == _this.mode)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.section, _this.section) || other.section == _this.section)&&(identical(other.testId, _this.testId) || other.testId == _this.testId)&&(identical(other.qStart, _this.qStart) || other.qStart == _this.qStart)&&(identical(other.qEnd, _this.qEnd) || other.qEnd == _this.qEnd)&&(identical(other.studyGroupId, _this.studyGroupId) || other.studyGroupId == _this.studyGroupId)&&(identical(other.roundId, _this.roundId) || other.roundId == _this.roundId)&&(identical(other.groupAudioRole, _this.groupAudioRole) || other.groupAudioRole == _this.groupAudioRole)&&const DeepCollectionEquality().equals(other.parts, _this.parts)&&const DeepCollectionEquality().equals(other.groupIds, _this.groupIds)&&const DeepCollectionEquality().equals(other.answers, _this.answers)&&(identical(other.correct, _this.correct) || other.correct == _this.correct)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.finishedAt, _this.finishedAt) || other.finishedAt == _this.finishedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PracticeSession;
  return Object.hashAll([runtimeType,_this.id,_this.part,_this.mode,_this.source,_this.section,_this.testId,_this.qStart,_this.qEnd,_this.studyGroupId,_this.roundId,_this.groupAudioRole,const DeepCollectionEquality().hash(_this.parts),const DeepCollectionEquality().hash(_this.groupIds),const DeepCollectionEquality().hash(_this.answers),_this.correct,_this.total,_this.durationSec,_this.startedAt,_this.finishedAt]);
}

@override
String toString() {
  final _this = this as PracticeSession;
  return 'PracticeSession(id: ${_this.id}, part: ${_this.part}, mode: ${_this.mode}, source: ${_this.source}, section: ${_this.section}, testId: ${_this.testId}, qStart: ${_this.qStart}, qEnd: ${_this.qEnd}, studyGroupId: ${_this.studyGroupId}, roundId: ${_this.roundId}, groupAudioRole: ${_this.groupAudioRole}, parts: ${_this.parts}, groupIds: ${_this.groupIds}, answers: ${_this.answers}, correct: ${_this.correct}, total: ${_this.total}, durationSec: ${_this.durationSec}, startedAt: ${_this.startedAt}, finishedAt: ${_this.finishedAt})';
}


}

/// @nodoc
abstract mixin class $PracticeSessionCopyWith<$Res>  {
  factory $PracticeSessionCopyWith(PracticeSession value, $Res Function(PracticeSession) _then) = _$PracticeSessionCopyWithImpl;
@useResult
$Res call({
 String id, int part, SessionMode mode,@SessionSourceConverter() SessionSource source, String? section, String? testId, int? qStart, int? qEnd, String? studyGroupId, String? roundId, String? groupAudioRole, List<int> parts, List<String> groupIds, Map<String, String> answers, int correct, int total, int durationSec,@TimestampConverter() DateTime? startedAt,@TimestampConverter() DateTime? finishedAt
});




}
/// @nodoc
class _$PracticeSessionCopyWithImpl<$Res>
    implements $PracticeSessionCopyWith<$Res> {
  _$PracticeSessionCopyWithImpl(this._self, this._then);

  final PracticeSession _self;
  final $Res Function(PracticeSession) _then;

/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? part = null,Object? mode = null,Object? source = null,Object? section = freezed,Object? testId = freezed,Object? qStart = freezed,Object? qEnd = freezed,Object? studyGroupId = freezed,Object? roundId = freezed,Object? groupAudioRole = freezed,Object? parts = null,Object? groupIds = null,Object? answers = null,Object? correct = null,Object? total = null,Object? durationSec = null,Object? startedAt = freezed,Object? finishedAt = freezed,}) {
  return _then(PracticeSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as SessionMode,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as SessionSource,section: freezed == section ? _self.section : section // ignore: cast_nullable_to_non_nullable
as String?,testId: freezed == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String?,qStart: freezed == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int?,qEnd: freezed == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int?,studyGroupId: freezed == studyGroupId ? _self.studyGroupId : studyGroupId // ignore: cast_nullable_to_non_nullable
as String?,roundId: freezed == roundId ? _self.roundId : roundId // ignore: cast_nullable_to_non_nullable
as String?,groupAudioRole: freezed == groupAudioRole ? _self.groupAudioRole : groupAudioRole // ignore: cast_nullable_to_non_nullable
as String?,parts: null == parts ? _self.parts : parts // ignore: cast_nullable_to_non_nullable
as List<int>,groupIds: null == groupIds ? _self.groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as Map<String, String>,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,durationSec: null == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PracticeSession].
extension PracticeSessionPatterns on PracticeSession {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PracticeSession value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PracticeSession value)  $default,){
final _that = this;
switch (_that) {
case _PracticeSession():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PracticeSession value)?  $default,){
final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int part,  SessionMode mode, @SessionSourceConverter()  SessionSource source,  String? section,  String? testId,  int? qStart,  int? qEnd,  String? studyGroupId,  String? roundId,  String? groupAudioRole,  List<int> parts,  List<String> groupIds,  Map<String, String> answers,  int correct,  int total,  int durationSec, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? finishedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that.id,_that.part,_that.mode,_that.source,_that.section,_that.testId,_that.qStart,_that.qEnd,_that.studyGroupId,_that.roundId,_that.groupAudioRole,_that.parts,_that.groupIds,_that.answers,_that.correct,_that.total,_that.durationSec,_that.startedAt,_that.finishedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int part,  SessionMode mode, @SessionSourceConverter()  SessionSource source,  String? section,  String? testId,  int? qStart,  int? qEnd,  String? studyGroupId,  String? roundId,  String? groupAudioRole,  List<int> parts,  List<String> groupIds,  Map<String, String> answers,  int correct,  int total,  int durationSec, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? finishedAt)  $default,) {final _that = this;
switch (_that) {
case _PracticeSession():
return $default(_that.id,_that.part,_that.mode,_that.source,_that.section,_that.testId,_that.qStart,_that.qEnd,_that.studyGroupId,_that.roundId,_that.groupAudioRole,_that.parts,_that.groupIds,_that.answers,_that.correct,_that.total,_that.durationSec,_that.startedAt,_that.finishedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int part,  SessionMode mode, @SessionSourceConverter()  SessionSource source,  String? section,  String? testId,  int? qStart,  int? qEnd,  String? studyGroupId,  String? roundId,  String? groupAudioRole,  List<int> parts,  List<String> groupIds,  Map<String, String> answers,  int correct,  int total,  int durationSec, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? finishedAt)?  $default,) {final _that = this;
switch (_that) {
case _PracticeSession() when $default != null:
return $default(_that.id,_that.part,_that.mode,_that.source,_that.section,_that.testId,_that.qStart,_that.qEnd,_that.studyGroupId,_that.roundId,_that.groupAudioRole,_that.parts,_that.groupIds,_that.answers,_that.correct,_that.total,_that.durationSec,_that.startedAt,_that.finishedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PracticeSession implements PracticeSession {
  const _PracticeSession({required this.id, required this.part, required this.mode, @SessionSourceConverter() required this.source, this.section, this.testId, this.qStart, this.qEnd, this.studyGroupId, this.roundId, this.groupAudioRole,  List<int> parts = const [],  List<String> groupIds = const [],  Map<String, String> answers = const {}, this.correct = 0, this.total = 0, this.durationSec = 0, @TimestampConverter() this.startedAt, @TimestampConverter() this.finishedAt}): _parts = parts,_groupIds = groupIds,_answers = answers;
  factory _PracticeSession.fromJson(Map<String, dynamic> json) => _$PracticeSessionFromJson(json);

@override final  String id;
@override final  int part;
@override final  SessionMode mode;
@override@SessionSourceConverter() final  SessionSource source;
/// For full-exam sessions: `listening`/`reading` and the source exam id
/// (e.g. `T01`). Null for ordinary part practice.
@override final  String? section;
@override final  String? testId;
/// Question-number range of a partial exam session (null = whole section).
@override final  int? qStart;
@override final  int? qEnd;
@override final  String? studyGroupId;
@override final  String? roundId;
@override final  String? groupAudioRole;
/// Parts actually represented in [groupIds] (normally just `[part]`).
 final  List<int> _parts;
/// Parts actually represented in [groupIds] (normally just `[part]`).
@override@JsonKey() List<int> get parts {
  if (_parts is EqualUnmodifiableListView) return _parts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_parts);
}

 final  List<String> _groupIds;
@override@JsonKey() List<String> get groupIds {
  if (_groupIds is EqualUnmodifiableListView) return _groupIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groupIds);
}

/// `groupId#questionNo` → chosen option key.
 final  Map<String, String> _answers;
/// `groupId#questionNo` → chosen option key.
@override@JsonKey() Map<String, String> get answers {
  if (_answers is EqualUnmodifiableMapView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_answers);
}

@override@JsonKey() final  int correct;
@override@JsonKey() final  int total;
@override@JsonKey() final  int durationSec;
@override@TimestampConverter() final  DateTime? startedAt;
@override@TimestampConverter() final  DateTime? finishedAt;

/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PracticeSessionCopyWith<_PracticeSession> get copyWith => __$PracticeSessionCopyWithImpl<_PracticeSession>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PracticeSessionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PracticeSession&&(identical(other.id, id) || other.id == id)&&(identical(other.part, part) || other.part == part)&&(identical(other.mode, mode) || other.mode == mode)&&(identical(other.source, source) || other.source == source)&&(identical(other.section, section) || other.section == section)&&(identical(other.testId, testId) || other.testId == testId)&&(identical(other.qStart, qStart) || other.qStart == qStart)&&(identical(other.qEnd, qEnd) || other.qEnd == qEnd)&&(identical(other.studyGroupId, studyGroupId) || other.studyGroupId == studyGroupId)&&(identical(other.roundId, roundId) || other.roundId == roundId)&&(identical(other.groupAudioRole, groupAudioRole) || other.groupAudioRole == groupAudioRole)&&const DeepCollectionEquality().equals(other.parts, _parts)&&const DeepCollectionEquality().equals(other.groupIds, _groupIds)&&const DeepCollectionEquality().equals(other.answers, _answers)&&(identical(other.correct, correct) || other.correct == correct)&&(identical(other.total, total) || other.total == total)&&(identical(other.durationSec, durationSec) || other.durationSec == durationSec)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.finishedAt, finishedAt) || other.finishedAt == finishedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,id,part,mode,source,section,testId,qStart,qEnd,studyGroupId,roundId,groupAudioRole,const DeepCollectionEquality().hash(_parts),const DeepCollectionEquality().hash(_groupIds),const DeepCollectionEquality().hash(_answers),correct,total,durationSec,startedAt,finishedAt]);
}

@override
String toString() {
    return 'PracticeSession(id: $id, part: $part, mode: $mode, source: $source, section: $section, testId: $testId, qStart: $qStart, qEnd: $qEnd, studyGroupId: $studyGroupId, roundId: $roundId, groupAudioRole: $groupAudioRole, parts: $parts, groupIds: $groupIds, answers: $answers, correct: $correct, total: $total, durationSec: $durationSec, startedAt: $startedAt, finishedAt: $finishedAt)';
}


}

/// @nodoc
abstract mixin class _$PracticeSessionCopyWith<$Res> implements $PracticeSessionCopyWith<$Res> {
  factory _$PracticeSessionCopyWith(_PracticeSession value, $Res Function(_PracticeSession) _then) = __$PracticeSessionCopyWithImpl;
@override @useResult
$Res call({
 String id, int part, SessionMode mode,@SessionSourceConverter() SessionSource source, String? section, String? testId, int? qStart, int? qEnd, String? studyGroupId, String? roundId, String? groupAudioRole, List<int> parts, List<String> groupIds, Map<String, String> answers, int correct, int total, int durationSec,@TimestampConverter() DateTime? startedAt,@TimestampConverter() DateTime? finishedAt
});




}
/// @nodoc
class __$PracticeSessionCopyWithImpl<$Res>
    implements _$PracticeSessionCopyWith<$Res> {
  __$PracticeSessionCopyWithImpl(this._self, this._then);

  final _PracticeSession _self;
  final $Res Function(_PracticeSession) _then;

/// Create a copy of PracticeSession
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? part = null,Object? mode = null,Object? source = null,Object? section = freezed,Object? testId = freezed,Object? qStart = freezed,Object? qEnd = freezed,Object? studyGroupId = freezed,Object? roundId = freezed,Object? groupAudioRole = freezed,Object? parts = null,Object? groupIds = null,Object? answers = null,Object? correct = null,Object? total = null,Object? durationSec = null,Object? startedAt = freezed,Object? finishedAt = freezed,}) {
  return _then(_PracticeSession(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,mode: null == mode ? _self.mode : mode // ignore: cast_nullable_to_non_nullable
as SessionMode,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as SessionSource,section: freezed == section ? _self.section : section // ignore: cast_nullable_to_non_nullable
as String?,testId: freezed == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String?,qStart: freezed == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int?,qEnd: freezed == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int?,studyGroupId: freezed == studyGroupId ? _self.studyGroupId : studyGroupId // ignore: cast_nullable_to_non_nullable
as String?,roundId: freezed == roundId ? _self.roundId : roundId // ignore: cast_nullable_to_non_nullable
as String?,groupAudioRole: freezed == groupAudioRole ? _self.groupAudioRole : groupAudioRole // ignore: cast_nullable_to_non_nullable
as String?,parts: null == parts ? _self._parts : parts // ignore: cast_nullable_to_non_nullable
as List<int>,groupIds: null == groupIds ? _self._groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as Map<String, String>,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,durationSec: null == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,finishedAt: freezed == finishedAt ? _self.finishedAt : finishedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$PartProgress {

@StringSetConverter() Set<String> get seenGroupIds;/// Groups attempted since the review-pool feature shipped. Unlike
/// [seenGroupIds], this set never resets when the fresh cycle rolls over.
@StringSetConverter() Set<String> get attemptedGroupIds;/// `groupId#questionNo` of questions answered wrong.
@StringSetConverter() Set<String> get wrongQuestionKeys; int get cycle;
/// Create a copy of PartProgress
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartProgressCopyWith<PartProgress> get copyWith => _$PartProgressCopyWithImpl<PartProgress>(this as PartProgress, _$identity);

  /// Serializes this PartProgress to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PartProgress;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartProgress&&const DeepCollectionEquality().equals(other.seenGroupIds, _this.seenGroupIds)&&const DeepCollectionEquality().equals(other.attemptedGroupIds, _this.attemptedGroupIds)&&const DeepCollectionEquality().equals(other.wrongQuestionKeys, _this.wrongQuestionKeys)&&(identical(other.cycle, _this.cycle) || other.cycle == _this.cycle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PartProgress;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.seenGroupIds),const DeepCollectionEquality().hash(_this.attemptedGroupIds),const DeepCollectionEquality().hash(_this.wrongQuestionKeys),_this.cycle);
}

@override
String toString() {
  final _this = this as PartProgress;
  return 'PartProgress(seenGroupIds: ${_this.seenGroupIds}, attemptedGroupIds: ${_this.attemptedGroupIds}, wrongQuestionKeys: ${_this.wrongQuestionKeys}, cycle: ${_this.cycle})';
}


}

/// @nodoc
abstract mixin class $PartProgressCopyWith<$Res>  {
  factory $PartProgressCopyWith(PartProgress value, $Res Function(PartProgress) _then) = _$PartProgressCopyWithImpl;
@useResult
$Res call({
@StringSetConverter() Set<String> seenGroupIds,@StringSetConverter() Set<String> attemptedGroupIds,@StringSetConverter() Set<String> wrongQuestionKeys, int cycle
});




}
/// @nodoc
class _$PartProgressCopyWithImpl<$Res>
    implements $PartProgressCopyWith<$Res> {
  _$PartProgressCopyWithImpl(this._self, this._then);

  final PartProgress _self;
  final $Res Function(PartProgress) _then;

/// Create a copy of PartProgress
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seenGroupIds = null,Object? attemptedGroupIds = null,Object? wrongQuestionKeys = null,Object? cycle = null,}) {
  return _then(PartProgress(
seenGroupIds: null == seenGroupIds ? _self.seenGroupIds : seenGroupIds // ignore: cast_nullable_to_non_nullable
as Set<String>,attemptedGroupIds: null == attemptedGroupIds ? _self.attemptedGroupIds : attemptedGroupIds // ignore: cast_nullable_to_non_nullable
as Set<String>,wrongQuestionKeys: null == wrongQuestionKeys ? _self.wrongQuestionKeys : wrongQuestionKeys // ignore: cast_nullable_to_non_nullable
as Set<String>,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PartProgress].
extension PartProgressPatterns on PartProgress {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PartProgress value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PartProgress() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PartProgress value)  $default,){
final _that = this;
switch (_that) {
case _PartProgress():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PartProgress value)?  $default,){
final _that = this;
switch (_that) {
case _PartProgress() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@StringSetConverter()  Set<String> seenGroupIds, @StringSetConverter()  Set<String> attemptedGroupIds, @StringSetConverter()  Set<String> wrongQuestionKeys,  int cycle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PartProgress() when $default != null:
return $default(_that.seenGroupIds,_that.attemptedGroupIds,_that.wrongQuestionKeys,_that.cycle);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@StringSetConverter()  Set<String> seenGroupIds, @StringSetConverter()  Set<String> attemptedGroupIds, @StringSetConverter()  Set<String> wrongQuestionKeys,  int cycle)  $default,) {final _that = this;
switch (_that) {
case _PartProgress():
return $default(_that.seenGroupIds,_that.attemptedGroupIds,_that.wrongQuestionKeys,_that.cycle);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@StringSetConverter()  Set<String> seenGroupIds, @StringSetConverter()  Set<String> attemptedGroupIds, @StringSetConverter()  Set<String> wrongQuestionKeys,  int cycle)?  $default,) {final _that = this;
switch (_that) {
case _PartProgress() when $default != null:
return $default(_that.seenGroupIds,_that.attemptedGroupIds,_that.wrongQuestionKeys,_that.cycle);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PartProgress implements PartProgress {
  const _PartProgress({@StringSetConverter()  Set<String> seenGroupIds = const {}, @StringSetConverter()  Set<String> attemptedGroupIds = const {}, @StringSetConverter()  Set<String> wrongQuestionKeys = const {}, this.cycle = 0}): _seenGroupIds = seenGroupIds,_attemptedGroupIds = attemptedGroupIds,_wrongQuestionKeys = wrongQuestionKeys;
  factory _PartProgress.fromJson(Map<String, dynamic> json) => _$PartProgressFromJson(json);

 final  Set<String> _seenGroupIds;
@override@JsonKey()@StringSetConverter() Set<String> get seenGroupIds {
  if (_seenGroupIds is EqualUnmodifiableSetView) return _seenGroupIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_seenGroupIds);
}

/// Groups attempted since the review-pool feature shipped. Unlike
/// [seenGroupIds], this set never resets when the fresh cycle rolls over.
 final  Set<String> _attemptedGroupIds;
/// Groups attempted since the review-pool feature shipped. Unlike
/// [seenGroupIds], this set never resets when the fresh cycle rolls over.
@override@JsonKey()@StringSetConverter() Set<String> get attemptedGroupIds {
  if (_attemptedGroupIds is EqualUnmodifiableSetView) return _attemptedGroupIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_attemptedGroupIds);
}

/// `groupId#questionNo` of questions answered wrong.
 final  Set<String> _wrongQuestionKeys;
/// `groupId#questionNo` of questions answered wrong.
@override@JsonKey()@StringSetConverter() Set<String> get wrongQuestionKeys {
  if (_wrongQuestionKeys is EqualUnmodifiableSetView) return _wrongQuestionKeys;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_wrongQuestionKeys);
}

@override@JsonKey() final  int cycle;

/// Create a copy of PartProgress
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PartProgressCopyWith<_PartProgress> get copyWith => __$PartProgressCopyWithImpl<_PartProgress>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PartProgressToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PartProgress&&const DeepCollectionEquality().equals(other.seenGroupIds, _seenGroupIds)&&const DeepCollectionEquality().equals(other.attemptedGroupIds, _attemptedGroupIds)&&const DeepCollectionEquality().equals(other.wrongQuestionKeys, _wrongQuestionKeys)&&(identical(other.cycle, cycle) || other.cycle == cycle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_seenGroupIds),const DeepCollectionEquality().hash(_attemptedGroupIds),const DeepCollectionEquality().hash(_wrongQuestionKeys),cycle);
}

@override
String toString() {
    return 'PartProgress(seenGroupIds: $seenGroupIds, attemptedGroupIds: $attemptedGroupIds, wrongQuestionKeys: $wrongQuestionKeys, cycle: $cycle)';
}


}

/// @nodoc
abstract mixin class _$PartProgressCopyWith<$Res> implements $PartProgressCopyWith<$Res> {
  factory _$PartProgressCopyWith(_PartProgress value, $Res Function(_PartProgress) _then) = __$PartProgressCopyWithImpl;
@override @useResult
$Res call({
@StringSetConverter() Set<String> seenGroupIds,@StringSetConverter() Set<String> attemptedGroupIds,@StringSetConverter() Set<String> wrongQuestionKeys, int cycle
});




}
/// @nodoc
class __$PartProgressCopyWithImpl<$Res>
    implements _$PartProgressCopyWith<$Res> {
  __$PartProgressCopyWithImpl(this._self, this._then);

  final _PartProgress _self;
  final $Res Function(_PartProgress) _then;

/// Create a copy of PartProgress
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? seenGroupIds = null,Object? attemptedGroupIds = null,Object? wrongQuestionKeys = null,Object? cycle = null,}) {
  return _then(_PartProgress(
seenGroupIds: null == seenGroupIds ? _self._seenGroupIds : seenGroupIds // ignore: cast_nullable_to_non_nullable
as Set<String>,attemptedGroupIds: null == attemptedGroupIds ? _self._attemptedGroupIds : attemptedGroupIds // ignore: cast_nullable_to_non_nullable
as Set<String>,wrongQuestionKeys: null == wrongQuestionKeys ? _self._wrongQuestionKeys : wrongQuestionKeys // ignore: cast_nullable_to_non_nullable
as Set<String>,cycle: null == cycle ? _self.cycle : cycle // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
