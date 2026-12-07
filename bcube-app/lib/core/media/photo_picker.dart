import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Where a photo comes from.
enum PhotoSource { camera, library }

/// Takes or picks photos for an incident report, scaled on the device (1600 px, JPEG quality 85)
/// so uploads stay small. Replaced in tests.
abstract interface class PhotoPicker {
  /// Up to [limit] photos; empty when cancelled.
  Future<List<Uint8List>> pick(PhotoSource source, {required int limit});
}

class DevicePhotoPicker implements PhotoPicker {
  DevicePhotoPicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<Uint8List>> pick(PhotoSource source, {required int limit}) async {
    if (limit <= 0) return const [];
    final files = source == PhotoSource.camera || limit == 1
        ? [
            ?await _picker.pickImage(
              source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
              maxWidth: 1600,
              maxHeight: 1600,
              imageQuality: 85,
            ),
          ]
        : await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 85, limit: limit);
    return [for (final file in files.take(limit)) await file.readAsBytes()];
  }
}

final photoPickerProvider = Provider<PhotoPicker>((_) => DevicePhotoPicker());
