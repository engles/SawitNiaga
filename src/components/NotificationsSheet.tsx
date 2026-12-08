import { X } from 'lucide-react';
import type { AppNotification } from '../types/models';

interface NotificationsSheetProps {
  open: boolean;
  notifications: AppNotification[];
  onClose: () => void;
  onMarkAllRead: () => Promise<void>;
}

export function NotificationsSheet({
  open,
  notifications,
  onClose,
  onMarkAllRead,
}: NotificationsSheetProps) {
  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-50 flex items-end sm:items-center justify-center bg-black/50"
      role="dialog"
      aria-modal="true"
      aria-label="Notifikasi Masuk"
      onClick={onClose}
    >
      <div
        className="flex max-h-[82vh] w-full max-w-lg flex-col rounded-t-[20px] sm:rounded-[20px] bg-[#FAFAF8] shadow-2xl border border-stone-200 overflow-hidden"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-center justify-between border-b border-stone-200 bg-white px-5 py-4">
          <h2 className="text-lg font-bold text-stone-900">Notifikasi Masuk</h2>
          <div className="flex items-center gap-2">
            <button
              type="button"
              onClick={onMarkAllRead}
              className="min-h-[40px] rounded-lg px-3 py-1.5 text-sm font-semibold text-[#B45309] hover:bg-amber-50 transition-colors whitespace-nowrap shrink-0"
            >
              Tandai Dibaca
            </button>
            <button
              type="button"
              onClick={onClose}
              aria-label="Tutup"
              className="inline-flex h-10 w-10 items-center justify-center rounded-lg text-stone-500 hover:bg-stone-100 hover:text-stone-900 transition-colors"
            >
              <X className="h-5 w-5" />
            </button>
          </div>
        </div>

        <div className="flex-1 overflow-y-auto p-4 space-y-2.5">
          {notifications.length === 0 ? (
            <div className="py-12 text-center text-sm text-stone-500">
              Belum ada notifikasi.
            </div>
          ) : (
            notifications.map((n) => (
              <div
                key={n.id}
                className={`rounded-xl border p-3.5 ${
                  n.is_read
                    ? 'border-stone-200 bg-white'
                    : 'border-[#FDE68A] bg-[#FFFBEB]'
                }`}
              >
                <div className="flex items-start justify-between gap-2">
                  <p className="font-bold text-sm text-stone-900">{n.title}</p>
                  {!n.is_read && (
                    <span className="text-[11px] font-bold text-[#B45309] whitespace-nowrap shrink-0">
                      BARU
                    </span>
                  )}
                </div>
                <p className="mt-1 text-sm text-stone-700 leading-relaxed">{n.message}</p>
              </div>
            ))
          )}
        </div>
      </div>
    </div>
  );
}
