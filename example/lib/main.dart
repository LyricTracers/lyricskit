import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lyricskit/lyricskit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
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
    return MaterialApp(
      title: 'LyricsKit Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const LyricsSearchPage(),
    );
  }
}

class LyricsSearchPage extends HookConsumerWidget {
  const LyricsSearchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titleController = useTextEditingController();
    final artistController = useTextEditingController();
    final lyricsAsync = useState<AsyncValue<List<Lyrics>>>(const AsyncData([]));
    final selectedIndex = useState<int>(0);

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
            _SearchForm(
              titleController: titleController,
              artistController: artistController,
              onSearch: search,
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _LyricsContent(
                lyricsAsync: lyricsAsync.value,
                selectedIndex: selectedIndex,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchForm extends StatelessWidget {
  final TextEditingController titleController;
  final TextEditingController artistController;
  final VoidCallback onSearch;

  const _SearchForm({
    required this.titleController,
    required this.artistController,
    required this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: '歌曲标题',
                hintText: '输入歌曲标题',
                prefixIcon: Icon(Icons.music_note),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: artistController,
              decoration: const InputDecoration(
                labelText: '艺术家',
                hintText: '输入艺术家名称',
                prefixIcon: Icon(Icons.person),
                border: OutlineInputBorder(),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => onSearch(),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onSearch,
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

  const _LyricsContent({
    required this.lyricsAsync,
    required this.selectedIndex,
  });

  @override
  Widget build(BuildContext context) {
    return lyricsAsync.when(
      data: (lyrics) {
        if (lyrics.isEmpty) {
          return const _EmptyState();
        }
        return _LyricsListView(lyrics: lyrics, selectedIndex: selectedIndex);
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

  const _LyricsListView({required this.lyrics, required this.selectedIndex});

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
                  ),
                ),
              ],
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: _LyricsView(lyrics: lyrics[selectedIndex.value]),
        ),
      ],
    );
  }
}

class _SongList extends StatelessWidget {
  final List<Lyrics> lyrics;
  final ValueNotifier<int> selectedIndex;

  const _SongList({required this.lyrics, required this.selectedIndex});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: lyrics.length,
      itemBuilder: (context, index) {
        final lyricsItem = lyrics[index];
        final isSelected = index == selectedIndex.value;
        return ListTile(
          title: Text(
            lyricsItem.idTags[IDTagKey('title')] ?? '未知歌曲',
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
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
          onTap: () => selectedIndex.value = index,
        );
      },
    );
  }
}

class _LyricsView extends StatelessWidget {
  final Lyrics lyrics;

  const _LyricsView({required this.lyrics});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _LyricsHeader(lyrics: lyrics),
          const Divider(height: 1),
          Expanded(child: _LyricsContentList(lyrics: lyrics)),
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

class _LyricsContentList extends StatelessWidget {
  final Lyrics lyrics;

  const _LyricsContentList({required this.lyrics});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      itemCount: lyrics.length,
      itemBuilder: (context, index) {
        final line = lyrics.lines[index];
        final translation = line.attachments.translation();

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 80,
                child: Text(
                  line.timeTag,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(line.content, style: const TextStyle(fontSize: 16)),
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
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
