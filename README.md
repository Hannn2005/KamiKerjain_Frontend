# KamiKerjain

### Anggota Kelompok
1. Farhan Ananda Muchti Harahap (241401062)
2. Muaz Alfattah Fadhani (241401053)
3. Marcello Frans Mardohae Pakpahani (241401104)

---

Aplikasi mobile marketplace jasa berbasis Flutter yang menghubungkan **Customer**, **Penyedia Jasa**, dan **Admin** dalam satu platform pemesanan layanan.

Aplikasi mobile marketplace jasa berbasis Flutter yang menghubungkan **Customer**, **Penyedia Jasa**, dan **Admin** dalam satu platform pemesanan layanan.

## Fitur Utama

- **Customer**
  - Pencarian dan filter layanan berdasarkan kategori (`Tugas & Akademik`, `Desain & Multimedia`, `Teknologi & IT`, `Penulisan & Konten`, `Jasa Rumah Tangga`, `Les & Bimbingan`, `Lainnya`).
  - Pemesanan jasa beserta opsi layanan tambahan (*add-on*), ringkasan pembayaran, dan pelacakan status pesanan.
  - Pemberian rating dan ulasan setelah pesanan selesai.
  - Chat langsung dengan penyedia jasa, notifikasi aktivitas, serta asisten AI (`KamiKerjain AI Assistant`).
- **Penyedia Jasa**
  - Pendaftaran mitra dengan unggah berkas CV/portofolio dan proses verifikasi admin.
  - Manajemen layanan jasa, skema tarif, dan opsi tambahan.
  - Pengelolaan pesanan masuk dan pembaruan status pengerjaan.
- **Admin**
  - Verifikasi pengajuan mitra baru (tinjau CV/portofolio, setujui, atau tolak dengan alasan).
  - Pemantauan daftar mitra aktif dan pengelolaan akun pengguna.

## Struktur Direktori (`lib/`)

- `lib/models/` — Model data (`UserModel`, `JasaModel`, `BookingModel`, `ChatRoom`, `NotificationModel`, `AiChatRecord`).
- `lib/services/` — HTTP client dan layanan API (`ApiClient`, `AuthService`, `JasaService`, `BookingService`, `ChatService`, `NotificationService`, `GeminiService`).
- `lib/screens/` — Halaman UI untuk Customer, Penyedia Jasa (`screens/penyedia/`), dan Admin (`screens/admin/`).
- `lib/utils/` — Konfigurasi API (`api_config.dart`), palet warna (`colors.dart`), konstanta (`constants.dart`), helper format (`helpers.dart`), dan routing (`routes.dart`).
- `lib/widgets/` — Komponen UI yang digunakan ulang (`BottomNavbar`, `AuthFooter`, `CustomTextField`, `JasaImage`, `AiFloatingButton`).

## Menjalankan Aplikasi

1. Pastikan dependensi terpasang:

   ```bash
   flutter pub get
   ```

2. Jalankan aplikasi (default mengarah ke `http://localhost:3000/api`, atau sesuaikan `API_BASE_URL` saat run):

   ```bash
   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/api
   ```

3. Jalankan pengujian:

   ```bash
   flutter test
   ```
