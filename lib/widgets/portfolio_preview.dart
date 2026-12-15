import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import '../services/account_service.dart';
import '../services/portfolio_reader.dart';
import 'student_navigation.dart';

String portfolioDescription(Map<String, dynamic> metadata) {
  final size = metadata['size'];
  final label = switch (metadata['contentType']) {
    'application/pdf' => 'PDF',
    'image/png' => 'PNG',
    'image/jpeg' => 'JPG',
    _ => 'File',
  };
  if (size is! int || size <= 0) return label;
  return '$label · ${size < 1048576 ? '${(size / 1024).ceil()} KB' : '${(size / 1048576).toStringAsFixed(1)} MB'}';
}

Future<void> showPortfolioPreview(
  BuildContext context, {
  required AccountUser user,
  required Map<String, dynamic> metadata,
  String title = 'Portofolio',
  PortfolioReader? reader,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
  ),
  clipBehavior: Clip.antiAlias,
  builder: (_) => FractionallySizedBox(
    heightFactor: .94,
    child: PortfolioPreview(
      user: user,
      metadata: metadata,
      title: title,
      reader: reader,
    ),
  ),
);

class PortfolioPreview extends StatefulWidget {
  const PortfolioPreview({
    super.key,
    required this.user,
    required this.metadata,
    this.title = 'Portofolio',
    this.reader,
    this.openPdf,
  });
  final AccountUser user;
  final Map<String, dynamic> metadata;
  final String title;
  final PortfolioReader? reader;
  final Future<PdfDocument> Function(Uint8List)? openPdf;
  @override
  State<PortfolioPreview> createState() => _PortfolioPreviewState();
}

class _PortfolioPreviewState extends State<PortfolioPreview> {
  Uint8List? _bytes;
  String? _error;
  PdfController? _pdf;
  PdfDocument? _document;
  int _page = 1, _pages = 0;
  bool _loading = true, _closing = false, _loadInFlight = false;
  void _close() {
    if (_closing || ModalRoute.of(context)?.isCurrent != true) return;
    _closing = true;
    Navigator.pop(context);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loadInFlight || _closing || !mounted) return;
    _loadInFlight = true;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final metadata = Map<String, dynamic>.from(widget.metadata);
      final attachment = PortfolioAttachment.parse(widget.user.uid, metadata);
      final reader =
          widget.reader ?? SupabasePortfolioReader(client: Supabase.instance.client);
      final bytes = await reader.read(widget.user, metadata);
      attachment.checkBytes(bytes);
      if (!mounted) return;
      if (attachment.contentType == 'application/pdf') {
        final document = await (widget.openPdf ?? PdfDocument.openData)(bytes);
        if (!mounted) {
          await document.close();
          return;
        }
        _document = document;
        _pdf = PdfController(document: Future.value(document));
      }
      setState(() {
        _bytes = bytes;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e is ProfileProblem ? e.message : 'Portofolio belum dapat dibuka. Periksa koneksi, lalu coba lagi.';
        });
      }
    } finally {
      _loadInFlight = false;
    }
  }

  @override
  void dispose() {
    final controller = _pdf, document = _document;
    // Child PdfView detaches before releasing the native document.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller?.dispose();
      controller?.loadingState.dispose();
      controller?.pageListenable.dispose();
      if (document != null) unawaited(_closeDocument(document));
    });
    super.dispose();
  }

  Future<void> _closeDocument(PdfDocument document) async {
    try {
      if (!document.isClosed) await document.close();
    } catch (_) {
      // Closing a preview must not surface an asynchronous platform error.
    }
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: homeRed));
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }
    if (_pdf != null) {
      return PdfView(
        controller: _pdf!,
        onDocumentLoaded: (document) {
          if (mounted) setState(() => _pages = document.pagesCount);
        },
        onPageChanged: (page) {
          if (mounted) setState(() => _page = page);
        },
        builders: PdfViewBuilders<DefaultBuilderOptions>(
          options: const DefaultBuilderOptions(),
          errorBuilder: (_, error) => const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: Text(
                'PDF ini tidak dapat ditampilkan. Ganti file melalui Edit profil.',
              ),
            ),
          ),
        ),
      );
    }
    return InteractiveViewer(
      minScale: 1,
      maxScale: 5,
      child: Center(
        child: Image.memory(
          _bytes!,
          fit: BoxFit.contain,
          errorBuilder: (_, error, stack) => const Padding(
            padding: EdgeInsets.all(20),
            child: Text(
              'Gambar ini tidak dapat ditampilkan. Ganti file melalui Edit profil.',
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: const TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: homeInk,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Tutup ${widget.title.toLowerCase()}',
                onPressed: _close,
                icon: const Icon(Icons.close, color: homeInk),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.metadata['name'] ?? 'Lampiran'}',
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 13,
              color: homeInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            portfolioDescription(widget.metadata),
            style: const TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: homeMuted,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(color: homeSurface, child: _content()),
            ),
          ),
          if (_pages > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Halaman $_page dari $_pages',
                textAlign: TextAlign.center,
              ),
            ),
          const SizedBox(height: 12),
          const Text(
            'Lampiran dari profilmu sendiri.',
            style: TextStyle(
              fontFamily: 'Manrope',
              fontSize: 12,
              color: homeMuted,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _close,
            style: FilledButton.styleFrom(
              backgroundColor: homeRed,
              minimumSize: const Size(double.infinity, 50),
            ),
            child: const Text('Tutup preview'),
          ),
        ],
      ),
    ),
  );
}

