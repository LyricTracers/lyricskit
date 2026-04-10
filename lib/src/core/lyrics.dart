import 'dart:convert';

import 'lyrics_line.dart';
import 'lyrics_line_attachment.dart';
import 'lyrics_metadata.dart';
import 'package:flutter_lyric/core/lyric_model.dart' as flutter_lyric;

class Lyrics {
  final List<LyricsLine> lines;
  final Map<IDTagKey, String> idTags;
  Metadata metadata;
  String cacheKey;

  Lyrics({
    required this.lines,
    required this.idTags,
    required this.cacheKey,
    this.metadata = const Metadata(),
  }) {
    for (var i = 0; i < lines.length; i++) {
      lines[i].lyrics = this;
      lines[i].index = i;
    }
  }

  String get title => idTags[IDTagKey('title')] ?? idTags[IDTagKey('ti')] ?? '';
  String get artist =>
      idTags[IDTagKey('artist')] ?? idTags[IDTagKey('ar')] ?? '';
  String get album => idTags[IDTagKey('album')] ?? idTags[IDTagKey('al')] ?? '';
  String get by => idTags[IDTagKey('by')] ?? '';
  String get source => idTags[IDTagKey('source')] ?? '';
  int get offset => int.tryParse(idTags[IDTagKey('offset')] ?? '0') ?? 0;

  factory Lyrics.fromJson(Map<String, dynamic> json) {
    final linesData = json['lines'] as List?;
    final idTagsData = json['idTags'] as Map<String, dynamic>?;
    final metadataData = json['metadata'] as Map<String, dynamic>?;
    final cacheKeyData = json['cacheKey'] as String?;

    final lines = <LyricsLine>[];
    if (linesData != null) {
      for (final lineData in linesData) {
        final line = LyricsLine.fromJson(lineData);
        lines.add(line);
      }
    }

    final idTags = <IDTagKey, String>{};
    if (idTagsData != null) {
      for (final entry in idTagsData.entries) {
        idTags[IDTagKey(entry.key)] = entry.value as String;
      }
    }

    final metadata = metadataData != null
        ? Metadata.fromJson(metadataData)
        : const Metadata();

    final lyrics = Lyrics(
      lines: lines,
      idTags: idTags,
      metadata: metadata,
      cacheKey: cacheKeyData ?? '',
    );
    for (var i = 0; i < lines.length; i++) {
      lines[i].lyrics = lyrics;
      lines[i].index = i;
    }

    return lyrics;
  }

  Map<String, dynamic> toJson() {
    return {
      'lines': lines.map((line) => line.toJson()).toList(),
      'idTags': idTags.map((key, value) => MapEntry(key.rawValue, value)),
      'metadata': metadata.toJson(),
      'cacheKey': cacheKey,
    };
  }

  int get startIndex => 0;
  int get endIndex => lines.length;

  LyricsLine operator [](int position) => lines[position];

  int get length => lines.length;

  bool get isEmpty => lines.isEmpty;
  bool get isNotEmpty => lines.isNotEmpty;

  Iterator<LyricsLine> get iterator => lines.iterator;

  static Map<IDTagKey, String> _parseIdTags(String description) {
    final idTags = <IDTagKey, String>{};
    final id3TagRegex = RegExp(r'\[([a-zA-Z0-9_-]+):([^\]]+)\]');

    for (final match in id3TagRegex.allMatches(description)) {
      final key = match.group(1)?.trim();
      final value = match.group(2)?.trim();
      if (key != null && value != null && value.isNotEmpty) {
        idTags[IDTagKey(key)] = value;
      }
    }
    return idTags;
  }

  static final _validMetadataPrefixes = [
    '作曲',
    '作词',
    '编曲',
    '制作人',
    '演唱',
    '吉他',
    '钢琴',
    '鼓',
    '贝斯',
    '弦乐',
    '和声',
    '录音',
    '混音',
    '母带',
  ];

  static List<LyricsLine> _parseJsonMetadata(String description) {
    final lines = <LyricsLine>[];
    final jsonMetadataRegex = RegExp(r'^\{.*\}$', multiLine: true);
    for (final match in jsonMetadataRegex.allMatches(description)) {
      try {
        final jsonStr = match.group(0)!;
        final jsonMap = json.decode(jsonStr) as Map<String, dynamic>;
        final t = jsonMap['t'] as int?;
        final c = jsonMap['c'] as List<dynamic>?;
        if (t != null && c != null) {
          final content = c
              .map((item) =>
                  (item as Map<String, dynamic>)['tx'] as String? ?? '')
              .join();
          final isValidMetadata = content.isNotEmpty &&
              _validMetadataPrefixes.any((prefix) => content.contains(prefix));
          if (isValidMetadata) {
            lines.add(LyricsLine(
              content: content,
              position: t / 1000.0,
            ));
          }
        }
      } catch (_) {}
    }
    return lines;
  }

  static Lyrics? fromString(String description, {bool isKLyric = false}) {
    final idTags = _parseIdTags(description);

    final lines = <LyricsLine>[];
    lines.addAll(_parseJsonMetadata(description));

    if (isKLyric) {
      final kLyricLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)', multiLine: true);
      for (final match in kLyricLineRegex.allMatches(description)) {
        final timeTagStr = match.group(1)!;
        final durationStr = match.group(2)!;
        final lyricsContentStr = match.group(3)!;

        final timeTag = int.tryParse(timeTagStr) ?? 0;
        final duration = int.tryParse(durationStr) ?? 0;

        var lineContent = '';
        var attachment = InlineTimeTag(
            tags: [TimeTag(index: 0, time: 0)], duration: duration.toDouble());
        var dt = 0.0;

        final netEaseInlineTagRegex = RegExp(r'\(0,(\d+)\)([^(]+)(\(0,1\) )?');
        final matches = netEaseInlineTagRegex.allMatches(lyricsContentStr);

        for (final m in matches) {
          final timeTagStr = m.group(1)!;
          var timeTag = int.tryParse(timeTagStr)! / 1000.0;
          var fragment = m.group(2)!;

          if (m.group(3) != null) {
            timeTag += 0.001;
            fragment += ' ';
          }

          lineContent += fragment;
          dt += timeTag;
          attachment.tags.add(TimeTag(index: lineContent.length, time: dt));
        }

        final att = Attachments(content: {Tag.timetag: attachment});
        final line = LyricsLine(
          content: lineContent,
          position: timeTag / 1000.0,
          end: duration > 0 ? (timeTag + duration) / 1000.0 : null,
          attachments: att,
        );
        lines.add(line);
      }
    } else {
      final lyricsLineRegex = RegExp(r'\[(\d+:\d+(?:\.\d+)*)\]([^\[]*)');

      for (final match in lyricsLineRegex.allMatches(description)) {
        final timeTagStr = match.group(1)!;
        final timeTags = _resolveTimeTag(timeTagStr);
        final lyricsContentStr = match.group(2)!.trim();

        for (final timeTag in timeTags) {
          final line = LyricsLine(
            content: lyricsContentStr,
            position: timeTag,
          );
          lines.add(line);
        }
      }
    }

    if (lines.isEmpty) {
      return null;
    }

    lines.sort((a, b) => a.position.compareTo(b.position));

    final lyrics = Lyrics(
      lines: lines,
      idTags: idTags,
      cacheKey: '',
    );
    _parseAttachments(lyrics, description);

    return lyrics;
  }

  static void _parseAttachments(Lyrics lyrics, String description) {
    final lyricsLineAttachmentRegex =
        RegExp(r'\[(\d+:\d+(?:\.\d+)*)\]([a-zA-Z0-9_-]+):([^\]]*)');
    final attachmentMatches = lyricsLineAttachmentRegex.allMatches(description);

    final attachmentTags = <Tag>{};

    for (final match in attachmentMatches) {
      final timeTagStr = match.group(1)!;
      final timeTags = _resolveTimeTag(timeTagStr);

      final attachmentTagStr = match.group(2)!;
      final attachmentStr = match.group(3) ?? '';

      for (final timeTag in timeTags) {
        final lineIndex = _searchLineInList(lyrics.lines, timeTag);
        if (lineIndex != null) {
          final tag = Tag(attachmentTagStr);
          final attachment = _parseAttachment(tag, attachmentStr);
          if (attachment != null) {
            final newContent = Map<Tag, LyricsLineAttachment>.from(
                lyrics.lines[lineIndex].attachments.content);
            newContent[tag] = attachment;
            lyrics.lines[lineIndex] = LyricsLine(
              content: lyrics.lines[lineIndex].content,
              position: lyrics.lines[lineIndex].position,
              attachments: Attachments(content: newContent),
            );
            lyrics.lines[lineIndex].lyrics = lyrics;
            lyrics.lines[lineIndex].index = lineIndex;
          }
        }
      }
      attachmentTags.add(Tag(attachmentTagStr));
    }

    lyrics.metadata =
        lyrics.metadata.copyWith({Key.attachmentTags: attachmentTags});
  }

  static int? _searchLineInList(List<LyricsLine> lines, double position) {
    if (lines.isEmpty) return null;

    var left = 0;
    var right = lines.length - 1;

    while (left <= right) {
      final mid = (left + right) ~/ 2;
      final candidate = lines[mid];

      if (candidate.position < position) {
        left = mid + 1;
      } else if (position < candidate.position) {
        right = mid - 1;
      } else {
        return mid;
      }
    }

    return left - 1 >= 0 ? left - 1 : null;
  }

  static LyricsLineAttachment? _parseAttachment(Tag tag, String content) {
    if (tag.rawValue == 'tt') {
      final timetag = InlineTimeTag.fromString(content);
      return timetag;
    } else if (tag.isTranslation) {
      return PlainText(content);
    }
    return null;
  }

  static Lyrics? fromQQString(String description) {
    final idTags = _parseIdTags(description);

    final lines = <LyricsLine>[];

    final kLyricLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)', multiLine: true);
    for (final match in kLyricLineRegex.allMatches(description)) {
      final timeTagStr = match.group(1)!;
      final durationStr = match.group(2)!;
      final lyricsContentStr = match.group(3)!;
      // print(
      // "timeTagStr: $timeTagStr, durationStr: $durationStr, lyricsContentStr: $lyricsContentStr");
      final timeTag = int.tryParse(timeTagStr) ?? 0;
      final duration = int.tryParse(durationStr) ?? 0;

      var lineContent = '';
      var attachment = InlineTimeTag(
          tags: [TimeTag(index: 0, time: 0)], duration: duration.toDouble());

      final inlineTagRegex = RegExp(r'(.*?)\((\d+),(\d+)\)');
      final matches = inlineTagRegex.allMatches(lyricsContentStr);

      for (final m in matches) {
        final fragment = m.group(1)!;
        final offsetStr = m.group(2)!;
        final durStr = m.group(3)!;

        final offset = int.tryParse(offsetStr) ?? 0;
        final dur = int.tryParse(durStr) ?? 0;

        lineContent += fragment;
        final totalDuration = (offset + dur).toDouble();
        attachment.tags.add(
            TimeTag(index: lineContent.length, time: totalDuration / 1000.0));
      }

      final att = Attachments(content: {Tag.timetag: attachment});
      final line = LyricsLine(
        content: lineContent,
        position: timeTag / 1000.0,
        end: duration > 0 ? (timeTag + duration) / 1000.0 : null,
        attachments: att,
      );
      lines.add(line);
      // print("line: ${line.content}");
      // print("==============");
    }

    if (lines.isEmpty) {
      return null;
    }

    lines.sort((a, b) => a.position.compareTo(b.position));

    final lyrics = Lyrics(
      lines: lines,
      idTags: idTags,
      cacheKey: '',
    );
    _parseAttachments(lyrics, description);

    // print("!!!!!!lyrics end!!!!!!!!!");
    return lyrics;
  }

  static Lyrics? fromKuGouString(String description) {
    final idTags = _parseIdTags(description);

    final lines = <LyricsLine>[];

    final krcLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)$', multiLine: true);

    for (final match in krcLineRegex.allMatches(description)) {
      final timeTagStr = match.group(1)!;
      final durationStr = match.group(2)!;
      final textContent = match.group(3)!;

      final timeTag = (int.tryParse(timeTagStr) ?? 0) / 1000.0;
      final duration = (int.tryParse(durationStr) ?? 0) / 1000.0;
      // print("timeTag:$timeTag, duration:$duration, textContent:$textContent");

      var lineContent = '';
      final inlineTagRegex = RegExp(r'<(\d+),(\d+),0>([^<]*)');
      final timeTags = <TimeTag>[TimeTag(index: 0, time: 0)];

      for (final m in inlineTagRegex.allMatches(textContent)) {
        final t1 = int.tryParse(m.group(1)!) ?? 0;
        final t2 = int.tryParse(m.group(2)!) ?? 0;
        final t = (t1 + t2) / 1000.0;
        final fragment = m.group(3) ?? '';
        final prevCount = lineContent.length;
        lineContent += fragment;
        if (lineContent.length > prevCount) {
          timeTags.add(TimeTag(index: lineContent.length, time: t));
        }
      }

      final attachment = InlineTimeTag(tags: timeTags, duration: duration);
      final attachments = Attachments(content: {Tag.timetag: attachment});

      final line = LyricsLine(
        content: lineContent,
        position: timeTag,
        end: duration > 0 ? timeTag + duration : null,
        attachments: attachments,
      );
      lines.add(line);
      // print("line:${line.content}");
      // print("===========");
    }

    if (lines.isEmpty) {
      return null;
    }

    lines.sort((a, b) => a.position.compareTo(b.position));

    final lyrics = Lyrics(
      lines: lines,
      idTags: idTags,
      cacheKey: '',
    );
    _parseAttachments(lyrics, description);

    return lyrics;
  }

  static Lyrics? fromYrcString(String description) {
    final idTags = _parseIdTags(description);

    final lines = <LyricsLine>[];
    lines.addAll(_parseJsonMetadata(description));

    final yrcLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)', multiLine: true);

    for (final match in yrcLineRegex.allMatches(description)) {
      final lineStartTimeStr = match.group(1)!;
      final lineDurationStr = match.group(2)!;
      final lineContentStr = match.group(3)!;

      final lineStartTime = int.tryParse(lineStartTimeStr) ?? 0;
      final lineDuration = int.tryParse(lineDurationStr) ?? 0;

      var lineContent = '';
      final attachment = InlineTimeTag(
        tags: [],
        duration: lineDuration.toDouble(),
      );

      final yrcCharRegex = RegExp(r'\((\d+),(\d+),\d+\)([^(]+)');
      final charMatches = yrcCharRegex.allMatches(lineContentStr);

      for (final cm in charMatches) {
        final charStartTimeStr = cm.group(1)!;
        final charText = cm.group(3)!;

        final charStartTime = int.tryParse(charStartTimeStr) ?? 0;

        final charIndex = lineContent.length;
        lineContent += charText;
        final relativeTime = (charStartTime - lineStartTime) / 1000.0;
        attachment.tags.add(TimeTag(
          index: charIndex,
          time: relativeTime,
        ));
      }

      if (lineContent.isNotEmpty) {
        final att = Attachments(content: {Tag.timetag: attachment});
        final line = LyricsLine(
          content: lineContent,
          position: lineStartTime / 1000.0,
          end:
              lineDuration > 0 ? (lineStartTime + lineDuration) / 1000.0 : null,
          attachments: att,
        );
        lines.add(line);
      }
    }

    if (lines.isEmpty) {
      return null;
    }

    lines.sort((a, b) => a.position.compareTo(b.position));

    return Lyrics(
      lines: lines,
      idTags: idTags,
      cacheKey: '',
    );
  }

  static String fixTimeTags(String lyric) {
    final regex = RegExp(r'\[(\d+:\d+):(\d+)\]');
    return lyric.replaceAllMapped(regex, (match) {
      return '[${match.group(1)}.${match.group(2)}]';
    });
  }

  static Lyrics? fromNeteaseResponse(Map<String, dynamic> data) {
    final yrcContent = data['yrc']?['lyric'];
    final hasYrc = yrcContent != null && yrcContent.toString().isNotEmpty;

    final kLyricContent = data['klyric']?['lyric'];
    final hasKLyric =
        kLyricContent != null && kLyricContent.toString().isNotEmpty;

    Lyrics? lyrics;
    if (hasYrc) {
      lyrics = Lyrics.fromYrcString(yrcContent.toString());
    }
    if (lyrics == null && hasKLyric) {
      lyrics = Lyrics.fromString(kLyricContent.toString(), isKLyric: true);
    }
    if (lyrics == null && data['lrc'] != null && data['lrc']['lyric'] != null) {
      lyrics = Lyrics.fromString(fixTimeTags(data['lrc']['lyric']));
    }
    if (lyrics == null) return null;

    if (data['tlyric'] != null && data['tlyric']['lyric'] != null) {
      final transLrcContent = data['tlyric']['lyric'];
      final transLrc = Lyrics.fromString(transLrcContent);
      if (transLrc != null) {
        lyrics.merge(transLrc);
      }
    } else if (data['lrc'] != null && data['lrc']['tlyric'] != null) {
      final transLrcContent = data['lrc']['tlyric'];
      final transLrc = Lyrics.fromString(transLrcContent);
      if (transLrc != null) {
        lyrics.merge(transLrc);
      }
    }

    return lyrics;
  }

  String toLrcString() {
    final standardLrcTags = {
      'ti',
      'ar',
      'al',
      'by',
      'offset',
      'length',
      're',
      've'
    };

    final components = [
      ...idTags.entries
          .where((e) => standardLrcTags.contains(e.key.rawValue))
          .map((e) => '[${e.key.rawValue}:${e.value}]'),
      ...lines.map((line) => line.toLrcString()).where((s) => s.isNotEmpty),
    ];
    return components.join('\n');
  }

  void merge(Lyrics translation, {Tag tag = const Tag('tr')}) {
    const mergeTimetagThreshold = 0.02;
    var index = startIndex;
    var transIndex = translation.startIndex;

    while (index < endIndex && transIndex < translation.endIndex) {
      final currentLine = lines[index];
      final transLine = translation.lines[transIndex];

      if ((currentLine.position - transLine.position).abs() <
          mergeTimetagThreshold) {
        final transStr = transLine.content;
        if (transStr.isNotEmpty && transStr != '//') {
          final newContent = Map<Tag, LyricsLineAttachment>.from(
              currentLine.attachments.content);
          newContent[tag] = PlainText(transStr);
          lines[index] = LyricsLine(
            content: currentLine.content,
            position: currentLine.position,
            attachments: Attachments(content: newContent),
          );
          lines[index].lyrics = this;
          lines[index].index = index;
        }
        index++;
        transIndex++;
      } else if (currentLine.position > transLine.position) {
        transIndex++;
      } else {
        index++;
      }
    }

    final attachmentTags = <Tag>{...metadata.attachmentTags, tag};
    metadata = metadata.copyWith({Key.attachmentTags: attachmentTags});
  }

  int? lineIndexAt(double position) {
    final delayedPosition = position + metadata.timeDelay;
    return _searchLine(delayedPosition);
  }

  int? _searchLine(double position) {
    if (lines.isEmpty) return null;

    var left = 0;
    var right = lines.length - 1;

    while (left <= right) {
      final mid = (left + right) ~/ 2;
      final candidate = lines[mid];

      if (candidate.position < position) {
        left = mid + 1;
      } else if (position < candidate.position) {
        right = mid - 1;
      } else {
        return mid;
      }
    }

    return left - 1 >= 0 ? left - 1 : null;
  }

  flutter_lyric.LyricModel toLyricModel() {
    final idTagsMap = <String, String>{};
    for (final entry in idTags.entries) {
      idTagsMap[entry.key.rawValue] = entry.value;
    }

    final lyricLines = <flutter_lyric.LyricLine>[];
    for (final line in lines) {
      final words = <flutter_lyric.LyricWord>[];

      final timeTagAttachment = line.attachments.timetag;
      if (timeTagAttachment != null && timeTagAttachment.tags.isNotEmpty) {
        final sortedTags = List<TimeTag>.from(timeTagAttachment.tags)
          ..sort((a, b) => a.index.compareTo(b.index));

        var lastEnd = 0;
        for (int i = 0; i < sortedTags.length; i++) {
          final tag = sortedTags[i];
          if (tag.index > lastEnd && tag.index <= line.content.length) {
            final text = line.content.substring(lastEnd, tag.index);
            if (text.isNotEmpty) {
              final wordStart =
                  Duration(milliseconds: (line.position * 1000).toInt());
              final wordEnd = i < sortedTags.length - 1
                  ? Duration(
                      milliseconds:
                          ((line.position + sortedTags[i + 1].time) * 1000)
                              .toInt())
                  : (line.end != null
                      ? Duration(milliseconds: (line.end! * 1000).toInt())
                      : null);
              words.add(flutter_lyric.LyricWord(
                text: text,
                start: wordStart,
                end: wordEnd,
              ));
            }
          }
          final charText =
              tag.index < line.content.length ? line.content[tag.index] : '';
          if (charText.isNotEmpty) {
            final wordStart = Duration(
                milliseconds: ((line.position + tag.time) * 1000).toInt());
            final wordEnd = i < sortedTags.length - 1
                ? Duration(
                    milliseconds:
                        ((line.position + sortedTags[i + 1].time) * 1000)
                            .toInt())
                : (line.end != null
                    ? Duration(milliseconds: (line.end! * 1000).toInt())
                    : null);
            words.add(flutter_lyric.LyricWord(
              text: charText,
              start: wordStart,
              end: wordEnd,
            ));
          }
          lastEnd = tag.index + 1;
        }

        if (lastEnd < line.content.length) {
          final remainingText = line.content.substring(lastEnd);
          if (remainingText.isNotEmpty) {
            words.add(flutter_lyric.LyricWord(
              text: remainingText,
              start: Duration(milliseconds: (line.position * 1000).toInt()),
              end: line.end != null
                  ? Duration(milliseconds: (line.end! * 1000).toInt())
                  : null,
            ));
          }
        }
      }

      final translation = line.attachments.translation();

      lyricLines.add(flutter_lyric.LyricLine(
        start: Duration(milliseconds: (line.position * 1000).toInt()),
        end: line.end != null
            ? Duration(milliseconds: (line.end! * 1000).toInt())
            : null,
        text: line.content,
        words: words.isNotEmpty ? words : null,
        translation: translation,
      ));
    }

    return flutter_lyric.LyricModel(tags: idTagsMap, lines: lyricLines);
  }

  static List<double> _resolveTimeTag(String timeTagStr) {
    final parts = timeTagStr.split(':');
    if (parts.length < 2) return [];

    final minutes = int.tryParse(parts[0]) ?? 0;
    final seconds = double.tryParse(parts[1]) ?? 0;

    return [minutes * 60.0 + seconds];
  }
}

class IDTagKey {
  final String rawValue;

  const IDTagKey(this.rawValue);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IDTagKey &&
          runtimeType == other.runtimeType &&
          rawValue == other.rawValue;

  @override
  int get hashCode => rawValue.hashCode;

  @override
  String toString() => rawValue;
}
