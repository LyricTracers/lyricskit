import 'lyrics_line_attachment.dart';

class Metadata {
  final Map<Key, Object> _data;

  const Metadata([Map<Key, Object> data = const {}]) : _data = data;

  factory Metadata.fromJson(Map<String, dynamic> json) {
    final data = <Key, Object>{};
    for (final entry in json.entries) {
      final key = Key(entry.key);
      final value = entry.value;

      if (key == Key.attachmentTags && value is List) {
        final tags = <Tag>{};
        for (final tagData in value) {
          if (tagData is String) {
            tags.add(Tag(tagData));
          }
        }
        data[key] = tags;
      } else {
        data[key] = value;
      }
    }
    return Metadata(data);
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    for (final entry in _data.entries) {
      if (entry.key == Key.attachmentTags && entry.value is Set<Tag>) {
        final tags = entry.value as Set<Tag>;
        json[entry.key.rawValue] = tags.map((tag) => tag.rawValue).toList();
      } else {
        json[entry.key.rawValue] = entry.value;
      }
    }
    return json;
  }

  Object? operator [](Key key) => _data[key];

  Metadata copyWith(Map<Key, Object>? data) {
    return Metadata({..._data, ...?data});
  }

  @override
  String toString() =>
      _data.entries.map((e) => '[${e.key}:${e.value}]').join('\n');

  double get timeDelay {
    final value = _data[Key.timeDelay];
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return 0.0;
  }

  Set<Tag> get attachmentTags {
    final value = _data[Key.attachmentTags];
    if (value is Set<Tag>) return value;
    return <Tag>{};
  }

  bool get hasTranslation => attachmentTags.any((tag) => tag.isTranslation);
}

class Key {
  final String rawValue;

  const Key(this.rawValue);

  static const Key attachmentTags = Key('attachmentTags');
  static const Key timeDelay = Key('timeDelay');
  static const Key searchRequest = Key('searchRequest');
  static const Key service = Key('service');
  static const Key length = Key('length');
  static const Key serviceToken = Key('serviceToken');
  static const Key artworkURL = Key('artworkURL');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Key &&
          runtimeType == other.runtimeType &&
          rawValue == other.rawValue;

  @override
  int get hashCode => rawValue.hashCode;

  @override
  String toString() => rawValue;
}
