# ============================================================
#  config.py — Semua setting ada di sini, gampang diubah
# ============================================================

# ── API KEY OpenRouter ──────────────────────────────────────
# Daftar gratis di: https://openrouter.ai (tidak perlu kartu kredit)
OPENROUTER_API_KEY = "sk-or-xxxx-GANTI-DENGAN-API-KEY-KAMU"

# ── Model AI ────────────────────────────────────────────────
# Cek model gratis terbaru: https://openrouter.ai/models?q=free
#
# Rekomendasi (pilih salah satu, uncomment yang mau dipakai):
#   "mistralai/mistral-small-3.1-24b-instruct:free"  ← paling direkomendasikan
#   "google/gemma-3-12b-it:free"                     ← dari Google, stabil
#   "google/gemma-3-1b-it:free"                      ← paling ringan & cepat
#   "meta-llama/llama-3.2-3b-instruct:free"          ← yang sebelumnya dipakai
AI_MODEL = "mistralai/mistral-small-3.1-24b-instruct:free"

# ── Cookies Browser untuk yt-dlp ────────────────────────────
# Untuk bypass bot detection YouTube.
# Isi nama browser (huruf kecil): "chrome", "firefox", "edge", dll
# Kosongkan ("") kalau tidak perlu:
YTDLP_COOKIES_BROWSER = "firefox"

# ── Whisper (fallback transkripsi lokal) ────────────────────
# Dipakai kalau video tidak punya subtitle YouTube
# Pilihan: "tiny", "base", "small", "medium", "large"
WHISPER_MODEL = "base"

# ── Bahasa Ringkasan ─────────────────────────────────────────
# Contoh: "Indonesian", "English", "same as the video language"
SUMMARY_LANGUAGE = "same as the video language"

# ── Panjang Ringkasan ────────────────────────────────────────
SUMMARY_MAX_WORDS = 300

# ── Retry saat kena rate limit ───────────────────────────────
# Free tier OpenRouter: 50 req/hari (gagal = tetap terhitung!)
# Jangan terlalu tinggi supaya tidak buang kuota sia-sia.
RETRY_MAX_ATTEMPTS = 2
RETRY_BASE_DELAY   = 20  # detik
