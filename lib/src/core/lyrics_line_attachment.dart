abstract class LyricsLineAttachment {
  String get description;
}

class Attachments {
  final Map<Tag, LyricsLineAttachment> content;

  const Attachments({this.content = const {}});

  InlineTimeTag? get timetag => content[Tag.timetag] as InlineTimeTag?;
  RangeAttribute? get furigana => content[Tag.furigana] as RangeAttribute?;
  String? get romaji {
    final attachment = content[Tag.romaji];
    if (attachment is PlainText) {
      return attachment.description;
    }
    return null;
  }

  String? translation([List<String?> languageCodeCandidate = const []]) {
    final tags = <Tag>[];
    for (final code in languageCodeCandidate) {
      if (code != null && code.isNotEmpty) {
        tags.add(Tag.translation(code));
      }
    }
    if (tags.isEmpty) {
      tags.add(Tag.translation());
      final translationTag = content.keys.firstWhere(
        (tag) => tag.isTranslation,
        orElse: () => Tag.translation(),
      );
      tags.add(translationTag);
    }
    for (final tag in tags) {
      final attachment = content[tag];
      if (attachment is PlainText) {
        return attachment.description;
      }
    }
    return null;
  }

  String? operator [](Tag tag) => content[tag]?.description;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Attachments &&
          runtimeType == other.runtimeType &&
          content.length == other.content.length &&
          content.entries.every(
            (entry) =>
                other.content[entry.key]?.description ==
                entry.value.description,
          );

  @override
  int get hashCode => content.hashCode;
}

class Tag {
  final String rawValue;

  const Tag(this.rawValue);

  static const Tag timetag = Tag('tt');
  static const Tag furigana = Tag('fu');
  static const Tag romaji = Tag('ro');

  static Tag translation([String? languageCode]) {
    if (languageCode != null && languageCode.isNotEmpty) {
      return Tag('tr:$languageCode');
    }
    return const Tag('tr');
  }

  bool get isTranslation => rawValue.startsWith('tr');

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Tag &&
          runtimeType == other.runtimeType &&
          rawValue == other.rawValue;

  @override
  int get hashCode => rawValue.hashCode;

  @override
  String toString() => rawValue;
}

class PlainText implements LyricsLineAttachment {
  final String text;

  const PlainText(this.text);

  @override
  String get description => text;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlainText &&
          runtimeType == other.runtimeType &&
          text == other.text;

  @override
  int get hashCode => text.hashCode;
}

class InlineTimeTag implements LyricsLineAttachment {
  final List<TimeTag> tags;
  final double? duration;

  const InlineTimeTag({this.tags = const [], this.duration});

  int? get durationMSec => duration?.toInt();

  @override
  String get description {
    final result = tags.map((tag) => tag.description).join();
    if (durationMSec != null) {
      return '$result<$durationMSec>';
    }
    return result;
  }

  static InlineTimeTag? fromString(String description) {
    final regex = RegExp(r'<(\d+),(\d+)>');
    final matches = regex.allMatches(description);
    final tags = matches.map((match) {
      final msec = int.tryParse(match.group(1)!) ?? 0;
      final index = int.tryParse(match.group(2)!) ?? 0;
      return TimeTag(index: index, time: msec / 1000.0);
    }).toList();

    if (tags.isEmpty) return null;

    double? duration;
    final durationRegex = RegExp(r'<(\d+)>\$');
    final durationMatch = durationRegex.firstMatch(description);
    if (durationMatch != null) {
      duration = (int.tryParse(durationMatch.group(1)!) ?? 0).toDouble();
    }

    return InlineTimeTag(tags: tags, duration: duration);
  }
}

class TimeTag {
  final int index;
  final double time;

  const TimeTag({required this.index, required this.time});

  int get timeMSec => (time * 1000).toInt();

  String get description => '<$timeMSec,$index>';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimeTag &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          time == other.time;

  @override
  int get hashCode => index.hashCode ^ time.hashCode;
}

class RangeAttribute implements LyricsLineAttachment {
  final List<Attribute> attributes;

  const RangeAttribute({this.attributes = const []});

  @override
  String get description => attributes.map((attr) => attr.description).join();

  static RangeAttribute? fromString(String description) {
    final regex = RegExp(r'<([^,]+),(\d+),(\d+)>');
    final matches = regex.allMatches(description);
    final attributes = matches.map((match) {
      final content = match.group(1)!;
      final lowerBound = int.tryParse(match.group(2)!) ?? 0;
      final upperBound = int.tryParse(match.group(3)!) ?? 0;
      return Attribute(range: Range(lowerBound, upperBound), content: content);
    }).toList();

    if (attributes.isEmpty) return null;

    return RangeAttribute(attributes: attributes);
  }
}

class Attribute {
  final Range range;
  final String content;

  const Attribute({required this.range, required this.content});

  String get description => '<$content,${range.start},${range.end}>';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Attribute &&
          runtimeType == other.runtimeType &&
          range == other.range &&
          content == other.content;

  @override
  int get hashCode => range.hashCode ^ content.hashCode;
}

class Range {
  final int start;
  final int end;

  const Range(this.start, this.end);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Range &&
          runtimeType == other.runtimeType &&
          start == other.start &&
          end == other.end;

  @override
  int get hashCode => start.hashCode ^ end.hashCode;
}
