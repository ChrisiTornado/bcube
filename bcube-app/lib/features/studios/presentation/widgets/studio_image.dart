import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../core/studios/studio_repository.dart';

/// A studio image from its relative URL, disk-cached (the URLs are versioned, so a changed
/// image gets a new URL). Shows a neutral box while loading and an icon when it fails or
/// there is no image.
class StudioImage extends ConsumerWidget {
  const StudioImage({super.key, required this.path, this.fit = BoxFit.cover});

  final String? path;
  final BoxFit fit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = this.path;
    if (path == null || path.isEmpty) return const _Fallback();
    return CachedNetworkImage(
      imageUrl: ref.watch(apiUrlResolverProvider)(path),
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 150),
      placeholder: (_, _) => const ColoredBox(color: BcubeColors.fieldFill),
      errorWidget: (_, _, _) => const _Fallback(),
    );
  }
}

class _Fallback extends StatelessWidget {
  const _Fallback();

  @override
  Widget build(BuildContext context) => const ColoredBox(
    color: BcubeColors.fieldFill,
    child: Center(child: Icon(Icons.photo_outlined, color: BcubeColors.textSecondary, size: 32)),
  );
}
