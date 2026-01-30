import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lyricskit/lyricskit.dart';
import 'package:go_router/go_router.dart';
import 'package:tray_manager/tray_manager.dart';
import 'sync_enabled_provider.dart';
import 'tray_font_provider.dart';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final providerSelection = ref.watch(
      lyricsProviderSelectionProvider.notifier,
    );
    final selectedProviders = ref.watch(lyricsProviderSelectionProvider);
    final syncEnabled = ref.watch(syncEnabledProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('设置'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '选择歌词来源',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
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
                      value: syncEnabled.value ?? false,
                      onChanged: (value) {
                        ref.read(syncEnabledProvider.notifier).toggle(value);
                      },
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: LyricsProviderType.values.map((provider) {
                        final isSelected =
                            selectedProviders.value?.contains(provider) ??
                            false;
                        return FilterChip(
                          label: Text(provider.displayName),
                          selected: isSelected,
                          onSelected: (_) =>
                              providerSelection.toggleProvider(provider),
                          selectedColor: Theme.of(context).colorScheme.primary,
                          checkmarkColor: Colors.white,
                        );
                      }).toList(),
                    ),
                    if (selectedProviders.value?.isEmpty ?? true)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          '未选择任何来源，将使用所有来源',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: const _FontSettings(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FontSettings extends HookConsumerWidget {
  const _FontSettings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trayFontSize = ref.watch(trayFontSizeProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '菜单栏歌词字体大小: ${trayFontSize.value?.toStringAsFixed(1) ?? '14.0'}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        Slider(
          value: trayFontSize.value ?? 14.0,
          min: 12.0,
          max: 15.0,
          divisions: 5,
          label: trayFontSize.value?.toStringAsFixed(1) ?? '14.0',
          onChanged: (value) {
            ref.read(trayFontSizeProvider.notifier).setFontSize(value);
          },
        ),
      ],
    );
  }
}
