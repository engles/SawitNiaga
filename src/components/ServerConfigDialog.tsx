import { useEffect, useState, type FormEvent } from 'react';

interface ServerConfigDialogProps {
  open: boolean;
  currentUrl: string;
  onClose: () => void;
  onSave: (url: string) => void;
}

export function ServerConfigDialog({
  open,
  currentUrl,
  onClose,
  onSave,
}: ServerConfigDialogProps) {
  const [url, setUrl] = useState(currentUrl);

  useEffect(() => {
    if (open) {
      setUrl(currentUrl);
    }
  }, [open, currentUrl]);

  if (!open) return null;

  const handleSubmit = (e: FormEvent) => {
    e.preventDefault();
    onSave(url.trim().replace(/\/+$/, ''));
  };

  return (
    <div
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/50 p-4"
      role="dialog"
      aria-modal="true"
      aria-labelledby="server-config-title"
      onClick={onClose}
    >
      <form
        onSubmit={handleSubmit}
        className="w-full max-w-md rounded-2xl bg-white p-6 shadow-xl border border-stone-200"
        onClick={(e) => e.stopPropagation()}
      >
        <h2 id="server-config-title" className="text-lg font-bold text-stone-900">
          Alamat Server Flask
        </h2>
        <div className="mt-4">
          <label
            htmlFor="flask-base-url"
            className="block text-xs font-medium text-stone-600 mb-1.5"
          >
            Base URL API
          </label>
          <input
            id="flask-base-url"
            type="url"
            value={url}
            onChange={(e) => setUrl(e.target.value)}
            placeholder="http://10.0.2.2:5000 (kosongkan untuk mode lokal)"
            className="w-full rounded-xl border border-stone-300 bg-white px-3.5 py-2.5 text-sm text-stone-900 placeholder:text-stone-400 focus:border-[#D97706] focus:outline-none focus:ring-2 focus:ring-[#D97706]/20"
          />
          <p className="mt-1.5 text-xs text-stone-500">
            Kosongkan untuk memakai penyimpanan lokal browser, atau masukkan URL server Flask Anda.
          </p>
        </div>

        <div className="mt-6 flex items-center justify-end gap-2">
          <button
            type="button"
            onClick={onClose}
            className="min-h-[40px] rounded-xl px-4 py-2 text-sm font-medium text-stone-700 hover:bg-stone-100 transition-colors whitespace-nowrap shrink-0"
          >
            Batal
          </button>
          <button
            type="submit"
            className="min-h-[40px] rounded-xl bg-[#D97706] px-4 py-2 text-sm font-semibold text-white hover:bg-[#B45309] transition-colors whitespace-nowrap shrink-0"
          >
            Simpan
          </button>
        </div>
      </form>
    </div>
  );
}
