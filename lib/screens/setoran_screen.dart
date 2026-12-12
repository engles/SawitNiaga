import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/date_helper.dart';
import '../utils/receipt_printer.dart';

class _OrderSetoranItem {
  final Order order;
  final int paidAmount;
  final int remainingAmount;

  const _OrderSetoranItem({
    required this.order,
    required this.paidAmount,
    required this.remainingAmount,
  });
}

class SetoranScreen extends StatefulWidget {
  final ApiService api;
  final bool isLoggedIn;
  const SetoranScreen({
    super.key,
    required this.api,
    required this.isLoggedIn,
  });

  @override
  State<SetoranScreen> createState() => _SetoranScreenState();
}

class _SetoranScreenState extends State<SetoranScreen> {
  final NumberFormat _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  String _period = 'semua';
  DateTimeRange? _dateRange;
  List<Setoran> _allSetoran = [];
  List<Order> _allOrders = [];
  OrderReport? _backendAllReport;

  List<Setoran> _list = [];
  List<_OrderSetoranItem> _orderSetoranList = [];
  int _belumDisetor = 0;
  int _completedBuyAmount = 0;
  int _totalSudahDisetor = 0;
  String _sectionFilter = 'semua';
  String _orderStatusFilter = 'selesai';
  bool _loading = true;

  final List<Map<String, String>> _periods = const [
    {'key': 'hari_ini', 'label': 'Hari Ini'},
    {'key': 'minggu_ini', 'label': '7 Hari'},
    {'key': 'bulan_ini', 'label': 'Bulan Ini'},
    {'key': 'semua', 'label': 'Semua'},
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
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
      helpText: 'Pilih Rentang Tanggal Setoran',
      saveText: 'Terapkan',
    );
    if (picked != null) {
      setState(() {
        _dateRange = picked;
        _recomputeFilteredView();
      });
    }
  }

  void _recomputeFilteredView() {
    final isAllUnfiltered = _dateRange == null && _period == 'semua';

    final filteredSetoran = isAllUnfiltered
        ? List<Setoran>.from(_allSetoran)
        : _allSetoran
            .where((s) => _isWithinFilter(
                  s.depositDate.isNotEmpty ? s.depositDate : s.createdAt,
                ))
            .toList();

    final activeOrders = _allOrders
        .where((o) => o.status != 'dibatalkan' && (isAllUnfiltered || _isWithinFilter(o.createdAt)))
        .toList();

    final completedOrders = activeOrders.where((o) => o.status == 'selesai').toList();
    final computedCompletedBuy = completedOrders.fold<int>(
      0,
      (sum, o) => sum + (o.totalBuyAmount > 0 ? o.totalBuyAmount : 0),
    );
    final computedVerifiedSetoran = filteredSetoran
        .where((s) => s.status == 'terverifikasi')
        .fold<int>(0, (sum, s) => sum + s.amount);

    final int effectiveCompletedBuy = isAllUnfiltered && _backendAllReport != null
        ? _backendAllReport!.completedBuyAmount
        : computedCompletedBuy;
    final int effectiveVerifiedSetoran = isAllUnfiltered && _backendAllReport != null
        ? _backendAllReport!.totalSetoranVerified
        : computedVerifiedSetoran;
    final int rawBelum = effectiveCompletedBuy - effectiveVerifiedSetoran;
    final int effectiveBelum = isAllUnfiltered && _backendAllReport != null
        ? _backendAllReport!.belumDisetor
        : (rawBelum > 0 ? rawBelum : 0);

    final completedOldestFirst = List<Order>.from(completedOrders)
      ..sort((a, b) {
        final da = parseToUtcPlus7(a.createdAt);
        final db = parseToUtcPlus7(b.createdAt);
        if (da != null && db != null) {
          final cmp = da.compareTo(db);
          if (cmp != 0) return cmp;
        }
        return a.id.compareTo(b.id);
      });

    int remainingPool = effectiveVerifiedSetoran;
    final paidByOrderId = <int, int>{};
    for (final o in completedOldestFirst) {
      final wajib = o.totalBuyAmount > 0 ? o.totalBuyAmount : 0;
      final paid = remainingPool >= wajib ? wajib : (remainingPool > 0 ? remainingPool : 0);
      paidByOrderId[o.id] = paid;
      remainingPool -= paid;
    }

    final orderItems = activeOrders.map((o) {
      if (o.status == 'selesai') {
        final paid = paidByOrderId[o.id] ?? 0;
        final sisa = o.totalBuyAmount - paid;
        return _OrderSetoranItem(
          order: o,
          paidAmount: paid,
          remainingAmount: sisa > 0 ? sisa : 0,
        );
      }
      return _OrderSetoranItem(
        order: o,
        paidAmount: 0,
        remainingAmount: o.totalBuyAmount > 0 ? o.totalBuyAmount : 0,
      );
    }).toList()
      ..sort((a, b) {
        final da = parseToUtcPlus7(a.order.createdAt);
        final db = parseToUtcPlus7(b.order.createdAt);
        if (da != null && db != null) {
          final cmp = db.compareTo(da);
          if (cmp != 0) return cmp;
        }
        return b.order.id.compareTo(a.order.id);
      });

    _list = filteredSetoran;
    _orderSetoranList = orderItems;
    _belumDisetor = effectiveBelum;
    _completedBuyAmount = effectiveCompletedBuy;
    _totalSudahDisetor = effectiveVerifiedSetoran;
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.api.fetchSetoran(),
        widget.api.fetchReports(period: 'semua'),
        widget.api.fetchOrders(status: 'semua'),
      ]);
      if (!mounted) return;
      _allSetoran = results[0] as List<Setoran>;
      _backendAllReport = results[1] as OrderReport;
      _allOrders = results[2] as List<Order>;

      setState(() {
        _recomputeFilteredView();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openCreateSetoranModal({int? initialAmount, String? initialNotes}) {
    final defaultAmount = initialAmount ?? _belumDisetor;
    final amountCtrl = TextEditingController(text: defaultAmount > 0 ? defaultAmount.toString() : '');
    final nameCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController(text: initialNotes ?? '');
    String method = 'Transfer BCA';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Catat Setoran Baru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      'Nominal diambil dari harga beli order selesai',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: amountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Nominal Setoran - Harga Beli (Rp)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: method,
                      decoration: const InputDecoration(labelText: 'Metode Setoran', border: OutlineInputBorder()),
                      items: const [
                        DropdownMenuItem(value: 'Tunai', child: Text('Tunai ke Kasir')),
                        DropdownMenuItem(value: 'Transfer BCA', child: Text('Transfer BCA')),
                        DropdownMenuItem(value: 'Transfer BRI', child: Text('Transfer BRI')),
                        DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                      ],
                      onChanged: (v) => setModalState(() => method = v ?? 'Tunai'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Nama Penyetor / Kurir', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: refCtrl,
                      decoration: const InputDecoration(labelText: 'No. Referensi / Bukti (Opsional)', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(labelText: 'Catatan Setoran', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () async {
                          final amount = int.tryParse(amountCtrl.text.trim()) ?? 0;
                          if (amount <= 0 || nameCtrl.text.trim().isEmpty) return;
                          Navigator.pop(ctx);
                          await widget.api.createSetoran(
                            amount: amount,
                            method: method,
                            depositorName: nameCtrl.text.trim(),
                            depositDate: DateFormat('yyyy-MM-dd').format(
                              DateTime.now().toUtc().add(const Duration(hours: 7)),
                            ),
                            referenceNo: refCtrl.text.trim(),
                            notes: notesCtrl.text.trim(),
                          );
                          if (!mounted) return;
                          _loadData();
                        },
                        child: const Text('Simpan Setoran'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteSetoran(Setoran s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Setoran?'),
        content: Text('Hapus catatan setoran ${s.depositCode} sebesar ${_rupiah.format(s.amount)}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.api.deleteSetoran(s.id);
      if (!mounted) return;
      _loadData();
    }
  }

  Future<void> _confirmClearAllSetoran() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Bersihkan Semua Setoran?'),
        content: const Text('Seluruh riwayat setoran akan dihapus permanen. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Bersihkan Semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.api.clearAllSetoran();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua data setoran berhasil dibersihkan')),
      );
      _loadData();
    }
  }

  Widget _buildAmountRow(String label, String value, {Color? valueColor, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12)),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.bold : FontWeight.w600,
              color: valueColor,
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
    final bodyTextColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;

    final filteredOrders = _orderStatusFilter == 'selesai'
        ? _orderSetoranList.where((e) => e.order.status == 'selesai').toList()
        : _orderSetoranList;

    final dateRangeLabel = _dateRange == null
        ? 'Filter Tanggal'
        : '${DateFormat('dd/MM/yy').format(_dateRange!.start)} - ${DateFormat('dd/MM/yy').format(_dateRange!.end)}';

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openCreateSetoranModal(),
        icon: const Icon(Icons.add),
        label: const Text('Buat Setoran'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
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
                              _recomputeFilteredView();
                            });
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
                            setState(() {
                              _dateRange = null;
                              _recomputeFilteredView();
                            });
                          },
                          child: const Text('Reset Tanggal'),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1C1917),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Tagihan Setoran Belum Disetor (Basis Harga Beli)', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 6),
                        Text(
                          _rupiah.format(_belumDisetor),
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Total wajib setor order selesai: ${_rupiah.format(_completedBuyAmount)}',
                          style: const TextStyle(color: Colors.white60, fontSize: 12),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Total yang sudah disetor: ${_rupiah.format(_totalSudahDisetor)}',
                          style: const TextStyle(
                            color: Color(0xFF86EFAC),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => ReceiptPrinter.showSetoranSummaryPreview58mm(
                            context,
                            belumDisetor: _belumDisetor,
                            completedBuyAmount: _completedBuyAmount,
                            totalSudahDisetor: _totalSudahDisetor,
                            recentList: _list,
                            reportTitle: widget.api.printTitle,
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white38),
                          ),
                          icon: const Icon(Icons.print_outlined, size: 18),
                          label: const Text('Cetak Rekap 58mm'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Semua'),
                          selected: _sectionFilter == 'semua',
                          onSelected: (_) => setState(() => _sectionFilter = 'semua'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text('Per Order (${filteredOrders.length})'),
                          selected: _sectionFilter == 'per_order',
                          onSelected: (_) => setState(() => _sectionFilter = 'per_order'),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text('Riwayat Setoran (${_list.length})'),
                          selected: _sectionFilter == 'riwayat',
                          onSelected: (_) => setState(() => _sectionFilter = 'riwayat'),
                        ),
                      ],
                    ),
                  ),
                  if (_sectionFilter == 'semua' || _sectionFilter == 'per_order') ...[
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'Setoran per Order / Transaksi',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ChoiceChip(
                              label: const Text('Selesai', style: TextStyle(fontSize: 12)),
                              selected: _orderStatusFilter == 'selesai',
                              onSelected: (_) => setState(() => _orderStatusFilter = 'selesai'),
                            ),
                            const SizedBox(width: 6),
                            ChoiceChip(
                              label: const Text('Semua', style: TextStyle(fontSize: 12)),
                              selected: _orderStatusFilter == 'semua',
                              onSelected: (_) => setState(() => _orderStatusFilter = 'semua'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (filteredOrders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: Text('Belum ada transaksi pada kategori ini.')),
                      )
                    else
                      ...filteredOrders.map((item) {
                        final o = item.order;
                        final isDone = o.status == 'selesai';
                        final isPaidFull = isDone && item.remainingAmount == 0;
                        final isPartial = isDone && item.paidAmount > 0 && item.remainingAmount > 0;
                        final profit = o.totalAmount - o.totalBuyAmount;

                        final String badgeText;
                        final Color badgeColor;
                        if (!isDone) {
                          badgeText = 'ORDER ${o.status.toUpperCase()}';
                          badgeColor = const Color(0xFF2563EB);
                        } else if (isPaidFull) {
                          badgeText = 'LUNAS SETOR';
                          badgeColor = const Color(0xFF16A34A);
                        } else if (isPartial) {
                          badgeText = 'SEBAGIAN';
                          badgeColor = const Color(0xFFD97706);
                        } else {
                          badgeText = 'BELUM DISETOR';
                          badgeColor = const Color(0xFFDC2626);
                        }

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      o.orderCode,
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                    ),
                                  ),
                                  Text(
                                    badgeText,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: badgeColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatWibDateTime(o.createdAt),
                                style: TextStyle(fontSize: 11, color: subTextColor),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                o.storeName.trim().isNotEmpty
                                    ? o.storeName.trim()
                                    : '-',
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                              ),
                              Text(
                                o.paymentMethod,
                                style: TextStyle(fontSize: 12, color: subTextColor),
                              ),
                              const Divider(height: 16),
                              _buildAmountRow('Omzet (Harga Jual)', _rupiah.format(o.totalAmount)),
                              _buildAmountRow(
                                'Wajib Setor (Harga Beli)',
                                _rupiah.format(o.totalBuyAmount),
                                bold: true,
                              ),
                              if (isDone) ...[
                                _buildAmountRow(
                                  'Sudah Disetor',
                                  _rupiah.format(item.paidAmount),
                                  valueColor: const Color(0xFF16A34A),
                                ),
                                _buildAmountRow(
                                  'Sisa Belum Disetor',
                                  _rupiah.format(item.remainingAmount),
                                  valueColor: item.remainingAmount > 0
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF16A34A),
                                  bold: true,
                                ),
                              ],
                              _buildAmountRow(
                                'Laba Transaksi',
                                _rupiah.format(profit),
                                valueColor: profit >= 0
                                    ? const Color(0xFF16A34A)
                                    : const Color(0xFFDC2626),
                              ),
                              const SizedBox(height: 10),
                              if (isDone && item.remainingAmount > 0) ...[
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => _openCreateSetoranModal(
                                      initialAmount: item.remainingAmount,
                                      initialNotes: o.storeName.trim().isNotEmpty
                                          ? 'Setoran ${o.orderCode} (${o.storeName.trim()})'
                                          : 'Setoran ${o.orderCode}',
                                    ),
                                    icon: const Icon(Icons.payments_outlined, size: 18),
                                    label: Text('Setor Transaksi Ini (${_rupiah.format(item.remainingAmount)})'),
                                  ),
                                ),
                                const SizedBox(height: 6),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () => ReceiptPrinter.showOrderSetoranPreview58mm(
                                    context,
                                    order: o,
                                    paidAmount: item.paidAmount,
                                    remainingAmount: item.remainingAmount,
                                    statusLabel: badgeText,
                                    reportTitle: widget.api.printTitle,
                                  ),
                                  icon: const Icon(Icons.print_outlined, size: 17),
                                  label: const Text('Cetak Nota Setoran 58mm'),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                  if (_sectionFilter == 'semua' || _sectionFilter == 'riwayat') ...[
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Riwayat Setoran', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        if (widget.isLoggedIn && _list.isNotEmpty)
                          TextButton.icon(
                            onPressed: _confirmClearAllSetoran,
                            icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: Color(0xFFDC2626)),
                            label: const Text('Bersihkan', style: TextStyle(color: Color(0xFFDC2626))),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_list.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('Belum ada data setoran.')),
                      )
                    else
                      ..._list.map((s) {
                        final isVerified = s.status == 'terverifikasi';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: borderColor),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('${s.depositCode} · ${s.depositDate}', style: TextStyle(fontSize: 12, color: subTextColor)),
                                  Text(
                                    isVerified ? 'TERVERIFIKASI' : 'MENUNGGU',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isVerified ? const Color(0xFF16A34A) : const Color(0xFFD97706),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(_rupiah.format(s.amount), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Text('${s.depositorName} · ${s.method}', style: TextStyle(color: bodyTextColor)),
                              if (s.referenceNo.isNotEmpty)
                                Text('Ref: ${s.referenceNo}', style: TextStyle(fontSize: 12, color: subTextColor)),
                              if (s.notes.isNotEmpty)
                                Text('Catatan: ${s.notes}', style: TextStyle(fontSize: 12, color: subTextColor)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (!isVerified) ...[
                                    OutlinedButton(
                                      onPressed: () async {
                                        await widget.api.verifySetoran(s.id);
                                        if (!mounted) return;
                                        _loadData();
                                      },
                                      child: const Text('Verifikasi'),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  OutlinedButton.icon(
                                    onPressed: () => ReceiptPrinter.showSetoranPreview58mm(
                                      context,
                                      s,
                                      reportTitle: widget.api.printTitle,
                                    ),
                                    icon: const Icon(Icons.print_outlined, size: 17),
                                    label: const Text('Cetak 58mm'),
                                  ),
                                  const Spacer(),
                                  if (widget.isLoggedIn)
                                    TextButton.icon(
                                      onPressed: () => _confirmDeleteSetoran(s),
                                      icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFFDC2626)),
                                      label: const Text('Hapus', style: TextStyle(color: Color(0xFFDC2626))),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                ],
              ),
      ),
    );
  }
}
