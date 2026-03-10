// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'lyrics_search_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SearchTerm {
  String? get title;
  String? get artist;

  /// Create a copy of SearchTerm
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $SearchTermCopyWith<SearchTerm> get copyWith =>
      _$SearchTermCopyWithImpl<SearchTerm>(this as SearchTerm, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is SearchTerm &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.artist, artist) || other.artist == artist));
  }

  @override
  int get hashCode => Object.hash(runtimeType, title, artist);
}

/// @nodoc
abstract mixin class $SearchTermCopyWith<$Res> {
  factory $SearchTermCopyWith(
          SearchTerm value, $Res Function(SearchTerm) _then) =
      _$SearchTermCopyWithImpl;
  @useResult
  $Res call({String? title, String? artist});
}

/// @nodoc
class _$SearchTermCopyWithImpl<$Res> implements $SearchTermCopyWith<$Res> {
  _$SearchTermCopyWithImpl(this._self, this._then);

  final SearchTerm _self;
  final $Res Function(SearchTerm) _then;

  /// Create a copy of SearchTerm
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? title = freezed,
    Object? artist = freezed,
  }) {
    return _then(_self.copyWith(
      title: freezed == title
          ? _self.title
          : title // ignore: cast_nullable_to_non_nullable
              as String?,
      artist: freezed == artist
          ? _self.artist
          : artist // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

/// Adds pattern-matching-related methods to [SearchTerm].
extension SearchTermPatterns on SearchTerm {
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

  @optionalTypeArgs
  TResult maybeMap<TResult extends Object?>(
    TResult Function(_SearchTerm value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult map<TResult extends Object?>(
    TResult Function(_SearchTerm value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm():
        return $default(_that);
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

  @optionalTypeArgs
  TResult? mapOrNull<TResult extends Object?>(
    TResult? Function(_SearchTerm value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that);
      case _:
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

  @optionalTypeArgs
  TResult maybeWhen<TResult extends Object?>(
    TResult Function(String? title, String? artist)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that.title, _that.artist);
      case _:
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

  @optionalTypeArgs
  TResult when<TResult extends Object?>(
    TResult Function(String? title, String? artist) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm():
        return $default(_that.title, _that.artist);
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

  @optionalTypeArgs
  TResult? whenOrNull<TResult extends Object?>(
    TResult? Function(String? title, String? artist)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that.title, _that.artist);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _SearchTerm extends SearchTerm {
  const _SearchTerm({this.title, this.artist}) : super._();

  @override
  final String? title;
  @override
  final String? artist;

  /// Create a copy of SearchTerm
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$SearchTermCopyWith<_SearchTerm> get copyWith =>
      __$SearchTermCopyWithImpl<_SearchTerm>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _SearchTerm &&
            (identical(other.title, title) || other.title == title) &&
            (identical(other.artist, artist) || other.artist == artist));
  }

  @override
  int get hashCode => Object.hash(runtimeType, title, artist);
}

/// @nodoc
abstract mixin class _$SearchTermCopyWith<$Res>
    implements $SearchTermCopyWith<$Res> {
  factory _$SearchTermCopyWith(
          _SearchTerm value, $Res Function(_SearchTerm) _then) =
      __$SearchTermCopyWithImpl;
  @override
  @useResult
  $Res call({String? title, String? artist});
}

/// @nodoc
class __$SearchTermCopyWithImpl<$Res> implements _$SearchTermCopyWith<$Res> {
  __$SearchTermCopyWithImpl(this._self, this._then);

  final _SearchTerm _self;
  final $Res Function(_SearchTerm) _then;

  /// Create a copy of SearchTerm
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? title = freezed,
    Object? artist = freezed,
  }) {
    return _then(_SearchTerm(
      title: freezed == title
          ? _self.title
          : title // ignore: cast_nullable_to_non_nullable
              as String?,
      artist: freezed == artist
          ? _self.artist
          : artist // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
