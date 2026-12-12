import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import 'date_helper.dart';

class ReceiptPrinter {
  static final NumberFormat _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  // Ukuran kertas thermal 58mm
  static const PdfPageFormat format58mm = PdfPageFormat(
    58 * PdfPageFormat.mm,
    double.infinity,
    marginAll: 3 * PdfPageFormat.mm,
  );

  static pw.Widget _dashedDivider() {
    return pw.Container(
      margin: const pw.EdgeInsets.symmetric(vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(
            color: PdfColors.grey700,
            width: 0.6,
            style: pw.BorderStyle.dashed,
          ),
        ),
      ),
    );
  }

  static String _resolveTitle(String? title) {
    final trimmed = (title ?? '').trim();
    return trimmed.isEmpty ? 'SAWITNIAGA' : trimmed;
  }

  static String _resolveOrderHeader(String? header) {
    final trimmed = (header ?? '').trim();
    return trimmed.isEmpty ? 'Nota Order Minyak Goreng' : trimmed;
  }

  static String _resolveOrderFooter(String? footer) {
    final trimmed = (footer ?? '').trim();
    return trimmed.isEmpty ? 'Terima kasih atas pesanan Anda' : trimmed;
  }

  static pw.Widget _pdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 0.8),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
          pw.SizedBox(width: 6),
          pw.Expanded(
            child: pw.Text(
              value,
              textAlign: pw.TextAlign.right,
              style: const pw.TextStyle(fontSize: 8),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _previewInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> printOrder58mm(
    Order order, {
    String? reportTitle,
    String? headerSubtitle,
    String? footerText,
  }) async {
    final doc = pw.Document();
    final headerTitle = _resolveTitle(reportTitle);
    final resolvedHeader = _resolveOrderHeader(headerSubtitle);
    final resolvedFooter = _resolveOrderFooter(footerText);
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';

    final storeLabel =
        order.storeName.trim().isNotEmpty ? order.storeName.trim() : '-';

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  headerTitle,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  resolvedHeader,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 4),
              _dashedDivider(),
              _pdfInfoRow('No. Order', order.orderCode),
              _pdfInfoRow('Tanggal', dateStr),
              _pdfInfoRow('Pelanggan', storeLabel),
              if (order.phone.isNotEmpty) _pdfInfoRow('HP', order.phone),
              if (order.address.isNotEmpty) _pdfInfoRow('Alamat', order.address),
              _pdfInfoRow('Bayar', order.paymentMethod),
              _dashedDivider(),
              ...order.items.map(
                (item) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 2),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        item.productName,
                        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '${item.qty} x ${_rupiah.format(item.unitPrice)}',
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                          pw.Text(
                            _rupiah.format(item.subtotal),
                            style: const pw.TextStyle(fontSize: 8),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              _dashedDivider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'TOTAL BAYAR',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    _rupiah.format(order.totalAmount),
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (order.notes.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text('Catatan: ${order.notes}', style: const pw.TextStyle(fontSize: 7.5)),
              ],
              pw.SizedBox(height: 6),
              _dashedDivider(),
              pw.Center(
                child: pw.Text(
                  resolvedFooter,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Nota_${order.orderCode}_58mm',
      format: format58mm,
      dynamicLayout: false,
      onLayout: (PdfPageFormat _) async => doc.save(),
    );
  }

  static void showReceiptPreview58mm(
    BuildContext context,
    Order order, {
    String? reportTitle,
    String? headerSubtitle,
    String? footerText,
  }) {
    final headerTitle = _resolveTitle(reportTitle);
    final resolvedHeader = _resolveOrderHeader(headerSubtitle);
    final resolvedFooter = _resolveOrderFooter(footerText);
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';

    final storeLabel =
        order.storeName.trim().isNotEmpty ? order.storeName.trim() : '-';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Preview Nota 58mm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              width: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.black87,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headerTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    Text(
                      resolvedHeader,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10),
                    ),
                    const Divider(),
                    _previewInfoRow('No. Order', order.orderCode),
                    _previewInfoRow('Tanggal', dateStr),
                    _previewInfoRow('Pelanggan', storeLabel),
                    if (order.phone.isNotEmpty) _previewInfoRow('HP', order.phone),
                    if (order.address.isNotEmpty) _previewInfoRow('Alamat', order.address),
                    _previewInfoRow('Bayar', order.paymentMethod),
                    const Divider(),
                    ...order.items.map(
                      (item) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('${item.qty} x ${_rupiah.format(item.unitPrice)}'),
                                Text(_rupiah.format(item.subtotal)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(_rupiah.format(order.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (order.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Catatan: ${order.notes}', style: const TextStyle(fontSize: 10)),
                    ],
                    const Divider(),
                    Text(
                      resolvedFooter,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await printOrder58mm(
                  order,
                  reportTitle: headerTitle,
                  headerSubtitle: resolvedHeader,
                  footerText: resolvedFooter,
                );
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Cetak 58mm'),
            ),
          ],
        );
      },
    );
  }

  static Future<void> printSetoran58mm(
    Setoran setoran, {
    String? reportTitle,
  }) async {
    final doc = pw.Document();
    final headerTitle = _resolveTitle(reportTitle);
    final timeStr = setoran.createdAt.isNotEmpty
        ? formatWibDateTime(setoran.createdAt)
        : setoran.depositDate;
    final statusStr = setoran.status == 'terverifikasi'
        ? 'TERVERIFIKASI'
        : 'MENUNGGU VERIFIKASI';

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  headerTitle,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Bukti Setoran Kas',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 4),
              _dashedDivider(),
              pw.Text('Kode Setor : ${setoran.depositCode}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Tanggal    : ${setoran.depositDate}', style: const pw.TextStyle(fontSize: 8)),
              if (timeStr.isNotEmpty)
                pw.Text('Waktu      : $timeStr', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Penyetor   : ${setoran.depositorName}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Metode     : ${setoran.method}', style: const pw.TextStyle(fontSize: 8)),
              if (setoran.referenceNo.isNotEmpty)
                pw.Text('No. Ref    : ${setoran.referenceNo}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Status     : $statusStr', style: const pw.TextStyle(fontSize: 8)),
              _dashedDivider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'NOMINAL SETOR',
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    _rupiah.format(setoran.amount),
                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (setoran.notes.isNotEmpty) ...[
                pw.SizedBox(height: 4),
                pw.Text('Catatan: ${setoran.notes}', style: const pw.TextStyle(fontSize: 7.5)),
              ],
              pw.SizedBox(height: 6),
              _dashedDivider(),
              pw.Center(
                child: pw.Text(
                  'Dicetak: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB',
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Setoran_${setoran.depositCode}_58mm',
      format: format58mm,
      dynamicLayout: false,
      onLayout: (PdfPageFormat _) async => doc.save(),
    );
  }

  static void showSetoranPreview58mm(
    BuildContext context,
    Setoran setoran, {
    String? reportTitle,
  }) {
    final headerTitle = _resolveTitle(reportTitle);
    final statusStr = setoran.status == 'terverifikasi'
        ? 'TERVERIFIKASI'
        : 'MENUNGGU VERIFIKASI';

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Preview Setoran 58mm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              width: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.black87,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headerTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const Text('Bukti Setoran Kas', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                    const Divider(),
                    Text('Kode    : ${setoran.depositCode}'),
                    Text('Tanggal : ${setoran.depositDate}'),
                    Text('Penyetor: ${setoran.depositorName}'),
                    Text('Metode  : ${setoran.method}'),
                    if (setoran.referenceNo.isNotEmpty) Text('No. Ref : ${setoran.referenceNo}'),
                    Text('Status  : $statusStr'),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('NOMINAL', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(_rupiah.format(setoran.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (setoran.notes.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text('Catatan: ${setoran.notes}', style: const TextStyle(fontSize: 10)),
                    ],
                    const Divider(),
                    const Text('Terima kasih', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await printSetoran58mm(setoran, reportTitle: headerTitle);
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Cetak 58mm'),
            ),
          ],
        );
      },
    );
  }

  static Future<void> printSetoranSummary58mm({
    required int belumDisetor,
    required int completedBuyAmount,
    required int totalSudahDisetor,
    required List<Setoran> recentList,
    String? reportTitle,
  }) async {
    final doc = pw.Document();
    final headerTitle = _resolveTitle(reportTitle);
    final nowWib = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.now().toUtc().add(const Duration(hours: 7)));

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  headerTitle,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Rekap Setoran Kas',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  '$nowWib WIB',
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ),
              _dashedDivider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Wajib Setor', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(_rupiah.format(completedBuyAmount), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Sudah Disetor', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(_rupiah.format(totalSudahDisetor), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'BELUM DISETOR',
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    _rupiah.format(belumDisetor),
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (recentList.isNotEmpty) ...[
                _dashedDivider(),
                pw.Text(
                  'Riwayat Setoran (${recentList.length})',
                  style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 2),
                ...recentList.take(12).map(
                      (s) => pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(s.depositDate, style: const pw.TextStyle(fontSize: 7.5)),
                                pw.Text(
                                  _rupiah.format(s.amount),
                                  style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
                                ),
                              ],
                            ),
                            pw.Text(
                              '${s.depositorName} · ${s.method}',
                              style: const pw.TextStyle(fontSize: 7),
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
              _dashedDivider(),
              pw.Center(
                child: pw.Text(
                  'Terima kasih',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Rekap_Setoran_58mm',
      format: format58mm,
      dynamicLayout: false,
      onLayout: (PdfPageFormat _) async => doc.save(),
    );
  }

  static void showSetoranSummaryPreview58mm(
    BuildContext context, {
    required int belumDisetor,
    required int completedBuyAmount,
    required int totalSudahDisetor,
    required List<Setoran> recentList,
    String? reportTitle,
  }) {
    final headerTitle = _resolveTitle(reportTitle);
    final nowWib = DateFormat('dd/MM/yyyy HH:mm')
        .format(DateTime.now().toUtc().add(const Duration(hours: 7)));

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Preview Rekap Setoran 58mm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              width: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.black87,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headerTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const Text('Rekap Setoran Kas', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                    Text('$nowWib WIB', textAlign: TextAlign.center, style: const TextStyle(fontSize: 9)),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Wajib Setor'),
                        Text(_rupiah.format(completedBuyAmount)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Sudah Disetor'),
                        Text(_rupiah.format(totalSudahDisetor)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('BELUM DISETOR', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(_rupiah.format(belumDisetor), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (recentList.isNotEmpty) ...[
                      const Divider(),
                      Text('Riwayat (${recentList.length}):', style: const TextStyle(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      ...recentList.take(8).map(
                            (s) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1.5),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text('${s.depositDate} ${s.depositorName}', overflow: TextOverflow.ellipsis)),
                                  const SizedBox(width: 6),
                                  Text(_rupiah.format(s.amount)),
                                ],
                              ),
                            ),
                          ),
                    ],
                    const Divider(),
                    const Text('Terima kasih', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await printSetoranSummary58mm(
                  belumDisetor: belumDisetor,
                  completedBuyAmount: completedBuyAmount,
                  totalSudahDisetor: totalSudahDisetor,
                  recentList: recentList,
                  reportTitle: headerTitle,
                );
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Cetak 58mm'),
            ),
          ],
        );
      },
    );
  }

  static Future<void> printOrderSetoran58mm({
    required Order order,
    required int paidAmount,
    required int remainingAmount,
    required String statusLabel,
    String? reportTitle,
  }) async {
    final doc = pw.Document();
    final headerTitle = _resolveTitle(reportTitle);
    final storeLabel =
        order.storeName.trim().isNotEmpty ? order.storeName.trim() : '-';
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';
    final isDone = order.status == 'selesai';
    final profit = order.totalAmount - order.totalBuyAmount;

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  headerTitle,
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Nota Setoran per Order',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 4),
              _dashedDivider(),
              _pdfInfoRow('No. Order', order.orderCode),
              _pdfInfoRow('Tanggal', dateStr),
              _pdfInfoRow('Pelanggan', storeLabel),
              _pdfInfoRow('Bayar', order.paymentMethod),
              _pdfInfoRow('Status', statusLabel),
              if (order.items.isNotEmpty) ...[
                _dashedDivider(),
                ...order.items.map(
                  (item) => pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          item.productName,
                          style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              '${item.qty} x ${_rupiah.format(item.unitPrice)}',
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                            pw.Text(
                              _rupiah.format(item.subtotal),
                              style: const pw.TextStyle(fontSize: 8),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              _dashedDivider(),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Omzet (Jual)', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(_rupiah.format(order.totalAmount), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Wajib Setor',
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    _rupiah.format(order.totalBuyAmount),
                    style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                  ),
                ],
              ),
              if (isDone) ...[
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('Sudah Disetor', style: const pw.TextStyle(fontSize: 8)),
                    pw.Text(_rupiah.format(paidAmount), style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'Sisa Setoran',
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                    ),
                    pw.Text(
                      _rupiah.format(remainingAmount),
                      style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ],
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Laba Transaksi', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text(_rupiah.format(profit), style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.SizedBox(height: 6),
              _dashedDivider(),
              pw.Center(
                child: pw.Text(
                  'Dicetak: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB',
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ),
              pw.SizedBox(height: 8),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(
      name: 'Setoran_Order_${order.orderCode}_58mm',
      format: format58mm,
      dynamicLayout: false,
      onLayout: (PdfPageFormat _) async => doc.save(),
    );
  }

  static void showOrderSetoranPreview58mm(
    BuildContext context, {
    required Order order,
    required int paidAmount,
    required int remainingAmount,
    required String statusLabel,
    String? reportTitle,
  }) {
    final headerTitle = _resolveTitle(reportTitle);
    final storeLabel =
        order.storeName.trim().isNotEmpty ? order.storeName.trim() : '-';
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';
    final isDone = order.status == 'selesai';
    final profit = order.totalAmount - order.totalBuyAmount;

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Preview Setoran Order 58mm', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Container(
              width: 220,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 11,
                  color: Colors.black87,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      headerTitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const Text('Nota Setoran per Order', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                    const Divider(),
                    _previewInfoRow('No. Order', order.orderCode),
                    _previewInfoRow('Tanggal', dateStr),
                    _previewInfoRow('Pelanggan', storeLabel),
                    _previewInfoRow('Bayar', order.paymentMethod),
                    _previewInfoRow('Status', statusLabel),
                    if (order.items.isNotEmpty) ...[
                      const Divider(),
                      ...order.items.map(
                        (item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.productName, style: const TextStyle(fontWeight: FontWeight.bold)),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${item.qty} x ${_rupiah.format(item.unitPrice)}'),
                                  Text(_rupiah.format(item.subtotal)),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Omzet (Jual)'),
                        Text(_rupiah.format(order.totalAmount)),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Wajib Setor', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text(_rupiah.format(order.totalBuyAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    if (isDone) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Sudah Disetor'),
                          Text(_rupiah.format(paidAmount)),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Sisa Setoran', style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(_rupiah.format(remainingAmount), style: const TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Laba Transaksi'),
                        Text(_rupiah.format(profit)),
                      ],
                    ),
                    const Divider(),
                    const Text('Terima kasih', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                await printOrderSetoran58mm(
                  order: order,
                  paidAmount: paidAmount,
                  remainingAmount: remainingAmount,
                  statusLabel: statusLabel,
                  reportTitle: headerTitle,
                );
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Cetak 58mm'),
            ),
          ],
        );
      },
    );
  }
}
