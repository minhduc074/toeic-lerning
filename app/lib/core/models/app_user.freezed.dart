// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'app_user.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$UserSettings {

 double get playbackSpeed; ExplanationLang get explanationLang; AppThemeMode get theme;/// Off → exam leaderboard entries show as anonymous.
 bool get showOnLeaderboard;
/// Create a copy of UserSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserSettingsCopyWith<UserSettings> get copyWith => _$UserSettingsCopyWithImpl<UserSettings>(this as UserSettings, _$identity);

  /// Serializes this UserSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserSettings&&(identical(other.playbackSpeed, _this.playbackSpeed) || other.playbackSpeed == _this.playbackSpeed)&&(identical(other.explanationLang, _this.explanationLang) || other.explanationLang == _this.explanationLang)&&(identical(other.theme, _this.theme) || other.theme == _this.theme)&&(identical(other.showOnLeaderboard, _this.showOnLeaderboard) || other.showOnLeaderboard == _this.showOnLeaderboard));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserSettings;
  return Object.hash(runtimeType,_this.playbackSpeed,_this.explanationLang,_this.theme,_this.showOnLeaderboard);
}

@override
String toString() {
  final _this = this as UserSettings;
  return 'UserSettings(playbackSpeed: ${_this.playbackSpeed}, explanationLang: ${_this.explanationLang}, theme: ${_this.theme}, showOnLeaderboard: ${_this.showOnLeaderboard})';
}


}

/// @nodoc
abstract mixin class $UserSettingsCopyWith<$Res>  {
  factory $UserSettingsCopyWith(UserSettings value, $Res Function(UserSettings) _then) = _$UserSettingsCopyWithImpl;
@useResult
$Res call({
 double playbackSpeed, ExplanationLang explanationLang, AppThemeMode theme, bool showOnLeaderboard
});




}
/// @nodoc
class _$UserSettingsCopyWithImpl<$Res>
    implements $UserSettingsCopyWith<$Res> {
  _$UserSettingsCopyWithImpl(this._self, this._then);

  final UserSettings _self;
  final $Res Function(UserSettings) _then;

/// Create a copy of UserSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? playbackSpeed = null,Object? explanationLang = null,Object? theme = null,Object? showOnLeaderboard = null,}) {
  return _then(UserSettings(
playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,explanationLang: null == explanationLang ? _self.explanationLang : explanationLang // ignore: cast_nullable_to_non_nullable
as ExplanationLang,theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as AppThemeMode,showOnLeaderboard: null == showOnLeaderboard ? _self.showOnLeaderboard : showOnLeaderboard // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [UserSettings].
extension UserSettingsPatterns on UserSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserSettings value)  $default,){
final _that = this;
switch (_that) {
case _UserSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserSettings value)?  $default,){
final _that = this;
switch (_that) {
case _UserSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double playbackSpeed,  ExplanationLang explanationLang,  AppThemeMode theme,  bool showOnLeaderboard)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserSettings() when $default != null:
return $default(_that.playbackSpeed,_that.explanationLang,_that.theme,_that.showOnLeaderboard);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double playbackSpeed,  ExplanationLang explanationLang,  AppThemeMode theme,  bool showOnLeaderboard)  $default,) {final _that = this;
switch (_that) {
case _UserSettings():
return $default(_that.playbackSpeed,_that.explanationLang,_that.theme,_that.showOnLeaderboard);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double playbackSpeed,  ExplanationLang explanationLang,  AppThemeMode theme,  bool showOnLeaderboard)?  $default,) {final _that = this;
switch (_that) {
case _UserSettings() when $default != null:
return $default(_that.playbackSpeed,_that.explanationLang,_that.theme,_that.showOnLeaderboard);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserSettings implements UserSettings {
  const _UserSettings({this.playbackSpeed = 1.0, this.explanationLang = ExplanationLang.vi, this.theme = AppThemeMode.system, this.showOnLeaderboard = true});
  factory _UserSettings.fromJson(Map<String, dynamic> json) => _$UserSettingsFromJson(json);

@override@JsonKey() final  double playbackSpeed;
@override@JsonKey() final  ExplanationLang explanationLang;
@override@JsonKey() final  AppThemeMode theme;
/// Off → exam leaderboard entries show as anonymous.
@override@JsonKey() final  bool showOnLeaderboard;

/// Create a copy of UserSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserSettingsCopyWith<_UserSettings> get copyWith => __$UserSettingsCopyWithImpl<_UserSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserSettings&&(identical(other.playbackSpeed, playbackSpeed) || other.playbackSpeed == playbackSpeed)&&(identical(other.explanationLang, explanationLang) || other.explanationLang == explanationLang)&&(identical(other.theme, theme) || other.theme == theme)&&(identical(other.showOnLeaderboard, showOnLeaderboard) || other.showOnLeaderboard == showOnLeaderboard));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,playbackSpeed,explanationLang,theme,showOnLeaderboard);
}

@override
String toString() {
    return 'UserSettings(playbackSpeed: $playbackSpeed, explanationLang: $explanationLang, theme: $theme, showOnLeaderboard: $showOnLeaderboard)';
}


}

/// @nodoc
abstract mixin class _$UserSettingsCopyWith<$Res> implements $UserSettingsCopyWith<$Res> {
  factory _$UserSettingsCopyWith(_UserSettings value, $Res Function(_UserSettings) _then) = __$UserSettingsCopyWithImpl;
@override @useResult
$Res call({
 double playbackSpeed, ExplanationLang explanationLang, AppThemeMode theme, bool showOnLeaderboard
});




}
/// @nodoc
class __$UserSettingsCopyWithImpl<$Res>
    implements _$UserSettingsCopyWith<$Res> {
  __$UserSettingsCopyWithImpl(this._self, this._then);

  final _UserSettings _self;
  final $Res Function(_UserSettings) _then;

/// Create a copy of UserSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? playbackSpeed = null,Object? explanationLang = null,Object? theme = null,Object? showOnLeaderboard = null,}) {
  return _then(_UserSettings(
playbackSpeed: null == playbackSpeed ? _self.playbackSpeed : playbackSpeed // ignore: cast_nullable_to_non_nullable
as double,explanationLang: null == explanationLang ? _self.explanationLang : explanationLang // ignore: cast_nullable_to_non_nullable
as ExplanationLang,theme: null == theme ? _self.theme : theme // ignore: cast_nullable_to_non_nullable
as AppThemeMode,showOnLeaderboard: null == showOnLeaderboard ? _self.showOnLeaderboard : showOnLeaderboard // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$PartStats {

 int get answered; int get correct;/// Size of `partProgress/{part}.wrongQuestionKeys` after the last session.
 int get wrong;
/// Create a copy of PartStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PartStatsCopyWith<PartStats> get copyWith => _$PartStatsCopyWithImpl<PartStats>(this as PartStats, _$identity);

  /// Serializes this PartStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PartStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PartStats&&(identical(other.answered, _this.answered) || other.answered == _this.answered)&&(identical(other.correct, _this.correct) || other.correct == _this.correct)&&(identical(other.wrong, _this.wrong) || other.wrong == _this.wrong));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PartStats;
  return Object.hash(runtimeType,_this.answered,_this.correct,_this.wrong);
}

@override
String toString() {
  final _this = this as PartStats;
  return 'PartStats(answered: ${_this.answered}, correct: ${_this.correct}, wrong: ${_this.wrong})';
}


}

/// @nodoc
abstract mixin class $PartStatsCopyWith<$Res>  {
  factory $PartStatsCopyWith(PartStats value, $Res Function(PartStats) _then) = _$PartStatsCopyWithImpl;
@useResult
$Res call({
 int answered, int correct, int wrong
});




}
/// @nodoc
class _$PartStatsCopyWithImpl<$Res>
    implements $PartStatsCopyWith<$Res> {
  _$PartStatsCopyWithImpl(this._self, this._then);

  final PartStats _self;
  final $Res Function(PartStats) _then;

/// Create a copy of PartStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? answered = null,Object? correct = null,Object? wrong = null,}) {
  return _then(PartStats(
answered: null == answered ? _self.answered : answered // ignore: cast_nullable_to_non_nullable
as int,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,wrong: null == wrong ? _self.wrong : wrong // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [PartStats].
extension PartStatsPatterns on PartStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PartStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PartStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PartStats value)  $default,){
final _that = this;
switch (_that) {
case _PartStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PartStats value)?  $default,){
final _that = this;
switch (_that) {
case _PartStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int answered,  int correct,  int wrong)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PartStats() when $default != null:
return $default(_that.answered,_that.correct,_that.wrong);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int answered,  int correct,  int wrong)  $default,) {final _that = this;
switch (_that) {
case _PartStats():
return $default(_that.answered,_that.correct,_that.wrong);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int answered,  int correct,  int wrong)?  $default,) {final _that = this;
switch (_that) {
case _PartStats() when $default != null:
return $default(_that.answered,_that.correct,_that.wrong);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PartStats extends PartStats {
  const _PartStats({this.answered = 0, this.correct = 0, this.wrong = 0}): super._();
  factory _PartStats.fromJson(Map<String, dynamic> json) => _$PartStatsFromJson(json);

@override@JsonKey() final  int answered;
@override@JsonKey() final  int correct;
/// Size of `partProgress/{part}.wrongQuestionKeys` after the last session.
@override@JsonKey() final  int wrong;

/// Create a copy of PartStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PartStatsCopyWith<_PartStats> get copyWith => __$PartStatsCopyWithImpl<_PartStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PartStatsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PartStats&&(identical(other.answered, answered) || other.answered == answered)&&(identical(other.correct, correct) || other.correct == correct)&&(identical(other.wrong, wrong) || other.wrong == wrong));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,answered,correct,wrong);
}

@override
String toString() {
    return 'PartStats(answered: $answered, correct: $correct, wrong: $wrong)';
}


}

/// @nodoc
abstract mixin class _$PartStatsCopyWith<$Res> implements $PartStatsCopyWith<$Res> {
  factory _$PartStatsCopyWith(_PartStats value, $Res Function(_PartStats) _then) = __$PartStatsCopyWithImpl;
@override @useResult
$Res call({
 int answered, int correct, int wrong
});




}
/// @nodoc
class __$PartStatsCopyWithImpl<$Res>
    implements _$PartStatsCopyWith<$Res> {
  __$PartStatsCopyWithImpl(this._self, this._then);

  final _PartStats _self;
  final $Res Function(_PartStats) _then;

/// Create a copy of PartStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? answered = null,Object? correct = null,Object? wrong = null,}) {
  return _then(_PartStats(
answered: null == answered ? _self.answered : answered // ignore: cast_nullable_to_non_nullable
as int,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,wrong: null == wrong ? _self.wrong : wrong // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$AppUser {

 String get uid; String? get displayName; String? get photoUrl; UserSettings get settings;/// Hidden "Làm theo đề" section, unlocked once per account (Home title tap).
 bool get examsUnlocked;/// Stats keyed by part as string in Firestore: '1'..'7'.
@JsonKey(name: 'stats') UserStats get stats;
/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AppUserCopyWith<AppUser> get copyWith => _$AppUserCopyWithImpl<AppUser>(this as AppUser, _$identity);

  /// Serializes this AppUser to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as AppUser;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AppUser&&(identical(other.uid, _this.uid) || other.uid == _this.uid)&&(identical(other.displayName, _this.displayName) || other.displayName == _this.displayName)&&(identical(other.photoUrl, _this.photoUrl) || other.photoUrl == _this.photoUrl)&&(identical(other.settings, _this.settings) || other.settings == _this.settings)&&(identical(other.examsUnlocked, _this.examsUnlocked) || other.examsUnlocked == _this.examsUnlocked)&&(identical(other.stats, _this.stats) || other.stats == _this.stats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as AppUser;
  return Object.hash(runtimeType,_this.uid,_this.displayName,_this.photoUrl,_this.settings,_this.examsUnlocked,_this.stats);
}

@override
String toString() {
  final _this = this as AppUser;
  return 'AppUser(uid: ${_this.uid}, displayName: ${_this.displayName}, photoUrl: ${_this.photoUrl}, settings: ${_this.settings}, examsUnlocked: ${_this.examsUnlocked}, stats: ${_this.stats})';
}


}

/// @nodoc
abstract mixin class $AppUserCopyWith<$Res>  {
  factory $AppUserCopyWith(AppUser value, $Res Function(AppUser) _then) = _$AppUserCopyWithImpl;
@useResult
$Res call({
 String uid, String? displayName, String? photoUrl, UserSettings settings, bool examsUnlocked,@JsonKey(name: 'stats') UserStats stats
});


$UserSettingsCopyWith<$Res> get settings;$UserStatsCopyWith<$Res> get stats;

}
/// @nodoc
class _$AppUserCopyWithImpl<$Res>
    implements $AppUserCopyWith<$Res> {
  _$AppUserCopyWithImpl(this._self, this._then);

  final AppUser _self;
  final $Res Function(AppUser) _then;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? uid = null,Object? displayName = freezed,Object? photoUrl = freezed,Object? settings = null,Object? examsUnlocked = null,Object? stats = null,}) {
  return _then(AppUser(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as UserSettings,examsUnlocked: null == examsUnlocked ? _self.examsUnlocked : examsUnlocked // ignore: cast_nullable_to_non_nullable
as bool,stats: null == stats ? _self.stats : stats // ignore: cast_nullable_to_non_nullable
as UserStats,
  ));
}
/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserSettingsCopyWith<$Res> get settings {
  
  return $UserSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserStatsCopyWith<$Res> get stats {
  
  return $UserStatsCopyWith<$Res>(_self.stats, (value) {
    return _then(_self.copyWith(stats: value));
  });
}
}


/// Adds pattern-matching-related methods to [AppUser].
extension AppUserPatterns on AppUser {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AppUser value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AppUser() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AppUser value)  $default,){
final _that = this;
switch (_that) {
case _AppUser():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AppUser value)?  $default,){
final _that = this;
switch (_that) {
case _AppUser() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String uid,  String? displayName,  String? photoUrl,  UserSettings settings,  bool examsUnlocked, @JsonKey(name: 'stats')  UserStats stats)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that.uid,_that.displayName,_that.photoUrl,_that.settings,_that.examsUnlocked,_that.stats);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String uid,  String? displayName,  String? photoUrl,  UserSettings settings,  bool examsUnlocked, @JsonKey(name: 'stats')  UserStats stats)  $default,) {final _that = this;
switch (_that) {
case _AppUser():
return $default(_that.uid,_that.displayName,_that.photoUrl,_that.settings,_that.examsUnlocked,_that.stats);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String uid,  String? displayName,  String? photoUrl,  UserSettings settings,  bool examsUnlocked, @JsonKey(name: 'stats')  UserStats stats)?  $default,) {final _that = this;
switch (_that) {
case _AppUser() when $default != null:
return $default(_that.uid,_that.displayName,_that.photoUrl,_that.settings,_that.examsUnlocked,_that.stats);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AppUser implements AppUser {
  const _AppUser({required this.uid, this.displayName, this.photoUrl, this.settings = const UserSettings(), this.examsUnlocked = false, @JsonKey(name: 'stats') this.stats = const UserStats()});
  factory _AppUser.fromJson(Map<String, dynamic> json) => _$AppUserFromJson(json);

@override final  String uid;
@override final  String? displayName;
@override final  String? photoUrl;
@override@JsonKey() final  UserSettings settings;
/// Hidden "Làm theo đề" section, unlocked once per account (Home title tap).
@override@JsonKey() final  bool examsUnlocked;
/// Stats keyed by part as string in Firestore: '1'..'7'.
@override@JsonKey(name: 'stats') final  UserStats stats;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AppUserCopyWith<_AppUser> get copyWith => __$AppUserCopyWithImpl<_AppUser>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AppUserToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _AppUser&&(identical(other.uid, uid) || other.uid == uid)&&(identical(other.displayName, displayName) || other.displayName == displayName)&&(identical(other.photoUrl, photoUrl) || other.photoUrl == photoUrl)&&(identical(other.settings, settings) || other.settings == settings)&&(identical(other.examsUnlocked, examsUnlocked) || other.examsUnlocked == examsUnlocked)&&(identical(other.stats, stats) || other.stats == stats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,uid,displayName,photoUrl,settings,examsUnlocked,stats);
}

@override
String toString() {
    return 'AppUser(uid: $uid, displayName: $displayName, photoUrl: $photoUrl, settings: $settings, examsUnlocked: $examsUnlocked, stats: $stats)';
}


}

/// @nodoc
abstract mixin class _$AppUserCopyWith<$Res> implements $AppUserCopyWith<$Res> {
  factory _$AppUserCopyWith(_AppUser value, $Res Function(_AppUser) _then) = __$AppUserCopyWithImpl;
@override @useResult
$Res call({
 String uid, String? displayName, String? photoUrl, UserSettings settings, bool examsUnlocked,@JsonKey(name: 'stats') UserStats stats
});


@override $UserSettingsCopyWith<$Res> get settings;@override $UserStatsCopyWith<$Res> get stats;

}
/// @nodoc
class __$AppUserCopyWithImpl<$Res>
    implements _$AppUserCopyWith<$Res> {
  __$AppUserCopyWithImpl(this._self, this._then);

  final _AppUser _self;
  final $Res Function(_AppUser) _then;

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? uid = null,Object? displayName = freezed,Object? photoUrl = freezed,Object? settings = null,Object? examsUnlocked = null,Object? stats = null,}) {
  return _then(_AppUser(
uid: null == uid ? _self.uid : uid // ignore: cast_nullable_to_non_nullable
as String,displayName: freezed == displayName ? _self.displayName : displayName // ignore: cast_nullable_to_non_nullable
as String?,photoUrl: freezed == photoUrl ? _self.photoUrl : photoUrl // ignore: cast_nullable_to_non_nullable
as String?,settings: null == settings ? _self.settings : settings // ignore: cast_nullable_to_non_nullable
as UserSettings,examsUnlocked: null == examsUnlocked ? _self.examsUnlocked : examsUnlocked // ignore: cast_nullable_to_non_nullable
as bool,stats: null == stats ? _self.stats : stats // ignore: cast_nullable_to_non_nullable
as UserStats,
  ));
}

/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserSettingsCopyWith<$Res> get settings {
  
  return $UserSettingsCopyWith<$Res>(_self.settings, (value) {
    return _then(_self.copyWith(settings: value));
  });
}/// Create a copy of AppUser
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$UserStatsCopyWith<$Res> get stats {
  
  return $UserStatsCopyWith<$Res>(_self.stats, (value) {
    return _then(_self.copyWith(stats: value));
  });
}
}


/// @nodoc
mixin _$UserStats {

/// Keyed by part number as string ('1'..'7').
 Map<String, PartStats> get byPart; int get streak;/// Local date `yyyy-MM-dd` of the last finished session.
 String? get lastActiveDate; DayStats? get today;
/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UserStatsCopyWith<UserStats> get copyWith => _$UserStatsCopyWithImpl<UserStats>(this as UserStats, _$identity);

  /// Serializes this UserStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as UserStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is UserStats&&const DeepCollectionEquality().equals(other.byPart, _this.byPart)&&(identical(other.streak, _this.streak) || other.streak == _this.streak)&&(identical(other.lastActiveDate, _this.lastActiveDate) || other.lastActiveDate == _this.lastActiveDate)&&(identical(other.today, _this.today) || other.today == _this.today));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as UserStats;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.byPart),_this.streak,_this.lastActiveDate,_this.today);
}

@override
String toString() {
  final _this = this as UserStats;
  return 'UserStats(byPart: ${_this.byPart}, streak: ${_this.streak}, lastActiveDate: ${_this.lastActiveDate}, today: ${_this.today})';
}


}

/// @nodoc
abstract mixin class $UserStatsCopyWith<$Res>  {
  factory $UserStatsCopyWith(UserStats value, $Res Function(UserStats) _then) = _$UserStatsCopyWithImpl;
@useResult
$Res call({
 Map<String, PartStats> byPart, int streak, String? lastActiveDate, DayStats? today
});


$DayStatsCopyWith<$Res>? get today;

}
/// @nodoc
class _$UserStatsCopyWithImpl<$Res>
    implements $UserStatsCopyWith<$Res> {
  _$UserStatsCopyWithImpl(this._self, this._then);

  final UserStats _self;
  final $Res Function(UserStats) _then;

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? byPart = null,Object? streak = null,Object? lastActiveDate = freezed,Object? today = freezed,}) {
  return _then(UserStats(
byPart: null == byPart ? _self.byPart : byPart // ignore: cast_nullable_to_non_nullable
as Map<String, PartStats>,streak: null == streak ? _self.streak : streak // ignore: cast_nullable_to_non_nullable
as int,lastActiveDate: freezed == lastActiveDate ? _self.lastActiveDate : lastActiveDate // ignore: cast_nullable_to_non_nullable
as String?,today: freezed == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as DayStats?,
  ));
}
/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DayStatsCopyWith<$Res>? get today {
    if (_self.today == null) {
    return null;
  }

  return $DayStatsCopyWith<$Res>(_self.today!, (value) {
    return _then(_self.copyWith(today: value));
  });
}
}


/// Adds pattern-matching-related methods to [UserStats].
extension UserStatsPatterns on UserStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _UserStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _UserStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _UserStats value)  $default,){
final _that = this;
switch (_that) {
case _UserStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _UserStats value)?  $default,){
final _that = this;
switch (_that) {
case _UserStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Map<String, PartStats> byPart,  int streak,  String? lastActiveDate,  DayStats? today)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _UserStats() when $default != null:
return $default(_that.byPart,_that.streak,_that.lastActiveDate,_that.today);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Map<String, PartStats> byPart,  int streak,  String? lastActiveDate,  DayStats? today)  $default,) {final _that = this;
switch (_that) {
case _UserStats():
return $default(_that.byPart,_that.streak,_that.lastActiveDate,_that.today);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Map<String, PartStats> byPart,  int streak,  String? lastActiveDate,  DayStats? today)?  $default,) {final _that = this;
switch (_that) {
case _UserStats() when $default != null:
return $default(_that.byPart,_that.streak,_that.lastActiveDate,_that.today);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _UserStats extends UserStats {
  const _UserStats({ Map<String, PartStats> byPart = const {}, this.streak = 0, this.lastActiveDate, this.today}): _byPart = byPart,super._();
  factory _UserStats.fromJson(Map<String, dynamic> json) => _$UserStatsFromJson(json);

/// Keyed by part number as string ('1'..'7').
 final  Map<String, PartStats> _byPart;
/// Keyed by part number as string ('1'..'7').
@override@JsonKey() Map<String, PartStats> get byPart {
  if (_byPart is EqualUnmodifiableMapView) return _byPart;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_byPart);
}

@override@JsonKey() final  int streak;
/// Local date `yyyy-MM-dd` of the last finished session.
@override final  String? lastActiveDate;
@override final  DayStats? today;

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$UserStatsCopyWith<_UserStats> get copyWith => __$UserStatsCopyWithImpl<_UserStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$UserStatsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _UserStats&&const DeepCollectionEquality().equals(other.byPart, _byPart)&&(identical(other.streak, streak) || other.streak == streak)&&(identical(other.lastActiveDate, lastActiveDate) || other.lastActiveDate == lastActiveDate)&&(identical(other.today, today) || other.today == today));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_byPart),streak,lastActiveDate,today);
}

@override
String toString() {
    return 'UserStats(byPart: $byPart, streak: $streak, lastActiveDate: $lastActiveDate, today: $today)';
}


}

/// @nodoc
abstract mixin class _$UserStatsCopyWith<$Res> implements $UserStatsCopyWith<$Res> {
  factory _$UserStatsCopyWith(_UserStats value, $Res Function(_UserStats) _then) = __$UserStatsCopyWithImpl;
@override @useResult
$Res call({
 Map<String, PartStats> byPart, int streak, String? lastActiveDate, DayStats? today
});


@override $DayStatsCopyWith<$Res>? get today;

}
/// @nodoc
class __$UserStatsCopyWithImpl<$Res>
    implements _$UserStatsCopyWith<$Res> {
  __$UserStatsCopyWithImpl(this._self, this._then);

  final _UserStats _self;
  final $Res Function(_UserStats) _then;

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? byPart = null,Object? streak = null,Object? lastActiveDate = freezed,Object? today = freezed,}) {
  return _then(_UserStats(
byPart: null == byPart ? _self._byPart : byPart // ignore: cast_nullable_to_non_nullable
as Map<String, PartStats>,streak: null == streak ? _self.streak : streak // ignore: cast_nullable_to_non_nullable
as int,lastActiveDate: freezed == lastActiveDate ? _self.lastActiveDate : lastActiveDate // ignore: cast_nullable_to_non_nullable
as String?,today: freezed == today ? _self.today : today // ignore: cast_nullable_to_non_nullable
as DayStats?,
  ));
}

/// Create a copy of UserStats
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DayStatsCopyWith<$Res>? get today {
    if (_self.today == null) {
    return null;
  }

  return $DayStatsCopyWith<$Res>(_self.today!, (value) {
    return _then(_self.copyWith(today: value));
  });
}
}


/// @nodoc
mixin _$DayStats {

 String get date; int get answered; int get correct;
/// Create a copy of DayStats
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DayStatsCopyWith<DayStats> get copyWith => _$DayStatsCopyWithImpl<DayStats>(this as DayStats, _$identity);

  /// Serializes this DayStats to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as DayStats;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DayStats&&(identical(other.date, _this.date) || other.date == _this.date)&&(identical(other.answered, _this.answered) || other.answered == _this.answered)&&(identical(other.correct, _this.correct) || other.correct == _this.correct));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as DayStats;
  return Object.hash(runtimeType,_this.date,_this.answered,_this.correct);
}

@override
String toString() {
  final _this = this as DayStats;
  return 'DayStats(date: ${_this.date}, answered: ${_this.answered}, correct: ${_this.correct})';
}


}

/// @nodoc
abstract mixin class $DayStatsCopyWith<$Res>  {
  factory $DayStatsCopyWith(DayStats value, $Res Function(DayStats) _then) = _$DayStatsCopyWithImpl;
@useResult
$Res call({
 String date, int answered, int correct
});




}
/// @nodoc
class _$DayStatsCopyWithImpl<$Res>
    implements $DayStatsCopyWith<$Res> {
  _$DayStatsCopyWithImpl(this._self, this._then);

  final DayStats _self;
  final $Res Function(DayStats) _then;

/// Create a copy of DayStats
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? date = null,Object? answered = null,Object? correct = null,}) {
  return _then(DayStats(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,answered: null == answered ? _self.answered : answered // ignore: cast_nullable_to_non_nullable
as int,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DayStats].
extension DayStatsPatterns on DayStats {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DayStats value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DayStats() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DayStats value)  $default,){
final _that = this;
switch (_that) {
case _DayStats():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DayStats value)?  $default,){
final _that = this;
switch (_that) {
case _DayStats() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String date,  int answered,  int correct)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DayStats() when $default != null:
return $default(_that.date,_that.answered,_that.correct);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String date,  int answered,  int correct)  $default,) {final _that = this;
switch (_that) {
case _DayStats():
return $default(_that.date,_that.answered,_that.correct);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String date,  int answered,  int correct)?  $default,) {final _that = this;
switch (_that) {
case _DayStats() when $default != null:
return $default(_that.date,_that.answered,_that.correct);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DayStats implements DayStats {
  const _DayStats({required this.date, this.answered = 0, this.correct = 0});
  factory _DayStats.fromJson(Map<String, dynamic> json) => _$DayStatsFromJson(json);

@override final  String date;
@override@JsonKey() final  int answered;
@override@JsonKey() final  int correct;

/// Create a copy of DayStats
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DayStatsCopyWith<_DayStats> get copyWith => __$DayStatsCopyWithImpl<_DayStats>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DayStatsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DayStats&&(identical(other.date, date) || other.date == date)&&(identical(other.answered, answered) || other.answered == answered)&&(identical(other.correct, correct) || other.correct == correct));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,date,answered,correct);
}

@override
String toString() {
    return 'DayStats(date: $date, answered: $answered, correct: $correct)';
}


}

/// @nodoc
abstract mixin class _$DayStatsCopyWith<$Res> implements $DayStatsCopyWith<$Res> {
  factory _$DayStatsCopyWith(_DayStats value, $Res Function(_DayStats) _then) = __$DayStatsCopyWithImpl;
@override @useResult
$Res call({
 String date, int answered, int correct
});




}
/// @nodoc
class __$DayStatsCopyWithImpl<$Res>
    implements _$DayStatsCopyWith<$Res> {
  __$DayStatsCopyWithImpl(this._self, this._then);

  final _DayStats _self;
  final $Res Function(_DayStats) _then;

/// Create a copy of DayStats
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? date = null,Object? answered = null,Object? correct = null,}) {
  return _then(_DayStats(
date: null == date ? _self.date : date // ignore: cast_nullable_to_non_nullable
as String,answered: null == answered ? _self.answered : answered // ignore: cast_nullable_to_non_nullable
as int,correct: null == correct ? _self.correct : correct // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
