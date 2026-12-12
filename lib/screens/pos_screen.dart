import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';
import '../utils/receipt_printer.dart';

class _PosCartItem {
  final String keyId;
  final String kodeBarang;
  final String namaBarang;
  final int hargaJualStandard;
  final int? feePerUnit;
  final double litersPerUnit;
  final int buyPrice;
  final int maxStock;
  int qty;
  bool useTotalMode;
  final TextEditingController priceCtrl;

  _PosCartItem({
    required this.keyId,
    required this.kodeBarang,
    required this.namaBarang,
    required this.hargaJualStandard,
    this.feePerUnit,
    required this.litersPerUnit,
    required this.buyPrice,
    required this.maxStock,
    required this.qty,
    required int initialUnitFieldPrice,
    this.useTotalMode = false,
  }) : priceCtrl = TextEditingController(text: initialUnitFieldPrice.toString());

  int get enteredAmount => int.tryParse(priceCtrl.text.trim()) ?? 0;

  int get unitFieldPrice {
    if (qty <= 0) return 0;
    return useTotalMode ? (enteredAmount / qty).round() : enteredAmount;
  }

  int get subtotalLapangan {
    return useTotalMode ? enteredAmount : (enteredAmount * qty);
  }

  int get subtotalStandard => hargaJualStandard * qty;

  int get selisih => subtotalLapangan - subtotalStandard;

  Map<String, dynamic> toApiJson() {
    final map = <String, dynamic>{
      'nama_barang': namaBarang,
      'qty': qty,
      'harga_jual_standard': hargaJualStandard,
    };
    if (kodeBarang.trim().isNotEmpty) {
      map['kode_barang'] = kodeBarang.trim().toUpperCase();
    }
    if (feePerUnit != null) {
      map['fee_per_unit'] = feePerUnit;
    }
    if (useTotalMode) {
      map['harga_lapangan_total'] = enteredAmount;
    } else {
      map['harga_jual_lapangan'] = enteredAmount;
    }
    return map;
  }

  void dispose() {
    priceCtrl.dispose();
  }
}

class PosScreen extends StatefulWidget {
  final ApiService api;
  final String? defaultUserAt;
  final VoidCallback onSaleCreated;

  const PosScreen({
    super.key,
    required this.api,
    this.defaultUserAt,
    required this.onSaleCreated,
  });

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class _PosScreenState extends State<PosScreen> {
  final NumberFormat _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  final _searchCtrl = TextEditingController();
  final _namaTokoCtrl = TextEditingController();
  late final TextEditingController _userAtCtrl = TextEditingController(
    text: widget.api.posKasir.trim().isNotEmpty
        ? widget.api.posKasir.trim()
        : ((widget.defaultUserAt ?? '').trim().isNotEmpty
            ? widget.defaultUserAt!.trim()
            : ApiService.defaultPosKasir),
  );
  final _noTrxCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController(text: '-');

  DateTime _selectedDate = DateTime.now().toUtc().add(const Duration(hours: 7));
  String _paymentMethod = 'Tunai';
  List<Product> _products = [];
  final List<_PosCartItem> _cart = [];
  bool _loadingProducts = true;
  bool _submitting = false;
  String? _loadError;
  int _manualSeq = 0;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _namaTokoCtrl.dispose();
    _userAtCtrl.dispose();
    _noTrxCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    for (final item in _cart) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() {
      _loadingProducts = true;
      _loadError = null;
    });
    try {
      final list = await widget.api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = list;
        _loadingProducts = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingProducts = false;
        _loadError = e.toString();
      });
    }
  }

  Future<void> _pickDate() async {
    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2023, 1, 1),
      lastDate: DateTime(nowWib.year + 1, 12, 31),
      helpText: 'Pilih Tanggal Transaksi POS',
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _addProductToCart(Product p) {
    final keyId = 'prod_${p.id}';
    final existingIdx = _cart.indexWhere((e) => e.keyId == keyId);
    setState(() {
      if (existingIdx >= 0) {
        final item = _cart[existingIdx];
        final prevUnit = item.unitFieldPrice;
        item.qty += 1;
        if (item.useTotalMode) {
          item.priceCtrl.text = (prevUnit * item.qty).toString();
        }
      } else {
        _cart.add(
          _PosCartItem(
            keyId: keyId,
            kodeBarang: p.sku,
            namaBarang: p.name,
            hargaJualStandard: p.price,
            litersPerUnit: p.liters,
            buyPrice: p.buyPrice,
            maxStock: p.stock,
            qty: 1,
            initialUnitFieldPrice: p.price,
          ),
        );
      }
    });
  }

  void _updateItemQty(_PosCartItem item, int nextQty) {
    setState(() {
      if (nextQty <= 0) {
        _cart.remove(item);
        item.dispose();
        return;
      }
      final prevUnit = item.unitFieldPrice;
      item.qty = nextQty;
      if (item.useTotalMode) {
        item.priceCtrl.text = (prevUnit * nextQty).toString();
      }
    });
  }

  void _toggleItemPriceMode(_PosCartItem item, bool toTotalMode) {
    if (item.useTotalMode == toTotalMode) return;
    setState(() {
      final currentVal = item.enteredAmount;
      if (toTotalMode) {
        item.useTotalMode = true;
        item.priceCtrl.text = (currentVal * item.qty).toString();
      } else {
        item.useTotalMode = false;
        item.priceCtrl.text =
            (item.qty > 0 ? (currentVal / item.qty).round() : currentVal)
                .toString();
      }
    });
  }

  void _openManualItemDialog() {
    final skuCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final stdPriceCtrl = TextEditingController();
    final fieldPriceCtrl = TextEditingController();
    final feeCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tambah Item Manual'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: skuCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Kode Barang / SKU (Opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Nama Barang *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: qtyCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Qty *',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: stdPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Jual Standar (Rp)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: fieldPriceCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Jual Lapangan / Satuan (Rp)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: feeCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Fee per Unit (Opsional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final nama = nameCtrl.text.trim();
              final qty = int.tryParse(qtyCtrl.text.trim()) ?? 0;
              final stdPrice = int.tryParse(stdPriceCtrl.text.trim()) ?? 0;
              final lapPrice = int.tryParse(fieldPriceCtrl.text.trim()) ?? stdPrice;
              final fee = int.tryParse(feeCtrl.text.trim());
              if (nama.isEmpty || qty <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Nama barang wajib diisi dan qty minimal 1.'),
                  ),
                );
                return;
              }
              _manualSeq += 1;
              setState(() {
                _cart.add(
                  _PosCartItem(
                    keyId: 'manual_$_manualSeq',
                    kodeBarang: skuCtrl.text.trim().toUpperCase(),
                    namaBarang: nama,
                    hargaJualStandard: stdPrice,
                    feePerUnit: fee,
                    litersPerUnit: 1.0,
                    buyPrice: stdPrice,
                    maxStock: 999999,
                    qty: qty,
                    initialUnitFieldPrice: lapPrice,
                  ),
                );
              });
              Navigator.pop(ctx);
            },
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  int get _totalQty => _cart.fold<int>(0, (s, e) => s + e.qty);
  int get _totalStandard => _cart.fold<int>(0, (s, e) => s + e.subtotalStandard);
  int get _totalLapangan => _cart.fold<int>(0, (s, e) => s + e.subtotalLapangan);
  int get _totalSelisih => _totalLapangan - _totalStandard;

  void _resetForm() {
    setState(() {
      _namaTokoCtrl.clear();
      _noTrxCtrl.clear();
      _phoneCtrl.clear();
      _addressCtrl.clear();
      _notesCtrl.text = '-';
      for (final item in _cart) {
        item.dispose();
      }
      _cart.clear();
    });
  }

  Order _buildReceiptOrderFromResponse(
    Map<String, dynamic> res,
    String namaToko,
    String tanggal,
  ) {
    final noTrx = (res['no_trx'] ?? '').toString();
    final orderId = int.tryParse('${res['order_id'] ?? 0}') ?? 0;
    final totalLap = int.tryParse('${res['total_harga_lapangan'] ?? _totalLapangan}') ??
        _totalLapangan;

    final rawItems = (res['items'] as List<dynamic>? ?? []);
    final orderItems = <OrderItem>[];
    if (rawItems.isNotEmpty) {
      for (final raw in rawItems) {
        if (raw is Map<String, dynamic>) {
          final qty = int.tryParse('${raw['qty'] ?? 0}') ?? 0;
          final unitLap = int.tryParse('${raw['harga_jual_lapangan'] ?? 0}') ?? 0;
          final subLap = int.tryParse('${raw['harga_lapangan'] ?? (unitLap * qty)}') ??
              (unitLap * qty);
          orderItems.add(
            OrderItem(
              id: int.tryParse('${raw['sale_id'] ?? 0}') ?? 0,
              productId: 0,
              productName: (raw['nama_barang'] ?? 'Item').toString(),
              qty: qty,
              unitPrice: unitLap,
              unitBuyPrice: int.tryParse('${raw['harga_jual_standard'] ?? unitLap}') ??
                  unitLap,
              litersPerUnit: 1.0,
              subtotal: subLap,
              buySubtotal: subLap,
            ),
          );
        }
      }
    } else {
      for (final item in _cart) {
        orderItems.add(
          OrderItem(
            id: 0,
            productId: 0,
            productName: item.namaBarang,
            qty: item.qty,
            unitPrice: item.unitFieldPrice,
            unitBuyPrice: item.buyPrice,
            litersPerUnit: item.litersPerUnit,
            subtotal: item.subtotalLapangan,
            buySubtotal: item.buyPrice * item.qty,
          ),
        );
      }
    }

    final nowWib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final timePart = DateFormat('HH:mm:ss').format(nowWib);

    return Order(
      id: orderId,
      orderCode: noTrx.isNotEmpty ? noTrx : 'TRX-$tanggal',
      customerName: namaToko,
      storeName: namaToko,
      phone: _phoneCtrl.text.trim().isEmpty ? '-' : _phoneCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      paymentMethod: _paymentMethod,
      notes: _notesCtrl.text.trim(),
      totalLiters: 0,
      totalAmount: totalLap,
      totalBuyAmount: totalLap,
      status: (res['order_status'] ?? 'selesai').toString(),
      createdAt: '${tanggal}T$timePart',
      items: orderItems,
    );
  }

  Future<void> _submitSale() async {
    final namaToko = _namaTokoCtrl.text.trim();
    if (namaToko.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama toko wajib diisi.')),
      );
      return;
    }
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal 1 item untuk transaksi POS.')),
      );
      return;
    }
    for (final item in _cart) {
      if (item.enteredAmount < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Harga lapangan "${item.namaBarang}" tidak boleh negatif.')),
        );
        return;
      }
    }

    final tanggalStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    await widget.api.savePosKasir(_userAtCtrl.text);

    setState(() => _submitting = true);
    try {
      final response = await widget.api.addSale(
        namaToko: namaToko,
        tanggal: tanggalStr,
        userAt: _userAtCtrl.text.trim(),
        paymentMethod: _paymentMethod,
        noTrx: _noTrxCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        address: _addressCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
        items: _cart.map((e) => e.toApiJson()).toList(),
      );

      if (!mounted) return;
      final receiptOrder =
          _buildReceiptOrderFromResponse(response, namaToko, tanggalStr);

      setState(() => _submitting = false);
      widget.onSaleCreated();
      _loadProducts();

      final noTrx = (response['no_trx'] ?? '-').toString();
      final totalLap =
          int.tryParse('${response['total_harga_lapangan'] ?? _totalLapangan}') ??
              _totalLapangan;
      final resItems = (response['items'] as List<dynamic>? ?? []);

      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.check_circle, color: Color(0xFF16A34A)),
              SizedBox(width: 8),
              Expanded(child: Text('Transaksi POS Tersimpan')),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No. Transaksi: $noTrx', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('Toko / Pelanggan: $namaToko'),
                Text('Tanggal: $tanggalStr'),
                Text('Status Order: ${(response['order_status'] ?? 'selesai').toString().toUpperCase()}'),
                const Divider(),
                Text(
                  'Total Harga Lapangan: ${_rupiah.format(totalLap)}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                if (resItems.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  ...resItems.map((raw) {
                    if (raw is! Map<String, dynamic>) return const SizedBox.shrink();
                    final selisih = int.tryParse('${raw['selisih'] ?? 0}') ?? 0;
                    final feeNet = int.tryParse('${raw['fee_net'] ?? 0}') ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${raw['nama_barang']} (${raw['qty']}x) · ${_rupiah.format(raw['harga_lapangan'] ?? 0)} (Selisih ${_rupiah.format(selisih)}, Fee ${_rupiah.format(feeNet)})',
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _resetForm();
              },
              child: const Text('Transaksi Baru'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _resetForm();
                ReceiptPrinter.showReceiptPreview58mm(
                  context,
                  receiptOrder,
                  reportTitle: widget.api.printTitle,
                  headerSubtitle: widget.api.orderHeader,
                  footerText: widget.api.orderFooter,
                );
              },
              icon: const Icon(Icons.print_outlined, size: 18),
              label: const Text('Cetak Nota 58mm'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filteredProducts = query.isEmpty
        ? _products
        : _products.where((p) {
            return p.name.toLowerCase().contains(query) ||
                p.variant.toLowerCase().contains(query) ||
                p.sku.toLowerCase().contains(query);
          }).toList();

    final tanggalStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Data Transaksi POS',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _namaTokoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Toko / Pelanggan *',
                    hintText: 'Contoh: Toko Berkah Jaya',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.storefront_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(8),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Tanggal',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                          ),
                          child: Text(tanggalStr),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _paymentMethod,
                        decoration: const InputDecoration(
                          labelText: 'Pembayaran',
                          border: OutlineInputBorder(),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                          DropdownMenuItem(value: 'COD', child: Text('COD')),
                          DropdownMenuItem(value: 'Transfer BCA', child: Text('Transfer BCA')),
                          DropdownMenuItem(value: 'Transfer BRI', child: Text('Transfer BRI')),
                          DropdownMenuItem(value: 'QRIS', child: Text('QRIS')),
                          DropdownMenuItem(value: 'Tempo', child: Text('Tempo')),
                        ],
                        onChanged: (v) => setState(() => _paymentMethod = v ?? 'Tunai'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _userAtCtrl,
                  decoration: InputDecoration(
                    labelText: 'Kasir / Sales',
                    hintText: ApiService.defaultPosKasir,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.person_outline),
                    suffixIcon: IconButton(
                      tooltip: 'Simpan Kasir / Sales',
                      icon: const Icon(Icons.save_outlined),
                      onPressed: () async {
                        await widget.api.savePosKasir(_userAtCtrl.text);
                        _userAtCtrl.text = widget.api.posKasir;
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Kasir / Sales disimpan: ${widget.api.posKasir}'),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: const Text(
                    'Detail Tambahan (Opsional)',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  children: [
                    const SizedBox(height: 6),
                    TextField(
                      controller: _noTrxCtrl,
                      decoration: const InputDecoration(
                        labelText: 'No. Transaksi Manual (no_trx)',
                        hintText: 'Kosongkan untuk otomatis',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'No. HP (Opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Alamat (Opsional)',
                        hintText: 'Input Via API',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        hintText: '-',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Keranjang POS (${_cart.length} Item · $_totalQty Qty)',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              TextButton.icon(
                onPressed: _openManualItemDialog,
                icon: const Icon(Icons.add_box_outlined, size: 18),
                label: const Text('Item Manual'),
              ),
            ],
          ),
          if (_cart.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                'Belum ada item dipilih. Tap produk di bawah atau tambah item manual.',
                style: TextStyle(color: subTextColor, fontSize: 13),
              ),
            )
          else
            ..._cart.map((item) {
              final selisih = item.selisih;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.namaBarang,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                '${item.kodeBarang.isNotEmpty ? '${item.kodeBarang} · ' : ''}Std: ${_rupiah.format(item.hargaJualStandard)}',
                                style: TextStyle(fontSize: 12, color: subTextColor),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => _updateItemQty(item, item.qty - 1),
                              icon: const Icon(Icons.remove_circle_outline, size: 20),
                              visualDensity: VisualDensity.compact,
                            ),
                            Text(
                              '${item.qty}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _updateItemQty(item, item.qty + 1),
                              icon: const Icon(Icons.add_circle_outline, size: 20),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ChoiceChip(
                          label: const Text('Harga Satuan', style: TextStyle(fontSize: 11)),
                          selected: !item.useTotalMode,
                          onSelected: (_) => _toggleItemPriceMode(item, false),
                        ),
                        const SizedBox(width: 6),
                        ChoiceChip(
                          label: const Text('Total Lapangan', style: TextStyle(fontSize: 11)),
                          selected: item.useTotalMode,
                          onSelected: (_) => _toggleItemPriceMode(item, true),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: item.priceCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: item.useTotalMode
                            ? 'Total Harga Lapangan Item (Rp)'
                            : 'Harga Jual Lapangan / Satuan (Rp)',
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Selisih: ${selisih >= 0 ? '+' : ''}${_rupiah.format(selisih)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: selisih >= 0
                                ? const Color(0xFF16A34A)
                                : const Color(0xFFDC2626),
                          ),
                        ),
                        Text(
                          'Subtotal: ${_rupiah.format(item.subtotalLapangan)}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1C1917),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Standar', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(_rupiah.format(_totalStandard), style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Selisih Lapangan', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    Text(
                      '${_totalSelisih >= 0 ? '+' : ''}${_rupiah.format(_totalSelisih)}',
                      style: TextStyle(
                        color: _totalSelisih >= 0
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFFFCA5A5),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const Divider(color: Colors.white24, height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'TOTAL LAPANGAN',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      _rupiah.format(_totalLapangan),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _submitting ? null : _submitSale,
                    icon: _submitting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.point_of_sale),
                    label: Text(_submitting ? 'Menyimpan...' : 'Simpan Transaksi POS'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Pilih Produk Katalog',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Cari nama produk, varian, atau SKU...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchCtrl.text.isNotEmpty
                  ? IconButton(
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() {});
                      },
                      icon: const Icon(Icons.clear),
                    )
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          if (_loadingProducts)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_loadError != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text('Gagal memuat produk: $_loadError'),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: _loadProducts,
                    child: const Text('Coba Lagi'),
                  ),
                ],
              ),
            )
          else if (filteredProducts.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('Produk tidak ditemukan.')),
            )
          else
            ...filteredProducts.map((p) {
              final cartIdx = _cart.indexWhere((e) => e.keyId == 'prod_${p.id}');
              final inCartQty = cartIdx >= 0 ? _cart[cartIdx].qty : 0;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cardBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: inCartQty > 0 ? const Color(0xFFD97706) : borderColor,
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${p.name} (${p.variant})',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${p.sku.isNotEmpty ? '${p.sku} · ' : ''}${_rupiah.format(p.price)} · Stok ${p.stock}',
                            style: TextStyle(fontSize: 12, color: subTextColor),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => _addProductToCart(p),
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(inCartQty > 0 ? 'Tambah ($inCartQty)' : 'Pilih'),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}
