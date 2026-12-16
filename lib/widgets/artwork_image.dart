import 'package:flutter/material.dart';
import '../state.dart';
import '../theme.dart';

/// Visualizza l'immagine di un'opera da memoria locale, URL remoto (Supabase Storage)
/// o asset locale, con fallback elegante in stile museale.
class ArtworkImage extends StatelessWidget {
  const ArtworkImage({
    super.key,
    required this.artwork,
    this.width,
    this.height,
    this.borderRadius = 6,
    this.fit = BoxFit.cover,
  });

  final Artwork artwork;
  final double? width;
  final double? height;
  final double borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final memoryBytes = app.localImageFor(artwork.id);
    final url = artwork.imageUrl;

    Widget child;
    if (memoryBytes != null) {
      child = Image.memory(
        memoryBytes,
        fit: fit,
        width: width,
        height: height,
        errorBuilder: (_, __, ___) => _Placeholder(title: artwork.title),
      );
    } else if (url != null && url.isNotEmpty) {
      if (url.startsWith('http://') || url.startsWith('https://')) {
        child = Image.network(
          url,
          fit: fit,
          width: width,
          height: height,
          loadingBuilder: (context, w, progress) => progress == null
              ? w
              : Container(
                  color: C.line.withValues(alpha: .4),
                  child: const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: C.gold),
                    ),
                  ),
                ),
          errorBuilder: (_, __, ___) => _Placeholder(title: artwork.title),
        );
      } else {
        child = Image.asset(
          url,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (_, __, ___) => _Placeholder(title: artwork.title),
        );
      }
    } else {
      child = _Placeholder(title: artwork.title);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: SizedBox(
        width: width,
        height: height,
        child: child,
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Container(
        color: C.line.withValues(alpha: .45),
        padding: const EdgeInsets.all(8),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.museum_outlined, color: C.terracotta, size: 28),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10, color: C.terracotta),
            ),
          ],
        ),
      );
}
