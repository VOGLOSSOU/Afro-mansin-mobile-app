import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../core/audio/audio_guide_service.dart';
import '../../domain/catalogue.dart';
import '../catalogue_strings.dart';

bool isMediaUrl(String value) {
  final uri = Uri.tryParse(value);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

/// Photos Cloudinary : demande une version adaptée au téléphone ([width] px de
/// large maximum, format et qualité automatiques) pour économiser les données
/// mobiles. Les autres liens sont laissés tels quels.
String optimizedImageUrl(String url, {int width = 800}) {
  const marker = '/image/upload/';
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host != 'res.cloudinary.com') return url;
  final index = url.indexOf(marker);
  if (index < 0) return url;
  final rest = url.substring(index + marker.length);
  // Déjà transformée (ex. « w_400,c_fill/… ») : on ne touche pas.
  if (RegExp(r'^[a-z]{1,3}_[^/]*/').hasMatch(rest)) return url;
  return '${url.substring(0, index + marker.length)}w_$width,c_limit,q_auto,f_auto/$rest';
}

/// Galerie de la fiche plante : photos sur toute la largeur (4:3), crédit
/// dessous, défilement si plusieurs photos ; un appui ouvre le plein écran.
class PlantGallery extends ConsumerStatefulWidget {
  const PlantGallery({super.key, required this.photos});
  final List<PlantPhoto> photos;

  @override
  ConsumerState<PlantGallery> createState() => _PlantGalleryState();
}

class _PlantGalleryState extends ConsumerState<PlantGallery> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _openFullscreen(List<PlantPhoto> photos, int index) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) =>
            PhotoViewerScreen(photos: photos, initialIndex: index),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(catalogueStringsProvider);
    final valid = widget.photos.where((p) => isMediaUrl(p.url)).toList();
    final textTheme = Theme.of(context).textTheme;
    if (valid.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl),
        margin: const EdgeInsets.only(bottom: AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.primarySurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          children: [
            const Icon(Icons.eco_outlined, size: 48, color: AppColors.primary),
            const SizedBox(height: AppSpacing.sm),
            Text(strings.noPhoto, style: textTheme.bodyMedium),
          ],
        ),
      );
    }
    final current = valid[_index.clamp(0, valid.length - 1)];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.photos, style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return SizedBox(
                width: width,
                height: width * 3 / 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  child: PageView.builder(
                    controller: _controller,
                    itemCount: valid.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (context, i) => _GalleryPhoto(
                      photo: valid[i],
                      label: strings.photoLabel(valid[i].type),
                      unavailable: strings.photoUnavailable,
                      enlargeTooltip: strings.enlargePhoto,
                      onOpen: () => _openFullscreen(valid, i),
                    ),
                  ),
                ),
              );
            },
          ),
          if (valid.length > 1) ...[
            const SizedBox(height: AppSpacing.sm),
            Center(
              child: Semantics(
                label: strings.photoPosition(_index + 1, valid.length),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < valid.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: i == _index ? 18 : 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: i == _index
                              ? AppColors.primary
                              : AppColors.border,
                          borderRadius: BorderRadius.circular(AppRadius.full),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
          // Crédit exigé par les licences libres (CC BY, CC BY-SA).
          if (current.credit != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              '© ${current.credit}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GalleryPhoto extends StatelessWidget {
  const _GalleryPhoto({
    required this.photo,
    required this.label,
    required this.unavailable,
    required this.enlargeTooltip,
    required this.onOpen,
  });
  final PlantPhoto photo;
  final String label, unavailable, enlargeTooltip;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      GestureDetector(
        onTap: onOpen,
        child: Image.network(
          optimizedImageUrl(photo.url),
          fit: BoxFit.cover,
          semanticLabel: label,
          errorBuilder: (_, _, _) => ColoredBox(
            color: AppColors.primarySurface,
            child: Center(child: Text(unavailable)),
          ),
          loadingBuilder: (context, child, progress) => progress == null
              ? child
              : const ColoredBox(
                  color: AppColors.primarySurface,
                  child: Center(child: CircularProgressIndicator()),
                ),
        ),
      ),
      // Bouton « agrandir », en haut à droite de la photo.
      Positioned(
        top: AppSpacing.sm,
        right: AppSpacing.sm,
        child: Material(
          color: Colors.black.withValues(alpha: 0.45),
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: enlargeTooltip,
            onPressed: onOpen,
            icon: const Icon(Icons.open_in_full_rounded, color: Colors.white),
          ),
        ),
      ),
    ],
  );
}

/// Plein écran : fond noir, zoom à deux doigts, défilement entre les photos,
/// crédit en bas, bouton fermer.
class PhotoViewerScreen extends ConsumerStatefulWidget {
  const PhotoViewerScreen({
    super.key,
    required this.photos,
    this.initialIndex = 0,
  });
  final List<PlantPhoto> photos;
  final int initialIndex;

  @override
  ConsumerState<PhotoViewerScreen> createState() => _PhotoViewerScreenState();
}

class _PhotoViewerScreenState extends ConsumerState<PhotoViewerScreen> {
  late final _controller = PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(catalogueStringsProvider);
    final photo = widget.photos[_index];
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 5,
              child: Center(
                child: Image.network(
                  optimizedImageUrl(widget.photos[i].url, width: 1600),
                  fit: BoxFit.contain,
                  semanticLabel: strings.photoLabel(widget.photos[i].type),
                  errorBuilder: (_, _, _) => Text(
                    strings.photoUnavailable,
                    style: const TextStyle(color: Colors.white),
                  ),
                  loadingBuilder: (context, child, progress) => progress == null
                      ? child
                      : const CircularProgressIndicator(color: Colors.white),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  if (widget.photos.length > 1)
                    Padding(
                      padding: const EdgeInsets.only(left: AppSpacing.sm),
                      child: Text(
                        '${_index + 1} / ${widget.photos.length}',
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
                  const Spacer(),
                  Material(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: strings.closePhoto,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (photo.credit != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Text(
                    '© ${photo.credit}',
                    textAlign: TextAlign.center,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lit un enregistrement distant (nom local, narratif fon).
/// Le player est créé uniquement pour un audio renseigné, jamais au lancement.
class RemoteAudioButton extends ConsumerStatefulWidget {
  const RemoteAudioButton({
    super.key,
    required this.url,
    required this.playTooltip,
    required this.pauseTooltip,
  });
  final String url, playTooltip, pauseTooltip;
  @override
  ConsumerState<RemoteAudioButton> createState() => _RemoteAudioButtonState();
}

class _RemoteAudioButtonState extends ConsumerState<RemoteAudioButton> {
  final _player = AudioPlayer();
  bool _loading = false;
  String? _loadedUrl;

  Future<void> _toggle() async {
    if (_loading) return;
    if (_player.playing &&
        _player.processingState != ProcessingState.completed) {
      await _player.pause();
      return;
    }
    setState(() => _loading = true);
    // Une seule voix à la fois : coupe la narration du guide audio.
    ref.read(audioGuideProvider).stop();
    try {
      if (_loadedUrl != widget.url) {
        await _player.setUrl(widget.url);
        _loadedUrl = widget.url;
      }
      if (!mounted) return;
      if (_player.processingState == ProcessingState.completed) {
        await _player.seek(Duration.zero);
      }
      // play se termine à la fin du morceau : ne pas bloquer le bouton pendant la lecture.
      _player.play().catchError((Object _) {
        _showError();
      });
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showError() {
    if (!mounted) return;
    _loadedUrl = null;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ref.read(catalogueStringsProvider).audioUnavailable),
      ),
    );
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<PlayerState>(
    stream: _player.playerStateStream,
    builder: (context, snapshot) {
      final playing =
          snapshot.data?.playing == true &&
          snapshot.data?.processingState != ProcessingState.completed;
      return IconButton(
        tooltip: playing ? widget.pauseTooltip : widget.playTooltip,
        onPressed: _loading ? null : _toggle,
        color: AppColors.accent,
        icon: _loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Icon(
                playing ? Icons.pause_circle_outline : Icons.volume_up_outlined,
              ),
      );
    },
  );
}
