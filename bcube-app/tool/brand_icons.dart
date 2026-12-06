// Generates the app icon and splash images from assets/images/brand_logo.jpg (white cube on
// black, 640 px). Run after changing the logo, then the icon and splash generators:
//
//   fvm dart run tool/brand_icons.dart
//   fvm dart run flutter_launcher_icons
//   fvm dart run flutter_native_splash:create
import 'dart:io';

import 'package:image/image.dart' as img;

const _size = 1024;

void main() {
  final logo = img.decodeJpg(File('assets/images/brand_logo.jpg').readAsBytesSync())!;
  Directory('assets/icon').createSync(recursive: true);

  // iOS and legacy Android: the logo full bleed on black (iOS icons may not be transparent;
  // the system rounds the corners).
  final icon = img.copyResize(logo, width: _size, height: _size, interpolation: img.Interpolation.cubic);
  File('assets/icon/app_icon.png').writeAsBytesSync(img.encodePng(icon));

  // Android adaptive foreground and splash: the white cube on transparent. In the logo the cube
  // spans about three quarters of the height. The launcher masks the middle 61 % (a circle):
  // - the adaptive icon already adds a 16 % inset on each side, so the foreground uses the full
  //   logo (the cube ends up at about half the icon);
  // - the Android 12 splash masks its middle two thirds, so the logo is drawn at 0.72.
  File('assets/icon/app_icon_foreground.png').writeAsBytesSync(img.encodePng(_whiteOnTransparent(logo, scale: 1)));
  File('assets/icon/splash_logo.png').writeAsBytesSync(img.encodePng(_whiteOnTransparent(logo, scale: 0.72)));
  stdout.writeln('assets/icon: app_icon.png, app_icon_foreground.png, splash_logo.png');
}

/// The logo's brightness becomes the alpha of white pixels, which keeps the anti-aliased edges.
img.Image _whiteOnTransparent(img.Image logo, {required double scale}) {
  final side = (_size * scale).round();
  final resized = img.copyResize(logo, width: side, height: side, interpolation: img.Interpolation.cubic);
  final canvas = img.Image(width: _size, height: _size, numChannels: 4);
  final offset = (_size - side) ~/ 2;
  for (final pixel in resized) {
    final alpha = pixel.luminanceNormalized.clamp(0, 1) * 255;
    canvas.setPixelRgba(pixel.x + offset, pixel.y + offset, 255, 255, 255, alpha.round());
  }
  return canvas;
}
