# RAWAN (Rekam Wajah Karyawan)

Monorepo aplikasi presensi berbasis pengenalan wajah.

## Struktur

- `backend/` — Node.js, Express, TypeScript, Prisma, PostgreSQL
- `mobile/` — Flutter, Dart, arsitektur feature-first
- `RAWAN_SPEC.md` — sumber kebenaran tunggal implementasi

## Pengembangan Backend

```sh
cd backend
cp .env.example .env
npm install
npx prisma generate
npm run dev
```

## Pengembangan Mobile

```sh
cd mobile
flutter pub get
flutter run --dart-define=RAWAN_API_BASE_URL=http://10.0.2.2:3000/api
```

## Referensi Flutter

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
