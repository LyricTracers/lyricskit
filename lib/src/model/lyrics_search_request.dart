import 'package:freezed_annotation/freezed_annotation.dart';

part 'lyrics_search_request.freezed.dart';

@freezed
sealed class LyricsSearchRequest with _$LyricsSearchRequest {
  const factory LyricsSearchRequest({
    required SearchTerm searchTerm,
    @Default(0.0) double duration,
    @Default(10) int limit,
  }) = _LyricsSearchRequest;
}

@freezed
sealed class SearchTerm with _$SearchTerm {
  const factory SearchTerm({
    String? title,
    String? artist,
    String? keyword,
  }) = _SearchTerm;

  const SearchTerm._();

  factory SearchTerm.info({
    required String title,
    String? artist,
  }) =>
      SearchTerm(title: title, artist: artist);

  factory SearchTerm.keyword(String keyword) => SearchTerm(keyword: keyword);

  String get searchKeyword {
    if (keyword != null && keyword!.isNotEmpty) {
      return keyword!;
    }
    final parts = <String>[];
    if (title != null && title!.isNotEmpty) {
      parts.add(title!);
    }
    if (artist != null && artist!.isNotEmpty) {
      parts.add(artist!);
    }
    return parts.join(' ');
  }

  @override
  String toString() {
    return searchKeyword;
  }
}
