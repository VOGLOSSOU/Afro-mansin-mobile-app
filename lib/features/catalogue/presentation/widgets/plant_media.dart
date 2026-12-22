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

/// Photos Cloudinary : demande une version adaptée au téléphone (800 px de large
/// maximum, format et qualité automatiques) pour économiser les données mobiles.
/// Les autres liens sont laissés tels quels.
String optimizedImageUrl(String url) {
  const marker = '/image/upload/';
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host != 'res.cloudinary.com') return url;
  final index = url.indexOf(marker);
  if (index < 0) return url;
  final rest = url.substring(index + marker.length);
  // Déjà transformée (ex. « w_400,c_fill/… ») : on ne touche pas.
  if (RegExp(r'^[a-z]{1,3}_[^/]*/').hasMatch(rest)) return url;
  return '${url.substring(0, index + marker.length)}w_800,c_limit,q_auto,f_auto/$rest';
}

class PlantGallery extends ConsumerWidget {
  const PlantGallery({super.key, required this.photos});
  final List<PlantPhoto> photos;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(catalogueStringsProvider);
    final valid = photos.where((p) => isMediaUrl(p.url)).toList();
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
            Text(
              strings.noPhoto,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.photos,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 262,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: valid.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
              itemBuilder: (context, index) {
                final photo = valid[index];
                return SizedBox(
                  width: 280,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        child: Image.network(
                          optimizedImageUrl(photo.url),
                          width: 280,
                          height: 210,
                          fit: BoxFit.cover,
                          semanticLabel: strings.photoLabel(photo.type),
                          errorBuilder: (_, _, _) => SizedBox(
                            width: 280,
                            height: 210,
                            child: Center(
                              child: Text(strings.photoUnavailable),
                            ),
                          ),
                          loadingBuilder: (context, child, progress) =>
                              progress == null
                              ? child
                              : const SizedBox(
                                  width: 280,
                                  height: 210,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                        ),
                      ),
                      // Crédit exigé par les licences libres (CC BY, CC BY-SA).
                      if (photo.credit != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          '© ${photo.credit}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ],
                  ),
                );
              },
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
