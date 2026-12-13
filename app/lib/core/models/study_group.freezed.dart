// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'study_group.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$GroupMember {

 String? get name; String? get photoUrl;@TimestampConverter() DateTime? get joinedAt;/// Join code used to enter; rules require the group's current code.
 String? get viaCode;
/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupMemberCopyWith<GroupMember> get copyWith => _$GroupMemberCopyWithImpl<GroupMember>(this as GroupMember, _$identity);

  /// Serializes this GroupMember to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupMember;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupMember&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.photoUrl, _this.photoUrl) || other.photoUrl == _this.photoUrl)&&(identical(other.joinedAt, _this.joinedAt) || other.joinedAt == _this.joinedAt)&&(identical(other.viaCode, _this.viaCode) || other.viaCode == _this.viaCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupMember;
  return Object.hash(runtimeType,_this.name,_this.photoUrl,_this.joinedAt,_this.viaCode);
}

@override
String toString() {
  final _this = this as GroupMember;
  return 'GroupMember(name: ${_this.name}, photoUrl: ${_this.photoUrl}, joinedAt: ${_this.joinedAt}, viaCode: ${_this.viaCode})';
}


}

/// @nodoc
abstract mixin class $GroupMemberCopyWith<$Res>  {
  factory $GroupMemberCopyWith(GroupMember value, $Res Function(GroupMember) _then) = _$GroupMemberCopyWithImpl;
@useResult
$Res call({
 String? name, String? photoUrl,@TimestampConverter() DateTime? joinedAt, String? viaCode
});




}
/// @nodoc
class _$GroupMemberCopyWithImpl<$Res>
    implements $GroupMemberCopyWith<$Res> {
  _$GroupMemberCopyWithImpl(this._self, this._then);

  final GroupMember _self;
  final $Res Function(GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? photoUrl = freezed,Object? joinedAt = freezed,Object? viaCode = freezed,}) {
  return _then(GroupMember(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,viaCode: freezed == viaCode ? _self.viaCode : viaCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupMember].
extension GroupMemberPatterns on GroupMember {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupMember value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupMember value)  $default,){
final _that = this;
switch (_that) {
case _GroupMember():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupMember value)?  $default,){
final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? name,  String? photoUrl, @TimestampConverter()  DateTime? joinedAt,  String? viaCode)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.name,_that.photoUrl,_that.joinedAt,_that.viaCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? name,  String? photoUrl, @TimestampConverter()  DateTime? joinedAt,  String? viaCode)  $default,) {final _that = this;
switch (_that) {
case _GroupMember():
return $default(_that.name,_that.photoUrl,_that.joinedAt,_that.viaCode);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? name,  String? photoUrl, @TimestampConverter()  DateTime? joinedAt,  String? viaCode)?  $default,) {final _that = this;
switch (_that) {
case _GroupMember() when $default != null:
return $default(_that.name,_that.photoUrl,_that.joinedAt,_that.viaCode);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupMember implements GroupMember {
  const _GroupMember({this.name, this.photoUrl, @TimestampConverter() this.joinedAt, this.viaCode});
  factory _GroupMember.fromJson(Map<String, dynamic> json) => _$GroupMemberFromJson(json);

@override final  String? name;
@override final  String? photoUrl;
@override@TimestampConverter() final  DateTime? joinedAt;
/// Join code used to enter; rules require the group's current code.
@override final  String? viaCode;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupMemberCopyWith<_GroupMember> get copyWith => __$GroupMemberCopyWithImpl<_GroupMember>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupMemberToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupMember&&(identical(other.name, name) || other.name == name)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.joinedAt, joinedAt) || other.joinedAt == joinedAt)&&(identical(other.viaCode, viaCode) || other.viaCode == viaCode));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,name,photoUrl,joinedAt,viaCode);
}

@override
String toString() {
    return 'GroupMember(name: $name, photoUrl: $photoUrl, joinedAt: $joinedAt, viaCode: $viaCode)';
}


}

/// @nodoc
abstract mixin class _$GroupMemberCopyWith<$Res> implements $GroupMemberCopyWith<$Res> {
  factory _$GroupMemberCopyWith(_GroupMember value, $Res Function(_GroupMember) _then) = __$GroupMemberCopyWithImpl;
@override @useResult
$Res call({
 String? name, String? photoUrl,@TimestampConverter() DateTime? joinedAt, String? viaCode
});




}
/// @nodoc
class __$GroupMemberCopyWithImpl<$Res>
    implements _$GroupMemberCopyWith<$Res> {
  __$GroupMemberCopyWithImpl(this._self, this._then);

  final _GroupMember _self;
  final $Res Function(_GroupMember) _then;

/// Create a copy of GroupMember
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? photoUrl = freezed,Object? joinedAt = freezed,Object? viaCode = freezed,}) {
  return _then(_GroupMember(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,viaCode: freezed == viaCode ? _self.viaCode : viaCode // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$StudyGroup {

 String get id; String get name; String get ownerUid; String get code; List<String> get memberUids; Map<String, GroupMember> get members; String? get activeRoundId;@TimestampConverter() DateTime? get createdAt;@TimestampConverter() DateTime? get updatedAt;
/// Create a copy of StudyGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StudyGroupCopyWith<StudyGroup> get copyWith => _$StudyGroupCopyWithImpl<StudyGroup>(this as StudyGroup, _$identity);

  /// Serializes this StudyGroup to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as StudyGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StudyGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.ownerUid, _this.ownerUid) || other.ownerUid == _this.ownerUid)&&(identical(other.code, _this.code) || other.code == _this.code)&&const DeepCollectionEquality().equals(other.memberUids, _this.memberUids)&&const DeepCollectionEquality().equals(other.members, _this.members)&&(identical(other.activeRoundId, _this.activeRoundId) || other.activeRoundId == _this.activeRoundId)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as StudyGroup;
  return Object.hash(runtimeType,_this.id,_this.name,_this.ownerUid,_this.code,const DeepCollectionEquality().hash(_this.memberUids),const DeepCollectionEquality().hash(_this.members),_this.activeRoundId,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as StudyGroup;
  return 'StudyGroup(id: ${_this.id}, name: ${_this.name}, ownerUid: ${_this.ownerUid}, code: ${_this.code}, memberUids: ${_this.memberUids}, members: ${_this.members}, activeRoundId: ${_this.activeRoundId}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $StudyGroupCopyWith<$Res>  {
  factory $StudyGroupCopyWith(StudyGroup value, $Res Function(StudyGroup) _then) = _$StudyGroupCopyWithImpl;
@useResult
$Res call({
 String id, String name, String ownerUid, String code, List<String> memberUids, Map<String, GroupMember> members, String? activeRoundId,@TimestampConverter() DateTime? createdAt,@TimestampConverter() DateTime? updatedAt
});




}
/// @nodoc
class _$StudyGroupCopyWithImpl<$Res>
    implements $StudyGroupCopyWith<$Res> {
  _$StudyGroupCopyWithImpl(this._self, this._then);

  final StudyGroup _self;
  final $Res Function(StudyGroup) _then;

/// Create a copy of StudyGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? ownerUid = null,Object? code = null,Object? memberUids = null,Object? members = null,Object? activeRoundId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(StudyGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,ownerUid: null == ownerUid ? _self.ownerUid : ownerUid // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,memberUids: null == memberUids ? _self.memberUids : memberUids // ignore: cast_nullable_to_non_nullable
as List<String>,members: null == members ? _self.members : members // ignore: cast_nullable_to_non_nullable
as Map<String, GroupMember>,activeRoundId: freezed == activeRoundId ? _self.activeRoundId : activeRoundId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [StudyGroup].
extension StudyGroupPatterns on StudyGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StudyGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StudyGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StudyGroup value)  $default,){
final _that = this;
switch (_that) {
case _StudyGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StudyGroup value)?  $default,){
final _that = this;
switch (_that) {
case _StudyGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  String ownerUid,  String code,  List<String> memberUids,  Map<String, GroupMember> members,  String? activeRoundId, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StudyGroup() when $default != null:
return $default(_that.id,_that.name,_that.ownerUid,_that.code,_that.memberUids,_that.members,_that.activeRoundId,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  String ownerUid,  String code,  List<String> memberUids,  Map<String, GroupMember> members,  String? activeRoundId, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _StudyGroup():
return $default(_that.id,_that.name,_that.ownerUid,_that.code,_that.memberUids,_that.members,_that.activeRoundId,_that.createdAt,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  String ownerUid,  String code,  List<String> memberUids,  Map<String, GroupMember> members,  String? activeRoundId, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _StudyGroup() when $default != null:
return $default(_that.id,_that.name,_that.ownerUid,_that.code,_that.memberUids,_that.members,_that.activeRoundId,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StudyGroup extends StudyGroup {
  const _StudyGroup({required this.id, required this.name, required this.ownerUid, required this.code,  List<String> memberUids = const [],  Map<String, GroupMember> members = const {}, this.activeRoundId, @TimestampConverter() this.createdAt, @TimestampConverter() this.updatedAt}): _memberUids = memberUids,_members = members,super._();
  factory _StudyGroup.fromJson(Map<String, dynamic> json) => _$StudyGroupFromJson(json);

@override final  String id;
@override final  String name;
@override final  String ownerUid;
@override final  String code;
 final  List<String> _memberUids;
@override@JsonKey() List<String> get memberUids {
  if (_memberUids is EqualUnmodifiableListView) return _memberUids;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_memberUids);
}

 final  Map<String, GroupMember> _members;
@override@JsonKey() Map<String, GroupMember> get members {
  if (_members is EqualUnmodifiableMapView) return _members;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_members);
}

@override final  String? activeRoundId;
@override@TimestampConverter() final  DateTime? createdAt;
@override@TimestampConverter() final  DateTime? updatedAt;

/// Create a copy of StudyGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StudyGroupCopyWith<_StudyGroup> get copyWith => __$StudyGroupCopyWithImpl<_StudyGroup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StudyGroupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _StudyGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.ownerUid, ownerUid) || other.ownerUid == ownerUid)&&(identical(other.code, code) || other.code == code)&&const DeepCollectionEquality().equals(other.memberUids, _memberUids)&&const DeepCollectionEquality().equals(other.members, _members)&&(identical(other.activeRoundId, activeRoundId) || other.activeRoundId == activeRoundId)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,ownerUid,code,const DeepCollectionEquality().hash(_memberUids),const DeepCollectionEquality().hash(_members),activeRoundId,createdAt,updatedAt);
}

@override
String toString() {
    return 'StudyGroup(id: $id, name: $name, ownerUid: $ownerUid, code: $code, memberUids: $memberUids, members: $members, activeRoundId: $activeRoundId, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$StudyGroupCopyWith<$Res> implements $StudyGroupCopyWith<$Res> {
  factory _$StudyGroupCopyWith(_StudyGroup value, $Res Function(_StudyGroup) _then) = __$StudyGroupCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, String ownerUid, String code, List<String> memberUids, Map<String, GroupMember> members, String? activeRoundId,@TimestampConverter() DateTime? createdAt,@TimestampConverter() DateTime? updatedAt
});




}
/// @nodoc
class __$StudyGroupCopyWithImpl<$Res>
    implements _$StudyGroupCopyWith<$Res> {
  __$StudyGroupCopyWithImpl(this._self, this._then);

  final _StudyGroup _self;
  final $Res Function(_StudyGroup) _then;

/// Create a copy of StudyGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? ownerUid = null,Object? code = null,Object? memberUids = null,Object? members = null,Object? activeRoundId = freezed,Object? createdAt = freezed,Object? updatedAt = freezed,}) {
  return _then(_StudyGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,ownerUid: null == ownerUid ? _self.ownerUid : ownerUid // ignore: cast_nullable_to_non_nullable
as String,code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,memberUids: null == memberUids ? _self._memberUids : memberUids // ignore: cast_nullable_to_non_nullable
as List<String>,members: null == members ? _self._members : members // ignore: cast_nullable_to_non_nullable
as Map<String, GroupMember>,activeRoundId: freezed == activeRoundId ? _self.activeRoundId : activeRoundId // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$GroupRound {

 String get id; String get testId; ExamSection get section; int get qStart; int get qEnd;/// Fixed at creation so every member gets the same questions.
 List<String> get groupIds; int get questionCount;/// The owner's device plays the audio aloud for the room (listening).
 bool get leaderAudio; RoundStatus get status; String? get createdBy;@TimestampConverter() DateTime? get createdAt;@TimestampConverter() DateTime? get startedAt;@TimestampConverter() DateTime? get closedAt;
/// Create a copy of GroupRound
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupRoundCopyWith<GroupRound> get copyWith => _$GroupRoundCopyWithImpl<GroupRound>(this as GroupRound, _$identity);

  /// Serializes this GroupRound to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupRound;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupRound&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.testId, _this.testId) || other.testId == _this.testId)&&(identical(other.section, _this.section) || other.section == _this.section)&&(identical(other.qStart, _this.qStart) || other.qStart == _this.qStart)&&(identical(other.qEnd, _this.qEnd) || other.qEnd == _this.qEnd)&&const DeepCollectionEquality().equals(other.groupIds, _this.groupIds)&&(identical(other.questionCount, _this.questionCount) || other.questionCount == _this.questionCount)&&(identical(other.leaderAudio, _this.leaderAudio) || other.leaderAudio == _this.leaderAudio)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.createdBy, _this.createdBy) || other.createdBy == _this.createdBy)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.startedAt, _this.startedAt) || other.startedAt == _this.startedAt)&&(identical(other.closedAt, _this.closedAt) || other.closedAt == _this.closedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupRound;
  return Object.hash(runtimeType,_this.id,_this.testId,_this.section,_this.qStart,_this.qEnd,const DeepCollectionEquality().hash(_this.groupIds),_this.questionCount,_this.leaderAudio,_this.status,_this.createdBy,_this.createdAt,_this.startedAt,_this.closedAt);
}

@override
String toString() {
  final _this = this as GroupRound;
  return 'GroupRound(id: ${_this.id}, testId: ${_this.testId}, section: ${_this.section}, qStart: ${_this.qStart}, qEnd: ${_this.qEnd}, groupIds: ${_this.groupIds}, questionCount: ${_this.questionCount}, leaderAudio: ${_this.leaderAudio}, status: ${_this.status}, createdBy: ${_this.createdBy}, createdAt: ${_this.createdAt}, startedAt: ${_this.startedAt}, closedAt: ${_this.closedAt})';
}


}

/// @nodoc
abstract mixin class $GroupRoundCopyWith<$Res>  {
  factory $GroupRoundCopyWith(GroupRound value, $Res Function(GroupRound) _then) = _$GroupRoundCopyWithImpl;
@useResult
$Res call({
 String id, String testId, ExamSection section, int qStart, int qEnd, List<String> groupIds, int questionCount, bool leaderAudio, RoundStatus status, String? createdBy,@TimestampConverter() DateTime? createdAt,@TimestampConverter() DateTime? startedAt,@TimestampConverter() DateTime? closedAt
});




}
/// @nodoc
class _$GroupRoundCopyWithImpl<$Res>
    implements $GroupRoundCopyWith<$Res> {
  _$GroupRoundCopyWithImpl(this._self, this._then);

  final GroupRound _self;
  final $Res Function(GroupRound) _then;

/// Create a copy of GroupRound
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? testId = null,Object? section = null,Object? qStart = null,Object? qEnd = null,Object? groupIds = null,Object? questionCount = null,Object? leaderAudio = null,Object? status = null,Object? createdBy = freezed,Object? createdAt = freezed,Object? startedAt = freezed,Object? closedAt = freezed,}) {
  return _then(GroupRound(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,testId: null == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String,section: null == section ? _self.section : section // ignore: cast_nullable_to_non_nullable
as ExamSection,qStart: null == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int,qEnd: null == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int,groupIds: null == groupIds ? _self.groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,leaderAudio: null == leaderAudio ? _self.leaderAudio : leaderAudio // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RoundStatus,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupRound].
extension GroupRoundPatterns on GroupRound {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupRound value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupRound() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupRound value)  $default,){
final _that = this;
switch (_that) {
case _GroupRound():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupRound value)?  $default,){
final _that = this;
switch (_that) {
case _GroupRound() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String testId,  ExamSection section,  int qStart,  int qEnd,  List<String> groupIds,  int questionCount,  bool leaderAudio,  RoundStatus status,  String? createdBy, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? closedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupRound() when $default != null:
return $default(_that.id,_that.testId,_that.section,_that.qStart,_that.qEnd,_that.groupIds,_that.questionCount,_that.leaderAudio,_that.status,_that.createdBy,_that.createdAt,_that.startedAt,_that.closedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String testId,  ExamSection section,  int qStart,  int qEnd,  List<String> groupIds,  int questionCount,  bool leaderAudio,  RoundStatus status,  String? createdBy, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? closedAt)  $default,) {final _that = this;
switch (_that) {
case _GroupRound():
return $default(_that.id,_that.testId,_that.section,_that.qStart,_that.qEnd,_that.groupIds,_that.questionCount,_that.leaderAudio,_that.status,_that.createdBy,_that.createdAt,_that.startedAt,_that.closedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String testId,  ExamSection section,  int qStart,  int qEnd,  List<String> groupIds,  int questionCount,  bool leaderAudio,  RoundStatus status,  String? createdBy, @TimestampConverter()  DateTime? createdAt, @TimestampConverter()  DateTime? startedAt, @TimestampConverter()  DateTime? closedAt)?  $default,) {final _that = this;
switch (_that) {
case _GroupRound() when $default != null:
return $default(_that.id,_that.testId,_that.section,_that.qStart,_that.qEnd,_that.groupIds,_that.questionCount,_that.leaderAudio,_that.status,_that.createdBy,_that.createdAt,_that.startedAt,_that.closedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupRound extends GroupRound {
  const _GroupRound({required this.id, required this.testId, required this.section, required this.qStart, required this.qEnd,  List<String> groupIds = const [], this.questionCount = 0, this.leaderAudio = false, this.status = RoundStatus.lobby, this.createdBy, @TimestampConverter() this.createdAt, @TimestampConverter() this.startedAt, @TimestampConverter() this.closedAt}): _groupIds = groupIds,super._();
  factory _GroupRound.fromJson(Map<String, dynamic> json) => _$GroupRoundFromJson(json);

@override final  String id;
@override final  String testId;
@override final  ExamSection section;
@override final  int qStart;
@override final  int qEnd;
/// Fixed at creation so every member gets the same questions.
 final  List<String> _groupIds;
/// Fixed at creation so every member gets the same questions.
@override@JsonKey() List<String> get groupIds {
  if (_groupIds is EqualUnmodifiableListView) return _groupIds;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groupIds);
}

@override@JsonKey() final  int questionCount;
/// The owner's device plays the audio aloud for the room (listening).
@override@JsonKey() final  bool leaderAudio;
@override@JsonKey() final  RoundStatus status;
@override final  String? createdBy;
@override@TimestampConverter() final  DateTime? createdAt;
@override@TimestampConverter() final  DateTime? startedAt;
@override@TimestampConverter() final  DateTime? closedAt;

/// Create a copy of GroupRound
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupRoundCopyWith<_GroupRound> get copyWith => __$GroupRoundCopyWithImpl<_GroupRound>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupRoundToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupRound&&(identical(other.id, id) || other.id == id)&&(identical(other.testId, testId) || other.testId == testId)&&(identical(other.section, section) || other.section == section)&&(identical(other.qStart, qStart) || other.qStart == qStart)&&(identical(other.qEnd, qEnd) || other.qEnd == qEnd)&&const DeepCollectionEquality().equals(other.groupIds, _groupIds)&&(identical(other.questionCount, questionCount) || other.questionCount == questionCount)&&(identical(other.leaderAudio, leaderAudio) || other.leaderAudio == leaderAudio)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdBy, createdBy) || other.createdBy == createdBy)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.startedAt, startedAt) || other.startedAt == startedAt)&&(identical(other.closedAt, closedAt) || other.closedAt == closedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,testId,section,qStart,qEnd,const DeepCollectionEquality().hash(_groupIds),questionCount,leaderAudio,status,createdBy,createdAt,startedAt,closedAt);
}

@override
String toString() {
    return 'GroupRound(id: $id, testId: $testId, section: $section, qStart: $qStart, qEnd: $qEnd, groupIds: $groupIds, questionCount: $questionCount, leaderAudio: $leaderAudio, status: $status, createdBy: $createdBy, createdAt: $createdAt, startedAt: $startedAt, closedAt: $closedAt)';
}


}

/// @nodoc
abstract mixin class _$GroupRoundCopyWith<$Res> implements $GroupRoundCopyWith<$Res> {
  factory _$GroupRoundCopyWith(_GroupRound value, $Res Function(_GroupRound) _then) = __$GroupRoundCopyWithImpl;
@override @useResult
$Res call({
 String id, String testId, ExamSection section, int qStart, int qEnd, List<String> groupIds, int questionCount, bool leaderAudio, RoundStatus status, String? createdBy,@TimestampConverter() DateTime? createdAt,@TimestampConverter() DateTime? startedAt,@TimestampConverter() DateTime? closedAt
});




}
/// @nodoc
class __$GroupRoundCopyWithImpl<$Res>
    implements _$GroupRoundCopyWith<$Res> {
  __$GroupRoundCopyWithImpl(this._self, this._then);

  final _GroupRound _self;
  final $Res Function(_GroupRound) _then;

/// Create a copy of GroupRound
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? testId = null,Object? section = null,Object? qStart = null,Object? qEnd = null,Object? groupIds = null,Object? questionCount = null,Object? leaderAudio = null,Object? status = null,Object? createdBy = freezed,Object? createdAt = freezed,Object? startedAt = freezed,Object? closedAt = freezed,}) {
  return _then(_GroupRound(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,testId: null == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String,section: null == section ? _self.section : section // ignore: cast_nullable_to_non_nullable
as ExamSection,qStart: null == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int,qEnd: null == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int,groupIds: null == groupIds ? _self._groupIds : groupIds // ignore: cast_nullable_to_non_nullable
as List<String>,questionCount: null == questionCount ? _self.questionCount : questionCount // ignore: cast_nullable_to_non_nullable
as int,leaderAudio: null == leaderAudio ? _self.leaderAudio : leaderAudio // ignore: cast_nullable_to_non_nullable
as bool,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as RoundStatus,createdBy: freezed == createdBy ? _self.createdBy : createdBy // ignore: cast_nullable_to_non_nullable
as String?,createdAt: freezed == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime?,startedAt: freezed == startedAt ? _self.startedAt : startedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,closedAt: freezed == closedAt ? _self.closedAt : closedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$RoundParticipant {

 String get uid; String? get name; String? get photoUrl; AudioRole get audioMode; ParticipantStatus get status; int get total; String? get sessionId;/// Off by default. While off, [correct]/[durationSec] are absent from the
/// document itself (not only hidden in the UI).
 bool get showScore; int? get correct; int? get durationSec;@TimestampConverter() DateTime? get joinedAt;@TimestampConverter() DateTime? get submittedAt;
/// Create a copy of RoundParticipant
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RoundParticipantCopyWith<RoundParticipant> get copyWith => _$RoundParticipantCopyWithImpl<RoundParticipant>(this as RoundParticipant, _$identity);

  /// Serializes this RoundParticipant to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as RoundParticipant;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RoundParticipant&&(identical(other.uid, _this.uid) || other.uid == _this.uid)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.photoUrl, _this.photoUrl) || other.photoUrl == _this.photoUrl)&&(identical(other.audioMode, _this.audioMode) || other.audioMode == _this.audioMode)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.total, _this.total) || other.total == _this.total)&&(identical(other.sessionId, _this.sessionId) || other.sessionId == _this.sessionId)&&(identical(other.showScore, _this.showScore) || other.showScore == _this.showScore)&&(identical(other.correct, _this.correct) || other.correct == _this.correct)&&(identical(other.durationSec, _this.durationSec) || other.durationSec == _this.durationSec)&&(identical(other.joinedAt, _this.joinedAt) || other.joinedAt == _this.joinedAt)&&(identical(other.submittedAt, _this.submittedAt) || other.submittedAt == _this.submittedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as RoundParticipant;
  return Object.hash(runtimeType,_this.uid,_this.name,_this.photoUrl,_this.audioMode,_this.status,_this.total,_this.sessionId,_this.showScore,_this.correct,_this.durationSec,_this.joinedAt,_this.submittedAt);
}

@override
String toString() {
  final _this = this as RoundParticipant;
  return 'RoundParticipant(uid: ${_this.uid}, name: ${_this.name}, photoUrl: ${_this.photoUrl}, audioMode: ${_this.audioMode}, status: ${_this.status}, total: ${_this.total}, sessionId: ${_this.sessionId}, showScore: ${_this.showScore}, correct: ${_this.correct}, durationSec: ${_this.durationSec}, joinedAt: ${_this.joinedAt}, submittedAt: ${_this.submittedAt})';
}


}

/// @nodoc
abstract mixin class $RoundParticipantCopyWith<$Res>  {
  factory $RoundParticipantCopyWith(RoundParticipant value, $Res Function(RoundParticipant) _then) = _$RoundParticipantCopyWithImpl;
@useResult
$Res call({
 String uid, String? name, String? photoUrl, AudioRole audioMode, ParticipantStatus status, int total, String? sessionId, bool showScore, int? correct, int? durationSec,@TimestampConverter() DateTime? joinedAt,@TimestampConverter() DateTime? submittedAt
});




}
/// @nodoc
class _$RoundParticipantCopyWithImpl<$Res>
    implements $RoundParticipantCopyWith<$Res> {
  _$RoundParticipantCopyWithImpl(this._self, this._then);

  final RoundParticipant _self;
  final $Res Function(RoundParticipant) _then;

/// Create a copy of RoundParticipant
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uid = null,Object? name = freezed,Object? photoUrl = freezed,Object? audioMode = null,Object? status = null,Object? total = null,Object? sessionId = freezed,Object? showScore = null,Object? correct = freezed,Object? durationSec = freezed,Object? joinedAt = freezed,Object? submittedAt = freezed,}) {
  return _then(RoundParticipant(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,audioMode: null == audioMode ? _self.audioMode : audioMode // ignore: cast_nullable_to_non_nullable
as AudioRole,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ParticipantStatus,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,showScore: null == showScore ? _self.showScore : showScore // ignore: cast_nullable_to_non_nullable
as bool,correct: freezed == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,submittedAt: freezed == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [RoundParticipant].
extension RoundParticipantPatterns on RoundParticipant {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RoundParticipant value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RoundParticipant() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RoundParticipant value)  $default,){
final _that = this;
switch (_that) {
case _RoundParticipant():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RoundParticipant value)?  $default,){
final _that = this;
switch (_that) {
case _RoundParticipant() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String uid,  String? name,  String? photoUrl,  AudioRole audioMode,  ParticipantStatus status,  int total,  String? sessionId,  bool showScore,  int? correct,  int? durationSec, @TimestampConverter()  DateTime? joinedAt, @TimestampConverter()  DateTime? submittedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RoundParticipant() when $default != null:
return $default(_that.uid,_that.name,_that.photoUrl,_that.audioMode,_that.status,_that.total,_that.sessionId,_that.showScore,_that.correct,_that.durationSec,_that.joinedAt,_that.submittedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String uid,  String? name,  String? photoUrl,  AudioRole audioMode,  ParticipantStatus status,  int total,  String? sessionId,  bool showScore,  int? correct,  int? durationSec, @TimestampConverter()  DateTime? joinedAt, @TimestampConverter()  DateTime? submittedAt)  $default,) {final _that = this;
switch (_that) {
case _RoundParticipant():
return $default(_that.uid,_that.name,_that.photoUrl,_that.audioMode,_that.status,_that.total,_that.sessionId,_that.showScore,_that.correct,_that.durationSec,_that.joinedAt,_that.submittedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String uid,  String? name,  String? photoUrl,  AudioRole audioMode,  ParticipantStatus status,  int total,  String? sessionId,  bool showScore,  int? correct,  int? durationSec, @TimestampConverter()  DateTime? joinedAt, @TimestampConverter()  DateTime? submittedAt)?  $default,) {final _that = this;
switch (_that) {
case _RoundParticipant() when $default != null:
return $default(_that.uid,_that.name,_that.photoUrl,_that.audioMode,_that.status,_that.total,_that.sessionId,_that.showScore,_that.correct,_that.durationSec,_that.joinedAt,_that.submittedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RoundParticipant extends RoundParticipant {
  const _RoundParticipant({required this.uid, this.name, this.photoUrl, this.audioMode = AudioRole.own, this.status = ParticipantStatus.joined, this.total = 0, this.sessionId, this.showScore = false, this.correct, this.durationSec, @TimestampConverter() this.joinedAt, @TimestampConverter() this.submittedAt}): super._();
  factory _RoundParticipant.fromJson(Map<String, dynamic> json) => _$RoundParticipantFromJson(json);

@override final  String uid;
@override final  String? name;
@override final  String? photoUrl;
@override@JsonKey() final  AudioRole audioMode;
@override@JsonKey() final  ParticipantStatus status;
@override@JsonKey() final  int total;
@override final  String? sessionId;
/// Off by default. While off, [correct]/[durationSec] are absent from the
/// document itself (not only hidden in the UI).
@override@JsonKey() final  bool showScore;
@override final  int? correct;
@override final  int? durationSec;
@override@TimestampConverter() final  DateTime? joinedAt;
@override@TimestampConverter() final  DateTime? submittedAt;

/// Create a copy of RoundParticipant
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RoundParticipantCopyWith<_RoundParticipant> get copyWith => __$RoundParticipantCopyWithImpl<_RoundParticipant>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RoundParticipantToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _RoundParticipant&&(identical(other.uid, uid) || other.uid == uid)&&(identical(other.name, name) || other.name == name)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.audioMode, audioMode) || other.audioMode == audioMode)&&(identical(other.status, status) || other.status == status)&&(identical(other.total, total) || other.total == total)&&(identical(other.sessionId, sessionId) || other.sessionId == sessionId)&&(identical(other.showScore, showScore) || other.showScore == showScore)&&(identical(other.correct, correct) || other.correct == correct)&&(identical(other.durationSec, durationSec) || other.durationSec == durationSec)&&(identical(other.joinedAt, joinedAt) || other.joinedAt == joinedAt)&&(identical(other.submittedAt, submittedAt) || other.submittedAt == submittedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,uid,name,photoUrl,audioMode,status,total,sessionId,showScore,correct,durationSec,joinedAt,submittedAt);
}

@override
String toString() {
    return 'RoundParticipant(uid: $uid, name: $name, photoUrl: $photoUrl, audioMode: $audioMode, status: $status, total: $total, sessionId: $sessionId, showScore: $showScore, correct: $correct, durationSec: $durationSec, joinedAt: $joinedAt, submittedAt: $submittedAt)';
}


}

/// @nodoc
abstract mixin class _$RoundParticipantCopyWith<$Res> implements $RoundParticipantCopyWith<$Res> {
  factory _$RoundParticipantCopyWith(_RoundParticipant value, $Res Function(_RoundParticipant) _then) = __$RoundParticipantCopyWithImpl;
@override @useResult
$Res call({
 String uid, String? name, String? photoUrl, AudioRole audioMode, ParticipantStatus status, int total, String? sessionId, bool showScore, int? correct, int? durationSec,@TimestampConverter() DateTime? joinedAt,@TimestampConverter() DateTime? submittedAt
});




}
/// @nodoc
class __$RoundParticipantCopyWithImpl<$Res>
    implements _$RoundParticipantCopyWith<$Res> {
  __$RoundParticipantCopyWithImpl(this._self, this._then);

  final _RoundParticipant _self;
  final $Res Function(_RoundParticipant) _then;

/// Create a copy of RoundParticipant
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uid = null,Object? name = freezed,Object? photoUrl = freezed,Object? audioMode = null,Object? status = null,Object? total = null,Object? sessionId = freezed,Object? showScore = null,Object? correct = freezed,Object? durationSec = freezed,Object? joinedAt = freezed,Object? submittedAt = freezed,}) {
  return _then(_RoundParticipant(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,audioMode: null == audioMode ? _self.audioMode : audioMode // ignore: cast_nullable_to_non_nullable
as AudioRole,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ParticipantStatus,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as int,sessionId: freezed == sessionId ? _self.sessionId : sessionId // ignore: cast_nullable_to_non_nullable
as String?,showScore: null == showScore ? _self.showScore : showScore // ignore: cast_nullable_to_non_nullable
as bool,correct: freezed == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int?,durationSec: freezed == durationSec ? _self.durationSec : durationSec // ignore: cast_nullable_to_non_nullable
as int?,joinedAt: freezed == joinedAt ? _self.joinedAt : joinedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,submittedAt: freezed == submittedAt ? _self.submittedAt : submittedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
