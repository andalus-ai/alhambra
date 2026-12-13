/// Supported app locales. Add a new entry here + a new map below to add a
/// language — no codegen, no `.arb` build step, just Dart.
enum AppLocale { en, id }

extension AppLocaleX on AppLocale {
  String get code {
    switch (this) {
      case AppLocale.en:
        return 'en';
      case AppLocale.id:
        return 'id';
    }
  }

  String get displayName {
    switch (this) {
      case AppLocale.en:
        return 'English';
      case AppLocale.id:
        return 'Bahasa Indonesia';
    }
  }
}

/// Flat key → translated string maps. Kept intentionally simple (no
/// pluralization/ICU machinery) so it's easy to scan and extend by hand.
/// Covers the highest-traffic screens (auth, settings, account hub, maps
/// search) as a representative sample — the same pattern extends to any
/// other screen by adding keys here and calling `ref.tr('your.key')`.
const Map<AppLocale, Map<String, String>> _translations = {
  AppLocale.en: {
    // Common actions
    'common.continue': 'Continue',
    'common.cancel': 'Cancel',
    'common.save': 'Save',
    'common.confirm': 'Confirm',
    'common.add': 'Add',
    'common.done': 'Done',

    // Login / Register / OTP (2.1)
    'login.welcome': 'Welcome back',
    'login.subtitle': 'Log in to book your next ride',
    'login.identifierHint': 'Email or phone number',
    'login.orContinueWith': 'or continue with',
    'login.noAccount': "Don't have an account? ",
    'login.signUp': 'Sign up',
    'register.title': "Let's get you set up",
    'register.subtitle': 'Just a few details to start booking rides',
    'register.fullName': 'Full name',
    'register.email': 'Email address',
    'register.phone': 'Phone number',
    'register.createAccount': 'Create account',
    'otp.title': 'Enter verification code',
    'otp.verify': 'Verify',
    'otp.resend': "Didn't get a code? Resend",

    // Maps & Location (2.4)
    'maps.searchHint': 'Search a place or address',
    'maps.nearbySaved': 'Nearby & saved',
    'maps.liveGps': 'Live GPS',
    'maps.paused': 'Paused',

    // Account hub
    'account.title': 'Account',
    'account.wallet': 'Wallet',
    'account.promotions': 'Promotions',
    'account.rideHistory': 'Ride history',
    'account.notifications': 'Notifications',
    'account.safetyCenter': 'Safety Center',
    'account.support': 'Help & Support',
    'account.addressBook': 'Address Book',
    'account.security': 'Account & Security',
    'account.settings': 'Settings',

    // Settings (2.21)
    'settings.title': 'Settings',
    'settings.preferences': 'Preferences',
    'settings.language': 'Language',
    'settings.theme': 'Theme',
    'settings.preferredVehicle': 'Preferred vehicle type',
    'settings.defaultPayment': 'Default payment method',
    'settings.notifications': 'Notifications',
    'settings.pushNotifications': 'Push notifications',
    'settings.promoNotifications': 'Promotional notifications',
    'settings.privacyData': 'Privacy & data',
    'settings.dataSharing': 'Data sharing',
    'settings.exportData': 'Export my data',
    'settings.connectivity': 'Connectivity',
    'settings.networkStatus': 'Network status',
    'settings.account': 'Account',
    'settings.accessibility': 'Accessibility settings',
    'settings.deleteAccount': 'Delete account',
  },
  AppLocale.id: {
    'common.continue': 'Lanjutkan',
    'common.cancel': 'Batal',
    'common.save': 'Simpan',
    'common.confirm': 'Konfirmasi',
    'common.add': 'Tambah',
    'common.done': 'Selesai',

    'login.welcome': 'Selamat datang kembali',
    'login.subtitle': 'Masuk untuk memesan perjalanan Anda',
    'login.identifierHint': 'Email atau nomor telepon',
    'login.orContinueWith': 'atau lanjutkan dengan',
    'login.noAccount': 'Belum punya akun? ',
    'login.signUp': 'Daftar',
    'register.title': 'Mari siapkan akun Anda',
    'register.subtitle': 'Beberapa detail untuk mulai memesan perjalanan',
    'register.fullName': 'Nama lengkap',
    'register.email': 'Alamat email',
    'register.phone': 'Nomor telepon',
    'register.createAccount': 'Buat akun',
    'otp.title': 'Masukkan kode verifikasi',
    'otp.verify': 'Verifikasi',
    'otp.resend': 'Tidak menerima kode? Kirim ulang',

    'maps.searchHint': 'Cari tempat atau alamat',
    'maps.nearbySaved': 'Terdekat & tersimpan',
    'maps.liveGps': 'GPS Langsung',
    'maps.paused': 'Dijeda',

    'account.title': 'Akun',
    'account.wallet': 'Dompet',
    'account.promotions': 'Promosi',
    'account.rideHistory': 'Riwayat perjalanan',
    'account.notifications': 'Notifikasi',
    'account.safetyCenter': 'Pusat Keamanan',
    'account.support': 'Bantuan & Dukungan',
    'account.addressBook': 'Buku Alamat',
    'account.security': 'Akun & Keamanan',
    'account.settings': 'Pengaturan',

    'settings.title': 'Pengaturan',
    'settings.preferences': 'Preferensi',
    'settings.language': 'Bahasa',
    'settings.theme': 'Tema',
    'settings.preferredVehicle': 'Jenis kendaraan favorit',
    'settings.defaultPayment': 'Metode pembayaran utama',
    'settings.notifications': 'Notifikasi',
    'settings.pushNotifications': 'Notifikasi push',
    'settings.promoNotifications': 'Notifikasi promosi',
    'settings.privacyData': 'Privasi & data',
    'settings.dataSharing': 'Berbagi data',
    'settings.exportData': 'Ekspor data saya',
    'settings.connectivity': 'Konektivitas',
    'settings.networkStatus': 'Status jaringan',
    'settings.account': 'Akun',
    'settings.accessibility': 'Pengaturan aksesibilitas',
    'settings.deleteAccount': 'Hapus akun',
  },
};

/// Looks up [key] for [locale], falling back to English then to the raw key
/// itself so a missing translation never crashes the UI — it just shows in
/// English or shows the key, which is easy to spot and fix.
String translate(AppLocale locale, String key) {
  return _translations[locale]?[key] ?? _translations[AppLocale.en]?[key] ?? key;
}
