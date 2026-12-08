import { useCallback, useEffect, useState } from 'react';
import { RefreshCw } from 'lucide-react';
import type { ApiService } from '../services/apiService';
import type { OrderReport } from '../types/models';
import { formatLiters, formatRupiah } from '../utils/format';

interface OrderReportScreenProps {
  api: ApiService;
  apiVersion: number;
}

const PERIODS = [
  { key: 'hari_ini', label: 'Hari Ini' },
  { key: 'minggu_ini', label: '7 Hari' },
  { key: 'bulan_ini', label: 'Bulan Ini' },
  { key: 'semua', label: 'Semua' },
] as const;

export function OrderReportScreen({ api, apiVersion }: OrderReportScreenProps) {
  const [period, setPeriod] = useState<string>('semua');
  const [report, setReport] = useState<OrderReport | null>(null);
  const [loading, setLoading] = useState<boolean>(true);
  const [error, setError] = useState<string | null>(null);

  const loadReport = useCallback(async () => {
    setLoading(true);
    setError(null);
    try {
      const data = await api.fetchReports(period);
      setReport(data);
      setLoading(false);
    } catch (err) {
      setError(err instanceof Error ? err.message : String(err));
      setLoading(false);
    }
  }, [api, period]);

  useEffect(() => {
    void loadReport();
  }, [loadReport, apiVersion]);

  return (
    <div className="space-y-4">
      <div className="flex items-center justify-between gap-3">
        <div className="flex items-center gap-2 overflow-x-auto pb-1">
          {PERIODS.map((p) => {
            const active = period === p.key;
            return (
              <button
                key={p.key}
                type="button"
                onClick={() => setPeriod(p.key)}
                className={`min-h-[40px] rounded-xl border px-3.5 py-2 text-sm font-medium transition-colors whitespace-nowrap shrink-0 ${
                  active
                    ? 'border-[#D97706] bg-[#FEF3C7] text-[#B45309]'
                    : 'border-stone-200 bg-white text-stone-700 hover:bg-stone-50'
                }`}
              >
                {p.label}
              </button>
            );
          })}
        </div>

        <button
          type="button"
          onClick={() => void loadReport()}
          aria-label="Muat ulang laporan"
          title="Muat ulang laporan"
          className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl border border-stone-200 bg-white text-stone-600 hover:bg-stone-50 hover:text-stone-900 transition-colors"
        >
          <RefreshCw className={`h-4 w-4 ${loading ? 'animate-spin' : ''}`} />
        </button>
      </div>

      {loading ? (
        <div className="flex justify-center py-16">
          <div
            className="h-8 w-8 animate-spin rounded-full border-3 border-stone-200 border-t-[#D97706]"
            aria-label="Memuat laporan"
          />
        </div>
      ) : error ? (
        <div className="rounded-[14px] border border-stone-200 bg-white p-8 text-center">
          <p className="text-sm text-stone-700">{error}</p>
          <button
            type="button"
            onClick={() => void loadReport()}
            className="mt-4 min-h-[44px] rounded-xl bg-[#D97706] px-5 py-2.5 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap"
          >
            Coba Lagi
          </button>
        </div>
      ) : (
        report && (
          <div className="space-y-4">
            <div className="grid grid-cols-2 lg:grid-cols-4 gap-3">
              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <p className="text-xs text-stone-500">Total Omzet (Harga Jual)</p>
                <p className="mt-1.5 text-lg font-bold text-stone-900 font-mono-num tabular-nums">
                  {formatRupiah(report.total_revenue)}
                </p>
              </div>
              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <p className="text-xs text-stone-500">Total Volume</p>
                <p className="mt-1.5 text-lg font-bold text-stone-900 font-mono-num tabular-nums">
                  {formatLiters(report.total_liters)} Liter
                </p>
              </div>
              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <p className="text-xs text-stone-500">Jumlah Order</p>
                <p className="mt-1.5 text-lg font-bold text-stone-900 font-mono-num tabular-nums">
                  {report.total_orders} Transaksi
                </p>
              </div>
              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <p className="text-xs text-stone-500">Belum Disetor (Harga Beli)</p>
                <p className="mt-1.5 text-lg font-bold text-[#B45309] font-mono-num tabular-nums">
                  {formatRupiah(report.belum_disetor)}
                </p>
              </div>
            </div>

            <div className="rounded-[14px] border border-stone-200 bg-white p-4">
              <p className="text-xs text-stone-500">Laba Order Selesai (Jual - Beli)</p>
              <p
                className={`mt-1 text-xl font-bold font-mono-num tabular-nums ${
                  report.completed_profit >= 0 ? 'text-[#16A34A]' : 'text-[#DC2626]'
                }`}
              >
                {formatRupiah(report.completed_profit)}
              </p>
            </div>

            <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <h2 className="text-[15px] font-bold text-stone-900">
                  Rincian Metode Pembayaran
                </h2>
                <div className="mt-3 space-y-2.5">
                  {report.payment_breakdown.length === 0 ? (
                    <p className="text-sm text-stone-500">
                      Belum ada transaksi pada periode ini.
                    </p>
                  ) : (
                    report.payment_breakdown.map((item) => (
                      <div
                        key={item.method}
                        className="flex items-center justify-between text-sm py-0.5"
                      >
                        <span className="font-medium text-stone-700">{item.method}</span>
                        <span className="font-bold text-stone-900 font-mono-num tabular-nums">
                          {formatRupiah(item.amount)}
                        </span>
                      </div>
                    ))
                  )}
                </div>
              </div>

              <div className="rounded-[14px] border border-stone-200 bg-white p-4">
                <h2 className="text-[15px] font-bold text-stone-900">
                  Rekapitulasi Setoran Kas
                </h2>
                <div className="mt-3 space-y-2 text-sm">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-stone-700">Omzet Order Selesai (Harga Jual)</span>
                    <span className="font-semibold text-stone-900 font-mono-num tabular-nums whitespace-nowrap">
                      {formatRupiah(report.completed_revenue)}
                    </span>
                  </div>
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-stone-700">Wajib Setor (Harga Beli)</span>
                    <span className="font-semibold text-stone-900 font-mono-num tabular-nums whitespace-nowrap">
                      {formatRupiah(report.completed_buy_amount)}
                    </span>
                  </div>
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-stone-700">Laba (Jual - Beli)</span>
                    <span
                      className={`font-bold font-mono-num tabular-nums whitespace-nowrap ${
                        report.completed_profit >= 0 ? 'text-[#16A34A]' : 'text-[#DC2626]'
                      }`}
                    >
                      {formatRupiah(report.completed_profit)}
                    </span>
                  </div>
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-stone-700">Setoran Terverifikasi</span>
                    <span className="font-semibold text-[#16A34A] font-mono-num tabular-nums whitespace-nowrap">
                      {formatRupiah(report.total_setoran_verified)}
                    </span>
                  </div>
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-stone-700">Menunggu Verifikasi</span>
                    <span className="font-semibold text-[#D97706] font-mono-num tabular-nums whitespace-nowrap">
                      {formatRupiah(report.total_setoran_pending)}
                    </span>
                  </div>
                </div>
              </div>
            </div>
          </div>
        )
      )}
    </div>
  );
}
