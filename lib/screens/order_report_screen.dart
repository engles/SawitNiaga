import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/date_helper.dart';

class _ShippedVariantSummary {
  final String label;
  int totalQty;
  double totalLiters;
  int? currentStock;

  _ShippedVariantSummary({
    required this.label,
    required this.totalQty,
    required this.totalLiters,
    this.currentStock,
  });
}

class OrderReportScreen extends StatefulWidget {
  final ApiService api;
  const OrderReportScreen({super.key, required this.api});

  @override
  State<OrderReportScreen> createState() => _OrderReportScreenState();
}

class _OrderReportScreenState extends State<OrderReportScreen> {
  final NumberFormat _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  String _period = 'semua';
  DateTimeRange? _dateRange;
  OrderReport? _report;
  List<_ShippedVariantSummary> _shippedVariants = [];
  bool _loading = true;
  String? _error;

  final List<Map<String, String>> _periods = const [
    {'key': 'hari_ini', 'label': 'Hari Ini'},
    {'key': 'minggu_ini', 'label': '7 Hari'},
    {'key': 'bulan_ini', 'label': 'Bulan Ini'},
    {'key': 'semua', 'label': 'Semua'},
  ];

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  bool _isWithinFilter(String rawDate) {
    final wib = parseToUtcPlus7(rawDate);
    if (wib == null) return _dateRange == null && _period == 'semua';

    if (_dateRange != null) {
      final start = DateTime(
        _dateRange!.start.year,
        _dateRange!.start.month,
        _dateRange!.start.day,
      );
      final end = DateTime(
        _dateRange!.end.year,
        _dateRange!.end.month,
        _dateRange!.end.day,
        23,
        59,
        59,
        999,
      );
      return !wib.isBefore(start) && !wib.isAfter(end);
    }

    if (_period == 'semua') return true;
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final startOfToday = DateTime(nowWib.year, nowWib.month, nowWib.day);
    if (_period == 'hari_ini') {
      return !wib.isBefore(startOfToday);
    }
    if (_period == 'minggu_ini') {
      final sevenDaysAgo = startOfToday.subtract(const Duration(days: 6));
      return !wib.isBefore(sevenDaysAgo);
    }
    if (_period == 'bulan_ini') {
      final startOfMonth = DateTime(nowWib.year, nowWib.month, 1);
      return !wib.isBefore(startOfMonth);
    }
    return true;
  }

  Future<void> _pickDateRange() async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime(nowWib.year + 1, 12, 31),
      initialDateRange: _dateRange,
      helpText: 'Pilih Rentang Tanggal Laporan',
      saveText: 'Terapkan',
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
      _loadReport();
    }
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final startStr = _dateRange != null
          ? DateFormat('yyyy-MM-dd').format(_dateRange!.start)
          : null;
      final endStr = _dateRange != null
          ? DateFormat('yyyy-MM-dd').format(_dateRange!.end)
          : null;

      final results = await Future.wait([
        widget.api.fetchReports(
          period: _period,
          startDate: startStr,
          endDate: endStr,
        ),
        widget.api.fetchOrders(status: 'semua'),
        widget.api.fetchProducts(),
        widget.api.fetchSetoran(),
      ]);

      if (!mounted) return;

      final backendReport = results[0] as OrderReport;
      final allOrders = results[1] as List<Order>;
      final products = results[2] as List<Product>;
      final allSetoran = results[3] as List<Setoran>;

      final productMap = {for (final p in products) p.id: p};

      // Hitung stok barang per varian kemasan yang sudah terkirim ('dikirim' atau 'selesai')
      final shippedMap = <String, _ShippedVariantSummary>{};
      final filteredOrders = allOrders
          .where((o) => o.status != 'dibatalkan' && _isWithinFilter(o.createdAt))
          .toList();

      for (final o in filteredOrders) {
        if (o.status == 'dikirim' || o.status == 'selesai') {
          for (final item in o.items) {
            final prod = productMap[item.productId];
            final label = prod != null
                ? '${prod.name} (${prod.variant})'
                : item.productName;
            final key = prod != null ? 'id_${prod.id}' : 'name_$label';

            if (!shippedMap.containsKey(key)) {
              shippedMap[key] = _ShippedVariantSummary(
                label: label,
                totalQty: 0,
                totalLiters: 0,
                currentStock: prod?.stock,
              );
            }
            shippedMap[key]!.totalQty += item.qty;
            shippedMap[key]!.totalLiters += item.qty * item.litersPerUnit;
          }
        }
      }

      OrderReport effectiveReport = backendReport;
      if (_dateRange != null || _period != 'semua') {
        final completedOrders =
            filteredOrders.where((o) => o.status == 'selesai').toList();
        final totalRevenue =
            filteredOrders.fold<int>(0, (s, o) => s + o.totalAmount);
        final totalBuy =
            filteredOrders.fold<int>(0, (s, o) => s + o.totalBuyAmount);
        final totalLiters =
            filteredOrders.fold<double>(0, (s, o) => s + o.totalLiters);
        final completedRev =
            completedOrders.fold<int>(0, (s, o) => s + o.totalAmount);
        final completedBuy =
            completedOrders.fold<int>(0, (s, o) => s + o.totalBuyAmount);

        final filteredSetoran = allSetoran
            .where((s) => _isWithinFilter(
                s.depositDate.isNotEmpty ? s.depositDate : s.createdAt))
            .toList();
        final verifiedSetoran = filteredSetoran
            .where((s) => s.status == 'terverifikasi')
            .fold<int>(0, (sum, s) => sum + s.amount);
        final pendingSetoran = filteredSetoran
            .where((s) => s.status != 'terverifikasi')
            .fold<int>(0, (sum, s) => sum + s.amount);

        final paymentTotals = <String, int>{};
        for (final o in filteredOrders) {
          paymentTotals[o.paymentMethod] =
              (paymentTotals[o.paymentMethod] ?? 0) + o.totalAmount;
        }

        final belumDisetor = completedBuy - verifiedSetoran;
        effectiveReport = OrderReport(
          period: _dateRange != null ? 'custom' : _period,
          totalOrders: filteredOrders.length,
          totalRevenue: totalRevenue,
          totalBuyAmount: totalBuy,
          totalLiters: totalLiters,
          completedRevenue: completedRev,
          completedBuyAmount: completedBuy,
          completedProfit: completedRev - completedBuy,
          belumDisetor: belumDisetor > 0 ? belumDisetor : 0,
          totalSetoranVerified: verifiedSetoran,
          totalSetoranPending: pendingSetoran,
          paymentBreakdown: paymentTotals.entries
              .map((e) => PaymentBreakdown(method: e.key, amount: e.value))
              .toList(),
        );
      }

      setState(() {
        _report = effectiveReport;
        _shippedVariants = shippedMap.values.toList()
          ..sort((a, b) => b.totalQty.compareTo(a.totalQty));
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Widget _metricCard(String title, String value, {Color? accent}) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final titleColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    final defaultValueColor = Theme.of(context).colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: TextStyle(fontSize: 12, color: titleColor)),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: accent ?? defaultValueColor,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final dateRangeLabel = _dateRange == null
        ? 'Filter Tanggal'
        : '${DateFormat('dd/MM/yy').format(_dateRange!.start)} - ${DateFormat('dd/MM/yy').format(_dateRange!.end)}';

    return RefreshIndicator(
      onRefresh: _loadReport,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _periods.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final p = _periods[idx];
                return ChoiceChip(
                  label: Text(p['label']!),
                  selected: _dateRange == null && _period == p['key'],
                  onSelected: (_) {
                    setState(() {
                      _dateRange = null;
                      _period = p['key']!;
                    });
                    _loadReport();
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _pickDateRange,
                icon: const Icon(Icons.date_range_outlined, size: 18),
                label: Text(dateRangeLabel),
              ),
              if (_dateRange != null) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () {
                    setState(() => _dateRange = null);
                    _loadReport();
                  },
                  child: const Text('Reset Tanggal'),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Center(child: Text(_error!))
          else if (_report != null) ...[
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.55,
              children: [
                _metricCard('Total Omzet (Harga Jual)', _rupiah.format(_report!.totalRevenue)),
                _metricCard('Total Volume', '${_report!.totalLiters} Liter'),
                _metricCard('Jumlah Order', '${_report!.totalOrders} Transaksi'),
                _metricCard(
                  'Belum Disetor (Harga Beli)',
                  _rupiah.format(_report!.belumDisetor),
                  accent: const Color(0xFFB45309),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Laba Order Selesai (Jual - Beli)',
                          style: TextStyle(fontSize: 12, color: subTextColor),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _rupiah.format(_report!.completedProfit),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: _report!.completedProfit >= 0
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Total Barang Terkirim per Varian Kemasan',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Berdasarkan order berstatus dikirim dan selesai',
                    style: TextStyle(fontSize: 12, color: subTextColor),
                  ),
                  const SizedBox(height: 12),
                  if (_shippedVariants.isEmpty)
                    const Text('Belum ada barang terkirim pada periode ini.')
                  else
                    ..._shippedVariants.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                    if (item.currentStock != null)
                                      Text(
                                        'Sisa stok saat ini: ${item.currentStock}',
                                        style: TextStyle(fontSize: 12, color: subTextColor),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${item.totalQty} Kemasan',
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                  Text(
                                    '${item.totalLiters} Liter',
                                    style: TextStyle(fontSize: 12, color: subTextColor),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        )),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rincian Metode Pembayaran', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  if (_report!.paymentBreakdown.isEmpty)
                    const Text('Belum ada transaksi pada periode ini.')
                  else
                    ..._report!.paymentBreakdown.map((item) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(item.method, style: const TextStyle(fontWeight: FontWeight.w500)),
                              Text(_rupiah.format(item.amount), style: const TextStyle(fontWeight: FontWeight.bold)),
                            ],
                          ),
                        )),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Rekapitulasi Setoran Kas', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Omzet Order Selesai (Harga Jual)'),
                      Text(_rupiah.format(_report!.completedRevenue), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Wajib Setor (Harga Beli)'),
                      Text(_rupiah.format(_report!.completedBuyAmount), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Laba (Jual - Beli)'),
                      Text(
                        _rupiah.format(_report!.completedProfit),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _report!.completedProfit >= 0
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFDC2626),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Setoran Terverifikasi'),
                      Text(_rupiah.format(_report!.totalSetoranVerified), style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF16A34A))),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Menunggu Verifikasi'),
                      Text(_rupiah.format(_report!.totalSetoranPending), style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFFD97706))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
