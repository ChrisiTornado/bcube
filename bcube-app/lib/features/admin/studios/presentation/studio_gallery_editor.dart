import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/rules/rules.dart';
import '../../../../app/app_messenger.dart';
import '../../../../app/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../studios/presentation/widgets/studio_image.dart';
import '../application/studio_image_picker.dart';

/// One image of the gallery being edited: one the studio already has, or a newly picked one.
sealed class GalleryImage {
  const GalleryImage();
}

class StoredImage extends GalleryImage {
  const StoredImage(this.url);

  /// Relative URL, as in `Studio.imageUrls`.
  final String url;

  @override
  bool operator ==(Object other) => other is StoredImage && other.url == url;

  @override
  int get hashCode => url.hashCode;
}

class PickedImage extends GalleryImage {
  const PickedImage(this.bytes);

  final Uint8List bytes;
}

/// The gallery as tiles in order (the first is the thumbnail): add from the photo library up to
/// [imageCount], remove, move forward.
class StudioGalleryEditor extends ConsumerWidget {
  const StudioGalleryEditor({
    super.key,
    required this.images,
    required this.imageCount,
    required this.onChanged,
    this.error,
  });

  final List<GalleryImage> images;

  /// How many images a cube has ([StudioPolicy.imageCount]).
  final int imageCount;
  final ValueChanged<List<GalleryImage>> onChanged;
  final String? error;

  Future<void> _add(WidgetRef ref, AppLocalizations l10n) async {
    try {
      final picked = await ref.read(studioImagePickerProvider).pick(limit: imageCount - images.length);
      if (picked.isEmpty) return;
      onChanged([...images, for (final bytes in picked) PickedImage(bytes)].take(imageCount).toList());
    } on Exception {
      showAppMessage(ref, l10n.adminStudioImagesFailed);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.adminStudioImages, style: BcubeTextStyles.body)),
            Text(
              l10n.adminStudioImagesCount(images.length, imageCount),
              style: BcubeTextStyles.caption.copyWith(
                color: images.length == imageCount ? BcubeColors.textSecondary : BcubeColors.accent,
              ),
            ),
          ],
        ),
        Text(l10n.adminStudioImagesHint(imageCount), style: BcubeTextStyles.caption),
        const SizedBox(height: BcubeSpacing.sm),
        Wrap(
          spacing: BcubeSpacing.sm,
          runSpacing: BcubeSpacing.sm,
          children: [
            for (final (index, image) in images.indexed)
              _Tile(
                key: ValueKey(('gallery', index)),
                image: image,
                onRemove: () => onChanged([...images]..removeAt(index)),
                onMoveForward: index == 0
                    ? null
                    : () => onChanged(
                        [...images]
                          ..removeAt(index)
                          ..insert(index - 1, image),
                      ),
              ),
          ],
        ),
        if (images.length < imageCount) ...[
          const SizedBox(height: BcubeSpacing.sm),
          OutlinedButton.icon(
            onPressed: () => _add(ref, l10n),
            icon: const Icon(Icons.add_photo_alternate_rounded),
            label: Text(l10n.adminStudioImagesAdd),
          ),
        ],
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: BcubeSpacing.xs),
            child: Text(error!, style: BcubeTextStyles.error),
          ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({super.key, required this.image, required this.onRemove, this.onMoveForward});

  final GalleryImage image;
  final VoidCallback onRemove;
  final VoidCallback? onMoveForward;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final image = this.image;
    return ClipRRect(
      borderRadius: BorderRadius.circular(BcubeRadius.md),
      child: SizedBox.square(
        dimension: 96,
        child: Stack(
          fit: StackFit.expand,
          children: [
            switch (image) {
              StoredImage(:final url) => StudioImage(path: url),
              PickedImage(:final bytes) => Image.memory(bytes, fit: BoxFit.cover),
            },
            Positioned(
              top: 0,
              right: 0,
              child: _TileButton(icon: Icons.close_rounded, tooltip: l10n.adminStudioImageRemove, onPressed: onRemove),
            ),
            if (onMoveForward != null)
              Positioned(
                bottom: 0,
                left: 0,
                child: _TileButton(
                  icon: Icons.arrow_back_rounded,
                  tooltip: l10n.adminStudioImageLeft,
                  onPressed: onMoveForward!,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TileButton extends StatelessWidget {
  const _TileButton({required this.icon, required this.tooltip, required this.onPressed});

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    visualDensity: VisualDensity.compact,
    style: IconButton.styleFrom(backgroundColor: Colors.black54, foregroundColor: Colors.white),
    icon: Icon(icon, size: 18),
  );
}
