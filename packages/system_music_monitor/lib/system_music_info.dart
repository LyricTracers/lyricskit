class SystemMusicInfo {
  final String title;
  final String artist;
  final String album;
  final double duration;
  final double elapsedTime;
  final bool isPlaying;
  final String? artworkUrl;
  final String bundleIdentifier;
  final String applicationName;

  SystemMusicInfo({
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.elapsedTime,
    required this.isPlaying,
    this.artworkUrl,
    this.bundleIdentifier = '',
    this.applicationName = '',
  });

  @override
  String toString() {
    return 'SystemMusicInfo(title: $title, artist: $artist, album: $album, isPlaying: $isPlaying, duration: $duration, elapsedTime: $elapsedTime)';
  }

  factory SystemMusicInfo.fromMap(Map<String, dynamic> map) {
    return SystemMusicInfo(
      title: map['title'] as String? ?? '',
      artist: map['artist'] as String? ?? '',
      album: map['album'] as String? ?? '',
      duration: ((map['duration'] as num?)?.toDouble() ?? 0) / 1000,
      elapsedTime: ((map['elapsedTime'] as num?)?.toDouble() ?? 0) / 1000,
      isPlaying: map['isPlaying'] as bool? ?? false,
      artworkUrl: map['artworkUrl'] as String?,
      bundleIdentifier: map['bundleIdentifier'] as String? ?? '',
      applicationName: map['applicationName'] as String? ?? '',
    );
  }
}
