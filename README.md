# RAWAN — Rekam Wajah Karyawan

Aplikasi absensi berbasis pengenalan wajah untuk karyawan dan HR/Admin.

## Struktur

- `backend/` — Express, TypeScript, Prisma, PostgreSQL
- `mobile/` — Flutter, Provider, Dio
- `RAWAN_SPEC.md` — spesifikasi UI, API, dan aturan bisnis

## Prasyarat

- Node.js 20+
- Flutter SDK
- Proyek Supabase untuk database PostgreSQL
- Android emulator atau perangkat Android

## Setup untuk setiap developer

Untuk demo tim, gunakan database Supabase development yang terpisah dari branch
`main` production. Setiap developer menjalankan backend di komputernya sendiri
dan mengatur file `backend/.env` secara lokal. Jangan commit atau membagikan file
`.env`; gunakan connection string **Session pooler** dari Supabase.

Dari root repository, salin template:

```powershell
Copy-Item backend\.env.example backend\.env
```

Isi `DATABASE_URL` dan `DIRECT_URL` dengan URI Session pooler. Buat nilai
`JWT_ACCESS_SECRET` dan `JWT_REFRESH_SECRET` yang berbeda dan acak, misalnya
jalankan perintah berikut dua kali:

```powershell
node -e "console.log(require('node:crypto').randomBytes(32).toString('hex'))"
```

Jalankan backend dari terminal pertama:

```powershell
cd backend
npm install
npm run prisma:generate
npm run prisma:deploy
npm run dev
```

API berjalan di `http://localhost:3000/api`. Health check:
`http://localhost:3000/api/health`.

Jangan jalankan `npm run prisma:seed` pada database production atau database
development bersama yang sudah berisi data. Seed menghapus data terkait sebelum
membuat akun demo. Gunakan hanya pada database kosong yang khusus untuk demo.

HR dapat mengelola lokasi kantor dari tab **Lokasi**: menambah lokasi, menentukan
titik pada peta OpenStreetMap, mengatur radius presensi, dan menetapkan karyawan
yang sudah ada. Setiap karyawan hanya dapat terhubung ke satu lokasi; menetapkan
karyawan ke lokasi lain akan memindahkannya dari lokasi sebelumnya. Peta
memerlukan koneksi internet.

## Jalankan di web

Buka terminal kedua dari folder `mobile`:

```powershell
cd mobile
flutter pub get
flutter run -d chrome --dart-define=RAWAN_API_BASE_URL=http://192.168.101.2:3000/api
```

Web dan backend harus berjalan di komputer yang sama, kecuali backend sudah
di-host pada alamat yang dapat dijangkau.

## Jalankan di Android

### Emulator

```powershell
cd mobile
flutter pub get
flutter run --dart-define=RAWAN_API_BASE_URL=http://10.0.2.2:3000/api
```

### HP fisik pada Wi-Fi yang sama

1. Sambungkan HP dan komputer yang menjalankan backend ke Wi-Fi yang sama.
2. Jalankan `ipconfig` di komputer dan cari IPv4 address, misalnya
   `192.168.1.15`.
3. Pastikan Windows Firewall mengizinkan Node.js pada jaringan privat, lalu
   buka `http://192.168.1.15:3000/api/health` dari browser HP.
4. Jalankan aplikasi atau buat APK dengan IP komputer tersebut:

```powershell
cd mobile
flutter run --dart-define=RAWAN_API_BASE_URL=http://192.168.1.15:3000/api
flutter build apk --debug --dart-define=RAWAN_API_BASE_URL=http://192.168.1.15:3000/api
```

APK demo hasil build ada di `mobile/build/app/outputs/flutter-apk/app-debug.apk`.
Salin APK ke HP dan izinkan instalasi dari sumber tersebut jika diminta Android.
Setiap developer perlu memakai IP komputernya sendiri. Backend di komputer itu
harus tetap berjalan dan HP harus berada di Wi-Fi yang sama. Untuk akses dari
jaringan berbeda, host backend dengan HTTPS lalu build ulang APK dengan URL
publiknya.

## Akun Demo

Akun berikut tersedia hanya jika seed sudah dijalankan pada database demo:

- HR/Admin: `admin@perusahaan.id` / `Admin123!`
- Karyawan: `bintang@perusahaan.id` / `Karyawan123!`
- Karyawan lain: `alya@perusahaan.id`, `rizky@perusahaan.id`, `citra@perusahaan.id`, atau `daffa@perusahaan.id` dengan sandi `Karyawan123!`

## Verifikasi

```powershell
cd backend
npm run build

cd ../mobile
flutter analyze
flutter test
```

# Run web
cd mobile
flutter run -d web-server --web-hostname 0.0.0.0 --web-port 8080 --dart-define=RAWAN_API_BASE_URL=http://192.168.101.2:3000/api

# backend
cd backend
npm run dev