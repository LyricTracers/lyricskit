import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lyricskit/lyricskit.dart';
import 'package:system_music_monitor/system_music_monitor.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:system_music_monitor/system_music_info.dart';
import 'sync_enabled_provider.dart';
import 'settings_page.dart';
import 'tray_font_provider.dart';
import 'lyrics_preferences_manager.dart';
import 'theme_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await windowManager.ensureInitialized();
  // final windowOptions = const WindowOptions(
  //   minimumSize: Size(800, 600),
  //   size: Size(800, 600),
  //   center: true,
  //   backgroundColor: Color.fromARGB(255, 249, 247, 244),
  //   skipTaskbar: true,
  //   titleBarStyle: TitleBarStyle.hidden,
  //   windowButtonVisibility: true,
  // );

  await windowManager.waitUntilReadyToShow(null, () async {
    await windowManager.setPreventClose(true);
  });

  await Rhttp.init();

  final httpClient = HttpClientWrapper(
    retryInterceptor: RetryInterceptor(
      maxRetries: 3,
      delay: (attempt) => Duration(milliseconds: 500 * (attempt + 1)),
      beforeRetry: (attempt, request, response, exception) async {
        return request;
      },
    ),
  );

  runApp(
    ProviderScope(
      overrides: [httpClientProvider.overrideWithValue(httpClient)],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (context, state) => LyricsSearchPage()),
        GoRoute(
          path: '/settings',
          builder: (context, state) => const SettingsPage(),
        ),
      ],
    );

    return MaterialApp.router(
      title: 'LyricsKit',
      theme: lyricAppTheme,
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}

class LyricsSearchPage extends HookConsumerWidget
    implements WindowListener, MusicPlayerListener {
  const LyricsSearchPage({super.key});

  void _handleMusicSync(
    AsyncSnapshot<SystemMusicInfo>? systemMusicAsync,
    ValueNotifier<String?> lastSyncedMediaItemId,
    TextEditingController titleController,
    TextEditingController artistController,
    ValueNotifier<Lyrics?> syncedLyrics,
    ValueNotifier<AsyncValue<List<Lyrics>>> lyricsAsync,
    ValueNotifier<int> selectedIndex,
    ValueNotifier<String?> defaultCacheKey,
    WidgetRef ref,
  ) {
    final musicInfo = systemMusicAsync?.data;
    ref.read(syncEnabledProvider).whenData((enabled) {
      if (enabled &&
          musicInfo != null &&
          musicInfo.title.isNotEmpty &&
          musicInfo.title != lastSyncedMediaItemId.value) {
        titleController.text = musicInfo.title;
        artistController.text = musicInfo.artist;
        lastSyncedMediaItemId.value = musicInfo.title;
        syncedLyrics.value = null;

        final title = musicInfo.title.trim();
        final artist = musicInfo.artist.trim();
        if (title.isNotEmpty) {
          final request = LyricsSearchRequest(
            searchTerm: SearchTerm.info(title: title, artist: artist),
          );
          lyricsAsync.value = const AsyncLoading();

          _loadLyrics(
            title,
            artist,
            request,
            ref,
            lyricsAsync,
            selectedIndex,
            syncedLyrics,
            defaultCacheKey,
          ).catchError((error, stack) {
            lyricsAsync.value = AsyncError(error, stack);
          });
        }
      }
    });
  }

  void _updateMarqueeLabel(
    AsyncSnapshot<SystemMusicInfo>? systemMusicAsync,
    ValueNotifier<Lyrics?> syncedLyrics,
    ValueNotifier<int?> currentLineIndex,
    ValueNotifier<String> marqueeLabel,
    TextEditingController titleController,
  ) {
    final musicInfo = systemMusicAsync?.data;
    String title = "";

    if (musicInfo != null && syncedLyrics.value != null) {
      final lineIndex = syncedLyrics.value!.lineIndexAt(musicInfo.elapsedTime);
      currentLineIndex.value = lineIndex;
      if (lineIndex != null &&
          lineIndex >= 0 &&
          lineIndex < syncedLyrics.value!.lines.length) {
        final currentLine = syncedLyrics.value!.lines[lineIndex];
        title = currentLine.content;
      } else {
        title = musicInfo.title;
      }
    } else {
      currentLineIndex.value = null;
    }
    if (title.isEmpty) {
      if (marqueeLabel.value.isNotEmpty) {
        title = marqueeLabel.value;
      } else {
        title =
            musicInfo?.title ??
            (titleController.text.trim().isNotEmpty
                ? titleController.text.trim()
                : 'LyricsKit');
      }
    }

    if (title != marqueeLabel.value) {
      marqueeLabel.value = title;
      trayManager.setMarqueeLabel(title);
    }
  }

  void _updateTrayMusicPlayerInfo(
    AsyncSnapshot<SystemMusicInfo>? systemMusicAsync,
  ) async {
    final isPopoverShown = await trayManager.getIsPopoverShown();
    if (!isPopoverShown) {
      return;
    }

    final musicInfo = systemMusicAsync?.data;
    if (musicInfo != null) {
      trayManager.updateMusicPlayerInfo(musicInfo.title, musicInfo.artist);
      trayManager.updateMusicPlayerProgress(
        musicInfo.elapsedTime,
        musicInfo.duration,
      );
      trayManager.updateMusicPlayerPlayState(musicInfo.isPlaying);
      if (musicInfo.artworkUrl != null && musicInfo.artworkUrl!.isNotEmpty) {
        final base64Data = musicInfo.artworkUrl!.split(',')[1];
        trayManager.updateMusicPlayerArtwork(base64Data);
      }
    }
  }

  Future<void> _loadLyrics(
    String title,
    String artist,
    LyricsSearchRequest request,
    WidgetRef ref,
    ValueNotifier<AsyncValue<List<Lyrics>>> lyricsAsync,
    ValueNotifier<int> selectedIndex,
    ValueNotifier<Lyrics?> syncedLyrics,
    ValueNotifier<String?> defaultCacheKey,
  ) async {
    if (!CacheManager.instance.isInitialized) {
      await CacheManager.instance.init();
    }
    final prefsManager = LyricsPreferencesManager();
    final savedCacheKey = await prefsManager.getCacheKey(title, artist);
    defaultCacheKey.value = savedCacheKey;

    final allCachedLyrics = <Lyrics>[];

    if (savedCacheKey != null) {
      final cachedData = await CacheManager.instance.cache.get(
        savedCacheKey,
        group: request.searchTerm.toString(),
      );
      if (cachedData != null) {
        try {
          final groupData = await CacheManager.instance.cache
              .getGroupDataByCacheKey(savedCacheKey);
          for (final entry in groupData.entries) {
            try {
              final l = Lyrics.fromJson(entry.value);
              allCachedLyrics.add(l);
            } catch (e) {}
          }
        } catch (e) {
          await prefsManager.deleteCacheKey(title, artist);
          defaultCacheKey.value = null;
        }
      }
    }
    try {
      final lyrics = await ref
          .read(combinedSearchProvider(request).future)
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw TimeoutException('网络请求超时，请检查网络连接');
            },
          );

      final mergedLyrics = <Lyrics>[...lyrics];
      final cacheKeys = mergedLyrics.map((l) => l.cacheKey).toSet();
      for (final cachedLyric in allCachedLyrics) {
        if (!cacheKeys.contains(cachedLyric.cacheKey)) {
          mergedLyrics.add(cachedLyric);
        }
      }

      final sortedLyrics = LyricsSorter.sortByMatchScore(mergedLyrics, request);
      lyricsAsync.value = AsyncData(sortedLyrics);
      if (sortedLyrics.isNotEmpty) {
        var savedIndex = 0;
        if (savedCacheKey != null) {
          for (var i = 0; i < sortedLyrics.length; i++) {
            if (sortedLyrics[i].cacheKey == savedCacheKey) {
              savedIndex = i;
              break;
            }
          }
        }
        selectedIndex.value = savedIndex;
        syncedLyrics.value = sortedLyrics[savedIndex];

        if (savedCacheKey == null && sortedLyrics[0].cacheKey.isNotEmpty) {
          prefsManager.saveCacheKey(title, artist, sortedLyrics[0].cacheKey);
          defaultCacheKey.value = sortedLyrics[0].cacheKey;
        }
      } else {
        lyricsAsync.value = const AsyncData([]);
      }
    } on TimeoutException catch (e, stack) {
      lyricsAsync.value = AsyncError(e, stack);
    } catch (e, stack) {
      lyricsAsync.value = AsyncError(e, stack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titleController = useTextEditingController();
    final artistController = useTextEditingController();
    final lyricsAsync = useState<AsyncValue<List<Lyrics>>>(const AsyncData([]));
    final selectedIndex = useState<int>(0);
    final showInlineTimeTag = useState<bool>(false);
    final syncEnabled = ref.watch(syncEnabledProvider);
    final systemMusicStream = SystemMusicMonitor.musicStream;
    final systemMusicAsync = useStream(systemMusicStream);
    final lastSyncedMediaItemId = useState<String?>(null);
    final syncedLyrics = useState<Lyrics?>(null);
    final currentLineIndex = useState<int?>(null);
    final defaultCacheKey = useState<String?>(null);
    final marqueeLabel = useState<String>('LyricsKit');
    final isTrayInitialized = useState<bool>(false);

    useEffect(() {
      trayManager.addListener(this);
      windowManager.addListener(this);
      _initTray(ref).then((_) {
        isTrayInitialized.value = true;
      });
      return () {
        trayManager.removeListener(this);
        windowManager.removeListener(this);
      };
    }, []);

    ref.listen(trayFontSizeProvider, (_, fontSize) async {
      if (fontSize.value != null) {
        await trayManager.setFontSize(fontSize.value!);
      }
    });

    useEffect(() {
      _handleMusicSync(
        systemMusicAsync,
        lastSyncedMediaItemId,
        titleController,
        artistController,
        syncedLyrics,
        lyricsAsync,
        selectedIndex,
        defaultCacheKey,
        ref,
      );
      return null;
    }, [syncEnabled, systemMusicAsync.data?.title]);

    useEffect(() {
      if (isTrayInitialized.value) {
        _updateMarqueeLabel(
          systemMusicAsync,
          syncedLyrics,
          currentLineIndex,
          marqueeLabel,
          titleController,
        );
      }
      return null;
    }, [systemMusicAsync.data, syncedLyrics.value, isTrayInitialized.value]);

    useEffect(() {
      if (isTrayInitialized.value) {
        _updateTrayMusicPlayerInfo(systemMusicAsync);
      }
      return null;
    }, [systemMusicAsync.data, isTrayInitialized.value]);

    final search = useCallback(() async {
      final title = titleController.text.trim();
      final artist = artistController.text.trim();

      if (title.isEmpty && artist.isEmpty) return;

      final request = LyricsSearchRequest(
        searchTerm: SearchTerm.info(title: title, artist: artist),
      );

      lyricsAsync.value = const AsyncLoading();
      selectedIndex.value = 0;
      defaultCacheKey.value = null;

      await _loadLyrics(
        title,
        artist,
        request,
        ref,
        lyricsAsync,
        selectedIndex,
        syncedLyrics,
        defaultCacheKey,
      );
    }, [titleController, artistController]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LyricsKit'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SearchForm(
              titleController: titleController,
              artistController: artistController,
              onSearch: search,
              syncEnabled: syncEnabled.value ?? true,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _LyricsContent(
                lyricsAsync: lyricsAsync.value,
                selectedIndex: selectedIndex,
                showInlineTimeTag: showInlineTimeTag,
                currentLineIndex: currentLineIndex,
                defaultCacheKey: defaultCacheKey,
                title: titleController.text.trim(),
                artist: artistController.text.trim(),
                onSetDefault: (lyricsItem) {
                  syncedLyrics.value = lyricsItem;
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _initTray(WidgetRef ref) async {
    await trayManager.removeIcon();
    final trayFontSizeAsync = await ref.read(trayFontSizeProvider.future);
    final trayFontSize = trayFontSizeAsync;
    await trayManager.setFontSize(trayFontSize);
    await trayManager.setMarqueeLabel("LyricsKit");
    await trayManager.setMusicPlayerPopover();
  }

  @override
  void onTrayIconMouseDown() {
    trayManager.popUpMusicPlayerPopover();
  }

  @override
  void onTrayIconMouseUp() {}

  @override
  void onTrayIconRightMouseDown() {}

  @override
  void onTrayIconRightMouseUp() {}

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {}

  @override
  void onMusicPlayerPlayPause() {
    SystemMusicMonitor.playPause();
  }

  @override
  void onMusicPlayerPrevious() {
    SystemMusicMonitor.skipToPrevious();
  }

  @override
  void onMusicPlayerNext() {
    SystemMusicMonitor.skipToNext();
  }

  @override
  void onMusicPlayerFullscreen() {
    windowManager.show();
    windowManager.focus();
  }

  @override
  void onMusicPlayerQuit() {
    windowManager.destroy();
  }

  @override
  void onWindowClose() {
    windowManager.minimize();
  }

  @override
  void onWindowFocus() {}

  @override
  void onWindowBlur() {}

  @override
  void onWindowMaximize() {}

  @override
  void onWindowUnmaximize() {}

  @override
  void onWindowMinimize() {}

  @override
  void onWindowRestore() {}

  @override
  void onWindowResize() {}

  @override
  void onWindowResized() {}

  @override
  void onWindowMove() {}

  @override
  void onWindowMoved() {}

  @override
  void onWindowEnterFullScreen() {}

  @override
  void onWindowLeaveFullScreen() {}

  @override
  void onWindowDocked() {}

  @override
  void onWindowUndocked() {}

  @override
  void onWindowEvent(String eventName) {}
}

class _SearchForm extends StatefulWidget {
  final TextEditingController titleController;
  final TextEditingController artistController;
  final VoidCallback onSearch;
  final bool syncEnabled;

  const _SearchForm({
    required this.titleController,
    required this.artistController,
    required this.onSearch,
    required this.syncEnabled,
  });

  @override
  State<_SearchForm> createState() => _SearchFormState();
}

class _SearchFormState extends State<_SearchForm> {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: widget.titleController,
              enabled: !widget.syncEnabled,
              decoration: InputDecoration(
                labelText: '歌曲标题',
                hintText: '输入歌曲标题',
                prefixIcon: const Icon(Icons.music_note),
                border: const OutlineInputBorder(),
                suffixIcon: widget.syncEnabled
                    ? const Tooltip(
                        message: '同步模式，自动获取当前播放歌曲',
                        child: Icon(Icons.sync),
                      )
                    : null,
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: widget.artistController,
              enabled: !widget.syncEnabled,
              decoration: InputDecoration(
                labelText: '艺术家',
                hintText: '输入艺术家名称',
                prefixIcon: const Icon(Icons.person),
                border: const OutlineInputBorder(),
                suffixIcon: widget.syncEnabled
                    ? const Tooltip(
                        message: '同步模式，自动获取当前播放歌曲',
                        child: Icon(Icons.sync),
                      )
                    : null,
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => widget.onSearch(),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: widget.onSearch,
              icon: const Icon(Icons.search),
              label: const Text('搜索歌词'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LyricsContent extends StatelessWidget {
  final AsyncValue<List<Lyrics>> lyricsAsync;
  final ValueNotifier<int> selectedIndex;
  final ValueNotifier<bool> showInlineTimeTag;
  final ValueNotifier<int?> currentLineIndex;
  final ValueNotifier<String?> defaultCacheKey;
  final String title;
  final String artist;
  final Function(Lyrics) onSetDefault;

  const _LyricsContent({
    required this.lyricsAsync,
    required this.selectedIndex,
    required this.showInlineTimeTag,
    required this.currentLineIndex,
    required this.defaultCacheKey,
    required this.title,
    required this.artist,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return lyricsAsync.when(
      data: (lyrics) {
        if (lyrics.isEmpty) {
          return const _EmptyState();
        }
        return _LyricsListView(
          lyrics: lyrics,
          selectedIndex: selectedIndex,
          showInlineTimeTag: showInlineTimeTag,
          currentLineIndex: currentLineIndex,
          defaultCacheKey: defaultCacheKey,
          title: title,
          artist: artist,
          onSetDefault: onSetDefault,
        );
      },
      loading: () => const Center(child: _AudioEqualizerLoader()),
      error: (error, stack) => _ErrorState(error: error),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.search_off, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text(
            '请输入歌曲信息并搜索',
            style: TextStyle(fontSize: 16, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

class _AudioEqualizerLoader extends HookWidget {
  const _AudioEqualizerLoader();

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).primaryColor.withValues(alpha: .3);

    final controller1 = useAnimationController(
      duration: const Duration(milliseconds: 400),
    );
    final controller2 = useAnimationController(
      duration: const Duration(milliseconds: 400),
    );
    final controller3 = useAnimationController(
      duration: const Duration(milliseconds: 400),
    );
    final controller4 = useAnimationController(
      duration: const Duration(milliseconds: 400),
    );
    final controller5 = useAnimationController(
      duration: const Duration(milliseconds: 400),
    );

    final animation1 = useMemoized(
      () => Tween<double>(
        begin: 0.2,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller1, curve: Curves.easeInOut)),
      [controller1],
    );
    final animation2 = useMemoized(
      () => Tween<double>(
        begin: 0.2,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller2, curve: Curves.easeInOut)),
      [controller2],
    );
    final animation3 = useMemoized(
      () => Tween<double>(
        begin: 0.2,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller3, curve: Curves.easeInOut)),
      [controller3],
    );
    final animation4 = useMemoized(
      () => Tween<double>(
        begin: 0.2,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller4, curve: Curves.easeInOut)),
      [controller4],
    );
    final animation5 = useMemoized(
      () => Tween<double>(
        begin: 0.2,
        end: 1.0,
      ).animate(CurvedAnimation(parent: controller5, curve: Curves.easeInOut)),
      [controller5],
    );

    useEffect(() {
      final timer1 = Timer(const Duration(milliseconds: 0), () {
        controller1.repeat(reverse: true);
      });
      final timer2 = Timer(const Duration(milliseconds: 50), () {
        controller2.repeat(reverse: true);
      });
      final timer3 = Timer(const Duration(milliseconds: 100), () {
        controller3.repeat(reverse: true);
      });
      final timer4 = Timer(const Duration(milliseconds: 50), () {
        controller4.repeat(reverse: true);
      });
      final timer5 = Timer(const Duration(milliseconds: 0), () {
        controller5.repeat(reverse: true);
      });
      return () {
        timer1.cancel();
        timer2.cancel();
        timer3.cancel();
        timer4.cancel();
        timer5.cancel();
      };
    }, []);

    return SizedBox(
      width: 5 * 8.0 + 4 * 12.0,
      height: 80.0,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _Bar(animation: animation1, color: color),
          _Bar(animation: animation2, color: color),
          _Bar(animation: animation3, color: color),
          _Bar(animation: animation4, color: color),
          _Bar(animation: animation5, color: color),
        ],
      ),
    );
  }
}

class _Bar extends HookWidget {
  const _Bar({required this.animation, required this.color});

  final Animation<double> animation;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final animatedValue = useAnimation(animation);

    return Transform(
      alignment: Alignment.bottomCenter,
      transform: Matrix4.identity()
        ..scaleByDouble(1.0, animatedValue, 1.0, 1.0),
      child: Container(
        width: 8.0,
        height: 80.0,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final Object error;

  const _ErrorState({required this.error});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          Text(
            '搜索出错: $error',
            style: const TextStyle(fontSize: 16, color: Colors.red),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _LyricsListView extends StatelessWidget {
  final List<Lyrics> lyrics;
  final ValueNotifier<int> selectedIndex;
  final ValueNotifier<bool> showInlineTimeTag;
  final ValueNotifier<int?> currentLineIndex;
  final ValueNotifier<String?> defaultCacheKey;
  final String title;
  final String artist;
  final Function(Lyrics) onSetDefault;

  const _LyricsListView({
    required this.lyrics,
    required this.selectedIndex,
    required this.showInlineTimeTag,
    required this.currentLineIndex,
    required this.defaultCacheKey,
    required this.title,
    required this.artist,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Text(
                    '歌曲列表',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _SongList(
                    lyrics: lyrics,
                    selectedIndex: selectedIndex,
                    defaultCacheKey: defaultCacheKey,
                    title: title,
                    artist: artist,
                    onSetDefault: onSetDefault,
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: _LyricsView(
            lyrics: lyrics[selectedIndex.value],
            showInlineTimeTag: showInlineTimeTag,
          ),
        ),
      ],
    );
  }
}

class _SongList extends StatelessWidget {
  final List<Lyrics> lyrics;
  final ValueNotifier<int> selectedIndex;
  final ValueNotifier<String?> defaultCacheKey;
  final String title;
  final String artist;
  final Function(Lyrics) onSetDefault;

  const _SongList({
    required this.lyrics,
    required this.selectedIndex,
    required this.defaultCacheKey,
    required this.title,
    required this.artist,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: lyrics.length,
      itemBuilder: (context, index) {
        final lyricsItem = lyrics[index];
        final isSelected = index == selectedIndex.value;
        final isDefault = lyricsItem.cacheKey == defaultCacheKey.value;
        return Container(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
              : Colors.transparent,
          child: ListTile(
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    lyricsItem.idTags[IDTagKey('title')] ?? '未知歌曲',
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isSelected
                          ? Theme.of(context).colorScheme.primary
                          : null,
                    ),
                  ),
                ),
                if (isDefault)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '默认',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onPrimary,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lyricsItem.idTags[IDTagKey('artist')] ?? '未知艺人',
                  style: TextStyle(color: Colors.grey[600]),
                ),
                Text(
                  lyricsItem.idTags[IDTagKey('source')] ?? '未知来源',
                  style: TextStyle(color: Colors.grey[500], fontSize: 12),
                ),
              ],
            ),
            trailing: IconButton(
              icon: Icon(
                isDefault ? Icons.star : Icons.star_border,
                color: isDefault ? Colors.amber : null,
              ),
              onPressed: () async {
                if (lyricsItem.cacheKey.isNotEmpty && !isDefault) {
                  final prefsManager = LyricsPreferencesManager();
                  await prefsManager.saveCacheKey(
                    title,
                    artist,
                    lyricsItem.cacheKey,
                  );
                  defaultCacheKey.value = lyricsItem.cacheKey;
                  onSetDefault(lyricsItem);
                  selectedIndex.value = index;
                }
              },
              tooltip: '设为默认',
            ),
            selected: isSelected,
            onTap: () {
              selectedIndex.value = index;
            },
          ),
        );
      },
    );
  }
}

class _LyricsView extends HookWidget {
  final Lyrics lyrics;
  final ValueNotifier<bool> showInlineTimeTag;

  const _LyricsView({required this.lyrics, required this.showInlineTimeTag});

  @override
  Widget build(BuildContext context) {
    final currentLineIndex = useState<int?>(null);
    final systemMusicStream = SystemMusicMonitor.musicStream;
    final systemMusicAsync = useStream(systemMusicStream);
    final musicInfo = systemMusicAsync.data;

    useEffect(() {
      if (musicInfo != null) {
        currentLineIndex.value = lyrics.lineIndexAt(musicInfo.elapsedTime);
      } else {
        currentLineIndex.value = null;
      }
      return null;
    }, [musicInfo, lyrics]);

    final hasInlineTimeTag = lyrics.lines.any(
      (line) => line.attachments.timetag != null,
    );

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LyricsHeader(lyrics: lyrics),
          if (hasInlineTimeTag)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  Switch(
                    value: showInlineTimeTag.value,
                    onChanged: (value) {
                      showInlineTimeTag.value = value;
                    },
                  ),
                  const SizedBox(width: 8),
                  const Text('显示逐字歌词'),
                ],
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: _LyricsContentList(
              lyrics: lyrics,
              showInlineTimeTag: showInlineTimeTag.value,
              currentLineIndex: currentLineIndex.value,
            ),
          ),
        ],
      ),
    );
  }
}

class _LyricsHeader extends StatelessWidget {
  final Lyrics lyrics;

  const _LyricsHeader({required this.lyrics});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lyrics.idTags[IDTagKey('title')] != null)
            Text(
              lyrics.idTags[IDTagKey('title')]!,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          if (lyrics.idTags[IDTagKey('artist')] != null)
            Text(
              lyrics.idTags[IDTagKey('artist')]!,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: Colors.grey[600]),
            ),
        ],
      ),
    );
  }
}

class _LyricsContentList extends StatefulWidget {
  final Lyrics lyrics;
  final bool showInlineTimeTag;
  final int? currentLineIndex;

  const _LyricsContentList({
    required this.lyrics,
    required this.showInlineTimeTag,
    this.currentLineIndex,
  });

  @override
  State<_LyricsContentList> createState() => _LyricsContentListState();
}

class _LyricsContentListState extends State<_LyricsContentList> {
  final ScrollController _scrollController = ScrollController();
  final Map<int, GlobalKey> _rowKeys = {};

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(_LyricsContentList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final lineIndexChanged =
        widget.currentLineIndex != oldWidget.currentLineIndex;
    final lyricsChanged = widget.lyrics.cacheKey != oldWidget.lyrics.cacheKey;

    if ((widget.currentLineIndex != null && lineIndexChanged) ||
        lyricsChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToCurrentLine();
      });
    }
  }

  void _scrollToCurrentLine() {
    if (widget.currentLineIndex != null) {
      final index = widget.currentLineIndex!;
      final key = _rowKeys[index];

      if (key != null && key.currentContext != null) {
        Scrollable.ensureVisible(
          key.currentContext!,
          alignment: 0.5,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
        );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      itemCount: widget.lyrics.length,
      itemBuilder: (context, index) {
        final line = widget.lyrics.lines[index];
        final translation = line.attachments.translation();
        final romaji = line.attachments.romaji;
        final timetag = line.attachments.timetag;
        final isCurrentLine = widget.currentLineIndex == index;

        _rowKeys.putIfAbsent(index, () => GlobalKey());

        return Container(
          key: _rowKeys[index],
          color: isCurrentLine
              ? Theme.of(context).colorScheme.primary.withValues(alpha: .15)
              : Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16.0,
              vertical: 4.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 80,
                  child: Text(
                    line.timeTag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isCurrentLine
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey[600],
                      fontFamily: 'monospace',
                      fontWeight: isCurrentLine
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.showInlineTimeTag &&
                          timetag != null &&
                          timetag.tags.isNotEmpty)
                        _InlineTimeTagContent(line: line, timetag: timetag)
                      else
                        Text(
                          line.content,
                          style: TextStyle(
                            fontSize: isCurrentLine ? 18 : 16,
                            fontWeight: isCurrentLine
                                ? FontWeight.bold
                                : FontWeight.normal,
                            color: isCurrentLine
                                ? Theme.of(context).colorScheme.primary
                                : null,
                          ),
                        ),
                      if (translation != null && translation.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Text(
                            translation,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      if (romaji != null && romaji.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2.0),
                          child: Text(
                            romaji,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.blue[600],
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _InlineTimeTagContent extends StatelessWidget {
  final LyricsLine line;
  final InlineTimeTag timetag;

  const _InlineTimeTagContent({required this.line, required this.timetag});

  @override
  Widget build(BuildContext context) {
    final text = line.content;
    final tags = timetag.tags;

    if (tags.isEmpty) {
      return Text(text, style: const TextStyle(fontSize: 16));
    }

    final textSpans = <TextSpan>[];
    var currentIndex = 0;

    for (final tag in tags) {
      if (tag.index > currentIndex) {
        textSpans.add(TextSpan(text: text.substring(currentIndex, tag.index)));
      }

      final char = tag.index < text.length
          ? text.substring(tag.index, tag.index + 1)
          : '';

      textSpans.add(
        TextSpan(
          text: char,
          style: TextStyle(
            fontSize: 16,
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      );

      currentIndex = tag.index + 1;
    }

    if (currentIndex < text.length) {
      textSpans.add(TextSpan(text: text.substring(currentIndex)));
    }

    return RichText(text: TextSpan(children: textSpans));
  }
}
