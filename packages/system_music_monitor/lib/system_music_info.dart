class SystemMusicInfo {
  final String title;
  final String artist;
  final String album;
  final int? duration;
  final String? artworkUrl;

  SystemMusicInfo({
    required this.title,
    required this.artist,
    required this.album,
    this.duration,
    this.artworkUrl,
  });

  @override
  String toString() {
    return 'SystemMusicInfo(title: $title, artist: $artist, album: $album)';
  }

  factory SystemMusicInfo.fromMap(Map<dynamic, dynamic> map) {
    return SystemMusicInfo(
      title: map['title'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      album: map['album'] as String? ?? '',
      duration: map['duration'] is double ? (map['duration'] as double).toInt() : map['duration'] as int?,
      artworkUrl: map['artworkUrl'] as String?,
    );
  }
}
