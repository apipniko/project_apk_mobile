# RAWAN — Rekam Wajah Karyawan

Aplikasi absensi berbasis pengenalan wajah untuk karyawan dan HR/Admin.

## Struktur

- `backend/` — Express, TypeScript, Prisma, PostgreSQL
- `mobile/` — Flutter, Provider, Dio
- `RAWAN_SPEC.md` — spesifikasi UI, API, dan aturan bisnis

## Prasyarat

- Node.js 20+
- PostgreSQL
- Flutter SDK
- Android emulator atau perangkat Android pada jaringan yang sama

## Database

Konfigurasi database berada di `backend/.env`.

```powershell
cd backend
npm install
npx prisma generate
npx prisma migrate dev
npm run prisma:seed
```

## Jalankan Backend

```powershell
cd backend
npm run dev
```

API tersedia di `http://localhost:3000/api` dengan health check `http://localhost:3000/api/health`.

## Jalankan Flutter

```powershell
cd mobile
flutter pub get

# Android emulator
flutter run --dart-define=RAWAN_API_BASE_URL=http://10.0.2.2:3000/api

# Perangkat Android fisik
flutter run --dart-define=RAWAN_API_BASE_URL=http://192.168.18.10:3000/api

# Chrome
flutter run -d chrome
```

Ganti alamat LAN dengan IPv4 komputer yang menjalankan backend.

## Akun Demo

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
