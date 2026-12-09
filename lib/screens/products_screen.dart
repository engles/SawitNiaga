import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/api_service.dart';

class ProductsScreen extends StatefulWidget {
  final ApiService api;
  final bool isLoggedIn;
  const ProductsScreen({
    super.key,
    required this.api,
    required this.isLoggedIn,
  });

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  final NumberFormat _rupiah =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    setState(() => _loading = true);
    try {
      final list = await widget.api.fetchProducts();
      if (!mounted) return;
      setState(() {
        _products = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error memuat produk: $e')),
      );
    }
  }

  void _openProductFormSheet({Product? existing}) {
    final isEdit = existing != null;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final variantCtrl = TextEditingController(text: existing?.variant ?? '');
    final litersCtrl = TextEditingController(text: existing?.liters.toString() ?? '2');
    final buyPriceCtrl = TextEditingController(text: existing?.buyPrice.toString() ?? '');
    final priceCtrl = TextEditingController(text: existing?.price.toString() ?? '');
    final stockCtrl = TextEditingController(text: existing?.stock.toString() ?? '100');
    final skuCtrl = TextEditingController(text: existing?.sku ?? '');
    String category = existing?.category ?? 'Eceran';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Produk Minyak Goreng' : 'Tambah Produk Minyak Goreng',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Form order memakai Harga Jual, sedangkan Setoran memakai Harga Beli.',
                      style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama Produk *',
                        hintText: 'Contoh: Minyak Goreng Premium',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: variantCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Varian Kemasan *',
                        hintText: 'Contoh: Botol 3 Liter',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: litersCtrl,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Isi (Liter) *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: stockCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stok *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: buyPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Harga Beli (Rp) *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: priceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Harga Jual (Rp) *',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: category,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Eceran', child: Text('Eceran')),
                        DropdownMenuItem(value: 'UMKM', child: Text('UMKM')),
                        DropdownMenuItem(value: 'Grosir', child: Text('Grosir')),
                      ],
                      onChanged: (v) => setModalState(() => category = v ?? 'Eceran'),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: skuCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kode SKU (Opsional)',
                        hintText: 'Otomatis jika dikosongkan',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          final variant = variantCtrl.text.trim();
                          final liters = double.tryParse(litersCtrl.text.trim()) ?? 0;
                          final buyPrice = int.tryParse(buyPriceCtrl.text.trim()) ?? 0;
                          final price = int.tryParse(priceCtrl.text.trim()) ?? 0;
                          final stock = int.tryParse(stockCtrl.text.trim()) ?? 50;
                          if (name.isEmpty ||
                              variant.isEmpty ||
                              liters <= 0 ||
                              buyPrice <= 0 ||
                              price <= 0) {
                            return;
                          }
                          Navigator.pop(ctx);
                          if (isEdit) {
                            await widget.api.updateProduct(
                              existing.id,
                              name: name,
                              variant: variant,
                              liters: liters,
                              buyPrice: buyPrice,
                              price: price,
                              stock: stock,
                              category: category,
                              sku: skuCtrl.text.trim(),
                            );
                          } else {
                            await widget.api.createProduct(
                              name: name,
                              variant: variant,
                              liters: liters,
                              buyPrice: buyPrice,
                              price: price,
                              stock: stock,
                              category: category,
                              sku: skuCtrl.text.trim(),
                            );
                          }
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isEdit
                                    ? '$name ($variant) diperbarui'
                                    : '$name ($variant) ditambahkan ke form order',
                              ),
                            ),
                          );
                          _loadProducts();
                        },
                        child: Text(isEdit ? 'Simpan Perubahan' : 'Simpan & Tampilkan di Form Order'),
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

  Future<void> _confirmDeleteProduct(Product p) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: Text('Hapus ${p.name} (${p.variant}) dari daftar produk?'),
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
      await widget.api.deleteProduct(p.id);
      if (!mounted) return;
      _loadProducts();
    }
  }

  Future<void> _confirmDeleteAllProducts() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Semua Produk?'),
        content: const Text('Semua produk akan dihapus dari katalog dan form order. Lanjutkan?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFDC2626)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus Semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.api.deleteAllProducts();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Semua produk berhasil dihapus')),
      );
      _loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E1E1E) : Colors.white;
    final borderColor = isDark ? const Color(0xFF2E2E2E) : Colors.grey.shade200;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openProductFormSheet(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadProducts,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_products.length} Produk Aktif',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      if (widget.isLoggedIn && _products.isNotEmpty)
                        TextButton.icon(
                          onPressed: _confirmDeleteAllProducts,
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18, color: Color(0xFFDC2626)),
                          label: const Text('Hapus Semua', style: TextStyle(color: Color(0xFFDC2626))),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_products.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: Text('Belum ada produk minyak goreng.')),
                    )
                  else
                    ..._products.map((p) => Container(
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
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${p.category} · ${p.sku}',
                                          style: TextStyle(fontSize: 11, color: subTextColor),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          p.name,
                                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                        ),
                                        Text(
                                          '${p.variant} · ${p.liters} Liter · Stok ${p.stock}',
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
                                        'Jual ${_rupiah.format(p.price)}',
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                                      ),
                                      Text(
                                        'Beli ${_rupiah.format(p.buyPrice)}',
                                        style: TextStyle(fontSize: 11, color: subTextColor),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _openProductFormSheet(existing: p),
                                    icon: const Icon(Icons.edit_outlined, size: 17),
                                    label: const Text('Edit'),
                                  ),
                                  if (widget.isLoggedIn)
                                    TextButton.icon(
                                      onPressed: () => _confirmDeleteProduct(p),
                                      icon: const Icon(Icons.delete_outline, size: 17, color: Color(0xFFDC2626)),
                                      label: const Text('Hapus', style: TextStyle(color: Color(0xFFDC2626))),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        )),
                ],
              ),
      ),
    );
  }
}
