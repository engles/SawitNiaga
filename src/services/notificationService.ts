class NotificationServiceImpl {
  private initialized = false;

  async init(): Promise<void> {
    if (this.initialized) return;
    if (typeof window !== 'undefined' && 'Notification' in window) {
      try {
        if (window.Notification.permission === 'default') {
          await window.Notification.requestPermission();
        }
      } catch {
        // Ignore browser permission prompt restriction when not triggered by user gesture
      }
    }
    this.initialized = true;
  }

  async showOrderAlert(params: { id: number; title: string; body: string }): Promise<void> {
    if (!this.initialized) {
      await this.init();
    }
    if (
      typeof window !== 'undefined' &&
      'Notification' in window &&
      window.Notification.permission === 'granted'
    ) {
      try {
        new window.Notification(params.title, {
          body: params.body,
          tag: `sawitniaga-order-${params.id}`,
        });
      } catch {
        // Ignore Web Notification restrictions inside sandboxed iframes
      }
    }
  }
}

export const NotificationService = new NotificationServiceImpl();
