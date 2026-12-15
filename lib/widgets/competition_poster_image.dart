import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CompetitionPosterImage extends StatefulWidget {
  const CompetitionPosterImage({
    super.key,
    required this.path,
    required this.height,
    this.radius = 16,
    this.fit = BoxFit.cover,
  });

  final String? path;
  final double? height;
  final double radius;
  final BoxFit fit;

  @override
  State<CompetitionPosterImage> createState() => _CompetitionPosterImageState();
}

class _CompetitionPosterImageState extends State<CompetitionPosterImage> {
  late Future<String> _signedUrl;

  @override
  void initState() {
    super.initState();
    _signedUrl = _createSignedUrl();
  }

  @override
  void didUpdateWidget(covariant CompetitionPosterImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.path != widget.path) _signedUrl = _createSignedUrl();
  }

  Future<String> _createSignedUrl() async {
    final path = widget.path?.trim();
    if (path == null || path.isEmpty) {
      throw const FormatException('Poster kosong');
    }
    return Supabase.instance.client.storage
        .from('competition-posters')
        .createSignedUrl(path, 60 * 60);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
    future: _signedUrl,
    builder: (context, snapshot) {
      final url = snapshot.data;
      if (url == null) {
        return Container(
          height: widget.height ?? 260,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFFF6F6F8),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
          child: Icon(
            snapshot.hasError
                ? Icons.broken_image_outlined
                : Icons.image_outlined,
            color: const Color(0xFF7A8495),
            size: 30,
          ),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(widget.radius),
        child: Image.network(
          url,
          height: widget.height,
          width: double.infinity,
          fit: widget.fit,
          errorBuilder: (_, _, _) => Container(
            height: widget.height ?? 260,
            width: double.infinity,
            alignment: Alignment.center,
            color: const Color(0xFFF6F6F8),
            child: const Icon(
              Icons.broken_image_outlined,
              color: Color(0xFF7A8495),
            ),
          ),
        ),
      );
    },
  );
}
