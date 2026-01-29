import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lyricskit/lyricskit.dart';
import 'package:system_music_monitor/system_music_monitor.dart';
import 'package:tray_manager/tray_manager.dart';
import 'package:window_manager/window_manager.dart';
import 'sync_enabled_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Rhttp.init();
  await windowManager.ensureInitialized();

  final httpClient = HttpClientWrapper(
    retryInterceptor: RetryInterceptor(
      maxRetries: 3,
      delay: (attempt) => Duration(milliseconds: 500 * (attempt + 1)),
      beforeRetry: (attempt, request, response, exception) async {
        return request;
      },
    ),
  );

  final windowOptions = const WindowOptions(
    minimumSize: Size(800, 800),
    size: Size(1024, 800),
    center: true,
    backgroundColor: Colors.transparent,
    skipTaskbar: true,
    titleBarStyle: TitleBarStyle.hidden,
    windowButtonVisibility: true,
  );

  await windowManager.waitUntilReadyToShow(windowOptions, () async {
    await windowManager.setPreventClose(true);
  });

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
    return MaterialApp(
      title: 'LyricsKit Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: LyricsSearchPage(),
    );
  }
}

class LyricsSearchPage extends HookConsumerWidget
    implements TrayListener, WindowListener {
  LyricsSearchPage({super.key});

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
    final trayTitle = useState<String>('LyricsKit');
    final titleScrollTimer = useState<Timer?>(null);
    final titleScrollIndex = useState<int>(0);
    final currentLineIndex = useState<int?>(null);

    useEffect(() {
      final musicInfo = systemMusicAsync.data;
      if (syncEnabled &&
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
          ref
              .read(combinedSearchProvider(request).future)
              .then((lyrics) {
                if (lyrics.isNotEmpty) {
                  syncedLyrics.value = lyrics[0];
                  lyricsAsync.value = AsyncData(lyrics);
                  selectedIndex.value = 0;
                } else {
                  lyricsAsync.value = const AsyncData([]);
                }
              })
              .catchError((error, stack) {
                lyricsAsync.value = AsyncError(error, stack);
              });
        }
      }
      // print("musicInfo: $musicInfo");
      if (syncEnabled && musicInfo != null && syncedLyrics.value != null) {
        final lineIndex = syncedLyrics.value!.lineIndexAt(
          musicInfo.elapsedTime,
        );
        currentLineIndex.value = lineIndex;
        // print('Line index: $lineIndex');
        if (lineIndex != null &&
            lineIndex >= 0 &&
            lineIndex < syncedLyrics.value!.lines.length) {
          final currentLine = syncedLyrics.value!.lines[lineIndex];
          // print('Current line: ${currentLine.content}');
          trayTitle.value = currentLine.content;
        } else {
          // print('No valid line, showing LyricsKit');
          trayTitle.value = 'LyricsKit';
        }
      } else {
        currentLineIndex.value = null;
        // print('Sync disabled or no lyrics/music info, showing LyricsKit');
        trayTitle.value = 'LyricsKit';
      }

      return null;
    }, [syncEnabled, systemMusicAsync.data, syncedLyrics.value]);

    useEffect(() {
      void updateTrayTitle(String title) {
        final trimmedTitle = title.trim();
        if (trimmedTitle.isEmpty) {
          return;
        }

        if (title.length > 20) {
          titleScrollTimer.value?.cancel();
          titleScrollIndex.value = 0;
          titleScrollTimer.value = Timer.periodic(
            const Duration(milliseconds: 500),
            (timer) {
              final currentTitle = trayTitle.value;
              final displayLength = 20;
              final startIndex = titleScrollIndex.value % currentTitle.length;
              var displayTitle = '';

              if (startIndex + displayLength <= currentTitle.length) {
                displayTitle = currentTitle.substring(
                  startIndex,
                  startIndex + displayLength,
                );
              } else {
                final firstPart = currentTitle.substring(startIndex);
                final secondPart = currentTitle.substring(
                  0,
                  startIndex + displayLength - currentTitle.length,
                );
                displayTitle = '$firstPart$secondPart';
              }

              if (displayTitle.trim().isNotEmpty) {
                trayManager.setTitle(displayTitle);
              }
              titleScrollIndex.value++;
            },
          );
        } else {
          titleScrollTimer.value?.cancel();
          titleScrollIndex.value = 0;
          trayManager.setTitle(title);
        }
      }

      updateTrayTitle(trayTitle.value);

      return () {
        titleScrollTimer.value?.cancel();
      };
    }, [trayTitle.value]);

    useEffect(() {
      _initTray();
      windowManager.addListener(this);
      return () {
        trayManager.removeListener(this);
        windowManager.removeListener(this);
      };
    }, []);

    final search = useCallback(() async {
      final title = titleController.text.trim();
      final artist = artistController.text.trim();

      if (title.isEmpty && artist.isEmpty) return;

      final request = LyricsSearchRequest(
        searchTerm: SearchTerm.info(title: title, artist: artist),
      );

      lyricsAsync.value = const AsyncLoading();
      selectedIndex.value = 0;

      try {
        final lyrics = await ref.read(combinedSearchProvider(request).future);
        lyricsAsync.value = AsyncData(lyrics);
      } catch (e, stack) {
        lyricsAsync.value = AsyncError(e, stack);
      }
    }, [titleController, artistController, ref]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('LyricsKit Demo'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ProviderSelector(),
            const SizedBox(height: 16),
            _SearchForm(
              titleController: titleController,
              artistController: artistController,
              onSearch: search,
              syncEnabled: syncEnabled,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _LyricsContent(
                lyricsAsync: lyricsAsync.value,
                selectedIndex: selectedIndex,
                showInlineTimeTag: showInlineTimeTag,
                onLyricsSelected: (lyrics) {
                  if (syncEnabled) {
                    syncedLyrics.value = lyrics;
                  }
                },
                currentLineIndex: currentLineIndex,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Menu _buildMenu(String hideTaskBarLabel) {
    return Menu(
      items: [
        MenuItem(
          key: 'show_window',
          label: '显示窗口',
          onClick: (menuItem) {
            windowManager.show();
            windowManager.focus();
          },
        ),
        MenuItem(
          key: 'hide_taskbar',
          label: hideTaskBarLabel,
          onClick: (menuItem) async {
            if (await windowManager.isSkipTaskbar()) {
              windowManager.setSkipTaskbar(false);
              hideTaskBarLabel = '隐藏任务栏';
            } else {
              windowManager.setSkipTaskbar(true);
              hideTaskBarLabel = '显示任务栏';
            }
            await _updateMenu();
          },
        ),
        MenuItem(
          key: 'minimize_window',
          label: '最小化窗口',
          onClick: (menuItem) {
            windowManager.minimize();
          },
        ),
        MenuItem.separator(),
        MenuItem(
          key: 'quit',
          label: '退出',
          onClick: (menuItem) {
            windowManager.destroy();
          },
        ),
      ],
    );
  }

  Future<void> _initTray() async {
    trayManager.addListener(this);
    await trayManager.removeIcon();
    // await trayManager.setIcon('assets/tray_icon.png');
    await trayManager.setToolTip('LyricsKit Demo');
    await trayManager.setTitle('LyricsKit');
    await _updateMenu();
  }

  Future<void> _updateMenu() async {
    final isSkipTaskbar = await windowManager.isSkipTaskbar();
    final menu = _buildMenu(isSkipTaskbar ? '显示任务栏' : '隐藏任务栏');
    await trayManager.setContextMenu(menu);
  }

  @override
  void onTrayIconMouseDown() {
    // TODO: implement onTrayIconMouseDown
    print("onTrayIconMouseDown");
    trayManager.popUpContextMenu();
  }

  @override
  void onTrayIconMouseUp() {
    // TODO: implement onTrayIconMouseUp
  }

  @override
  void onTrayIconRightMouseDown() {
    // TODO: implement onTrayIconRightMouseDown
  }

  @override
  void onTrayIconRightMouseUp() {
    // TODO: implement onTrayIconRightMouseUp
  }

  @override
  void onTrayMenuItemClick(MenuItem menuItem) {
    // TODO: implement onTrayMenuItemClick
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
                        child: Icon(Icons.sync, color: Colors.blue),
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
                        child: Icon(Icons.sync, color: Colors.blue),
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

class _ProviderSelector extends ConsumerWidget {
  const _ProviderSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final providerSelection = ref.watch(
      lyricsProviderSelectionProvider.notifier,
    );
    final selectedProviders = ref.watch(lyricsProviderSelectionProvider);
    final syncEnabled = ref.watch(syncEnabledProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('选择歌词来源', style: Theme.of(context).textTheme.titleMedium),
                Row(
                  children: [
                    TextButton(
                      onPressed: providerSelection.selectAll,
                      child: const Text('全选'),
                    ),
                    TextButton(
                      onPressed: providerSelection.clearAll,
                      child: const Text('清空'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('自动同步播放信息'),
              subtitle: const Text('开启后将自动填充歌曲名和歌手'),
              value: syncEnabled,
              onChanged: (value) {
                ref.read(syncEnabledProvider.notifier).toggle(value);
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: LyricsProviderType.values.map((provider) {
                final isSelected = selectedProviders.contains(provider);
                return FilterChip(
                  label: Text(provider.displayName),
                  selected: isSelected,
                  onSelected: (_) => providerSelection.toggleProvider(provider),
                  selectedColor: Theme.of(context).colorScheme.primary,
                  checkmarkColor: Colors.white,
                );
              }).toList(),
            ),
            if (selectedProviders.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8.0),
                child: Text(
                  '未选择任何来源，将使用所有来源',
                  style: TextStyle(color: Colors.grey[600], fontSize: 12),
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
  final Function(Lyrics)? onLyricsSelected;
  final ValueNotifier<int?> currentLineIndex;

  const _LyricsContent({
    required this.lyricsAsync,
    required this.selectedIndex,
    required this.showInlineTimeTag,
    this.onLyricsSelected,
    required this.currentLineIndex,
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
          onLyricsSelected: onLyricsSelected,
          currentLineIndex: currentLineIndex,
        );
      },
      loading: () => const _LoadingState(),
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

class _LoadingState extends StatelessWidget {
  const _LoadingState();

  @override
  Widget build(BuildContext context) {
    return const Center(child: CircularProgressIndicator());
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
  final Function(Lyrics)? onLyricsSelected;
  final ValueNotifier<int?> currentLineIndex;

  const _LyricsListView({
    required this.lyrics,
    required this.selectedIndex,
    required this.showInlineTimeTag,
    this.onLyricsSelected,
    required this.currentLineIndex,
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
                    onLyricsSelected: onLyricsSelected,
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
            currentLineIndex: currentLineIndex,
          ),
        ),
      ],
    );
  }
}

class _SongList extends StatelessWidget {
  final List<Lyrics> lyrics;
  final ValueNotifier<int> selectedIndex;
  final Function(Lyrics)? onLyricsSelected;

  const _SongList({
    required this.lyrics,
    required this.selectedIndex,
    this.onLyricsSelected,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: lyrics.length,
      itemBuilder: (context, index) {
        final lyricsItem = lyrics[index];
        final isSelected = index == selectedIndex.value;
        return Container(
          color: isSelected
              ? Theme.of(context).colorScheme.primary.withOpacity(0.12)
              : Colors.transparent,
          child: ListTile(
            title: Text(
              lyricsItem.idTags[IDTagKey('title')] ?? '未知歌曲',
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : null,
              ),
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
            selected: isSelected,
            onTap: () {
              selectedIndex.value = index;
              onLyricsSelected?.call(lyricsItem);
            },
          ),
        );
      },
    );
  }
}

class _LyricsView extends StatelessWidget {
  final Lyrics lyrics;
  final ValueNotifier<bool> showInlineTimeTag;
  final ValueNotifier<int?> currentLineIndex;

  const _LyricsView({
    required this.lyrics,
    required this.showInlineTimeTag,
    required this.currentLineIndex,
  });

  @override
  Widget build(BuildContext context) {
    final hasInlineTimeTag = lyrics.lines.any(
      (line) => line.attachments.timetag != null,
    );

    if (hasInlineTimeTag) {
      final linesWithTimetag = lyrics.lines
          .where((line) => line.attachments.timetag != null)
          .length;
    }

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
    if (widget.currentLineIndex != null &&
        widget.currentLineIndex != oldWidget.currentLineIndex) {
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
              ? Theme.of(context).colorScheme.primary.withOpacity(0.15)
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
