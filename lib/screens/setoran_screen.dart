import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';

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
  List<Setoran> _list = [];
  int _belumDisetor = 0;
  int _completedBuyAmount = 0;
  int _totalSudahDisetor = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait([
        widget.api.fetchSetoran(),
        widget.api.fetchReports(period: 'semua'),
      ]);
      if (!mounted) return;
      final rep = results[1] as OrderReport;
      setState(() {
        _list = results[0] as List<Setoran>;
        _belumDisetor = rep.belumDisetor;
        _completedBuyAmount = rep.completedBuyAmount;
        _totalSudahDisetor = rep.totalSetoranVerified;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _openCreateSetoranModal() {
    final amountCtrl = TextEditingController(text: _belumDisetor > 0 ? _belumDisetor.toString() : '');
    final nameCtrl = TextEditingController();
    final refCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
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
                            depositDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    final bodyTextColor = isDark ? Colors.grey.shade300 : Colors.grey.shade700;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreateSetoranModal,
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
                      ],
                    ),
                  ),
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
                            if (!isVerified || widget.isLoggedIn) ...[
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  if (!isVerified)
                                    OutlinedButton(
                                      onPressed: () async {
                                        await widget.api.verifySetoran(s.id);
                                        if (!mounted) return;
                                        _loadData();
                                      },
                                      child: const Text('Verifikasi'),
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
                          ],
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }
}
