import type {
  AppNotification,
  Order,
  OrderItem,
  OrderReport,
  Product,
  Setoran,
} from '../types/models';

const STORAGE_KEYS = {
  BASE_URL: 'sawitniaga_api_base_url',
  PRODUCTS: 'sawitniaga_products_v1',
  ORDERS: 'sawitniaga_orders_v1',
  SETORAN: 'sawitniaga_setoran_v1',
  NOTIFICATIONS: 'sawitniaga_notifications_v1',
};

function todayIsoOffset(daysOffset = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + daysOffset);
  const year = d.getFullYear();
  const month = String(d.getMonth() + 1).padStart(2, '0');
  const day = String(d.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function isoDateTimeOffset(daysOffset = 0, hour = 9, minute = 0): string {
  const d = new Date();
  d.setDate(d.getDate() + daysOffset);
  d.setHours(hour, minute, 0, 0);
  return d.toISOString();
}

const DEFAULT_PRODUCTS: Product[] = [
  {
    id: 1,
    sku: 'SN-PCH-1L',
    name: 'Minyak Goreng SawitNiaga',
    variant: 'Pouch 1 Liter',
    liters: 1,
    buy_price: 15500,
    price: 17500,
    stock: 240,
    category: 'Eceran',
  },
  {
    id: 2,
    sku: 'SN-PCH-2L',
    name: 'Minyak Goreng SawitNiaga',
    variant: 'Pouch 2 Liter',
    liters: 2,
    buy_price: 30500,
    price: 34500,
    stock: 180,
    category: 'Eceran',
  },
  {
    id: 3,
    sku: 'SN-JR-5L',
    name: 'Minyak Goreng UMKM',
    variant: 'Jerigen 5 Liter',
    liters: 5,
    buy_price: 75000,
    price: 84000,
    stock: 95,
    category: 'UMKM',
  },
  {
    id: 4,
    sku: 'SN-JR-18L',
    name: 'Minyak Goreng Curah Kemasan',
    variant: 'Jerigen 18 Liter',
    liters: 18,
    buy_price: 262000,
    price: 288000,
    stock: 42,
    category: 'Grosir',
  },
];

function buildInitialOrders(): Order[] {
  return [
    {
      id: 1,
      order_code: 'ORD-2601',
      customer_name: 'Hendra Wijaya',
      store_name: 'Toko Sembako Berkah',
      phone: '0812-3489-1120',
      address: 'Jl. Sudirman No. 48, Pekanbaru',
      payment_method: 'COD',
      notes: 'Kirim sebelum jam 15.00 WIB',
      total_liters: 30,
      total_amount: 510000,
      total_buy_amount: 455000,
      status: 'baru',
      created_at: isoDateTimeOffset(0, 8, 25),
      items: [
        {
          id: 1,
          product_id: 2,
          product_name: 'Minyak Goreng SawitNiaga (Pouch 2 Liter)',
          qty: 10,
          unit_price: 34500,
          unit_buy_price: 30500,
          liters_per_unit: 2,
          subtotal: 345000,
          buy_subtotal: 305000,
        },
        {
          id: 2,
          product_id: 3,
          product_name: 'Minyak Goreng UMKM (Jerigen 5 Liter)',
          qty: 2,
          unit_price: 82500,
          unit_buy_price: 75000,
          liters_per_unit: 5,
          subtotal: 165000,
          buy_subtotal: 150000,
        },
      ],
    },
    {
      id: 2,
      order_code: 'ORD-2600',
      customer_name: 'Siti Aminah',
      store_name: 'Warung Bu Siti',
      phone: '0813-7721-9044',
      address: 'Jl. Melati Raya Blok B2, Kampar',
      payment_method: 'Transfer BCA',
      notes: '',
      total_liters: 25,
      total_amount: 420000,
      total_buy_amount: 375000,
      status: 'diproses',
      created_at: isoDateTimeOffset(0, 7, 10),
      items: [
        {
          id: 3,
          product_id: 3,
          product_name: 'Minyak Goreng UMKM (Jerigen 5 Liter)',
          qty: 5,
          unit_price: 84000,
          unit_buy_price: 75000,
          liters_per_unit: 5,
          subtotal: 420000,
          buy_subtotal: 375000,
        },
      ],
    },
    {
      id: 3,
      order_code: 'ORD-2599',
      customer_name: 'Budi Santoso',
      store_name: 'RM Padang Minang Jaya',
      phone: '0852-6610-4402',
      address: 'Jl. Riau Ujung No. 112, Pekanbaru',
      payment_method: 'QRIS',
      notes: 'Titip ke kasir dapur',
      total_liters: 36,
      total_amount: 576000,
      total_buy_amount: 524000,
      status: 'dikirim',
      created_at: isoDateTimeOffset(-1, 14, 40),
      items: [
        {
          id: 4,
          product_id: 4,
          product_name: 'Minyak Goreng Curah Kemasan (Jerigen 18 Liter)',
          qty: 2,
          unit_price: 288000,
          unit_buy_price: 262000,
          liters_per_unit: 18,
          subtotal: 576000,
          buy_subtotal: 524000,
        },
      ],
    },
    {
      id: 4,
      order_code: 'ORD-2598',
      customer_name: 'Dewi Lestari',
      store_name: 'Agen Sembako Lestari',
      phone: '0811-9034-5521',
      address: 'Jl. Harapan Raya No. 19, Pekanbaru',
      payment_method: 'Transfer BRI',
      notes: '',
      total_liters: 54,
      total_amount: 864000,
      total_buy_amount: 786000,
      status: 'selesai',
      created_at: isoDateTimeOffset(-2, 10, 15),
      items: [
        {
          id: 5,
          product_id: 4,
          product_name: 'Minyak Goreng Curah Kemasan (Jerigen 18 Liter)',
          qty: 3,
          unit_price: 288000,
          unit_buy_price: 262000,
          liters_per_unit: 18,
          subtotal: 864000,
          buy_subtotal: 786000,
        },
      ],
    },
    {
      id: 5,
      order_code: 'ORD-2597',
      customer_name: 'Rizky Pratama',
      store_name: 'Minimarket Maju Bersama',
      phone: '0821-5588-7310',
      address: 'Jl. Kaharuddin Nasution No. 88, Pekanbaru',
      payment_method: 'Tunai',
      notes: '',
      total_liters: 20,
      total_amount: 345000,
      total_buy_amount: 305000,
      status: 'selesai',
      created_at: isoDateTimeOffset(-4, 16, 0),
      items: [
        {
          id: 6,
          product_id: 2,
          product_name: 'Minyak Goreng SawitNiaga (Pouch 2 Liter)',
          qty: 10,
          unit_price: 34500,
          unit_buy_price: 30500,
          liters_per_unit: 2,
          subtotal: 345000,
          buy_subtotal: 305000,
        },
      ],
    },
  ];
}

function buildInitialSetoran(): Setoran[] {
  return [
    {
      id: 1,
      deposit_code: 'STR-1001',
      deposit_date: todayIsoOffset(-2),
      amount: 500000,
      method: 'Transfer BCA',
      depositor_name: 'Andi Kurir',
      reference_no: 'BCA-8839201',
      notes: 'Setoran sebagian order Agen Sembako Lestari',
      status: 'terverifikasi',
      created_at: isoDateTimeOffset(-2, 17, 30),
    },
    {
      id: 2,
      deposit_code: 'STR-1002',
      deposit_date: todayIsoOffset(-1),
      amount: 305000,
      method: 'Tunai',
      depositor_name: 'Rudi Kasir',
      reference_no: '',
      notes: 'Setoran tunai Minimarket Maju Bersama',
      status: 'menunggu',
      created_at: isoDateTimeOffset(-1, 18, 0),
    },
  ];
}

function buildInitialNotifications(): AppNotification[] {
  return [
    {
      id: 1,
      title: 'Order Baru ORD-2601',
      message: 'Hendra Wijaya (Toko Sembako Berkah) memesan 30 Liter senilai Rp 510.000.',
      type: 'order_baru',
      ref_code: 'ORD-2601',
      is_read: false,
      created_at: isoDateTimeOffset(0, 8, 25),
    },
    {
      id: 2,
      title: 'Order Baru ORD-2600',
      message: 'Siti Aminah (Warung Bu Siti) memesan 25 Liter senilai Rp 420.000.',
      type: 'order_baru',
      ref_code: 'ORD-2600',
      is_read: true,
      created_at: isoDateTimeOffset(0, 7, 10),
    },
  ];
}

function normalizeOrderItem(raw: Partial<OrderItem>): OrderItem {
  const unitPrice = Number(raw.unit_price ?? 0);
  const subtotal = Number(raw.subtotal ?? 0);
  return {
    id: Number(raw.id ?? 0),
    product_id: Number(raw.product_id ?? 0),
    product_name: String(raw.product_name ?? ''),
    qty: Number(raw.qty ?? 0),
    unit_price: unitPrice,
    unit_buy_price: Number(raw.unit_buy_price ?? unitPrice),
    liters_per_unit: Number(raw.liters_per_unit ?? 0),
    subtotal,
    buy_subtotal: Number(raw.buy_subtotal ?? subtotal),
  };
}

function normalizeOrder(raw: Partial<Order>): Order {
  const totalAmount = Number(raw.total_amount ?? 0);
  return {
    id: Number(raw.id ?? 0),
    order_code: String(raw.order_code ?? ''),
    customer_name: String(raw.customer_name ?? ''),
    store_name: String(raw.store_name ?? ''),
    phone: String(raw.phone ?? ''),
    address: String(raw.address ?? ''),
    payment_method: String(raw.payment_method ?? 'COD'),
    notes: String(raw.notes ?? ''),
    total_liters: Number(raw.total_liters ?? 0),
    total_amount: totalAmount,
    total_buy_amount: Number(raw.total_buy_amount ?? totalAmount),
    status: String(raw.status ?? 'baru'),
    created_at: String(raw.created_at ?? ''),
    items: Array.isArray(raw.items) ? raw.items.map(normalizeOrderItem) : [],
  };
}

function normalizeReport(raw: Partial<OrderReport>): OrderReport {
  const completedRev = Number(raw.completed_revenue ?? 0);
  const completedBuy = Number(raw.completed_buy_amount ?? 0);
  return {
    period: String(raw.period ?? 'semua'),
    total_orders: Number(raw.total_orders ?? 0),
    total_revenue: Number(raw.total_revenue ?? 0),
    total_buy_amount: Number(raw.total_buy_amount ?? 0),
    total_liters: Number(raw.total_liters ?? 0),
    completed_revenue: completedRev,
    completed_buy_amount: completedBuy,
    completed_profit: Number(raw.completed_profit ?? completedRev - completedBuy),
    belum_disetor: Number(raw.belum_disetor ?? 0),
    total_setoran_verified: Number(raw.total_setoran_verified ?? 0),
    total_setoran_pending: Number(raw.total_setoran_pending ?? 0),
    payment_breakdown: Array.isArray(raw.payment_breakdown)
      ? raw.payment_breakdown.map((p) => ({
          method: String(p.method ?? ''),
          amount: Number(p.amount ?? 0),
        }))
      : [],
  };
}

function normalizeSetoran(raw: Partial<Setoran>): Setoran {
  return {
    id: Number(raw.id ?? 0),
    deposit_code: String(raw.deposit_code ?? ''),
    deposit_date: String(raw.deposit_date ?? ''),
    amount: Number(raw.amount ?? 0),
    method: String(raw.method ?? 'Tunai'),
    depositor_name: String(raw.depositor_name ?? ''),
    reference_no: String(raw.reference_no ?? ''),
    notes: String(raw.notes ?? ''),
    status: String(raw.status ?? 'menunggu'),
    created_at: String(raw.created_at ?? ''),
  };
}

function normalizeProduct(raw: Partial<Product>): Product {
  const sellPrice = Number(raw.price ?? 0);
  return {
    id: Number(raw.id ?? 0),
    sku: String(raw.sku ?? ''),
    name: String(raw.name ?? ''),
    variant: String(raw.variant ?? ''),
    liters: Number(raw.liters ?? 0),
    buy_price: Number(raw.buy_price ?? sellPrice),
    price: sellPrice,
    stock: Number(raw.stock ?? 0),
    category: String(raw.category ?? 'Eceran'),
  };
}

function normalizeNotification(raw: Partial<AppNotification>): AppNotification {
  return {
    id: Number(raw.id ?? 0),
    title: String(raw.title ?? ''),
    message: String(raw.message ?? ''),
    type: String(raw.type ?? 'order_baru'),
    ref_code: String(raw.ref_code ?? ''),
    is_read: raw.is_read === true || (raw.is_read as unknown) === 1,
    created_at: String(raw.created_at ?? ''),
  };
}

export class ApiService {
  private _baseUrl: string;

  constructor(initialBaseUrl?: string) {
    const saved =
      typeof window !== 'undefined' ? window.localStorage.getItem(STORAGE_KEYS.BASE_URL) : null;
    const envUrl = import.meta.env.VITE_API_BASE_URL as string | undefined;
    const raw = initialBaseUrl ?? saved ?? envUrl ?? '';
    this._baseUrl = raw.trim().replace(/\/+$/, '');
    this.ensureLocalSeed();
  }

  get baseUrl(): string {
    return this._baseUrl;
  }

  set baseUrl(value: string) {
    this._baseUrl = value.trim().replace(/\/+$/, '');
    if (typeof window !== 'undefined') {
      window.localStorage.setItem(STORAGE_KEYS.BASE_URL, this._baseUrl);
    }
  }

  get isRemoteMode(): boolean {
    return this._baseUrl.length > 0;
  }

  private ensureLocalSeed(): void {
    if (typeof window === 'undefined') return;
    if (!window.localStorage.getItem(STORAGE_KEYS.PRODUCTS)) {
      window.localStorage.setItem(STORAGE_KEYS.PRODUCTS, JSON.stringify(DEFAULT_PRODUCTS));
    }
    if (!window.localStorage.getItem(STORAGE_KEYS.ORDERS)) {
      window.localStorage.setItem(STORAGE_KEYS.ORDERS, JSON.stringify(buildInitialOrders()));
    }
    if (!window.localStorage.getItem(STORAGE_KEYS.SETORAN)) {
      window.localStorage.setItem(STORAGE_KEYS.SETORAN, JSON.stringify(buildInitialSetoran()));
    }
    if (!window.localStorage.getItem(STORAGE_KEYS.NOTIFICATIONS)) {
      window.localStorage.setItem(
        STORAGE_KEYS.NOTIFICATIONS,
        JSON.stringify(buildInitialNotifications()),
      );
    }
  }

  private readLocal<T>(key: string, fallback: T[]): T[] {
    if (typeof window === 'undefined') return fallback;
    try {
      const raw = window.localStorage.getItem(key);
      if (!raw) return fallback;
      const parsed = JSON.parse(raw);
      return Array.isArray(parsed) ? parsed : fallback;
    } catch {
      return fallback;
    }
  }

  private writeLocal<T>(key: string, data: T[]): void {
    if (typeof window === 'undefined') return;
    window.localStorage.setItem(key, JSON.stringify(data));
  }

  private async request(path: string, init?: RequestInit): Promise<Response> {
    const controller = new AbortController();
    const timer = window.setTimeout(() => controller.abort(), 10000);
    try {
      const res = await fetch(`${this._baseUrl}${path}`, {
        ...init,
        signal: controller.signal,
      });
      return res;
    } finally {
      window.clearTimeout(timer);
    }
  }

  async fetchOrders(status = 'semua'): Promise<Order[]> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/orders?status=${encodeURIComponent(status)}`);
      if (!res.ok) throw new Error(`Gagal memuat orderan (${res.status})`);
      const list = (await res.json()) as Partial<Order>[];
      return list.map(normalizeOrder);
    }
    const orders = this.readLocal<Order>(STORAGE_KEYS.ORDERS, []);
    const filtered = status === 'semua' ? orders : orders.filter((o) => o.status === status);
    return filtered.map(normalizeOrder);
  }

  async updateOrderStatus(orderId: number, newStatus: string): Promise<Order> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/orders/${orderId}/status`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ status: newStatus }),
      });
      if (!res.ok) throw new Error('Gagal memperbarui status order');
      return normalizeOrder(await res.json());
    }
    const orders = this.readLocal<Order>(STORAGE_KEYS.ORDERS, []);
    const idx = orders.findIndex((o) => o.id === orderId);
    if (idx === -1) throw new Error('Order tidak ditemukan');
    const updated = { ...orders[idx], status: newStatus };
    orders[idx] = updated;
    this.writeLocal(STORAGE_KEYS.ORDERS, orders);
    return normalizeOrder(updated);
  }

  async deleteAllOrders(): Promise<void> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/orders', { method: 'DELETE' });
      if (!res.ok) throw new Error('Gagal menghapus semua order');
      return;
    }
    this.writeLocal(STORAGE_KEYS.ORDERS, []);
  }

  async fetchReports(period = 'semua'): Promise<OrderReport> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/reports?period=${encodeURIComponent(period)}`);
      if (!res.ok) throw new Error('Gagal memuat laporan orderan');
      return normalizeReport(await res.json());
    }

    const allOrders = this.readLocal<Order>(STORAGE_KEYS.ORDERS, []);
    const allSetoran = this.readLocal<Setoran>(STORAGE_KEYS.SETORAN, []);
    const now = new Date();
    const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
    const sevenDaysAgo = startOfToday - 6 * 24 * 60 * 60 * 1000;
    const startOfMonth = new Date(now.getFullYear(), now.getMonth(), 1).getTime();

    const inPeriod = (iso: string): boolean => {
      if (period === 'semua') return true;
      const t = Date.parse(iso);
      if (Number.isNaN(t)) return true;
      if (period === 'hari_ini') return t >= startOfToday;
      if (period === 'minggu_ini') return t >= sevenDaysAgo;
      if (period === 'bulan_ini') return t >= startOfMonth;
      return true;
    };

    const ordersInPeriod = allOrders.filter((o) => inPeriod(o.created_at) && o.status !== 'dibatalkan');
    const completedOrders = ordersInPeriod.filter((o) => o.status === 'selesai');

    const totalOrders = ordersInPeriod.length;
    const totalRevenue = ordersInPeriod.reduce((s, o) => s + o.total_amount, 0);
    const totalBuyAmount = ordersInPeriod.reduce((s, o) => s + o.total_buy_amount, 0);
    const totalLiters = Number(
      ordersInPeriod.reduce((s, o) => s + o.total_liters, 0).toFixed(2),
    );

    const completedRevenue = completedOrders.reduce((s, o) => s + o.total_amount, 0);
    const completedBuyAmount = completedOrders.reduce((s, o) => s + o.total_buy_amount, 0);
    const completedProfit = completedRevenue - completedBuyAmount;

    const setoranInPeriod = allSetoran.filter((s) => inPeriod(s.deposit_date || s.created_at));
    const totalSetoranVerified = setoranInPeriod
      .filter((s) => s.status === 'terverifikasi')
      .reduce((sum, s) => sum + s.amount, 0);
    const totalSetoranPending = setoranInPeriod
      .filter((s) => s.status !== 'terverifikasi')
      .reduce((sum, s) => sum + s.amount, 0);

    const allCompletedBuy = allOrders
      .filter((o) => o.status === 'selesai')
      .reduce((sum, o) => sum + o.total_buy_amount, 0);
    const allVerifiedSetoran = allSetoran
      .filter((s) => s.status === 'terverifikasi')
      .reduce((sum, s) => sum + s.amount, 0);
    const belumDisetor = Math.max(
      0,
      period === 'semua'
        ? allCompletedBuy - allVerifiedSetoran
        : completedBuyAmount - totalSetoranVerified,
    );

    const paymentMap = new Map<string, number>();
    for (const o of ordersInPeriod) {
      const m = o.payment_method || 'COD';
      paymentMap.set(m, (paymentMap.get(m) ?? 0) + o.total_amount);
    }

    return {
      period,
      total_orders: totalOrders,
      total_revenue: totalRevenue,
      total_buy_amount: totalBuyAmount,
      total_liters: totalLiters,
      completed_revenue: completedRevenue,
      completed_buy_amount: completedBuyAmount,
      completed_profit: completedProfit,
      belum_disetor: belumDisetor,
      total_setoran_verified: totalSetoranVerified,
      total_setoran_pending: totalSetoranPending,
      payment_breakdown: Array.from(paymentMap.entries()).map(([method, amount]) => ({
        method,
        amount,
      })),
    };
  }

  async fetchSetoran(): Promise<Setoran[]> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/setoran');
      if (!res.ok) throw new Error('Gagal memuat riwayat setoran');
      const list = (await res.json()) as Partial<Setoran>[];
      return list.map(normalizeSetoran);
    }
    const list = this.readLocal<Setoran>(STORAGE_KEYS.SETORAN, []);
    return [...list].sort((a, b) => b.id - a.id).map(normalizeSetoran);
  }

  async createSetoran(params: {
    amount: number;
    method: string;
    depositorName: string;
    depositDate: string;
    referenceNo?: string;
    notes?: string;
  }): Promise<Setoran> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/setoran', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          amount: params.amount,
          method: params.method,
          depositor_name: params.depositorName,
          deposit_date: params.depositDate,
          reference_no: params.referenceNo ?? '',
          notes: params.notes ?? '',
        }),
      });
      if (res.status !== 201 && !res.ok) throw new Error('Gagal menyimpan setoran');
      return normalizeSetoran(await res.json());
    }

    const list = this.readLocal<Setoran>(STORAGE_KEYS.SETORAN, []);
    const nextId = list.reduce((max, s) => Math.max(max, s.id), 0) + 1;
    const item: Setoran = {
      id: nextId,
      deposit_code: `STR-${1000 + nextId}`,
      deposit_date: params.depositDate,
      amount: params.amount,
      method: params.method,
      depositor_name: params.depositorName,
      reference_no: params.referenceNo ?? '',
      notes: params.notes ?? '',
      status: 'menunggu',
      created_at: new Date().toISOString(),
    };
    this.writeLocal(STORAGE_KEYS.SETORAN, [item, ...list]);
    return item;
  }

  async verifySetoran(setoranId: number): Promise<Setoran> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/setoran/${setoranId}/verify`, { method: 'PATCH' });
      if (!res.ok) throw new Error('Gagal memverifikasi setoran');
      return normalizeSetoran(await res.json());
    }

    const list = this.readLocal<Setoran>(STORAGE_KEYS.SETORAN, []);
    const idx = list.findIndex((s) => s.id === setoranId);
    if (idx === -1) throw new Error('Setoran tidak ditemukan');
    const updated: Setoran = { ...list[idx], status: 'terverifikasi' };
    list[idx] = updated;
    this.writeLocal(STORAGE_KEYS.SETORAN, list);
    return updated;
  }

  async deleteSetoran(setoranId: number): Promise<void> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/setoran/${setoranId}`, { method: 'DELETE' });
      if (!res.ok) throw new Error('Gagal menghapus data setoran');
      return;
    }
    const list = this.readLocal<Setoran>(STORAGE_KEYS.SETORAN, []);
    this.writeLocal(
      STORAGE_KEYS.SETORAN,
      list.filter((s) => s.id !== setoranId),
    );
  }

  async clearAllSetoran(): Promise<void> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/setoran', { method: 'DELETE' });
      if (!res.ok) throw new Error('Gagal membersihkan semua setoran');
      return;
    }
    this.writeLocal(STORAGE_KEYS.SETORAN, []);
  }

  async fetchProducts(): Promise<Product[]> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/products');
      if (!res.ok) throw new Error('Gagal memuat daftar produk');
      const list = (await res.json()) as Partial<Product>[];
      return list.map(normalizeProduct);
    }
    return this.readLocal<Product>(STORAGE_KEYS.PRODUCTS, []).map(normalizeProduct);
  }

  async createProduct(params: {
    name: string;
    variant: string;
    liters: number;
    buyPrice: number;
    price: number;
    stock: number;
    category: string;
    sku?: string;
  }): Promise<Product> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/products', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          sku: params.sku ?? '',
          name: params.name,
          variant: params.variant,
          liters: params.liters,
          buy_price: params.buyPrice,
          price: params.price,
          stock: params.stock,
          category: params.category,
        }),
      });
      if (res.status !== 201 && !res.ok) throw new Error('Gagal menambahkan produk');
      return normalizeProduct(await res.json());
    }

    const list = this.readLocal<Product>(STORAGE_KEYS.PRODUCTS, []);
    const nextId = list.reduce((max, p) => Math.max(max, p.id), 0) + 1;
    const autoSku =
      params.sku && params.sku.trim().length > 0
        ? params.sku.trim()
        : `SN-${params.category.slice(0, 3).toUpperCase()}-${String(nextId).padStart(3, '0')}`;
    const item: Product = {
      id: nextId,
      sku: autoSku,
      name: params.name,
      variant: params.variant,
      liters: params.liters,
      buy_price: params.buyPrice,
      price: params.price,
      stock: params.stock,
      category: params.category,
    };
    this.writeLocal(STORAGE_KEYS.PRODUCTS, [...list, item]);
    return item;
  }

  async updateProduct(
    productId: number,
    params: {
      name: string;
      variant: string;
      liters: number;
      buyPrice: number;
      price: number;
      stock: number;
      category: string;
      sku?: string;
    },
  ): Promise<Product> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/products/${productId}`, {
        method: 'PATCH',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          sku: params.sku ?? '',
          name: params.name,
          variant: params.variant,
          liters: params.liters,
          buy_price: params.buyPrice,
          price: params.price,
          stock: params.stock,
          category: params.category,
        }),
      });
      if (!res.ok) throw new Error('Gagal memperbarui produk');
      return normalizeProduct(await res.json());
    }

    const list = this.readLocal<Product>(STORAGE_KEYS.PRODUCTS, []);
    const idx = list.findIndex((p) => p.id === productId);
    if (idx === -1) throw new Error('Produk tidak ditemukan');
    const existing = list[idx];
    const updated: Product = {
      ...existing,
      sku: params.sku && params.sku.trim().length > 0 ? params.sku.trim() : existing.sku,
      name: params.name,
      variant: params.variant,
      liters: params.liters,
      buy_price: params.buyPrice,
      price: params.price,
      stock: params.stock,
      category: params.category,
    };
    list[idx] = updated;
    this.writeLocal(STORAGE_KEYS.PRODUCTS, list);
    return updated;
  }

  async deleteProduct(productId: number): Promise<void> {
    if (this.isRemoteMode) {
      const res = await this.request(`/api/products/${productId}`, { method: 'DELETE' });
      if (!res.ok) throw new Error('Gagal menghapus produk');
      return;
    }
    const list = this.readLocal<Product>(STORAGE_KEYS.PRODUCTS, []);
    this.writeLocal(
      STORAGE_KEYS.PRODUCTS,
      list.filter((p) => p.id !== productId),
    );
  }

  async deleteAllProducts(): Promise<void> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/products', { method: 'DELETE' });
      if (!res.ok) throw new Error('Gagal menghapus semua produk');
      return;
    }
    this.writeLocal(STORAGE_KEYS.PRODUCTS, []);
  }

  async fetchNotifications(): Promise<AppNotification[]> {
    if (this.isRemoteMode) {
      const res = await this.request('/api/notifications');
      if (!res.ok) throw new Error('Gagal memuat notifikasi');
      const list = (await res.json()) as Partial<AppNotification>[];
      return list.map(normalizeNotification);
    }
    const list = this.readLocal<AppNotification>(STORAGE_KEYS.NOTIFICATIONS, []);
    return [...list].sort((a, b) => b.id - a.id).map(normalizeNotification);
  }

  async markAllNotificationsRead(): Promise<void> {
    if (this.isRemoteMode) {
      await this.request('/api/notifications/read-all', { method: 'PATCH' });
      return;
    }
    const list = this.readLocal<AppNotification>(STORAGE_KEYS.NOTIFICATIONS, []);
    this.writeLocal(
      STORAGE_KEYS.NOTIFICATIONS,
      list.map((n) => ({ ...n, is_read: true })),
    );
  }
}
