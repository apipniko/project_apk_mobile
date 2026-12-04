# RAWAN (Rekam Wajah Karyawan) — Master Blueprint & Pedoman Implementasi

Dokumen ini merupakan satu-satunya sumber kebenaran (*Single Source of Truth*) untuk implementasi aplikasi **RAWAN (Rekam Wajah Karyawan)**. Seluruh arsitektur, token desain, inventaris layar, skema database, logika bisnis, dan kontrak API wajib mengacu pada spesifikasi ini.

---

## 1. Arsitektur Sistem & Tech Stack

* **Frontend Mobile:** Flutter (Dart, Material 3 dengan custom theme override, State Management menggunakan `Provider` atau `Riverpod`, HTTP client `dio`, routing `go_router`).
* **Kamera, Biometrik & Lokasi:** `camera`, `google_mlkit_face_detection` (deteksi posisi wajah dalam bingkai oval & kualitas wajah), `tflite_flutter` (ekstraksi *face embedding* MobileFaceNet) atau endpoint verifikasi wajah di server, `geolocator` + `permission_handler` (GPS & validasi *mock location*).
* **Backend API:** Node.js + Express.js (atau NestJS) dengan TypeScript, ORM Prisma, autentikasi JWT (`access_token` + `refresh_token`), `bcrypt` untuk hashing kata sandi, dan `multer` untuk unggah lampiran izin/cuti serta foto wajah.
* **Database:** PostgreSQL (menyimpan data karyawan, embedding wajah dalam array/JSONB, log presensi, pengajuan cuti, dan konfigurasi lokasi kantor).
* **Arsitektur Role (RBAC):** Aplikasi satu pintu (*single app, multi-role*) yang mengarahkan pengguna secara otomatis setelah login berdasarkan peran akun: `KARYAWAN` (4 tab navigasi) atau `HR_ADMIN` (5 tab navigasi).

---

## 2. Design System & Visual Tokens

Seluruh konstanta visual berikut wajib didefinisikan dalam satu file tema terpusat. Dilarang menggunakan *hardcoded color* di luar token ini.

| Kategori Token | Nama Token | Nilai Referensi | Penggunaan Utama |
| :--- | :--- | :--- | :--- |
| **Warna Utama** | `primaryDark` | `#0E3A2F` | Header login, kartu hero ringkasan (Dashboard Admin, Beranda Karyawan, Riwayat, Laporan), layar kamera verifikasi wajah, tombol utama login |
| **Warna Aksi** | `primaryAction` | `#147A65` | Tombol aksi utama formulir (`Simpan perubahan`, `+ Tambah karyawan`, `Setujui`, `Kirim pengajuan`, `Ekspor laporan`, `Coba lagi`) |
| **Latar Belakang** | `bgCanvas` | `#F5F7F7` | Latar belakang utama seluruh halaman |
| **Permukaan** | `surfaceWhite` | `#FFFFFF` | Kartu konten, kolom input, bottom navigation bar, modal |
| **Garis Tepi** | `borderSubtle` | `#DCE4E2` | Border input field, divider, outline kartu dan tombol sekunder |
| **Teks Utama** | `textPrimary` | `#10201C` | Judul halaman, angka statistik, nama karyawan |
| **Teks Sekunder** | `textSecondary` | `#5B6B67` | Subjudul, label metadata, placeholder input |
| **Status Sukses** | `statusSuccess` | `#16A34A` / bg `#E7F7EE` | Badge `Tepat waktu`, `Disetujui`, `Aktif`, ikon centang presensi berhasil |
| **Status Peringatan** | `statusWarning` | `#D97706` / bg `#FEF3C7` | Badge `Terlambat`, `Menunggu`, banner peringatan tolak pengajuan & gagal verifikasi |
| **Status Bahaya** | `statusDanger` | `#DC2626` / bg `#FEE2E2` | Badge `Ditolak`, `Alpha`, tombol konfirmasi `Tolak pengajuan`, aksi keluar/hapus |
| **Info Banner** | `infoSurface` | `#EFF2FF` | Kartu `Butuh bantuan?` di halaman masuk, catatan audit, dan informasi kuota/tips |
| **Tipografi** | `fontFamily` | `Plus Jakarta Sans` / `Inter` | Label input: `11–12sp` Uppercase Bold; Heading: `20–24sp` Bold; Body: `13–14sp` Regular |
| **Radius & Spasi** | `radius` | Card `16px`, Input/Button `12px`, Chip `999px` | Padding horizontal layar konsisten `16–20px`, jarak antarkartu `12px` |

---

## 3. Inventaris Layar & State Machine Lengkap

### A. Modul Akses Bersama (1 Layar)
* **Masuk (`00 · Masuk`):**
  * Banner atas hijau gelap (`#0E3A2F`) bertuliskan `RAWAN` beserta deskripsi aplikasi ("Rekam Wajah Karyawan (RAWAN), aplikasi absensi kerja berbasis pengenalan wajah.").
  * Form `EMAIL KERJA` (ikon amplop, placeholder `nama@perusahaan.id`) dan `KATA SANDI` (ikon gembok + tombol lihat/sembunyikan sandi).
  * Checkbox `Ingat saya` dan tautan `Lupa kata sandi?`.
  * Tombol penuh `Masuk ->`.
  * Kartu info (`#EFF2FF`) `Butuh bantuan?` mengenai aktivasi akun atau reset akses oleh HR.

### B. Modul Karyawan (4 Tab Navigasi Bawah — 20 State Layar)
* **Tab 1 — Beranda & Alur Presensi:**
  * **Beranda Karyawan:** Sapaan dinamis (`Selamat pagi/siang/sore, [Nama]`), kartu hero status shift saat ini (misal `Sedang bekerja`, jam masuk, tombol pill putih `Presensi masuk` / `Presensi pulang`), banner notifikasi status, 3 kartu `Ringkasan bulan ini` (Hadir, Terlambat, Izin/Cuti), dan kartu `Jadwal hari ini` (`08:00 - 17:00` + lokasi kantor).
  * **Persiapan Presensi (Permission Gate):** Muncul otomatis jika izin kamera atau lokasi belum diberikan, berisi penjelasan akses kamera & GPS, tombol `Izinkan akses`, dan tombol sekunder kembali.
  * **Verifikasi Wajah (Masuk & Pulang):** Layar gelap `#0E3A2F` dengan preview kamera depan, panduan bingkai oval di tengah, instruksi posisi wajah, indikator deteksi wajah, dan tombol `Ambil & verifikasi wajah` (judul menyesuaikan konteks masuk atau pulang).
  * **Presensi Berhasil (Masuk & Pulang):** Ikon centang hijau besar, kartu ringkasan waktu tercatat, status kehadiran (`Tepat waktu` / `Terlambat`), lokasi GPS, durasi kerja (khusus pulang), dan tombol `Kembali ke beranda`.
  * **Verifikasi Wajah Belum Berhasil:** Tampilan error dengan ikon pemindaian gagal, badge penyebab kegagalan (wajah tidak cocok / pencahayaan rendah / di luar radius), kartu tips perbaikan, tombol `Coba lagi`, dan tombol kembali.
* **Tab 2 — Riwayat Presensi:**
  * **Riwayat Presensi (4 State Filter):** Kartu ringkasan bulanan hijau gelap (pemilih bulan, jumlah Hadir, Terlambat, Izin, total jam kerja), deretan filter chip (`Semua`, `Tepat waktu`, `Terlambat`, `Izin/Cuti`), serta daftar kartu kehadiran harian yang berubah dinamis mengikuti filter aktif.
* **Tab 3 — Pengajuan Izin & Cuti:**
  * **Form Pengajuan (Multi-State Interaktif):** Segmented control (`Buat pengajuan` | `Riwayat pengajuan`), chip kategori (`Izin`, `Sakit`, `Cuti tahunan`, `Cuti khusus`), pemilih `Tanggal mulai` & `Tanggal selesai` dengan kalkulasi otomatis jumlah hari kerja dan sisa kuota cuti, textarea `Alasan pengajuan`, area unggah `Lampiran pendukung` (PDF/JPG/PNG, wajib untuk kategori `Sakit`), serta tombol `Kirim pengajuan` yang otomatis berpindah dari *disabled* ke aktif saat seluruh input valid.
  * **Pengajuan Berhasil Dikirim:** Konfirmasi centang hijau, ringkasan jenis/tanggal/status `Menunggu persetujuan`, tombol `Lihat riwayat pengajuan` dan `Kembali ke beranda`.
  * **Riwayat Pengajuan:** Daftar seluruh pengajuan dengan badge `Menunggu`, `Disetujui`, atau `Ditolak` lengkap beserta catatan alasan penolakan dari HR.
* **Tab 4 — Profil:**
  * **Profil Karyawan:** Kartu identitas (foto/inisial, nama, jabatan, divisi, NIP, email kerja, status aktif), blok `Jadwal & lokasi kerja`, blok pengaturan akun & status pendaftaran biometrik wajah, serta tombol keluar (`Logout`).

### C. Modul HR / Admin (5 Tab Navigasi Bawah — 14 State Layar)
* **Tab 1 — Dashboard Admin:**
  * **Halo, Admin:** Kartu hero hijau gelap menampilkan total karyawan hadir hari ini (misal `138`) beserta rincian Hadir, Terlambat, Izin/Cuti, dan Belum hadir; banner ringkasan/peringatan; pratinjau kartu `Perlu persetujuan`; dan pintasan aksi cepat.
* **Tab 2 — Monitoring Presensi:**
  * **Presensi Karyawan:** Kartu rekap harian, kolom pencarian nama/NIP, filter status kehadiran, dan daftar kartu presensi karyawan beserta jam masuk–pulang serta statusnya.
  * **Detail Presensi Karyawan:** Rincian jam masuk–pulang, status verifikasi wajah, koordinat lokasi presensi, dan riwayat singkat karyawan terkait.
* **Tab 3 — Kelola Karyawan:**
  * **Daftar Karyawan & Empty State:** Tombol utama `+ Tambah karyawan`, kolom pencarian, filter status/divisi, dan daftar karyawan. Wajib memiliki *empty state* khusus (`Karyawan tidak ditemukan` + tombol `Reset filter`) saat hasil pencarian kosong.
  * **Detail Karyawan:** Profil lengkap, data kepegawaian, status registrasi wajah, jadwal & lokasi kerja, sisa kuota cuti, tombol `Edit data karyawan`, serta opsi reset kata sandi / nonaktifkan akun.
  * **Edit Data Karyawan & Tambah Karyawan:** Formulir terstruktur per bagian (Informasi Dasar, Kepegawaian, Jadwal & Lokasi Kerja, Pengaturan Aktivasi Akun) dengan validasi input dan tombol simpan/batal.
* **Tab 4 — Persetujuan Izin & Cuti:**
  * **Daftar Pengajuan Izin & Cuti (Multi-State):** Kartu ringkasan jumlah `Menunggu` dan `Selesai`, tab filter status, daftar pengajuan aktif, dan daftar riwayat persetujuan.
  * **Detail Pengajuan:** Data pemohon, jenis & rentang tanggal, alasan, pratinjau lampiran dokumen, dampak ke kuota cuti, serta bilah aksi bawah `Tolak` dan `Setujui`.
  * **Tolak Pengajuan:** Ringkasan pengajuan, kolom `Alasan penolakan` (wajib diisi), banner peringatan, tombol merah `Konfirmasi tolak pengajuan`, dan pembaruan otomatis ke riwayat persetujuan dengan menampilkan alasan penolakan.
* **Tab 5 — Laporan Kehadiran:**
  * **Laporan Kehadiran:** Filter periode bulan & divisi, kartu hero hijau gelap menampilkan persentase kehadiran (misal `93,2%`) dengan *progress bar*, 4 kartu metrik (Hadir, Terlambat, Izin/Cuti, Alpha), tabel/daftar rekap per karyawan, dan tombol `Ekspor laporan` (menghasilkan file CSV/PDF).

---

## 4. Skema Database & Aturan Logika Bisnis

### A. Tabel Inti
* `users` (`id`, `employee_code`, `full_name`, `email`, `password_hash`, `role` [`KARYAWAN` | `HR_ADMIN`], `department`, `position`, `status` [`ACTIVE` | `INACTIVE` | `INVITED`], `annual_leave_quota`, `face_embedding` JSONB, `face_enrolled_at`, `shift_id`, `office_location_id`).
* `office_locations` (`id`, `name`, `address`, `latitude`, `longitude`, `radius_meters`).
* `work_shifts` (`id`, `name`, `start_time`, `end_time`, `late_tolerance_minutes`).
* `attendances` (`id`, `user_id`, `attendance_date`, `check_in_at`, `check_out_at`, `check_in_lat`, `check_in_lng`, `check_out_lat`, `check_out_lng`, `check_in_face_score`, `check_out_face_score`, `status` [`ON_TIME` | `LATE` | `LEAVE` | `ABSENT`], `work_duration_minutes`).
* `leave_requests` (`id`, `user_id`, `category` [`IZIN` | `SAKIT` | `CUTI_TAHUNAN` | `CUTI_KHUSUS`], `start_date`, `end_date`, `total_days`, `reason`, `attachment_url`, `status` [`PENDING` | `APPROVED` | `REJECTED`], `reviewed_by`, `reviewed_at`, `rejection_reason`).

### B. Aturan Bisnis Wajib
* **Validasi Geofencing:** Backend menghitung jarak titik GPS karyawan ke titik kantor menggunakan rumus Haversine:
  $$d = 2R \arcsin\left(\sqrt{\sin^2\left(\frac{\Delta\phi}{2}\right) + \cos\phi_1\cos\phi_2\sin^2\left(\frac{\Delta\lambda}{2}\right)}\right)$$
  Jika $d > \text{radius\_meters}$ atau terdeteksi *mock location*, tolak presensi dengan kode error `OUT_OF_RADIUS` atau `MOCK_LOCATION_DETECTED`.
* **Validasi Wajah:** Bandingkan vektor *face embedding* dari kamera dengan `users.face_embedding` menggunakan *Cosine Similarity* ($\ge 0.75$). Jika gagal, kembalikan error `FACE_MISMATCH` agar frontend membuka layar `Verifikasi wajah belum berhasil`. Sediakan alur pendaftaran wajah awal di profil jika `face_embedding` masih kosong.
* **Keterlambatan & Durasi:** Jika `check_in_at` melewati `start_time + late_tolerance_minutes`, tandai status `LATE`; selain itu `ON_TIME`. Saat `check_out_at` tercatat, hitung `work_duration_minutes`.
* **Transaksi Persetujuan Cuti:** Saat HR menekan `Setujui` untuk kategori `CUTI_TAHUNAN`, kurangi `annual_leave_quota` secara atomik dalam transaksi database dan buat entri presensi berstatus `LEAVE` pada rentang tanggal terkait. Saat HR menekan `Tolak`, `rejection_reason` wajib minimal 10 karakter.

---

## 5. Kontrak REST API Utama

### A. Autentikasi
* `POST /api/auth/login`
* `POST /api/auth/refresh`
* `POST /api/auth/forgot-password`
* `GET /api/auth/me`

### B. Karyawan
* `GET /api/employee/dashboard` — Status shift hari ini, ringkasan bulan ini, dan jadwal.
* `POST /api/employee/face-enroll` — Pendaftaran embedding wajah awal.
* `POST /api/employee/attendance/check-in` — Payload: `latitude`, `longitude`, `is_mock_location`, `face_embedding` / file gambar.
* `POST /api/employee/attendance/check-out` — Payload: `latitude`, `longitude`, `is_mock_location`, `face_embedding` / file gambar.
* `GET /api/employee/attendance/history?month=YYYY-MM&status=ALL|ON_TIME|LATE|LEAVE`
* `POST /api/employee/leave-requests` — Multipart form-data (mendukung lampiran dokumen).
* `GET /api/employee/leave-requests`

### C. HR / Admin (Wajib Middleware `requireRole('HR_ADMIN')`)
* `GET /api/hr/dashboard` — Statistik harian, jumlah pending, daftar ringkas.
* `GET /api/hr/attendances?date=YYYY-MM-DD&search=&status=`
* `GET /api/hr/attendances/:id`
* `GET /api/hr/employees?search=&status=&department=`
* `GET /api/hr/employees/:id`
* `POST /api/hr/employees`
* `PUT /api/hr/employees/:id`
* `PATCH /api/hr/employees/:id/status`
* `GET /api/hr/leave-requests?status=`
* `GET /api/hr/leave-requests/:id`
* `PATCH /api/hr/leave-requests/:id/approve`
* `PATCH /api/hr/leave-requests/:id/reject`
* `GET /api/hr/reports/attendance?month=YYYY-MM&department=`
* `GET /api/hr/reports/attendance/export?format=csv|pdf`