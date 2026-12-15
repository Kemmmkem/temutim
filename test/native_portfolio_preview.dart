// Local verification entry point only. No Firebase reads, uploads, or profile changes.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/portfolio_reader.dart';
import 'package:temutim/widgets/portfolio_preview.dart';

Uint8List fixturePdf() {
  const stream =
      'BT /F1 24 Tf 36 240 Td (TemuTim - Portfolio viewer test) Tj 0 -44 Td /F1 14 Tf (Local fixture. No account data.) Tj ET';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 400 300] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${stream.length} >>\nstream\n$stream\nendstream',
  ];
  var data = '%PDF-1.4\n';
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(data.length);
    data += '${i + 1} 0 obj\n${objects[i]}\nendobj\n';
  }
  final xref = data.length;
  data += 'xref\n0 6\n0000000000 65535 f \n';
  for (final offset in offsets.skip(1)) {
    data += '${offset.toString().padLeft(10, '0')} 00000 n \n';
  }
  data += 'trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n';
  return Uint8List.fromList(ascii.encode(data));
}

class LocalFixtureReader implements PortfolioReader {
  @override
  Future<Uint8List> read(
    AccountUser user,
    Map<String, dynamic> metadata,
  ) async => fixturePdf();
}

void main() {
  const user = AccountUser(
    uid: 'local-fixture',
    email: 'local@upi.edu',
    name: 'Local fixture',
    emailVerified: true,
    isLecturer: false,
  );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Manrope'),
      home: Scaffold(
        body: SafeArea(
          child: PortfolioPreview(
            user: user,
            metadata: {
              'path': 'portfolios/local-fixture/${'a' * 32}',
              'name': 'Local viewer test.pdf',
              'size': fixturePdf().length,
              'contentType': 'application/pdf',
            },
            reader: LocalFixtureReader(),
          ),
        ),
      ),
    ),
  );
}
