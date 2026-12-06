import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

/// Picks photos from the device's library, scaled on the device to the backend's full size
/// (studio-service stores at most 1600 px) so uploads stay small.
abstract interface class StudioImagePicker {
  /// Up to [limit] images; empty when cancelled.
  Future<List<Uint8List>> pick({required int limit});
}

class DeviceStudioImagePicker implements StudioImagePicker {
  DeviceStudioImagePicker([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<List<Uint8List>> pick({required int limit}) async {
    final files = limit == 1
        ? [?await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600, imageQuality: 85)]
        : await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 85, limit: limit);
    return [for (final file in files.take(limit)) await file.readAsBytes()];
  }
}

final studioImagePickerProvider = Provider<StudioImagePicker>((_) => DeviceStudioImagePicker());
