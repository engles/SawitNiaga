import { useCallback, useEffect, useState, type FormEvent } from 'react';
import { Plus, RefreshCw, Trash2, X } from 'lucide-react';
import type { ApiService } from '../services/apiService';
import type { Setoran } from '../types/models';
import { formatRupiah, formatTodayIso } from '../utils/format';
import { ConfirmDialog } from '../components/ConfirmDialog';

interface SetoranScreenProps {
  api: ApiService;
  apiVersion: number;
  onShowToast: (text: string) => void;
}

export function SetoranScreen({ api, apiVersion, onShowToast }: SetoranScreenProps) {
  const [list, setList] = useState<Setoran[]>([]);
  const [belumDisetor, setBelumDisetor] = useState<number>(0);
  const [completedBuyAmount, setCompletedBuyAmount] = useState<number>(0);
  const [loading, setLoading] = useState<boolean>(true);

  const [modalOpen, setModalOpen] = useState<boolean>(false);
  const [amountInput, setAmountInput] = useState<string>('');
  const [method, setMethod] = useState<string>('Transfer BCA');
  const [depositorName, setDepositorName] = useState<string>('');
  const [referenceNo, setReferenceNo] = useState<string>('');
  const [notes, setNotes] = useState<string>('');

  const [deleteTarget, setDeleteTarget] = useState<Setoran | null>(null);
  const [confirmClearAll, setConfirmClearAll] = useState<boolean>(false);

  const loadData = useCallback(async () => {
    setLoading(true);
    try {
      const [setoranList, rep] = await Promise.all([
        api.fetchSetoran(),
        api.fetchReports('semua'),
      ]);
      setList(setoranList);
      setBelumDisetor(rep.belum_disetor);
      setCompletedBuyAmount(rep.completed_buy_amount);
      setLoading(false);
    } catch (err) {
      setLoading(false);
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  }, [api, onShowToast]);

  useEffect(() => {
    void loadData();
  }, [loadData, apiVersion]);

  const openCreateModal = () => {
    setAmountInput(belumDisetor > 0 ? String(belumDisetor) : '');
    setMethod('Transfer BCA');
    setDepositorName('');
    setReferenceNo('');
    setNotes('');
    setModalOpen(true);
  };

  const handleSubmitCreate = async (e: FormEvent) => {
    e.preventDefault();
    const amount = Number.parseInt(amountInput.trim(), 10) || 0;
    if (amount <= 0 || depositorName.trim().length === 0) return;
    setModalOpen(false);
    try {
      await api.createSetoran({
        amount,
        method,
        depositorName: depositorName.trim(),
        depositDate: formatTodayIso(),
        referenceNo: referenceNo.trim(),
        notes: notes.trim(),
      });
      void loadData();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleVerify = async (s: Setoran) => {
    try {
      await api.verifySetoran(s.id);
      void loadData();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    const target = deleteTarget;
    setDeleteTarget(null);
    try {
      await api.deleteSetoran(target.id);
      void loadData();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleConfirmClearAll = async () => {
    setConfirmClearAll(false);
    try {
      await api.clearAllSetoran();
      onShowToast('Semua data setoran berhasil dibersihkan');
      void loadData();
    } catch (err) {
      onShowToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  return (
    <div className="space-y-5 pb-20">
      {loading ? (
        <div className="flex justify-center py-16">
          <div
            className="h-8 w-8 animate-spin rounded-full border-3 border-stone-200 border-t-[#D97706]"
            aria-label="Memuat setoran"
          />
        </div>
      ) : (
        <>
          <div className="rounded-2xl bg-[#1C1917] p-5 text-white">
            <div className="flex items-start justify-between gap-3">
              <div>
                <p className="text-[13px] text-white/70">
                  Tagihan Setoran Belum Disetor (Basis Harga Beli)
                </p>
                <p className="mt-1.5 text-2xl font-bold font-mono-num tabular-nums">
                  {formatRupiah(belumDisetor)}
                </p>
                <p className="mt-1 text-xs text-white/60 tabular-nums">
                  Total wajib setor order selesai: {formatRupiah(completedBuyAmount)}
                </p>
              </div>
              <button
                type="button"
                onClick={() => void loadData()}
                aria-label="Muat ulang setoran"
                title="Muat ulang setoran"
                className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-white/10 text-white/80 hover:bg-white/20 hover:text-white transition-colors"
              >
                <RefreshCw className="h-4 w-4" />
              </button>
            </div>
          </div>

          <div className="flex items-center justify-between">
            <h2 className="text-base font-bold text-stone-900">Riwayat Setoran</h2>
            {list.length > 0 && (
              <button
                type="button"
                onClick={() => setConfirmClearAll(true)}
                className="inline-flex min-h-[40px] items-center gap-1.5 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-[#DC2626] hover:bg-red-50 transition-colors whitespace-nowrap shrink-0"
              >
                <Trash2 className="h-4 w-4" />
                <span>Bersihkan</span>
              </button>
            )}
          </div>

          {list.length === 0 ? (
            <div className="rounded-[14px] border border-stone-200 bg-white p-10 text-center text-sm text-stone-500">
              Belum ada data setoran.
            </div>
          ) : (
            <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
              {list.map((s) => {
                const isVerified = s.status === 'terverifikasi';
                return (
                  <div
                    key={s.id}
                    className="rounded-[14px] border border-stone-200 bg-white p-4"
                  >
                    <div className="flex items-center justify-between gap-2">
                      <span className="text-xs text-stone-500 tabular-nums">
                        {s.deposit_code} · {s.deposit_date}
                      </span>
                      <span
                        className={`text-[11px] font-bold uppercase ${
                          isVerified ? 'text-[#16A34A]' : 'text-[#D97706]'
                        }`}
                      >
                        {isVerified ? 'TERVERIFIKASI' : 'MENUNGGU'}
                      </span>
                    </div>

                    <p className="mt-1.5 text-lg font-bold text-stone-900 font-mono-num tabular-nums">
                      {formatRupiah(s.amount)}
                    </p>

                    <p className="mt-1 text-sm text-stone-700">
                      {s.depositor_name} · {s.method}
                    </p>

                    {s.reference_no && (
                      <p className="mt-0.5 text-xs text-stone-500">Ref: {s.reference_no}</p>
                    )}

                    <div className="mt-3 flex items-center justify-between gap-2">
                      {!isVerified ? (
                        <button
                          type="button"
                          onClick={() => void handleVerify(s)}
                          className="min-h-[40px] rounded-xl border border-stone-300 bg-white px-4 py-1.5 text-sm font-semibold text-stone-800 hover:bg-stone-50 transition-colors whitespace-nowrap"
                        >
                          Verifikasi
                        </button>
                      ) : (
                        <span />
                      )}

                      <button
                        type="button"
                        onClick={() => setDeleteTarget(s)}
                        className="inline-flex min-h-[40px] items-center gap-1 rounded-lg px-2.5 py-1.5 text-xs font-semibold text-[#DC2626] hover:bg-red-50 transition-colors whitespace-nowrap"
                      >
                        <Trash2 className="h-4 w-4" />
                        <span>Hapus</span>
                      </button>
                    </div>
                  </div>
                );
              })}
            </div>
          )}
        </>
      )}

      <div className="fixed bottom-20 right-4 sm:right-6 z-30">
        <button
          type="button"
          onClick={openCreateModal}
          className="inline-flex min-h-[48px] items-center gap-2 rounded-2xl bg-[#D97706] px-5 py-3 text-sm font-semibold text-white shadow-lg hover:bg-[#B45309] transition-colors whitespace-nowrap"
        >
          <Plus className="h-5 w-5" />
          <span>Buat Setoran</span>
        </button>
      </div>

      {modalOpen && (
        <div
          className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/50"
          role="dialog"
          aria-modal="true"
          aria-label="Catat Setoran Baru"
          onClick={() => setModalOpen(false)}
        >
          <form
            onSubmit={handleSubmitCreate}
            className="w-full max-w-lg max-h-[90vh] overflow-y-auto rounded-t-[20px] sm:rounded-[20px] bg-white p-5 sm:p-6 shadow-2xl border border-stone-200 space-y-3.5"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-start justify-between gap-2">
              <div>
                <h2 className="text-lg font-bold text-stone-900">Catat Setoran Baru</h2>
                <p className="mt-0.5 text-xs text-stone-500">
                  Nominal diambil dari harga beli order selesai
                </p>
              </div>
              <button
                type="button"
                onClick={() => setModalOpen(false)}
                aria-label="Tutup form setoran"
                className="inline-flex h-10 w-10 shrink-0 items-center justify-center rounded-lg text-stone-500 hover:bg-stone-100"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <div>
              <label htmlFor="setoran-amount" className="block text-xs font-medium text-stone-700 mb-1">
                Nominal Setoran - Harga Beli (Rp)
              </label>
              <input
                id="setoran-amount"
                type="number"
                required
                min={1}
                value={amountInput}
                onChange={(e) => setAmountInput(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <div>
              <label htmlFor="setoran-method" className="block text-xs font-medium text-stone-700 mb-1">
                Metode Setoran
              </label>
              <select
                id="setoran-method"
                value={method}
                onChange={(e) => setMethod(e.target.value)}
                className="w-full rounded-xl border border-stone-300 bg-white px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              >
                <option value="Tunai">Tunai ke Kasir</option>
                <option value="Transfer BCA">Transfer BCA</option>
                <option value="Transfer BRI">Transfer BRI</option>
                <option value="QRIS">QRIS</option>
              </select>
            </div>

            <div>
              <label htmlFor="setoran-name" className="block text-xs font-medium text-stone-700 mb-1">
                Nama Penyetor / Kurir
              </label>
              <input
                id="setoran-name"
                type="text"
                required
                value={depositorName}
                onChange={(e) => setDepositorName(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <div>
              <label htmlFor="setoran-ref" className="block text-xs font-medium text-stone-700 mb-1">
                No. Referensi / Bukti (Opsional)
              </label>
              <input
                id="setoran-ref"
                type="text"
                value={referenceNo}
                onChange={(e) => setReferenceNo(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <div>
              <label htmlFor="setoran-notes" className="block text-xs font-medium text-stone-700 mb-1">
                Catatan Setoran
              </label>
              <input
                id="setoran-notes"
                type="text"
                value={notes}
                onChange={(e) => setNotes(e.target.value)}
                className="w-full rounded-xl border border-stone-300 px-3.5 py-2.5 text-sm text-stone-900 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
              />
            </div>

            <button
              type="submit"
              className="mt-2 w-full min-h-[48px] rounded-xl bg-[#D97706] px-4 py-3 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors"
            >
              Simpan Setoran
            </button>
          </form>
        </div>
      )}

      <ConfirmDialog
        open={deleteTarget !== null}
        title="Hapus Setoran?"
        message={
          deleteTarget
            ? `Hapus catatan setoran ${deleteTarget.deposit_code} sebesar ${formatRupiah(
                deleteTarget.amount,
              )}?`
            : ''
        }
        confirmLabel="Hapus"
        onConfirm={() => void handleConfirmDelete()}
        onCancel={() => setDeleteTarget(null)}
      />

      <ConfirmDialog
        open={confirmClearAll}
        title="Bersihkan Semua Setoran?"
        message="Seluruh riwayat setoran akan dihapus permanen. Lanjutkan?"
        confirmLabel="Bersihkan Semua"
        onConfirm={() => void handleConfirmClearAll()}
        onCancel={() => setConfirmClearAll(false)}
      />
    </div>
  );
}
