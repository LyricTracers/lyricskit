# LyricsKit Flutter Example

这是一个使用LyricsKit和Riverpod 3.x的Flutter示例应用。

## 功能

- 搜索歌词（通过网易云音乐API）
- 显示歌词列表
- 使用Riverpod进行状态管理
- Material Design 3界面

## 运行示例

```bash
cd example
flutter run
```

## macOS配置

由于使用了rhttp进行网络请求，需要配置macOS网络权限：

1. 打开 `example/macos/Runner/Release.entitlements`
2. 添加以下权限：
```xml
<key>com.apple.security.network.client</key>
<true/>
```

## 使用说明

1. 在"歌曲标题"字段输入歌曲名称
2. 在"艺术家"字段输入艺术家名称（可选）
3. 点击"搜索歌词"按钮
4. 查看搜索结果

## 技术栈

- Flutter 3.x
- Riverpod 3.x
- LyricsKit
- rhttp ^0.15.0

## 项目结构

```
lib/
├── main.dart          # 主应用文件
```

## 主要组件

- `MyApp`: 应用根组件
- `LyricsSearchPage`: 搜索页面，包含搜索表单和结果显示
- `_LyricsView`: 歌词显示组件

## 状态管理

使用Riverpod的`AsyncNotifierProvider`来管理歌词搜索状态：

```dart
final lyricsAsync = ref.watch(lyricsSearchProvider(request));
```

## 搜索功能

搜索功能通过`NetEaseProvider`实现，调用网易云音乐API获取歌词数据。

## 初始化

应用启动时会自动初始化rhttp：

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await rhttp.Rhttp.init();
  runApp(const ProviderScope(child: MyApp()));
}
```