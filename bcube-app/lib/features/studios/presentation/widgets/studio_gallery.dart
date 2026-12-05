import 'package:material_ui/material_ui.dart';

import '../../../../app/theme.dart';
import '../../../../l10n/app_localizations.dart';
import 'studio_image.dart';

/// Swipeable images with page dots; tapping opens them full screen with zoom.
class StudioGallery extends StatefulWidget {
  const StudioGallery({super.key, required this.paths});

  final List<String> paths;

  @override
  State<StudioGallery> createState() => _StudioGalleryState();
}

class _StudioGalleryState extends State<StudioGallery> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final paths = widget.paths;
    if (paths.isEmpty) return const AspectRatio(aspectRatio: 4 / 3, child: StudioImage(path: null));
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: paths.length,
            onPageChanged: (page) => setState(() => _page = page),
            itemBuilder: (context, index) => Semantics(
              image: true,
              label: l10n.studioImageSemantics(index + 1, paths.length),
              child: GestureDetector(
                onTap: () => _openFullScreen(context, index),
                child: StudioImage(path: paths[index]),
              ),
            ),
          ),
          if (paths.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 10,
              child: _Dots(count: paths.length, current: _page),
            ),
        ],
      ),
    );
  }

  void _openFullScreen(BuildContext context, int initial) {
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        pageBuilder: (_, _, _) => _FullScreenGallery(paths: widget.paths, initial: initial),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: i == current ? 18 : 7,
            height: 7,
            decoration: BoxDecoration(
              color: i == current ? BcubeColors.accent : Colors.white54,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}

class _FullScreenGallery extends StatelessWidget {
  const _FullScreenGallery({required this.paths, required this.initial});

  final List<String> paths;
  final int initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: PageController(initialPage: initial),
            itemCount: paths.length,
            itemBuilder: (_, index) => InteractiveViewer(
              maxScale: 4,
              child: Center(
                child: StudioImage(path: paths[index], fit: BoxFit.contain),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: l10n.studioCloseImage,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
