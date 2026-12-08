import { useCallback, useEffect, useState } from 'react';
import { RefreshCw, Trash2, X } from 'lucide-react';
import type { ApiService } from '../services/apiService';
import type { Order } from '../types/models';
import { formatLiters, formatRupiah } from '../utils/format';
import { ConfirmDialog } from '../components/ConfirmDialog';

interface IncomingOrdersScreenProps {
  api: ApiService;
  apiVersion: number;
  onShowToast: (text: string) => void;
}

const FILTERS = [
  { key: 'semua', label: 'Semua' },
  { key: 'baru', label: 'Baru' },
  { key: 'diproses', label: 'Diproses' },
  { key: 'dikirim', label: 'Dikirim' },
  { key: 'selesai', label: 'Selesai' },
] as const;

function getStatusColorClass(status: string): string {
  switch (status) {
    case 'baru':
      return 'text-[#D97706]';
    case 'diproses':
      return 'text-[#2563EB]';
    case 'dikirim':
      return 'text-[#7C3AED]';
    case 'selesai':
      return 'text-[#16A34A]';
    default:
      return 'text-[#DC2626]';
  }
}

export function IncomingOrdersScreen({
  api,
  apiVersion,
  onShowToast,
}: IncomingOrdersScreenProps) {
  const [selectedStatus, setSelectedStatus] = useState<string>('semua');
  const [orders, setOrders] = useState<Order[]>([]);
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);
  const [selectedOrder, setSelectedOrder] = useState<Order | null>(null);
  const [confirmDeleteAll, setConfirmDeleteAll] = useState<boolean>(false);

  const loadOrders = useCallback(
    async (silent = false) => {
      if (!silent) {
        setLoading(true);
        setError(null);
      }
      try {
        const data = await api.fetchOrders(selectedStatus);
        setOrders(data);
        setLoading(false);
        setError(null);
      } catch (err) {
        setLoading(false);
        setError(err instanceof Error ? err.message : String(err));
      }
    },
    [api, selectedStatus],
  );

  useEffect(() => {
    void loadOrders();
    const timer = window.setInterval(() => {
      void loadOrders(true);
    }, 10000);
    return () => window.clearInterval(timer);
  }, [loadOrders, apiVersion]);

  const handleChangeStatus = async (order: Order, nextStatus: string) => {
    try {
      await api.updateOrderStatus(order.id, nextStatus);
      setSelectedOrder(null);
      onShowToast(`${order.order_code} diubah menjadi ${nextStatus}`);
      void loadOrders();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleDeleteAllOrders = async () => {
    setConfirmDeleteAll(false);
    try {
      await api.deleteAllOrders();
      onShowToast('Semua order berhasil dihapus');
      void loadOrders();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-3">
        <div className="flex items-center gap-2 overflow-x-auto pb-1">
          {FILTERS.map((f) => {
            const active = selectedStatus === f.key;
            return (
              <button
                key={f.key}
                type="button"
                onClick={() => setSelectedStatus(f.key)}
                className={`min-h-[40px] rounded-xl border px-3.5 py-2 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
                  active
                    ? 'border-[#D97706] bg-[#FEF3C7] text-[#B45309]'
                    : 'border-stone-200 bg-white text-stone-700 hover:bg-stone-50'
                }`}
              >
                {f.label}
              </button>
            );
          })}
        </div>

        <button
          type="button"
          onClick={() => void loadOrders()}
          aria-label="Muat ulang orderan"
          title="Muat ulang orderan"
          className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-stone-200 bg-white text-stone-600 hover:bg-stone-50 hover:text-stone-900 transition-colors"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
        </button>
      </div>

      {orders.length > 0 && (
        <div className="flex items-center justify-between">
          <span className="text-sm font-bold text-stone-800 tabular-nums">
            {orders.length} Order
          </span>
          <button
            type="button"
            onClick={() => setConfirmDeleteAll(true)}
            className="inline-flex min-h-[40px] items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-[#DC2626] hover:bg-red-50 transition-colors whitespace-nowrap shrink-0"
          >
            <Trash2 className="h-4 w-4" />
            <span>Hapus Semua Order</span>
          </button>
        </div>
      )}

      {loading ? (
        <div className="flex justify-center py-16">
          <div
            className="h-8 w-8 animate-spin rounded-full border-3 border-stone-200 border-t-[#D97706]"
            aria-label="Memuat orderan"
          />
        </div>
      ) : error ? (
        <div className="rounded-[14px] border border-stone-200 bg-white p-8 text-center">
          <p className="text-sm text-stone-700">{error}</p>
          <button
            type="button"
            onClick={() => void loadOrders()}
            className="mt-4 min-h-[44px] rounded-xl bg-[#D97706] px-5 py-2.5 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap"
          >
            Coba Lagi
          </button>
        </div>
      ) : orders.length === 0 ? (
        <div className="rounded-[14px] border border-stone-200 bg-white p-10 text-center text-sm text-stone-500">
          Belum ada orderan pada kategori ini.
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
          {orders.map((o) => (
            <button
              key={o.id}
              type="button"
              onClick={() => setSelectedOrder(o)}
              className="w-full text-left rounded-[14px] border border-stone-200 bg-white p-4 hover:border-amber-300 transition-colors focus-visible:outline-2 focus-visible:outline-[#D97706]"
            >
              <div className="flex items-center justify-between gap-2">
                <span className="font-bold text-sm text-stone-900 tabular-nums">
                  {o.order_code}
                </span>
                <span
                  className={`text-xs font-bold tracking-wide uppercase ${getStatusColorClass(
                    o.status,
                  )}`}
                >
                  {o.status}
                </span>
              </div>

              <p className="mt-1.5 text-[15px] font-semibold text-stone-900">
                {o.store_name ? `${o.customer_name} (${o.store_name})` : o.customer_name}
              </p>

              <p className="mt-1 text-[13px] text-stone-500 tabular-nums">
                {formatLiters(o.total_liters)} Liter · {o.payment_method}
              </p>

              <div className="mt-3 flex items-center justify-between gap-2">
                <span className="text-base font-bold text-stone-900 font-mono-num tabular-nums">
                  {formatRupiah(o.total_amount)}
                </span>
                <span className="text-xs font-medium text-[#B45309] whitespace-nowrap shrink-0">
                  Ketuk untuk proses →
                </span>
              </div>
            </button>
          ))}
        </div>
      )}

      {selectedOrder && (
        <div
          className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/50"
          role="dialog"
          aria-modal="true"
          aria-label={`Detail order ${selectedOrder.order_code}`}
          onClick={() => setSelectedOrder(null)}
        >
          <div
            className="w-full max-w-lg max-h-[90vh] overflow-y-auto rounded-t-[20px] sm:rounded-[20px] bg-white p-5 sm:p-6 shadow-2xl border border-stone-200"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="mx-auto mb-4 h-1 w-10 rounded-full bg-stone-300 sm:hidden" />

            <div className="flex items-start justify-between gap-3">
              <div>
                <div className="flex items-center gap-3">
                  <h2 className="text-lg font-bold text-stone-900 tabular-nums">
                    {selectedOrder.order_code}
                  </h2>
                  <span
                    className={`text-xs font-bold uppercase ${getStatusColorClass(
                      selectedOrder.status,
                    )}`}
                  >
                    {selectedOrder.status}
                  </span>
                </div>
                <p className="mt-2 text-sm font-medium text-stone-900">
                  {selectedOrder.customer_name}
                  {selectedOrder.store_name ? ` • ${selectedOrder.store_name}` : ''}
                </p>
                <p className="mt-0.5 text-sm text-stone-600 tabular-nums">
                  HP: {selectedOrder.phone} · {selectedOrder.payment_method}
                </p>
                <p className="mt-1.5 text-sm text-stone-600">{selectedOrder.address}</p>
                {selectedOrder.notes && (
                  <p className="mt-1.5 text-sm italic text-stone-700">
                    Catatan: {selectedOrder.notes}
                  </p>
                )}
              </div>

              <button
                type="button"
                onClick={() => setSelectedOrder(null)}
                aria-label="Tutup detail order"
                className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-lg text-stone-500 hover:bg-stone-100 hover:text-stone-900 transition-colors"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div className="my-4 border-t border-stone-200" />

            <h3 className="text-sm font-bold text-stone-900">Rincian Produk</h3>
            <div className="mt-2 space-y-1.5">
              {selectedOrder.items.map((item) => (
                <div
                  key={item.id}
                  className="flex items-center justify-between gap-4 text-sm py-0.5"
                >
                  <span className="text-stone-700">
                    {item.product_name} x{item.qty}
                  </span>
                  <span className="font-semibold text-stone-900 font-mono-num tabular-nums whitespace-nowrap shrink-0">
                    {formatRupiah(item.subtotal)}
                  </span>
                </div>
              ))}
            </div>

            <div className="my-4 border-t border-stone-200" />

            <div className="flex items-center justify-between">
              <span className="font-bold text-sm text-stone-900 tabular-nums">
                Total ({formatLiters(selectedOrder.total_liters)} L)
              </span>
              <span className="text-base font-bold text-stone-900 font-mono-num tabular-nums">
                {formatRupiah(selectedOrder.total_amount)}
              </span>
            </div>

            <div className="mt-5 flex flex-wrap gap-2">
              {selectedOrder.status === 'baru' && (
                <button
                  type="button"
                  onClick={() => void handleChangeStatus(selectedOrder, 'diproses')}
                  className="min-h-[44px] rounded-xl bg-[#D97706] px-4 py-2 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap"
                >
                  Proses Order
                </button>
              )}
              {selectedOrder.status === 'diproses' && (
                <button
                  type="button"
                  onClick={() => void handleChangeStatus(selectedOrder, 'dikirim')}
                  className="min-h-[44px] rounded-xl bg-[#D97706] px-4 py-2 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap"
                >
                  Kirim Sekarang
                </button>
              )}
              {selectedOrder.status === 'dikirim' && (
                <button
                  type="button"
                  onClick={() => void handleChangeStatus(selectedOrder, 'selesai')}
                  className="min-h-[44px] rounded-xl bg-[#D97706] px-4 py-2 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap"
                >
                  Tandai Selesai
                </button>
              )}
              {selectedOrder.status !== 'selesai' && selectedOrder.status !== 'dibatalkan' && (
                <button
                  type="button"
                  onClick={() => void handleChangeStatus(selectedOrder, 'dibatalkan')}
                  className="min-h-[44px] rounded-xl border border-stone-300 bg-white px-4 py-2 text-sm font-semibold text-stone-700 hover:bg-stone-50 transition-colors whitespace-nowrap"
                >
                  Batalkan
                </button>
              )}
            </div>
          </div>
        </div>
      )}

      <ConfirmDialog
        open={confirmDeleteAll}
        title="Hapus Semua Order?"
        message="Seluruh data orderan masuk akan dihapus permanen. Lanjutkan?"
        confirmLabel="Hapus Semua"
        onConfirm={() => void handleDeleteAllOrders()}
        onCancel={() => setConfirmDeleteAll(false)}
      />
    </div>
  );
}
