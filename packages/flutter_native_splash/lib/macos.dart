part of 'cli_commands.dart';

/// Create macOS splash screen
void _createMacOSSplash({
  required String? imagePath,
  required String? darkImagePath,
  required String? color,
  required String? darkColor,
  required String? backgroundImage,
  required String? darkBackgroundImage,
  required bool fullscreen,
}) {
  _createMacOSBackground(
    colorString: color,
    darkColorString: darkColor,
    backgroundImageSource: backgroundImage,
    darkBackgroundImageSource: darkBackgroundImage,
  );
}

void _createMacOSBackground({
  required String? colorString,
  required String? darkColorString,
  required String? backgroundImageSource,
  required String? darkBackgroundImageSource,
}) {
  if (colorString != null) {
    final background = Image(width: 1, height: 1);
    final redChannel = int.parse(colorString.substring(0, 2), radix: 16);
    final greenChannel = int.parse(colorString.substring(2, 4), radix: 16);
    final blueChannel = int.parse(colorString.substring(4, 6), radix: 16);
    background.clear(ColorRgb8(redChannel, greenChannel, blueChannel));
    final file = File(_flavorHelper.macOSLaunchBackgroundImage);
    file.createSync(recursive: true);
    file.writeAsBytesSync(encodePng(background));
  } else if (backgroundImageSource != null) {
    createBackgroundImage(
      imageDestination: _flavorHelper.macOSLaunchBackgroundImage,
      imageSource: backgroundImageSource,
    );
  }

  if (darkColorString != null) {
    final background = Image(height: 1, width: 1);
    final redChannel = int.parse(darkColorString.substring(0, 2), radix: 16);
    final greenChannel = int.parse(darkColorString.substring(2, 4), radix: 16);
    final blueChannel = int.parse(darkColorString.substring(4, 6), radix: 16);
    background.clear(ColorRgb8(redChannel, greenChannel, blueChannel));
    final file = File(_flavorHelper.macOSLaunchBackgroundImageDark);
    file.createSync(recursive: true);
    file.writeAsBytesSync(encodePng(background));
  } else if (darkBackgroundImageSource != null) {
    createBackgroundImage(
      imageDestination: _flavorHelper.macOSLaunchBackgroundImageDark,
      imageSource: darkBackgroundImageSource,
    );
  }

  _createMacOSBackgroundContentsJson(
    hasDark: darkColorString != null || darkBackgroundImageSource != null,
  );
}

void _createMacOSBackgroundContentsJson({required bool hasDark}) {
  final file =
      File('${_flavorHelper.macOSLaunchBackgroundImageset}Contents.json');
  file.createSync(recursive: true);

  final jsonContent = hasDark
      ? '''
{
  "images" : [
    {
      "filename" : "background.png",
      "idiom" : "universal",
      "scale" : "1x"
    },
    {
      "filename" : "background_dark.png",
      "idiom" : "universal",
      "appearances" : [
        {
          "appearance" : "luminosity",
          "value" : "dark"
        }
      ],
      "scale" : "1x"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
'''
      : '''
{
  "images" : [
    {
      "filename" : "background.png",
      "idiom" : "universal",
      "scale" : "1x"
    }
  ],
  "info" : {
    "author" : "xcode",
    "version" : 1
  }
}
''';

  file.writeAsStringSync(jsonContent);
}
