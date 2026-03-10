import 'package:freezed_annotation/freezed_annotation.dart';

part 'lyrics_search_request.freezed.dart';

@freezed
sealed class SearchTerm with _$SearchTerm {
  const factory SearchTerm({
    String? title,
    String? artist,
  }) = _SearchTerm;

  const SearchTerm._();

  factory SearchTerm.info({
    required String title,
    String? artist,
  }) =>
      SearchTerm(title: title, artist: artist);

  String get searchKeyword {
    final parts = <String>[];
    if (title != null && title!.isNotEmpty) {
      parts.add(title!);
    }
    if (artist != null && artist!.isNotEmpty) {
      parts.add(artist!);
    }
    return parts.join(' ');
  }

  SearchTerm updateTitle(String newTitle) {
    return copyWith(title: newTitle);
  }

  SearchTerm updateArtist(String? newArtist) {
    return copyWith(artist: newArtist);
  }

  SearchTerm update({
    String? title,
    String? artist,
  }) {
    return copyWith(
      title: title ?? this.title,
      artist: artist ?? this.artist,
    );
  }

  @override
  String toString() {
    var sb = StringBuffer();
    if (title != null && title!.isNotEmpty) {
      sb.write('title: $title');
    }
    if (artist != null && artist!.isNotEmpty) {
      sb.write(' artist: $artist');
    }
    return sb.toString();
  }
}
