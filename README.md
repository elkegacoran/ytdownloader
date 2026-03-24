# YT Summarizer — Mobile App

Flutter app + FastAPI backend untuk meringkas video YouTube.

---

## Struktur Project

```
yt_summarizer_app/
│
├── backend/                  ← Python FastAPI
│   ├── app.py                ← Entry point API
│   ├── transcript.py         ← Ambil transkrip
│   ├── summarizer.py         ← Ringkas dengan AI
│   ├── config.py             ← ⭐ API key & setting
│   └── requirements.txt
│
└── flutter_app/              ← Flutter Android
    ├── pubspec.yaml
    └── lib/
        ├── main.dart         ← Entry point
        ├── models/
        │   └── summary.dart  ← Model data
        ├── services/
        │   ├── api_service.dart   ← HTTP ke backend
        │   ├── db_service.dart    ← SQLite history
        │   └── pdf_service.dart   ← Generate & share PDF
        └── screens/
            ├── home_screen.dart   ← Input URL
            ├── result_screen.dart ← Tampilkan ringkasan
            └── history_screen.dart← History tersimpan
```

---

## Setup Backend

```bash
cd backend

# Install dependencies
pip install -r requirements.txt

# Edit config.py — isi API key OpenRouter
OPENROUTER_API_KEY = "sk-or-xxxx-..."

# Jalankan server
uvicorn app:app --reload --host 0.0.0.0 --port 8000
```

Test backend berjalan:
```bash
curl http://localhost:8000/health
# → {"status":"ok"}
```

---

## Setup Flutter

```bash
cd flutter_app

# Install dependencies
flutter pub get

# Sebelum run, sesuaikan URL backend di:
# lib/services/api_service.dart
#
# Untuk emulator Android:  'http://10.0.2.2:8000'   ← sudah default
# Untuk HP fisik:          'http://IP_LAPTOP:8000'
#   Cek IP laptop: ip addr show  (Linux)
#                  ipconfig       (Windows)

# Run di emulator/device
flutter run
```

---

## Deploy Backend ke Railway (Gratis)

1. Push folder `backend/` ke GitHub
2. Buka [railway.app](https://railway.app) → New Project → Deploy from GitHub
3. Set environment variable `OPENROUTER_API_KEY` di Railway dashboard
4. Copy URL deployment (misal: `https://yt-summarizer.railway.app`)
5. Update `baseUrl` di `flutter_app/lib/services/api_service.dart`
6. Build APK: `flutter build apk --release`

---

## Build APK

```bash
cd flutter_app
flutter build apk --release
# APK ada di: build/app/outputs/flutter-apk/app-release.apk
```
