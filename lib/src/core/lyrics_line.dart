import 'lyrics_line_attachment.dart';

class LyricsLine {
  final String content;
  final double position;
  final double? end;
  final Attachments attachments;

  dynamic _lyrics;
  int? _index;

  LyricsLine({
    required this.content,
    required this.position,
    this.end,
    this.attachments = const Attachments(),
  });

  factory LyricsLine.fromJson(Map<String, dynamic> json) {
    final attachmentsData = json['attachments'] as Map<String, dynamic>?;
    final attachments = attachmentsData != null
        ? Attachments.fromJson(attachmentsData)
        : const Attachments();

    return LyricsLine(
      content: json['content'] as String? ?? '',
      position: (json['position'] as num?)?.toDouble() ?? 0.0,
      end: (json['end'] as num?)?.toDouble(),
      attachments: attachments,
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'content': content,
      'position': position,
      'attachments': attachments.toJson(),
    };
    if (end != null) {
      json['end'] = end as dynamic;
    }
    return json;
  }

  String get timeTag {
    final min = position ~/ 60;
    final sec = position - (min * 60);
    return '${min.toString().padLeft(2, '0')}:${sec.toStringAsFixed(3).padLeft(7, '0')}';
  }

  dynamic get lyrics => _lyrics;
  int? get index => _index;

  set lyrics(dynamic value) => _lyrics = value;
  set index(int? value) => _index = value;

  LyricsLine? previousLine() {
    if (_lyrics == null || _index == null) return null;
    final resultIndex = _index! - 1;
    if (resultIndex < 0 || resultIndex >= _lyrics!.lines.length) {
      return null;
    }
    return _lyrics!.lines[resultIndex];
  }

  LyricsLine? nextLine() {
    if (_lyrics == null || _index == null) return null;
    final resultIndex = _index! + 1;
    if (resultIndex < 0 || resultIndex >= _lyrics!.lines.length) {
      return null;
    }
    return _lyrics!.lines[resultIndex];
  }

  String toLrcString() {
    if (content.isEmpty) {
      return '';
    }
    final buffer = StringBuffer('[$timeTag]$content');

    final translation = attachments.translation();
    if (translation != null && translation.isNotEmpty) {
      buffer.writeln();
      buffer.write('[$timeTag]$translation');
    }

    return buffer.toString();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LyricsLine &&
          runtimeType == other.runtimeType &&
          position == other.position &&
          end == other.end &&
          content == other.content &&
          attachments == other.attachments;

  @override
  int get hashCode => position.hashCode ^ content.hashCode ^ end.hashCode;

  @override
  String toString() => 'LyricsLine(content: $content, position: $position)';
}
