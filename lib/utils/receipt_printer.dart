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

  static Future<void> printOrder58mm(Order order) async {
    final doc = pw.Document();
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';

    doc.addPage(
      pw.Page(
        pageFormat: format58mm,
        build: (pw.Context ctx) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  'SAWITNIAGA',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'Nota Order Minyak Goreng',
                  style: const pw.TextStyle(fontSize: 8),
                ),
              ),
              pw.SizedBox(height: 4),
              _dashedDivider(),
              pw.Text('No. Order : ${order.orderCode}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Tanggal   : $dateStr', style: const pw.TextStyle(fontSize: 8)),
              pw.Text(
                'Pelanggan : ${order.customerName}${order.storeName.isNotEmpty ? ' (${order.storeName})' : ''}',
                style: const pw.TextStyle(fontSize: 8),
              ),
              if (order.phone.isNotEmpty)
                pw.Text('HP        : ${order.phone}', style: const pw.TextStyle(fontSize: 8)),
              if (order.address.isNotEmpty)
                pw.Text('Alamat    : ${order.address}', style: const pw.TextStyle(fontSize: 8)),
              pw.Text('Bayar     : ${order.paymentMethod}', style: const pw.TextStyle(fontSize: 8)),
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
                  pw.Text('Total Volume', style: const pw.TextStyle(fontSize: 8)),
                  pw.Text('${order.totalLiters} Liter', style: const pw.TextStyle(fontSize: 8)),
                ],
              ),
              pw.SizedBox(height: 2),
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
                  'Terima kasih atas pesanan Anda',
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

  static void showReceiptPreview58mm(BuildContext context, Order order) {
    final dateStr = order.createdAt.isNotEmpty
        ? formatWibDateTime(order.createdAt)
        : '${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now().toUtc().add(const Duration(hours: 7)))} WIB';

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
                    const Text(
                      'SAWITNIAGA',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const Text('Nota Order Minyak Goreng', textAlign: TextAlign.center, style: TextStyle(fontSize: 10)),
                    const Divider(),
                    Text('Order  : ${order.orderCode}'),
                    Text('Waktu  : $dateStr'),
                    Text('Nama   : ${order.customerName}'),
                    if (order.storeName.isNotEmpty) Text('Toko   : ${order.storeName}'),
                    if (order.phone.isNotEmpty) Text('HP     : ${order.phone}'),
                    Text('Bayar  : ${order.paymentMethod}'),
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
                        const Text('Total Liter'),
                        Text('${order.totalLiters} L'),
                      ],
                    ),
                    const SizedBox(height: 2),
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
                await printOrder58mm(order);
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
