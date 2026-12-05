// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'question_group.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$QuestionOption {

 String get key; String get text;
/// Create a copy of QuestionOption
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionOptionCopyWith<QuestionOption> get copyWith => _$QuestionOptionCopyWithImpl<QuestionOption>(this as QuestionOption, _$identity);

  /// Serializes this QuestionOption to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionOption;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionOption&&(identical(other.key, _this.key) || other.key == _this.key)&&(identical(other.text, _this.text) || other.text == _this.text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionOption;
  return Object.hash(runtimeType,_this.key,_this.text);
}

@override
String toString() {
  final _this = this as QuestionOption;
  return 'QuestionOption(key: ${_this.key}, text: ${_this.text})';
}


}

/// @nodoc
abstract mixin class $QuestionOptionCopyWith<$Res>  {
  factory $QuestionOptionCopyWith(QuestionOption value, $Res Function(QuestionOption) _then) = _$QuestionOptionCopyWithImpl;
@useResult
$Res call({
 String key, String text
});




}
/// @nodoc
class _$QuestionOptionCopyWithImpl<$Res>
    implements $QuestionOptionCopyWith<$Res> {
  _$QuestionOptionCopyWithImpl(this._self, this._then);

  final QuestionOption _self;
  final $Res Function(QuestionOption) _then;

/// Create a copy of QuestionOption
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? key = null,Object? text = null,}) {
  return _then(QuestionOption(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [QuestionOption].
extension QuestionOptionPatterns on QuestionOption {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuestionOption value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuestionOption() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuestionOption value)  $default,){
final _that = this;
switch (_that) {
case _QuestionOption():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuestionOption value)?  $default,){
final _that = this;
switch (_that) {
case _QuestionOption() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String key,  String text)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuestionOption() when $default != null:
return $default(_that.key,_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String key,  String text)  $default,) {final _that = this;
switch (_that) {
case _QuestionOption():
return $default(_that.key,_that.text);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String key,  String text)?  $default,) {final _that = this;
switch (_that) {
case _QuestionOption() when $default != null:
return $default(_that.key,_that.text);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuestionOption implements QuestionOption {
  const _QuestionOption({required this.key, required this.text});
  factory _QuestionOption.fromJson(Map<String, dynamic> json) => _$QuestionOptionFromJson(json);

@override final  String key;
@override final  String text;

/// Create a copy of QuestionOption
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuestionOptionCopyWith<_QuestionOption> get copyWith => __$QuestionOptionCopyWithImpl<_QuestionOption>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuestionOptionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuestionOption&&(identical(other.key, key) || other.key == key)&&(identical(other.text, text) || other.text == text));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,key,text);
}

@override
String toString() {
    return 'QuestionOption(key: $key, text: $text)';
}


}

/// @nodoc
abstract mixin class _$QuestionOptionCopyWith<$Res> implements $QuestionOptionCopyWith<$Res> {
  factory _$QuestionOptionCopyWith(_QuestionOption value, $Res Function(_QuestionOption) _then) = __$QuestionOptionCopyWithImpl;
@override @useResult
$Res call({
 String key, String text
});




}
/// @nodoc
class __$QuestionOptionCopyWithImpl<$Res>
    implements _$QuestionOptionCopyWith<$Res> {
  __$QuestionOptionCopyWithImpl(this._self, this._then);

  final _QuestionOption _self;
  final $Res Function(_QuestionOption) _then;

/// Create a copy of QuestionOption
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? key = null,Object? text = null,}) {
  return _then(_QuestionOption(
key: null == key ? _self.key : key // ignore: cast_nullable_to_non_nullable
as String,text: null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$VocabItem {

 String get word; String get meaningVi;
/// Create a copy of VocabItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VocabItemCopyWith<VocabItem> get copyWith => _$VocabItemCopyWithImpl<VocabItem>(this as VocabItem, _$identity);

  /// Serializes this VocabItem to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as VocabItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VocabItem&&(identical(other.word, _this.word) || other.word == _this.word)&&(identical(other.meaningVi, _this.meaningVi) || other.meaningVi == _this.meaningVi));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as VocabItem;
  return Object.hash(runtimeType,_this.word,_this.meaningVi);
}

@override
String toString() {
  final _this = this as VocabItem;
  return 'VocabItem(word: ${_this.word}, meaningVi: ${_this.meaningVi})';
}


}

/// @nodoc
abstract mixin class $VocabItemCopyWith<$Res>  {
  factory $VocabItemCopyWith(VocabItem value, $Res Function(VocabItem) _then) = _$VocabItemCopyWithImpl;
@useResult
$Res call({
 String word, String meaningVi
});




}
/// @nodoc
class _$VocabItemCopyWithImpl<$Res>
    implements $VocabItemCopyWith<$Res> {
  _$VocabItemCopyWithImpl(this._self, this._then);

  final VocabItem _self;
  final $Res Function(VocabItem) _then;

/// Create a copy of VocabItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? word = null,Object? meaningVi = null,}) {
  return _then(VocabItem(
word: null == word ? _self.word : word // ignore: cast_nullable_to_non_nullable
as String,meaningVi: null == meaningVi ? _self.meaningVi : meaningVi // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [VocabItem].
extension VocabItemPatterns on VocabItem {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VocabItem value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VocabItem() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VocabItem value)  $default,){
final _that = this;
switch (_that) {
case _VocabItem():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VocabItem value)?  $default,){
final _that = this;
switch (_that) {
case _VocabItem() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String word,  String meaningVi)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VocabItem() when $default != null:
return $default(_that.word,_that.meaningVi);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String word,  String meaningVi)  $default,) {final _that = this;
switch (_that) {
case _VocabItem():
return $default(_that.word,_that.meaningVi);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String word,  String meaningVi)?  $default,) {final _that = this;
switch (_that) {
case _VocabItem() when $default != null:
return $default(_that.word,_that.meaningVi);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VocabItem implements VocabItem {
  const _VocabItem({required this.word, required this.meaningVi});
  factory _VocabItem.fromJson(Map<String, dynamic> json) => _$VocabItemFromJson(json);

@override final  String word;
@override final  String meaningVi;

/// Create a copy of VocabItem
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VocabItemCopyWith<_VocabItem> get copyWith => __$VocabItemCopyWithImpl<_VocabItem>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VocabItemToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _VocabItem&&(identical(other.word, word) || other.word == word)&&(identical(other.meaningVi, meaningVi) || other.meaningVi == meaningVi));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,word,meaningVi);
}

@override
String toString() {
    return 'VocabItem(word: $word, meaningVi: $meaningVi)';
}


}

/// @nodoc
abstract mixin class _$VocabItemCopyWith<$Res> implements $VocabItemCopyWith<$Res> {
  factory _$VocabItemCopyWith(_VocabItem value, $Res Function(_VocabItem) _then) = __$VocabItemCopyWithImpl;
@override @useResult
$Res call({
 String word, String meaningVi
});




}
/// @nodoc
class __$VocabItemCopyWithImpl<$Res>
    implements _$VocabItemCopyWith<$Res> {
  __$VocabItemCopyWithImpl(this._self, this._then);

  final _VocabItem _self;
  final $Res Function(_VocabItem) _then;

/// Create a copy of VocabItem
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? word = null,Object? meaningVi = null,}) {
  return _then(_VocabItem(
word: null == word ? _self.word : word // ignore: cast_nullable_to_non_nullable
as String,meaningVi: null == meaningVi ? _self.meaningVi : meaningVi // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$Question {

 int get no; String get prompt; List<QuestionOption> get options; String get answer; String? get explanation; String? get explanationVi; List<VocabItem> get vocab; List<String> get tags;
/// Create a copy of Question
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionCopyWith<Question> get copyWith => _$QuestionCopyWithImpl<Question>(this as Question, _$identity);

  /// Serializes this Question to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Question;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Question&&(identical(other.no, _this.no) || other.no == _this.no)&&(identical(other.prompt, _this.prompt) || other.prompt == _this.prompt)&&const DeepCollectionEquality().equals(other.options, _this.options)&&(identical(other.answer, _this.answer) || other.answer == _this.answer)&&(identical(other.explanation, _this.explanation) || other.explanation == _this.explanation)&&(identical(other.explanationVi, _this.explanationVi) || other.explanationVi == _this.explanationVi)&&const DeepCollectionEquality().equals(other.vocab, _this.vocab)&&const DeepCollectionEquality().equals(other.tags, _this.tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Question;
  return Object.hash(runtimeType,_this.no,_this.prompt,const DeepCollectionEquality().hash(_this.options),_this.answer,_this.explanation,_this.explanationVi,const DeepCollectionEquality().hash(_this.vocab),const DeepCollectionEquality().hash(_this.tags));
}

@override
String toString() {
  final _this = this as Question;
  return 'Question(no: ${_this.no}, prompt: ${_this.prompt}, options: ${_this.options}, answer: ${_this.answer}, explanation: ${_this.explanation}, explanationVi: ${_this.explanationVi}, vocab: ${_this.vocab}, tags: ${_this.tags})';
}


}

/// @nodoc
abstract mixin class $QuestionCopyWith<$Res>  {
  factory $QuestionCopyWith(Question value, $Res Function(Question) _then) = _$QuestionCopyWithImpl;
@useResult
$Res call({
 int no, String prompt, List<QuestionOption> options, String answer, String? explanation, String? explanationVi, List<VocabItem> vocab, List<String> tags
});




}
/// @nodoc
class _$QuestionCopyWithImpl<$Res>
    implements $QuestionCopyWith<$Res> {
  _$QuestionCopyWithImpl(this._self, this._then);

  final Question _self;
  final $Res Function(Question) _then;

/// Create a copy of Question
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? no = null,Object? prompt = null,Object? options = null,Object? answer = null,Object? explanation = freezed,Object? explanationVi = freezed,Object? vocab = null,Object? tags = null,}) {
  return _then(Question(
no: null == no ? _self.no : no // ignore: cast_nullable_to_non_nullable
as int,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,options: null == options ? _self.options : options // ignore: cast_nullable_to_non_nullable
as List<QuestionOption>,answer: null == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String,explanation: freezed == explanation ? _self.explanation : explanation // ignore: cast_nullable_to_non_nullable
as String?,explanationVi: freezed == explanationVi ? _self.explanationVi : explanationVi // ignore: cast_nullable_to_non_nullable
as String?,vocab: null == vocab ? _self.vocab : vocab // ignore: cast_nullable_to_non_nullable
as List<VocabItem>,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

}


/// Adds pattern-matching-related methods to [Question].
extension QuestionPatterns on Question {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Question value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Question() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Question value)  $default,){
final _that = this;
switch (_that) {
case _Question():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Question value)?  $default,){
final _that = this;
switch (_that) {
case _Question() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int no,  String prompt,  List<QuestionOption> options,  String answer,  String? explanation,  String? explanationVi,  List<VocabItem> vocab,  List<String> tags)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Question() when $default != null:
return $default(_that.no,_that.prompt,_that.options,_that.answer,_that.explanation,_that.explanationVi,_that.vocab,_that.tags);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int no,  String prompt,  List<QuestionOption> options,  String answer,  String? explanation,  String? explanationVi,  List<VocabItem> vocab,  List<String> tags)  $default,) {final _that = this;
switch (_that) {
case _Question():
return $default(_that.no,_that.prompt,_that.options,_that.answer,_that.explanation,_that.explanationVi,_that.vocab,_that.tags);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int no,  String prompt,  List<QuestionOption> options,  String answer,  String? explanation,  String? explanationVi,  List<VocabItem> vocab,  List<String> tags)?  $default,) {final _that = this;
switch (_that) {
case _Question() when $default != null:
return $default(_that.no,_that.prompt,_that.options,_that.answer,_that.explanation,_that.explanationVi,_that.vocab,_that.tags);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Question extends Question {
  const _Question({required this.no, this.prompt = '',  List<QuestionOption> options = const [], required this.answer, this.explanation, this.explanationVi,  List<VocabItem> vocab = const [],  List<String> tags = const []}): _options = options,_vocab = vocab,_tags = tags,super._();
  factory _Question.fromJson(Map<String, dynamic> json) => _$QuestionFromJson(json);

@override final  int no;
@override@JsonKey() final  String prompt;
 final  List<QuestionOption> _options;
@override@JsonKey() List<QuestionOption> get options {
  if (_options is EqualUnmodifiableListView) return _options;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_options);
}

@override final  String answer;
@override final  String? explanation;
@override final  String? explanationVi;
 final  List<VocabItem> _vocab;
@override@JsonKey() List<VocabItem> get vocab {
  if (_vocab is EqualUnmodifiableListView) return _vocab;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_vocab);
}

 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}


/// Create a copy of Question
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuestionCopyWith<_Question> get copyWith => __$QuestionCopyWithImpl<_Question>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuestionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Question&&(identical(other.no, no) || other.no == no)&&(identical(other.prompt, prompt) || other.prompt == prompt)&&const DeepCollectionEquality().equals(other.options, _options)&&(identical(other.answer, answer) || other.answer == answer)&&(identical(other.explanation, explanation) || other.explanation == explanation)&&(identical(other.explanationVi, explanationVi) || other.explanationVi == explanationVi)&&const DeepCollectionEquality().equals(other.vocab, _vocab)&&const DeepCollectionEquality().equals(other.tags, _tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,no,prompt,const DeepCollectionEquality().hash(_options),answer,explanation,explanationVi,const DeepCollectionEquality().hash(_vocab),const DeepCollectionEquality().hash(_tags));
}

@override
String toString() {
    return 'Question(no: $no, prompt: $prompt, options: $options, answer: $answer, explanation: $explanation, explanationVi: $explanationVi, vocab: $vocab, tags: $tags)';
}


}

/// @nodoc
abstract mixin class _$QuestionCopyWith<$Res> implements $QuestionCopyWith<$Res> {
  factory _$QuestionCopyWith(_Question value, $Res Function(_Question) _then) = __$QuestionCopyWithImpl;
@override @useResult
$Res call({
 int no, String prompt, List<QuestionOption> options, String answer, String? explanation, String? explanationVi, List<VocabItem> vocab, List<String> tags
});




}
/// @nodoc
class __$QuestionCopyWithImpl<$Res>
    implements _$QuestionCopyWith<$Res> {
  __$QuestionCopyWithImpl(this._self, this._then);

  final _Question _self;
  final $Res Function(_Question) _then;

/// Create a copy of Question
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? no = null,Object? prompt = null,Object? options = null,Object? answer = null,Object? explanation = freezed,Object? explanationVi = freezed,Object? vocab = null,Object? tags = null,}) {
  return _then(_Question(
no: null == no ? _self.no : no // ignore: cast_nullable_to_non_nullable
as int,prompt: null == prompt ? _self.prompt : prompt // ignore: cast_nullable_to_non_nullable
as String,options: null == options ? _self._options : options // ignore: cast_nullable_to_non_nullable
as List<QuestionOption>,answer: null == answer ? _self.answer : answer // ignore: cast_nullable_to_non_nullable
as String,explanation: freezed == explanation ? _self.explanation : explanation // ignore: cast_nullable_to_non_nullable
as String?,explanationVi: freezed == explanationVi ? _self.explanationVi : explanationVi // ignore: cast_nullable_to_non_nullable
as String?,vocab: null == vocab ? _self._vocab : vocab // ignore: cast_nullable_to_non_nullable
as List<VocabItem>,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}


/// @nodoc
mixin _$Passage {

 String get type; String? get title; String get body;
/// Create a copy of Passage
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PassageCopyWith<Passage> get copyWith => _$PassageCopyWithImpl<Passage>(this as Passage, _$identity);

  /// Serializes this Passage to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Passage;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Passage&&(identical(other.type, _this.type) || other.type == _this.type)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.body, _this.body) || other.body == _this.body));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Passage;
  return Object.hash(runtimeType,_this.type,_this.title,_this.body);
}

@override
String toString() {
  final _this = this as Passage;
  return 'Passage(type: ${_this.type}, title: ${_this.title}, body: ${_this.body})';
}


}

/// @nodoc
abstract mixin class $PassageCopyWith<$Res>  {
  factory $PassageCopyWith(Passage value, $Res Function(Passage) _then) = _$PassageCopyWithImpl;
@useResult
$Res call({
 String type, String? title, String body
});




}
/// @nodoc
class _$PassageCopyWithImpl<$Res>
    implements $PassageCopyWith<$Res> {
  _$PassageCopyWithImpl(this._self, this._then);

  final Passage _self;
  final $Res Function(Passage) _then;

/// Create a copy of Passage
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? type = null,Object? title = freezed,Object? body = null,}) {
  return _then(Passage(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [Passage].
extension PassagePatterns on Passage {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Passage value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Passage() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Passage value)  $default,){
final _that = this;
switch (_that) {
case _Passage():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Passage value)?  $default,){
final _that = this;
switch (_that) {
case _Passage() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String type,  String? title,  String body)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Passage() when $default != null:
return $default(_that.type,_that.title,_that.body);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String type,  String? title,  String body)  $default,) {final _that = this;
switch (_that) {
case _Passage():
return $default(_that.type,_that.title,_that.body);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String type,  String? title,  String body)?  $default,) {final _that = this;
switch (_that) {
case _Passage() when $default != null:
return $default(_that.type,_that.title,_that.body);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Passage implements Passage {
  const _Passage({required this.type, this.title, required this.body});
  factory _Passage.fromJson(Map<String, dynamic> json) => _$PassageFromJson(json);

@override final  String type;
@override final  String? title;
@override final  String body;

/// Create a copy of Passage
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PassageCopyWith<_Passage> get copyWith => __$PassageCopyWithImpl<_Passage>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PassageToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Passage&&(identical(other.type, type) || other.type == type)&&(identical(other.title, title) || other.title == title)&&(identical(other.body, body) || other.body == body));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,type,title,body);
}

@override
String toString() {
    return 'Passage(type: $type, title: $title, body: $body)';
}


}

/// @nodoc
abstract mixin class _$PassageCopyWith<$Res> implements $PassageCopyWith<$Res> {
  factory _$PassageCopyWith(_Passage value, $Res Function(_Passage) _then) = __$PassageCopyWithImpl;
@override @useResult
$Res call({
 String type, String? title, String body
});




}
/// @nodoc
class __$PassageCopyWithImpl<$Res>
    implements _$PassageCopyWith<$Res> {
  __$PassageCopyWithImpl(this._self, this._then);

  final _Passage _self;
  final $Res Function(_Passage) _then;

/// Create a copy of Passage
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? type = null,Object? title = freezed,Object? body = null,}) {
  return _then(_Passage(
type: null == type ? _self.type : type // ignore: cast_nullable_to_non_nullable
as String,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,body: null == body ? _self.body : body // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$GroupSource {

 SourceKind get kind; String? get testId; int? get qStart; int? get qEnd;
/// Create a copy of GroupSource
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupSourceCopyWith<GroupSource> get copyWith => _$GroupSourceCopyWithImpl<GroupSource>(this as GroupSource, _$identity);

  /// Serializes this GroupSource to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as GroupSource;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is GroupSource&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.testId, _this.testId) || other.testId == _this.testId)&&(identical(other.qStart, _this.qStart) || other.qStart == _this.qStart)&&(identical(other.qEnd, _this.qEnd) || other.qEnd == _this.qEnd));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as GroupSource;
  return Object.hash(runtimeType,_this.kind,_this.testId,_this.qStart,_this.qEnd);
}

@override
String toString() {
  final _this = this as GroupSource;
  return 'GroupSource(kind: ${_this.kind}, testId: ${_this.testId}, qStart: ${_this.qStart}, qEnd: ${_this.qEnd})';
}


}

/// @nodoc
abstract mixin class $GroupSourceCopyWith<$Res>  {
  factory $GroupSourceCopyWith(GroupSource value, $Res Function(GroupSource) _then) = _$GroupSourceCopyWithImpl;
@useResult
$Res call({
 SourceKind kind, String? testId, int? qStart, int? qEnd
});




}
/// @nodoc
class _$GroupSourceCopyWithImpl<$Res>
    implements $GroupSourceCopyWith<$Res> {
  _$GroupSourceCopyWithImpl(this._self, this._then);

  final GroupSource _self;
  final $Res Function(GroupSource) _then;

/// Create a copy of GroupSource
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? kind = null,Object? testId = freezed,Object? qStart = freezed,Object? qEnd = freezed,}) {
  return _then(GroupSource(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SourceKind,testId: freezed == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String?,qStart: freezed == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int?,qEnd: freezed == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [GroupSource].
extension GroupSourcePatterns on GroupSource {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _GroupSource value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _GroupSource() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _GroupSource value)  $default,){
final _that = this;
switch (_that) {
case _GroupSource():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _GroupSource value)?  $default,){
final _that = this;
switch (_that) {
case _GroupSource() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( SourceKind kind,  String? testId,  int? qStart,  int? qEnd)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _GroupSource() when $default != null:
return $default(_that.kind,_that.testId,_that.qStart,_that.qEnd);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( SourceKind kind,  String? testId,  int? qStart,  int? qEnd)  $default,) {final _that = this;
switch (_that) {
case _GroupSource():
return $default(_that.kind,_that.testId,_that.qStart,_that.qEnd);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( SourceKind kind,  String? testId,  int? qStart,  int? qEnd)?  $default,) {final _that = this;
switch (_that) {
case _GroupSource() when $default != null:
return $default(_that.kind,_that.testId,_that.qStart,_that.qEnd);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _GroupSource implements GroupSource {
  const _GroupSource({required this.kind, this.testId, this.qStart, this.qEnd});
  factory _GroupSource.fromJson(Map<String, dynamic> json) => _$GroupSourceFromJson(json);

@override final  SourceKind kind;
@override final  String? testId;
@override final  int? qStart;
@override final  int? qEnd;

/// Create a copy of GroupSource
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$GroupSourceCopyWith<_GroupSource> get copyWith => __$GroupSourceCopyWithImpl<_GroupSource>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$GroupSourceToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _GroupSource&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.testId, testId) || other.testId == testId)&&(identical(other.qStart, qStart) || other.qStart == qStart)&&(identical(other.qEnd, qEnd) || other.qEnd == qEnd));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,kind,testId,qStart,qEnd);
}

@override
String toString() {
    return 'GroupSource(kind: $kind, testId: $testId, qStart: $qStart, qEnd: $qEnd)';
}


}

/// @nodoc
abstract mixin class _$GroupSourceCopyWith<$Res> implements $GroupSourceCopyWith<$Res> {
  factory _$GroupSourceCopyWith(_GroupSource value, $Res Function(_GroupSource) _then) = __$GroupSourceCopyWithImpl;
@override @useResult
$Res call({
 SourceKind kind, String? testId, int? qStart, int? qEnd
});




}
/// @nodoc
class __$GroupSourceCopyWithImpl<$Res>
    implements _$GroupSourceCopyWith<$Res> {
  __$GroupSourceCopyWithImpl(this._self, this._then);

  final _GroupSource _self;
  final $Res Function(_GroupSource) _then;

/// Create a copy of GroupSource
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? kind = null,Object? testId = freezed,Object? qStart = freezed,Object? qEnd = freezed,}) {
  return _then(_GroupSource(
kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as SourceKind,testId: freezed == testId ? _self.testId : testId // ignore: cast_nullable_to_non_nullable
as String?,qStart: freezed == qStart ? _self.qStart : qStart // ignore: cast_nullable_to_non_nullable
as int?,qEnd: freezed == qEnd ? _self.qEnd : qEnd // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$QuestionGroup {

 String get id; int get part; GroupStatus get status; String? get audioPath; List<String> get imagePaths; List<Passage> get passages; String? get transcript; String? get transcriptVi; ExplanationStatus get explanationStatus; String? get explanationModel;@TimestampConverter() DateTime? get explanationUpdatedAt; List<Question> get questions; GroupSource? get source; int get difficulty;/// Suggested audio recut range written from admin import review.
/// Kept as a small map because this is an operations/handoff payload,
/// not learner-facing content.
 Map<String, dynamic>? get recut;
/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$QuestionGroupCopyWith<QuestionGroup> get copyWith => _$QuestionGroupCopyWithImpl<QuestionGroup>(this as QuestionGroup, _$identity);

  /// Serializes this QuestionGroup to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as QuestionGroup;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is QuestionGroup&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.part, _this.part) || other.part == _this.part)&&(identical(other.status, _this.status) || other.status == _this.status)&&(identical(other.audioPath, _this.audioPath) || other.audioPath == _this.audioPath)&&const DeepCollectionEquality().equals(other.imagePaths, _this.imagePaths)&&const DeepCollectionEquality().equals(other.passages, _this.passages)&&(identical(other.transcript, _this.transcript) || other.transcript == _this.transcript)&&(identical(other.transcriptVi, _this.transcriptVi) || other.transcriptVi == _this.transcriptVi)&&(identical(other.explanationStatus, _this.explanationStatus) || other.explanationStatus == _this.explanationStatus)&&(identical(other.explanationModel, _this.explanationModel) || other.explanationModel == _this.explanationModel)&&(identical(other.explanationUpdatedAt, _this.explanationUpdatedAt) || other.explanationUpdatedAt == _this.explanationUpdatedAt)&&const DeepCollectionEquality().equals(other.questions, _this.questions)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.difficulty, _this.difficulty) || other.difficulty == _this.difficulty)&&const DeepCollectionEquality().equals(other.recut, _this.recut));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as QuestionGroup;
  return Object.hash(runtimeType,_this.id,_this.part,_this.status,_this.audioPath,const DeepCollectionEquality().hash(_this.imagePaths),const DeepCollectionEquality().hash(_this.passages),_this.transcript,_this.transcriptVi,_this.explanationStatus,_this.explanationModel,_this.explanationUpdatedAt,const DeepCollectionEquality().hash(_this.questions),_this.source,_this.difficulty,const DeepCollectionEquality().hash(_this.recut));
}

@override
String toString() {
  final _this = this as QuestionGroup;
  return 'QuestionGroup(id: ${_this.id}, part: ${_this.part}, status: ${_this.status}, audioPath: ${_this.audioPath}, imagePaths: ${_this.imagePaths}, passages: ${_this.passages}, transcript: ${_this.transcript}, transcriptVi: ${_this.transcriptVi}, explanationStatus: ${_this.explanationStatus}, explanationModel: ${_this.explanationModel}, explanationUpdatedAt: ${_this.explanationUpdatedAt}, questions: ${_this.questions}, source: ${_this.source}, difficulty: ${_this.difficulty}, recut: ${_this.recut})';
}


}

/// @nodoc
abstract mixin class $QuestionGroupCopyWith<$Res>  {
  factory $QuestionGroupCopyWith(QuestionGroup value, $Res Function(QuestionGroup) _then) = _$QuestionGroupCopyWithImpl;
@useResult
$Res call({
 String id, int part, GroupStatus status, String? audioPath, List<String> imagePaths, List<Passage> passages, String? transcript, String? transcriptVi, ExplanationStatus explanationStatus, String? explanationModel,@TimestampConverter() DateTime? explanationUpdatedAt, List<Question> questions, GroupSource? source, int difficulty, Map<String, dynamic>? recut
});


$GroupSourceCopyWith<$Res>? get source;

}
/// @nodoc
class _$QuestionGroupCopyWithImpl<$Res>
    implements $QuestionGroupCopyWith<$Res> {
  _$QuestionGroupCopyWithImpl(this._self, this._then);

  final QuestionGroup _self;
  final $Res Function(QuestionGroup) _then;

/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? part = null,Object? status = null,Object? audioPath = freezed,Object? imagePaths = null,Object? passages = null,Object? transcript = freezed,Object? transcriptVi = freezed,Object? explanationStatus = null,Object? explanationModel = freezed,Object? explanationUpdatedAt = freezed,Object? questions = null,Object? source = freezed,Object? difficulty = null,Object? recut = freezed,}) {
  return _then(QuestionGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GroupStatus,audioPath: freezed == audioPath ? _self.audioPath : audioPath // ignore: cast_nullable_to_non_nullable
as String?,imagePaths: null == imagePaths ? _self.imagePaths : imagePaths // ignore: cast_nullable_to_non_nullable
as List<String>,passages: null == passages ? _self.passages : passages // ignore: cast_nullable_to_non_nullable
as List<Passage>,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String?,transcriptVi: freezed == transcriptVi ? _self.transcriptVi : transcriptVi // ignore: cast_nullable_to_non_nullable
as String?,explanationStatus: null == explanationStatus ? _self.explanationStatus : explanationStatus // ignore: cast_nullable_to_non_nullable
as ExplanationStatus,explanationModel: freezed == explanationModel ? _self.explanationModel : explanationModel // ignore: cast_nullable_to_non_nullable
as String?,explanationUpdatedAt: freezed == explanationUpdatedAt ? _self.explanationUpdatedAt : explanationUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,questions: null == questions ? _self.questions : questions // ignore: cast_nullable_to_non_nullable
as List<Question>,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as GroupSource?,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as int,recut: freezed == recut ? _self.recut : recut // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}
/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSourceCopyWith<$Res>? get source {
    if (_self.source == null) {
    return null;
  }

  return $GroupSourceCopyWith<$Res>(_self.source!, (value) {
    return _then(_self.copyWith(source: value));
  });
}
}


/// Adds pattern-matching-related methods to [QuestionGroup].
extension QuestionGroupPatterns on QuestionGroup {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _QuestionGroup value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _QuestionGroup() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _QuestionGroup value)  $default,){
final _that = this;
switch (_that) {
case _QuestionGroup():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _QuestionGroup value)?  $default,){
final _that = this;
switch (_that) {
case _QuestionGroup() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  int part,  GroupStatus status,  String? audioPath,  List<String> imagePaths,  List<Passage> passages,  String? transcript,  String? transcriptVi,  ExplanationStatus explanationStatus,  String? explanationModel, @TimestampConverter()  DateTime? explanationUpdatedAt,  List<Question> questions,  GroupSource? source,  int difficulty,  Map<String, dynamic>? recut)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _QuestionGroup() when $default != null:
return $default(_that.id,_that.part,_that.status,_that.audioPath,_that.imagePaths,_that.passages,_that.transcript,_that.transcriptVi,_that.explanationStatus,_that.explanationModel,_that.explanationUpdatedAt,_that.questions,_that.source,_that.difficulty,_that.recut);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  int part,  GroupStatus status,  String? audioPath,  List<String> imagePaths,  List<Passage> passages,  String? transcript,  String? transcriptVi,  ExplanationStatus explanationStatus,  String? explanationModel, @TimestampConverter()  DateTime? explanationUpdatedAt,  List<Question> questions,  GroupSource? source,  int difficulty,  Map<String, dynamic>? recut)  $default,) {final _that = this;
switch (_that) {
case _QuestionGroup():
return $default(_that.id,_that.part,_that.status,_that.audioPath,_that.imagePaths,_that.passages,_that.transcript,_that.transcriptVi,_that.explanationStatus,_that.explanationModel,_that.explanationUpdatedAt,_that.questions,_that.source,_that.difficulty,_that.recut);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  int part,  GroupStatus status,  String? audioPath,  List<String> imagePaths,  List<Passage> passages,  String? transcript,  String? transcriptVi,  ExplanationStatus explanationStatus,  String? explanationModel, @TimestampConverter()  DateTime? explanationUpdatedAt,  List<Question> questions,  GroupSource? source,  int difficulty,  Map<String, dynamic>? recut)?  $default,) {final _that = this;
switch (_that) {
case _QuestionGroup() when $default != null:
return $default(_that.id,_that.part,_that.status,_that.audioPath,_that.imagePaths,_that.passages,_that.transcript,_that.transcriptVi,_that.explanationStatus,_that.explanationModel,_that.explanationUpdatedAt,_that.questions,_that.source,_that.difficulty,_that.recut);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _QuestionGroup extends QuestionGroup {
  const _QuestionGroup({required this.id, required this.part, this.status = GroupStatus.draft, this.audioPath,  List<String> imagePaths = const [],  List<Passage> passages = const [], this.transcript, this.transcriptVi, this.explanationStatus = ExplanationStatus.none, this.explanationModel, @TimestampConverter() this.explanationUpdatedAt,  List<Question> questions = const [], this.source, this.difficulty = 3,  Map<String, dynamic>? recut}): _imagePaths = imagePaths,_passages = passages,_questions = questions,_recut = recut,super._();
  factory _QuestionGroup.fromJson(Map<String, dynamic> json) => _$QuestionGroupFromJson(json);

@override final  String id;
@override final  int part;
@override@JsonKey() final  GroupStatus status;
@override final  String? audioPath;
 final  List<String> _imagePaths;
@override@JsonKey() List<String> get imagePaths {
  if (_imagePaths is EqualUnmodifiableListView) return _imagePaths;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_imagePaths);
}

 final  List<Passage> _passages;
@override@JsonKey() List<Passage> get passages {
  if (_passages is EqualUnmodifiableListView) return _passages;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_passages);
}

@override final  String? transcript;
@override final  String? transcriptVi;
@override@JsonKey() final  ExplanationStatus explanationStatus;
@override final  String? explanationModel;
@override@TimestampConverter() final  DateTime? explanationUpdatedAt;
 final  List<Question> _questions;
@override@JsonKey() List<Question> get questions {
  if (_questions is EqualUnmodifiableListView) return _questions;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_questions);
}

@override final  GroupSource? source;
@override@JsonKey() final  int difficulty;
/// Suggested audio recut range written from admin import review.
/// Kept as a small map because this is an operations/handoff payload,
/// not learner-facing content.
 final  Map<String, dynamic>? _recut;
/// Suggested audio recut range written from admin import review.
/// Kept as a small map because this is an operations/handoff payload,
/// not learner-facing content.
@override Map<String, dynamic>? get recut {
  final value = _recut;
  if (value == null) return null;
  if (_recut is EqualUnmodifiableMapView) return _recut;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(value);
}


/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$QuestionGroupCopyWith<_QuestionGroup> get copyWith => __$QuestionGroupCopyWithImpl<_QuestionGroup>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$QuestionGroupToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _QuestionGroup&&(identical(other.id, id) || other.id == id)&&(identical(other.part, part) || other.part == part)&&(identical(other.status, status) || other.status == status)&&(identical(other.audioPath, audioPath) || other.audioPath == audioPath)&&const DeepCollectionEquality().equals(other.imagePaths, _imagePaths)&&const DeepCollectionEquality().equals(other.passages, _passages)&&(identical(other.transcript, transcript) || other.transcript == transcript)&&(identical(other.transcriptVi, transcriptVi) || other.transcriptVi == transcriptVi)&&(identical(other.explanationStatus, explanationStatus) || other.explanationStatus == explanationStatus)&&(identical(other.explanationModel, explanationModel) || other.explanationModel == explanationModel)&&(identical(other.explanationUpdatedAt, explanationUpdatedAt) || other.explanationUpdatedAt == explanationUpdatedAt)&&const DeepCollectionEquality().equals(other.questions, _questions)&&(identical(other.source, source) || other.source == source)&&(identical(other.difficulty, difficulty) || other.difficulty == difficulty)&&const DeepCollectionEquality().equals(other.recut, _recut));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,part,status,audioPath,const DeepCollectionEquality().hash(_imagePaths),const DeepCollectionEquality().hash(_passages),transcript,transcriptVi,explanationStatus,explanationModel,explanationUpdatedAt,const DeepCollectionEquality().hash(_questions),source,difficulty,const DeepCollectionEquality().hash(_recut));
}

@override
String toString() {
    return 'QuestionGroup(id: $id, part: $part, status: $status, audioPath: $audioPath, imagePaths: $imagePaths, passages: $passages, transcript: $transcript, transcriptVi: $transcriptVi, explanationStatus: $explanationStatus, explanationModel: $explanationModel, explanationUpdatedAt: $explanationUpdatedAt, questions: $questions, source: $source, difficulty: $difficulty, recut: $recut)';
}


}

/// @nodoc
abstract mixin class _$QuestionGroupCopyWith<$Res> implements $QuestionGroupCopyWith<$Res> {
  factory _$QuestionGroupCopyWith(_QuestionGroup value, $Res Function(_QuestionGroup) _then) = __$QuestionGroupCopyWithImpl;
@override @useResult
$Res call({
 String id, int part, GroupStatus status, String? audioPath, List<String> imagePaths, List<Passage> passages, String? transcript, String? transcriptVi, ExplanationStatus explanationStatus, String? explanationModel,@TimestampConverter() DateTime? explanationUpdatedAt, List<Question> questions, GroupSource? source, int difficulty, Map<String, dynamic>? recut
});


@override $GroupSourceCopyWith<$Res>? get source;

}
/// @nodoc
class __$QuestionGroupCopyWithImpl<$Res>
    implements _$QuestionGroupCopyWith<$Res> {
  __$QuestionGroupCopyWithImpl(this._self, this._then);

  final _QuestionGroup _self;
  final $Res Function(_QuestionGroup) _then;

/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? part = null,Object? status = null,Object? audioPath = freezed,Object? imagePaths = null,Object? passages = null,Object? transcript = freezed,Object? transcriptVi = freezed,Object? explanationStatus = null,Object? explanationModel = freezed,Object? explanationUpdatedAt = freezed,Object? questions = null,Object? source = freezed,Object? difficulty = null,Object? recut = freezed,}) {
  return _then(_QuestionGroup(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,part: null == part ? _self.part : part // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as GroupStatus,audioPath: freezed == audioPath ? _self.audioPath : audioPath // ignore: cast_nullable_to_non_nullable
as String?,imagePaths: null == imagePaths ? _self._imagePaths : imagePaths // ignore: cast_nullable_to_non_nullable
as List<String>,passages: null == passages ? _self._passages : passages // ignore: cast_nullable_to_non_nullable
as List<Passage>,transcript: freezed == transcript ? _self.transcript : transcript // ignore: cast_nullable_to_non_nullable
as String?,transcriptVi: freezed == transcriptVi ? _self.transcriptVi : transcriptVi // ignore: cast_nullable_to_non_nullable
as String?,explanationStatus: null == explanationStatus ? _self.explanationStatus : explanationStatus // ignore: cast_nullable_to_non_nullable
as ExplanationStatus,explanationModel: freezed == explanationModel ? _self.explanationModel : explanationModel // ignore: cast_nullable_to_non_nullable
as String?,explanationUpdatedAt: freezed == explanationUpdatedAt ? _self.explanationUpdatedAt : explanationUpdatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,questions: null == questions ? _self._questions : questions // ignore: cast_nullable_to_non_nullable
as List<Question>,source: freezed == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as GroupSource?,difficulty: null == difficulty ? _self.difficulty : difficulty // ignore: cast_nullable_to_non_nullable
as int,recut: freezed == recut ? _self._recut : recut // ignore: cast_nullable_to_non_nullable
as Map<String, dynamic>?,
  ));
}

/// Create a copy of QuestionGroup
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$GroupSourceCopyWith<$Res>? get source {
    if (_self.source == null) {
    return null;
  }

  return $GroupSourceCopyWith<$Res>(_self.source!, (value) {
    return _then(_self.copyWith(source: value));
  });
}
}

// dart format on
