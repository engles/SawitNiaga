import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Pencil, Plus, RefreshCw, Trash2, X } from 'lucide-react';
import type { ApiService } from '../services/apiService';
import type { Product } from '../types/models';
import { formatLiters, formatRupiah } from '../utils/format';
import { ConfirmDialog } from '../components/ConfirmDialog';

interface ProductsScreenProps {
  api: ApiService;
  apiVersion: number;
  onShowToast: (text: string) => void;
}

export function ProductsScreen({ api, apiVersion, onShowToast }: ProductsScreenProps) {
  const [products, setProducts] = useState<Product[]>([]);
  const [loading, setLoading] = useState<boolean>(true);

  const [formOpen, setFormOpen] = useState<boolean>(false);
  const [editingProduct, setEditingProduct] = useState<Product | null>(null);
  const [name, setName] = useState<string>('');
  const [variant, setVariant] = useState<string>('');
  const [litersInput, setLitersInput] = useState<string>('2');
  const [stockInput, setStockInput] = useState<string>('100');
  const [buyPriceInput, setBuyPriceInput] = useState<string>('');
  const [priceInput, setPriceInput] = useState<string>('');
  const [category, setCategory] = useState<string>('Eceran');
  const [sku, setSku] = useState<string>('');

  const [deleteTarget, setDeleteTarget] = useState<Product | null>(null);
  const [confirmDeleteAll, setConfirmDeleteAll] = useState<boolean>(false);

  const loadProducts = useCallback(async () => {
    setLoading(true);
    try {
      const list = await api.fetchProducts();
      setProducts(list);
      setLoading(false);
    } catch (err) {
      setLoading(false);
      onShowToast(`Error memuat produk: ${err instanceof Error ? err.message : String(err)}`);
    }
  }, [api, onShowToast]);

  useEffect(() => {
    void loadProducts();
  }, [loadProducts, apiVersion]);

  const openProductForm = (existing?: Product) => {
    setEditingProduct(existing ?? null);
    setName(existing?.name ?? '');
    setVariant(existing?.variant ?? '');
    setLitersInput(existing ? String(existing.liters) : '2');
    setStockInput(existing ? String(existing.stock) : '100');
    setBuyPriceInput(existing ? String(existing.buy_price) : '');
    setPriceInput(existing ? String(existing.price) : '');
    setCategory(existing?.category ?? 'Eceran');
    setSku(existing?.sku ?? '');
    setFormOpen(true);
  };

  const handleSubmitForm = async (e: FormEvent) => {
    e.preventDefault();
    const trimmedName = name.trim();
    const trimmedVariant = variant.trim();
    const liters = Number.parseFloat(litersInput.trim()) || 0;
    const buyPrice = Number.parseInt(buyPriceInput.trim(), 10) || 0;
    const price = Number.parseInt(priceInput.trim(), 10) || 0;
    const stock = Number.parseInt(stockInput.trim(), 10) || 50;

    if (!trimmedName || !trimmedVariant || liters <= 0 || buyPrice <= 0 || price <= 0) {
      return;
    }

    const isEdit = editingProduct !== null;
    const existingId = editingProduct?.id;
    setFormOpen(false);

    try {
      if (isEdit && existingId !== undefined) {
        await api.updateProduct(existingId, {
          name: trimmedName,
          variant: trimmedVariant,
          liters,
          buyPrice,
          price,
          stock,
          category,
          sku: sku.trim(),
        });
      } else {
        await api.createProduct({
          name: trimmedName,
          variant: trimmedVariant,
          liters,
          buyPrice,
          price,
          stock,
          category,
          sku: sku.trim(),
        });
      }
      onShowToast(
        isEdit
          ? `${trimmedName} (${trimmedVariant}) diperbarui`
          : `${trimmedName} (${trimmedVariant}) ditambahkan ke form order`,
      );
      void loadProducts();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    const target = deleteTarget;
    setDeleteTarget(null);
    try {
      await api.deleteProduct(target.id);
      void loadProducts();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleConfirmDeleteAll = async () => {
    setConfirmDeleteAll(false);
    try {
      await api.deleteAllProducts();
      onShowToast('Semua produk berhasil dihapus');
      void loadProducts();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  return (
    <div className="space-y-4 pb-20">
      <div className="flex items-center justify-between gap-2">
        <span className="text-[15px] font-bold text-stone-900 tabular-nums">
          {products.length} Produk Aktif
        </span>
        <div className="flex items-center gap-2">
          {products.length > 0 && (
            <button
              type="button"
              onClick={() => setConfirmDeleteAll(true)}
              className="inline-flex min-h-[40px] items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-[#DC2626] hover:bg-red-50 transition-colors whitespace-nowrap shrink-0"
            >
              <Trash2 className="h-4 w-4" />
              <span>Hapus Semua</span>
            </button>
          )}
          <button
            type="button"
            onClick={() => void loadProducts()}
            aria-label="Muat ulang produk"
            title="Muat ulang produk"
            className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-stone-200 bg-white text-stone-600 hover:bg-stone-50 hover:text-stone-900 transition-colors"
          >
            <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {loading ? (
        <div className="flex justify-center py-16">
          <div
            className="h-8 w-8 animate-spin rounded-full border-3 border-stone-200 border-t-[#D97706]"
            aria-label="Memuat produk"
          />
        </div>
      ) : products.length === 0 ? (
        <div className="rounded-[14px] border border-stone-200 bg-white p-10 text-center text-sm text-stone-500">
          Belum ada produk minyak goreng.
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          {products.map((p) => (
            <div
              key={p.id}
              className="rounded-[14px] border border-stone-200 bg-white p-4"
            >
              <div className="flex items-start justify-between gap-3">
                <div className="min-w-0 flex-1">
                  <p className="text-[11px] text-stone-500 truncate">
                    {p.category} · {p.sku}
                  </p>
                  <p className="mt-1 text-[15px] font-bold text-stone-900">{p.name}</p>
                  <p className="mt-0.5 text-xs text-stone-600 tabular-nums">
                    {p.variant} · {formatLiters(p.liters)} Liter · Stok {p.stock}
                  </p>
                </div>

                <div className="text-right shrink-0">
                  <p className="text-sm font-bold text-stone-900 font-mono-num tabular-nums">
                    Jual {formatRupiah(p.price)}
                  </p>
                  <p className="mt-0.5 text-[11px] text-stone-500 font-mono-num tabular-nums">
                    Beli {formatRupiah(p.buy_price)}
                  </p>
                </div>
              </div>

              <div className="mt-3 flex items-center justify-end gap-1">
                <button
                  type="button"
                  onClick={() => openProductForm(p)}
                  className="inline-flex min-h-[40px] items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-semibold text-stone-700 hover:bg-stone-100 transition-colors whitespace-nowrap"
                >
                  <Pencil className="h-4 w-4" />
                  <span>Edit</span>
                </button>
                <button
                  type="button"
                  onClick={() => setDeleteTarget(p)}
                  className="inline-flex min-h-[40px] items-center gap-1.5 rounded-lg px-3 py-1.5 text-xs font-semibold text-[#DC2626] hover:bg-red-50 transition-colors whitespace-nowrap"
                >
                  <Trash2 className="h-4 w-4" />
                  <span>Hapus</span>
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      <div className="fixed bottom-20 right-4 sm:right-6 z-30">
        <button
          type="button"
          onClick={() => openProductForm()}
          className="inline-flex min-h-[48px] items-center gap-2 rounded-2xl bg-[#D97706] px-5 py-3 text-sm font-semibold text-white shadow-lg hover:bg-[#B45309] transition-colors whitespace-nowrap"
        >
          <Plus className="h-5 w-5" />
          <span>Tambah Produk</span>
        </button>
      </div>

      {formOpen && (
        <div
          className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/50"
          role="dialog"
          aria-modal="true"
          aria-label={editingProduct ? 'Edit Produk Minyak Goreng' : 'Tambah Produk Minyak Goreng'}
          onClick={() => setFormOpen(false)}
        >
          <form
            onSubmit={handleSubmitForm}
            className="w-full max-w-lg max-h-[90vh] overflow-y-auto rounded-t-[20px] sm:rounded-[20px] bg-white p-5 sm:p-6 shadow-2xl border border-stone-200 space-y-3"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-2">
              <div>
                <h2 className="text-lg font-bold text-stone-900">
                  {editingProduct ? 'Edit Produk Minyak Goreng' : 'Tambah Produk Minyak Goreng'}
                </h2>
                <p className="mt-1 text-[13px] text-stone-500">
                  Form order memakai Harga Jual, sedangkan Setoran memakai Harga Beli.
                </p>
              </div>
              <button
                type="button"
                onClick={() => setFormOpen(false)}
                aria-label="Tutup form produk"
                className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-lg text-stone-500 hover:bg-stone-100"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div>
              <label htmlFor="prod-name" className="block text-xs font-medium text-stone-700 mb-1">
                Nama Produk *
              </label>
              <input
                id="prod-name"
                type="text"
                required
                placeholder="Contoh: Minyak Goreng Premium"
                value={name}
                onChange={(e) => setName(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <div>
              <label htmlFor="prod-variant" className="block text-xs font-medium text-stone-700 mb-1">
                Varian Kemasan *
              </label>
              <input
                id="prod-variant"
                type="text"
                required
                placeholder="Contoh: Botol 3 Liter"
                value={variant}
                onChange={(e) => setVariant(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <div className="grid grid-cols-2 gap-2.5">
              <div>
                <label htmlFor="prod-liters" className="block text-xs font-medium text-stone-700 mb-1">
                  Isi (Liter) *
                </label>
                <input
                  id="prod-liters"
                  type="number"
                  step="any"
                  min="0.1"
                  required
                  value={litersInput}
                  onChange={(e) => setLitersInput(e.target.value)}
                  className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
                />
              </div>
              <div>
                <label htmlFor="prod-stock" className="block text-xs font-medium text-stone-700 mb-1">
                  Stok *
                </label>
                <input
                  id="prod-stock"
                  type="number"
                  min="0"
                  required
                  value={stockInput}
                  onChange={(e) => setStockInput(e.target.value)}
                  className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
                />
              </div>
            </div>

            <div className="grid grid-cols-2 gap-2.5">
              <div>
                <label htmlFor="prod-buy" className="block text-xs font-medium text-stone-700 mb-1">
                  Harga Beli (Rp) *
                </label>
                <input
                  id="prod-buy"
                  type="number"
                  min="1"
                  required
                  value={buyPriceInput}
                  onChange={(e) => setBuyPriceInput(e.target.value)}
                  className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
                />
              </div>
              <div>
                <label htmlFor="prod-sell" className="block text-xs font-medium text-stone-700 mb-1">
                  Harga Jual (Rp) *
                </label>
                <input
                  id="prod-sell"
                  type="number"
                  min="1"
                  required
                  value={priceInput}
                  onChange={(e) => setPriceInput(e.target.value)}
                  className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
                />
              </div>
            </div>

            <div>
              <label htmlFor="prod-category" className="block text-xs font-medium text-stone-700 mb-1">
                Kategori
              </label>
              <select
                id="prod-category"
                value={category}
                onChange={(e) => setCategory(e.target.value)}
                className="w-full rounded-xl border border-stone-300 bg-white px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              >
                <option value="Eceran">Eceran</option>
                <option value="UMKM">UMKM</option>
                <option value="Grosir">Grosir</option>
              </select>
            </div>

            <div>
              <label htmlFor="prod-sku" className="block text-xs font-medium text-stone-700 mb-1">
                Kode SKU (Opsional)
              </label>
              <input
                id="prod-sku"
                type="text"
                placeholder="Otomatis jika dikosongkan"
                value={sku}
                onChange={(e) => setSku(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <button
              type="submit"
              className="mt-2 w-full min-h-[48px] rounded-xl bg-[#D97706] px-4 py-3 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors"
            >
              {editingProduct ? 'Simpan Perubahan' : 'Simpan & Tampilkan di Form Order'}
            </button>
          </form>
        </div>
      )}

      <ConfirmDialog
        open={deleteTarget !== null}
        title="Hapus Produk?"
        message={
          deleteTarget
            ? `Hapus ${deleteTarget.name} (${deleteTarget.variant}) dari daftar produk?`
            : ''
        }
        confirmLabel="Hapus"
        onConfirm={() => void handleConfirmDelete()}
        onCancel={() => setDeleteTarget(null)}
      />

      <ConfirmDialog
        open={confirmDeleteAll}
        title="Hapus Semua Produk?"
        message="Semua produk akan dihapus dari katalog dan form order. Lanjutkan?"
        confirmLabel="Hapus Semua"
        onConfirm={() => void handleConfirmDeleteAll()}
        onCancel={() => setConfirmDeleteAll(false)}
      />
    </div>
  );
}
