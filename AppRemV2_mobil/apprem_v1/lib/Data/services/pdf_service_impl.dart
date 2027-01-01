import 'dart:io';
import 'package:apprem_v1/Domain/core/result.dart';
import 'package:apprem_v1/Domain/entities/detail_line.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:apprem_v1/Domain/entities/remission.dart';
import 'package:apprem_v1/Domain/services_interfaces/pdf_services.dart';
import 'package:printing/printing.dart';

class PdfServiceImpl implements PdfServices {
static const PdfColor _primaryColor = PdfColor.fromInt(0xFF1E3A5F);
  static const PdfColor _lightBgColor = PdfColor.fromInt(0xFFF4F6F8);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFD0D7DE);
  static const PdfColor _mutedTextColor = PdfColor.fromInt(0xFF57606A);

  @override
  Future<Result<Uint8List>> generateRemissionPdf(
    Remission remission, {
    String? clientLocation,
    String? sellerName,
  }) async {
    try {
      // Load images in parallel
      final images = await Future.wait([
        _loadImage(remission.companyPhotoPath),
        _loadImage(remission.userSignaturePath),
        _loadImage(remission.clientSignaturePath),
        _loadImage(remission.fotoEvidenciaPath),
      ]);

      final companyLogo = images[0];
      final userSignature = images[1];
      final clientSignature = images[2];
      final evidencePhoto = images[3];

      final pdf = pw.Document(
        title: 'Nota de Remisión #${remission.folio}',
        author: remission.companyNameSnapshot,
      );

      final localDate = remission.creationDate.toLocal();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.letter,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => _buildHeader(
            remission: remission,
            localDate: localDate,
            companyLogo: companyLogo,
          ),
          footer: (context) => _buildFooter(context, remission.folio),
          build: (context) => [
            pw.SizedBox(height: 16),
            _buildClientInfoSection(
              remission: remission,
              clientLocation: clientLocation,
              sellerName: sellerName,
            ),
            pw.SizedBox(height: 18),
            _buildDetailsTable(remission.details),
            pw.SizedBox(height: 12),
            _buildTotalBox(remission.totalAmount),
            if (userSignature != null || clientSignature != null) ...[
          pw.SizedBox(height: 28),
          _buildSignaturesSection(
          userSignature: userSignature,
           clientSignature: clientSignature,
        sellerName: sellerName,
          clientName: remission.clientNameSnapshot,
            ),
            ],
            if (evidencePhoto != null) ...[
              pw.SizedBox(height: 24),
              _buildEvidenceSection(evidencePhoto),
            ],
          ],
        ),
      );

      final bytes = await pdf.save();
      return Success(bytes);
    } catch (e) {
      return Failure('Error al generar el documento PDF: $e');
    }
  }

  @override
  Future<Result<void>> sharePdf({
    required Uint8List pdfBytes,
    required String fileName,
  }) async {
    try {
      await Printing.sharePdf(
        bytes: pdfBytes,
        filename: fileName,
      );
      return const Success(null);
    } catch (e) {
      return Failure('No se pudo abrir el menú para compartir el PDF: $e');
    }
  }

  @override
  Future<Result<void>> previewOrPrintPdf({
    required Uint8List pdfBytes,
    required String documentName,
  }) async {
    try {
      await Printing.layoutPdf(
        name: documentName,
        onLayout: (_) async => pdfBytes,
      );
      return const Success(null);
    } catch (e) {
      return Failure('No se pudo abrir la vista previa de impresión: $e');
    }
  }

//PDF Document
  pw.Widget _buildHeader({
    required Remission remission,
    required DateTime localDate,
    pw.ImageProvider? companyLogo,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 12),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: _primaryColor, width: 1.5),
        ),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // Logo + Name
          pw.Expanded(
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                if (companyLogo != null) ...[
                  pw.Container(
                    width: 52,
                    height: 52,
                    margin: const pw.EdgeInsets.only(right: 12),
                    child: pw.Image(companyLogo, fit: pw.BoxFit.contain),
                  ),
                ],
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        remission.companyNameSnapshot,
                        style: pw.TextStyle(
                          fontSize: 16,
                          fontWeight: pw.FontWeight.bold,
                          color: _primaryColor,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Comprobante de entrega de mercancía',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: _mutedTextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Folio and Date
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: pw.BoxDecoration(
              color: _lightBgColor,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: _borderColor),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'NOTA DE REMISIÓN',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                    color: _mutedTextColor,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  'FOLIO #${remission.folio}',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: _primaryColor,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _formatDateTime(localDate),
                  style: const pw.TextStyle(
                    fontSize: 8.5,
                    color: _mutedTextColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildClientInfoSection({
    required Remission remission,
    String? clientLocation,
    String? sellerName,
  }) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        color: _lightBgColor,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: _borderColor),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Cliente:', remission.clientNameSnapshot),
          if (clientLocation != null && clientLocation.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            _buildInfoRow('Ubicación:', clientLocation.trim()),
          ],
          if (sellerName != null && sellerName.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            _buildInfoRow('Atendido por:', sellerName.trim()),
          ],
        ],
      ),
    );
  }

  pw.Widget _buildInfoRow(String label, String value) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.SizedBox(
          width: 78,
          child: pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
              color: _mutedTextColor,
            ),
          ),
        ),
        pw.Expanded(
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 9.5),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildDetailsTable(List<DetailLine> details) {
    return pw.Table(
      border: pw.TableBorder.all(color: _borderColor, width: 0.6),
      columnWidths: const {
        0: pw.FlexColumnWidth(1.1), // Amount
        1: pw.FlexColumnWidth(4.3), // Product / Description
        2: pw.FlexColumnWidth(1.6), // unit price
        3: pw.FlexColumnWidth(1.8), // import
      },
      children: [
        // Cabecera de tabla
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _primaryColor),
          children: [
            _tableHeaderCell('Cant.', align: pw.TextAlign.center),
            _tableHeaderCell('Concepto'),
            _tableHeaderCell('P. Unitario', align: pw.TextAlign.right),
            _tableHeaderCell('Importe', align: pw.TextAlign.right),
          ],
        ),
        // Filas de productos
        ...details.asMap().entries.map((entry) {
          final index = entry.key;
          final line = entry.value;
          final rowBg = index.isOdd ? _lightBgColor : PdfColors.white;

          return pw.TableRow(
            decoration: pw.BoxDecoration(color: rowBg),
            children: [
              _tableCell(
                _formatQuantity(line.amount),
                align: pw.TextAlign.center,
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      line.productNameSnapshot,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (line.description != null &&
                        line.description!.trim().isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        line.description!.trim(),
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: _mutedTextColor,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              _tableCell(
                _formatCurrency(line.unitPriceAtThatTime),
                align: pw.TextAlign.right,
              ),
              _tableCell(
                _formatCurrency(line.subTotal),
                align: pw.TextAlign.right,
                isBold: true,
              ),
            ],
          );
        }),
      ],
    );
  }

  pw.Widget _tableHeaderCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
      ),
    );
  }

  pw.Widget _tableCell(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool isBold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 9.5,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  pw.Widget _buildTotalBox(double totalAmount) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.end,
      children: [
        pw.Container(
          width: 210,
          padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: pw.BoxDecoration(
            color: _primaryColor,
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'TOTAL',
                style: pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
              pw.Text(
                _formatCurrency(totalAmount),
                style: pw.TextStyle(
                  fontSize: 12.5,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.white,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

pw.Widget _buildSignaturesSection({
  pw.ImageProvider? userSignature,
  pw.ImageProvider? clientSignature,
  String? sellerName,
  required String clientName,
}) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.spaceEvenly,
    crossAxisAlignment: pw.CrossAxisAlignment.end,
    children: [
      if (userSignature != null)
        _buildSingleSignatureBlock(
          title: 'Firma del Vendedor',
          subtitle: sellerName,
          signature: userSignature,
        ),
      if (userSignature != null && clientSignature != null)
        pw.SizedBox(width: 28),
      if (clientSignature != null)
        _buildSingleSignatureBlock(
          title: 'Firma de Conformidad (Cliente)',
          subtitle: clientName,
          signature: clientSignature,
        ),
    ],
  );
}

  pw.Widget _buildSingleSignatureBlock({
    required String title,
    String? subtitle,
    pw.ImageProvider? signature,
  }) {
    return pw.Expanded(
      child: pw.Column(
        children: [
          pw.Container(
            height: 70,
            alignment: pw.Alignment.center,
            child: signature != null
                ? pw.Image(signature, fit: pw.BoxFit.contain)
                : pw.Text(
                    'Sin imagen de firma',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: _mutedTextColor,
                    ),
                  ),
          ),
          pw.Container(
            height: 1,
            color: _primaryColor,
            margin: const pw.EdgeInsets.symmetric(vertical: 4),
          ),
          pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          if (subtitle != null && subtitle.trim().isNotEmpty)
            pw.Text(
              subtitle.trim(),
              style: const pw.TextStyle(
                fontSize: 8,
                color: _mutedTextColor,
              ),
              maxLines: 1,
            ),
        ],
      ),
    );
  }

  pw.Widget _buildEvidenceSection(pw.ImageProvider evidencePhoto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          'Evidencia Fotográfica de Entrega',
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: _primaryColor,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Center(
          child: pw.Container(
            constraints: const pw.BoxConstraints(maxHeight: 240),
            padding: const pw.EdgeInsets.all(6),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(color: _borderColor),
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Image(evidencePhoto, fit: pw.BoxFit.contain),
          ),
        ),
      ],
    );
  }

  pw.Widget _buildFooter(pw.Context context, String folio) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 12),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: _borderColor, width: 0.6),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Nota de Remisión #$folio',
            style: const pw.TextStyle(fontSize: 8, color: _mutedTextColor),
          ),
          pw.Text(
            'Página ${context.pageNumber} de ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: _mutedTextColor),
          ),
        ],
      ),
    );
  }


  /// Supports local disk paths (/data/...) and URLs remotas (https://...) 
  Future<pw.ImageProvider?> _loadImage(String? path) async {
    if (path == null || path.trim().isEmpty) return null;
    final cleanPath = path.trim();

    try {
      if (cleanPath.startsWith('http://') || cleanPath.startsWith('https://')) {
        return await networkImage(cleanPath);
      }

      final file = File(cleanPath);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;

      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  String _formatDateTime(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/$year  $hour:$minute';
  }

  String _formatQuantity(double value) {
    if (value == value.roundToDouble()) {
      return value.toInt().toString();
    }
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String _formatCurrency(double amount) {
    final fixed = amount.toStringAsFixed(2);
    final parts = fixed.split('.');
    final integerPart = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '\$$integerPart.${parts[1]}';
  }
}