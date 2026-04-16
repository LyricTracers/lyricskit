abstract class LyricsLineAttachment {
  String get description;
  Map<String, dynamic> toJson();
}

class Attachments {
  final Map<Tag, LyricsLineAttachment> content;

  const Attachments({this.content = const {}});

  factory Attachments.fromJson(Map<String, dynamic> json) {
    final contentData = json['content'] as Map<String, dynamic>?;
    final content = <Tag, LyricsLineAttachment>{};

    if (contentData != null) {
      for (final entry in contentData.entries) {
        final tag = Tag(entry.key);
        final attachmentData = entry.value as Map<String, dynamic>?;
        if (attachmentData != null) {
          final attachment = _parseAttachmentFromJson(tag, attachmentData);
          if (attachment != null) {
            content[tag] = attachment;
          }
        }
      }
    }

    return Attachments(content: content);
  }

  static LyricsLineAttachment? _parseAttachmentFromJson(
      Tag tag, Map<String, dynamic> json) {
    final type = json['type'] as String?;

    if (type == 'PlainText') {
      final text = json['text'] as String?;
      return text != null ? PlainText(text) : null;
    } else if (type == 'InlineTimeTag') {
      final tagsData = json['tags'] as List?;
      final tags = <TimeTag>[];
      if (tagsData != null) {
        for (final tagData in tagsData) {
          final index = tagData['index'] as int?;
          final time = (tagData['time'] as num?)?.toDouble();
          final tagDuration = (tagData['duration'] as num?)?.toDouble();
          if (index != null && time != null) {
            tags.add(TimeTag(index: index, time: time, duration: tagDuration));
          }
        }
      }
      final duration = (json['duration'] as num?)?.toDouble();
      return InlineTimeTag(tags: tags, duration: duration);
    } else if (type == 'RangeAttribute') {
      final attributesData = json['attributes'] as List?;
      final attributes = <Attribute>[];
      if (attributesData != null) {
        for (final attrData in attributesData) {
          final rangeData = attrData['range'] as Map<String, dynamic>?;
          if (rangeData != null) {
            final start = rangeData['start'] as int?;
            final end = rangeData['end'] as int?;
            final content = attrData['content'] as String?;
            if (start != null && end != null && content != null) {
              attributes.add(Attribute(
                range: Range(start, end),
                content: content,
              ));
            }
          }
        }
      }
      return RangeAttribute(attributes: attributes);
    }

    return null;
  }

  Map<String, dynamic> toJson() {
    final contentData = <String, dynamic>{};
    for (final entry in content.entries) {
      contentData[entry.key.rawValue] = entry.value.toJson();
    }
    return {'content': contentData};
  }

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

  Map<String, dynamic> toJson() {
    return {'type': 'PlainText', 'text': text};
  }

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

  Map<String, dynamic> toJson() {
    return {
      'type': 'InlineTimeTag',
      'tags': tags
          .map((tag) =>
              {'index': tag.index, 'time': tag.time, 'duration': tag.duration})
          .toList(),
      'duration': duration,
    };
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
  final double? duration;

  const TimeTag({required this.index, required this.time, this.duration});

  int get timeMSec => (time * 1000).toInt();

  String get description => '<$timeMSec,$index>';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TimeTag &&
          runtimeType == other.runtimeType &&
          index == other.index &&
          time == other.time &&
          duration == other.duration;

  @override
  int get hashCode => index.hashCode ^ time.hashCode ^ duration.hashCode;
}

class RangeAttribute implements LyricsLineAttachment {
  final List<Attribute> attributes;

  const RangeAttribute({this.attributes = const []});

  @override
  String get description => attributes.map((attr) => attr.description).join();

  Map<String, dynamic> toJson() {
    return {
      'type': 'RangeAttribute',
      'attributes': attributes.map((attr) => attr.toJson()).toList(),
    };
  }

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

  Map<String, dynamic> toJson() {
    return {
      'range': {'start': range.start, 'end': range.end},
      'content': content,
    };
  }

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
