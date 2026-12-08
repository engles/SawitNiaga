import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  BarChart3,
  Bell,
  Package,
  ReceiptText,
  Server,
  Wallet,
} from 'lucide-react';
import { ApiService } from './services/apiService';
import { NotificationService } from './services/notificationService';
import type { AppNotification } from './types/models';
import { IncomingOrdersScreen } from './screens/IncomingOrdersScreen';
import { OrderReportScreen } from './screens/OrderReportScreen';
import { SetoranScreen } from './screens/SetoranScreen';
import { ProductsScreen } from './screens/ProductsScreen';
import { NotificationsSheet } from './components/NotificationsSheet';
import { ServerConfigDialog } from './components/ServerConfigDialog';
import { Toast, type ToastMessage } from './components/Toast';

const TAB_TITLES = [
  'Orderan Masuk',
  'Laporan Orderan',
  'Menu Setoran',
  'Produk Minyak',
] as const;

export function App() {
  const api = useMemo(() => new ApiService(), []);
  const [tabIndex, setTabIndex] = useState<number>(0);
  const [notifications, setNotifications] = useState<AppNotification[]>([]);
  const [notifSheetOpen, setNotifSheetOpen] = useState<boolean>(false);
  const [serverDialogOpen, setServerDialogOpen] = useState<boolean>(false);
  const [apiVersion, setApiVersion] = useState<number>(0);
  const [toast, setToast] = useState<ToastMessage | null>(null);

  const lastSeenNotifIdRef = useRef<number>(0);
  const toastCounterRef = useRef<number>(0);

  const showToast = useCallback((text: string) => {
    toastCounterRef.current += 1;
    setToast({ id: toastCounterRef.current, text });
  }, []);

  const pollNotifications = useCallback(
    async (initial = false) => {
      try {
        const list = await api.fetchNotifications();
        if (!initial && list.length > 0) {
          const newer = list.filter(
            (n) => n.id > lastSeenNotifIdRef.current && !n.is_read,
          );
          for (const n of newer) {
            await NotificationService.showOrderAlert({
              id: n.id,
              title: n.title,
              body: n.message,
            });
          }
        }
        setNotifications(list);
        if (list.length > 0) {
          lastSeenNotifIdRef.current = list.reduce(
            (max, item) => (item.id > max ? item.id : max),
            0,
          );
        }
      } catch {
        // Ignore transient network errors during background polling
      }
    },
    [api],
  );

  useEffect(() => {
    void NotificationService.init();
    void pollNotifications(true);
    const timer = window.setInterval(() => {
      void pollNotifications(false);
    }, 8000);
    return () => window.clearInterval(timer);
  }, [pollNotifications]);

  const handleMarkAllRead = async () => {
    try {
      await api.markAllNotificationsRead();
      await pollNotifications(true);
      setNotifSheetOpen(false);
    } catch (err) {
      showToast(`Error: ${err instanceof Error ? err.message : String(err)}`);
    }
  };

  const handleSaveServerUrl = (newUrl: string) => {
    api.baseUrl = newUrl;
    setServerDialogOpen(false);
    setApiVersion((v) => v + 1);
    void pollNotifications(true);
    showToast(
      newUrl
        ? `Server API diatur ke ${newUrl}`
        : 'Menggunakan mode penyimpanan lokal browser',
    );
  };

  const unreadCount = notifications.filter((n) => !n.is_read).length;

  return (
    <div className="min-h-screen bg-[#FAFAF8] text-stone-900 flex flex-col">
      <header className="sticky top-0 z-30 h-14 bg-white border-b border-stone-200">
        <div className="mx-auto flex h-full max-w-5xl items-center justify-between px-4 sm:px-6">
          <h1 className="text-lg font-bold tracking-tight text-stone-900 truncate">
            {TAB_TITLES[tabIndex]}
          </h1>

          <div className="flex items-center gap-1 shrink-0">
            <button
              type="button"
              onClick={() => setNotifSheetOpen(true)}
              aria-label="Notifikasi Orderan"
              title="Notifikasi Orderan"
              className="relative inline-flex h-11 w-11 items-center justify-center rounded-xl text-stone-700 hover:bg-stone-100 transition-colors"
            >
              <Bell className="h-5 w-5" />
              {unreadCount > 0 && (
                <span className="absolute top-1.5 right-1.5 min-w-[18px] h-[18px] rounded-full bg-[#DC2626] px-1 text-[10px] font-bold leading-[18px] text-white text-center tabular-nums">
                  {unreadCount}
                </span>
              )}
            </button>

            <button
              type="button"
              onClick={() => setServerDialogOpen(true)}
              aria-label="Pengaturan Server Flask"
              title="Pengaturan Server Flask"
              className="inline-flex h-11 w-11 items-center justify-center rounded-xl text-stone-700 hover:bg-stone-100 transition-colors"
            >
              <Server className="h-5 w-5" />
            </button>
          </div>
        </div>
      </header>

      <main className="mx-auto w-full max-w-5xl flex-1 px-4 sm:px-6 py-4 pb-24">
        {tabIndex === 0 && (
          <IncomingOrdersScreen
            api={api}
            apiVersion={apiVersion}
            onShowToast={showToast}
          />
        )}
        {tabIndex === 1 && <OrderReportScreen api={api} apiVersion={apiVersion} />}
        {tabIndex === 2 && (
          <SetoranScreen api={api} apiVersion={apiVersion} onShowToast={showToast} />
        )}
        {tabIndex === 3 && (
          <ProductsScreen api={api} apiVersion={apiVersion} onShowToast={showToast} />
        )}
      </main>

      <nav
        aria-label="Navigasi utama"
        className="fixed bottom-0 left-0 right-0 z-40 h-16 bg-white/95 backdrop-blur-md border-t border-stone-200"
      >
        <div className="mx-auto grid h-full max-w-5xl grid-cols-4 items-center">
          {[
            { label: 'Orderan', icon: ReceiptText },
            { label: 'Laporan', icon: BarChart3 },
            { label: 'Setoran', icon: Wallet },
            { label: 'Produk', icon: Package },
          ].map((item, idx) => {
            const Icon = item.icon;
            const active = tabIndex === idx;
            return (
              <button
                key={item.label}
                type="button"
                onClick={() => setTabIndex(idx)}
                className={`flex h-full flex-col items-center justify-center gap-1 transition-colors whitespace-nowrap ${
                  active ? 'text-[#B45309]' : 'text-stone-500 hover:text-stone-800'
                }`}
              >
                <span
                  className={`inline-flex items-center justify-center rounded-full px-4 py-1 transition-colors ${
                    active ? 'bg-[#FEF3C7]' : 'bg-transparent'
                  }`}
                >
                  <Icon className="h-5 w-5" strokeWidth={active ? 2.25 : 1.75} />
                </span>
                <span
                  className={`text-[11px] leading-none ${
                    active ? 'font-bold' : 'font-medium'
                  }`}
                >
                  {item.label}
                </span>
              </button>
            );
          })}
        </div>
      </nav>

      <NotificationsSheet
        open={notifSheetOpen}
        notifications={notifications}
        onClose={() => setNotifSheetOpen(false)}
        onMarkAllRead={handleMarkAllRead}
      />

      <ServerConfigDialog
        open={serverDialogOpen}
        currentUrl={api.baseUrl}
        onClose={() => setServerDialogOpen(false)}
        onSave={handleSaveServerUrl}
      />

      <Toast toast={toast} onDismiss={() => setToast(null)} />
    </div>
  );
}

export default App;
