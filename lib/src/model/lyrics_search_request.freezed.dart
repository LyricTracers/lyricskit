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
mixin _$LyricsSearchRequest {
  SearchTerm get searchTerm;
  double get duration;
  int get limit;

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $LyricsSearchRequestCopyWith<LyricsSearchRequest> get copyWith =>
      _$LyricsSearchRequestCopyWithImpl<LyricsSearchRequest>(
          this as LyricsSearchRequest, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is LyricsSearchRequest &&
            (identical(other.searchTerm, searchTerm) ||
                other.searchTerm == searchTerm) &&
            (identical(other.duration, duration) ||
                other.duration == duration) &&
            (identical(other.limit, limit) || other.limit == limit));
  }

  @override
  int get hashCode => Object.hash(runtimeType, searchTerm, duration, limit);

  @override
  String toString() {
    return 'LyricsSearchRequest(searchTerm: $searchTerm, duration: $duration, limit: $limit)';
  }
}

/// @nodoc
abstract mixin class $LyricsSearchRequestCopyWith<$Res> {
  factory $LyricsSearchRequestCopyWith(
          LyricsSearchRequest value, $Res Function(LyricsSearchRequest) _then) =
      _$LyricsSearchRequestCopyWithImpl;
  @useResult
  $Res call({SearchTerm searchTerm, double duration, int limit});

  $SearchTermCopyWith<$Res> get searchTerm;
}

/// @nodoc
class _$LyricsSearchRequestCopyWithImpl<$Res>
    implements $LyricsSearchRequestCopyWith<$Res> {
  _$LyricsSearchRequestCopyWithImpl(this._self, this._then);

  final LyricsSearchRequest _self;
  final $Res Function(LyricsSearchRequest) _then;

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? searchTerm = null,
    Object? duration = null,
    Object? limit = null,
  }) {
    return _then(_self.copyWith(
      searchTerm: null == searchTerm
          ? _self.searchTerm
          : searchTerm // ignore: cast_nullable_to_non_nullable
              as SearchTerm,
      duration: null == duration
          ? _self.duration
          : duration // ignore: cast_nullable_to_non_nullable
              as double,
      limit: null == limit
          ? _self.limit
          : limit // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SearchTermCopyWith<$Res> get searchTerm {
    return $SearchTermCopyWith<$Res>(_self.searchTerm, (value) {
      return _then(_self.copyWith(searchTerm: value));
    });
  }
}

/// Adds pattern-matching-related methods to [LyricsSearchRequest].
extension LyricsSearchRequestPatterns on LyricsSearchRequest {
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
    TResult Function(_LyricsSearchRequest value)? $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest() when $default != null:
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
    TResult Function(_LyricsSearchRequest value) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest():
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
    TResult? Function(_LyricsSearchRequest value)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest() when $default != null:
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
    TResult Function(SearchTerm searchTerm, double duration, int limit)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest() when $default != null:
        return $default(_that.searchTerm, _that.duration, _that.limit);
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
    TResult Function(SearchTerm searchTerm, double duration, int limit)
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest():
        return $default(_that.searchTerm, _that.duration, _that.limit);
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
    TResult? Function(SearchTerm searchTerm, double duration, int limit)?
        $default,
  ) {
    final _that = this;
    switch (_that) {
      case _LyricsSearchRequest() when $default != null:
        return $default(_that.searchTerm, _that.duration, _that.limit);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _LyricsSearchRequest implements LyricsSearchRequest {
  const _LyricsSearchRequest(
      {required this.searchTerm, this.duration = 0.0, this.limit = 10});

  @override
  final SearchTerm searchTerm;
  @override
  @JsonKey()
  final double duration;
  @override
  @JsonKey()
  final int limit;

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$LyricsSearchRequestCopyWith<_LyricsSearchRequest> get copyWith =>
      __$LyricsSearchRequestCopyWithImpl<_LyricsSearchRequest>(
          this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _LyricsSearchRequest &&
            (identical(other.searchTerm, searchTerm) ||
                other.searchTerm == searchTerm) &&
            (identical(other.duration, duration) ||
                other.duration == duration) &&
            (identical(other.limit, limit) || other.limit == limit));
  }

  @override
  int get hashCode => Object.hash(runtimeType, searchTerm, duration, limit);

  @override
  String toString() {
    return 'LyricsSearchRequest(searchTerm: $searchTerm, duration: $duration, limit: $limit)';
  }
}

/// @nodoc
abstract mixin class _$LyricsSearchRequestCopyWith<$Res>
    implements $LyricsSearchRequestCopyWith<$Res> {
  factory _$LyricsSearchRequestCopyWith(_LyricsSearchRequest value,
          $Res Function(_LyricsSearchRequest) _then) =
      __$LyricsSearchRequestCopyWithImpl;
  @override
  @useResult
  $Res call({SearchTerm searchTerm, double duration, int limit});

  @override
  $SearchTermCopyWith<$Res> get searchTerm;
}

/// @nodoc
class __$LyricsSearchRequestCopyWithImpl<$Res>
    implements _$LyricsSearchRequestCopyWith<$Res> {
  __$LyricsSearchRequestCopyWithImpl(this._self, this._then);

  final _LyricsSearchRequest _self;
  final $Res Function(_LyricsSearchRequest) _then;

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? searchTerm = null,
    Object? duration = null,
    Object? limit = null,
  }) {
    return _then(_LyricsSearchRequest(
      searchTerm: null == searchTerm
          ? _self.searchTerm
          : searchTerm // ignore: cast_nullable_to_non_nullable
              as SearchTerm,
      duration: null == duration
          ? _self.duration
          : duration // ignore: cast_nullable_to_non_nullable
              as double,
      limit: null == limit
          ? _self.limit
          : limit // ignore: cast_nullable_to_non_nullable
              as int,
    ));
  }

  /// Create a copy of LyricsSearchRequest
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $SearchTermCopyWith<$Res> get searchTerm {
    return $SearchTermCopyWith<$Res>(_self.searchTerm, (value) {
      return _then(_self.copyWith(searchTerm: value));
    });
  }
}

/// @nodoc
mixin _$SearchTerm {
  String? get title;
  String? get artist;
  String? get keyword;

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
            (identical(other.artist, artist) || other.artist == artist) &&
            (identical(other.keyword, keyword) || other.keyword == keyword));
  }

  @override
  int get hashCode => Object.hash(runtimeType, title, artist, keyword);

  @override
  String toString() {
    return 'SearchTerm(title: $title, artist: $artist, keyword: $keyword)';
  }
}

/// @nodoc
abstract mixin class $SearchTermCopyWith<$Res> {
  factory $SearchTermCopyWith(
          SearchTerm value, $Res Function(SearchTerm) _then) =
      _$SearchTermCopyWithImpl;
  @useResult
  $Res call({String? title, String? artist, String? keyword});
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
    Object? keyword = freezed,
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
      keyword: freezed == keyword
          ? _self.keyword
          : keyword // ignore: cast_nullable_to_non_nullable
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
    TResult Function(String? title, String? artist, String? keyword)?
        $default, {
    required TResult orElse(),
  }) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that.title, _that.artist, _that.keyword);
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
    TResult Function(String? title, String? artist, String? keyword) $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm():
        return $default(_that.title, _that.artist, _that.keyword);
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
    TResult? Function(String? title, String? artist, String? keyword)? $default,
  ) {
    final _that = this;
    switch (_that) {
      case _SearchTerm() when $default != null:
        return $default(_that.title, _that.artist, _that.keyword);
      case _:
        return null;
    }
  }
}

/// @nodoc

class _SearchTerm extends SearchTerm {
  const _SearchTerm({this.title, this.artist, this.keyword}) : super._();

  @override
  final String? title;
  @override
  final String? artist;
  @override
  final String? keyword;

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
            (identical(other.artist, artist) || other.artist == artist) &&
            (identical(other.keyword, keyword) || other.keyword == keyword));
  }

  @override
  int get hashCode => Object.hash(runtimeType, title, artist, keyword);

  @override
  String toString() {
    return 'SearchTerm(title: $title, artist: $artist, keyword: $keyword)';
  }
}

/// @nodoc
abstract mixin class _$SearchTermCopyWith<$Res>
    implements $SearchTermCopyWith<$Res> {
  factory _$SearchTermCopyWith(
          _SearchTerm value, $Res Function(_SearchTerm) _then) =
      __$SearchTermCopyWithImpl;
  @override
  @useResult
  $Res call({String? title, String? artist, String? keyword});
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
    Object? keyword = freezed,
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
      keyword: freezed == keyword
          ? _self.keyword
          : keyword // ignore: cast_nullable_to_non_nullable
              as String?,
    ));
  }
}

// dart format on
