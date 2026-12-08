const rupiahFormatter = new Intl.NumberFormat('id-ID', {
  style: 'currency',
  currency: 'IDR',
  minimumFractionDigits: 0,
  maximumFractionDigits: 0,
});

export function formatRupiah(amount: number): string {
  return rupiahFormatter.format(amount).replace('IDR', 'Rp').replace(/\u00A0/g, ' ');
}

export function formatLiters(liters: number): string {
  if (Number.isInteger(liters)) {
    return `${liters}`;
  }
  return liters.toFixed(1).replace(/\.0$/, '');
}

export function formatTodayIso(): string {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, '0');
  const day = String(now.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}
