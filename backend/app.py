# ============================================================
#  app.py — FastAPI Backend untuk YouTube Summarizer
#
#  Cara run lokal:
#    uvicorn app:app --reload --host 0.0.0.0 --port 8000
#
#  Endpoints:
#    POST /summarize       → proses URL YouTube, return ringkasan
#    GET  /health          → cek server hidup
#    GET  /languages       → daftar bahasa yang didukung
#    GET  /cache/stats     → info cache
#    DELETE /cache         → hapus seluruh cache
# ============================================================

from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from typing import Literal
import re

from transcript import get_transcript
from summarizer import summarize
import cache as cache_module

app = FastAPI(title="YouTube Summarizer API", version="2.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


# ── Bahasa yang didukung ────────────────────────────────────────

SUPPORTED_LANGUAGES = {
    "auto":       "Same as video language",
    "Indonesian": "Indonesian (Bahasa Indonesia)",
    "English":    "English",
    "Japanese":   "Japanese (日本語)",
    "Korean":     "Korean (한국어)",
    "Spanish":    "Spanish (Español)",
    "French":     "French (Français)",
    "Arabic":     "Arabic (العربية)",
}


# ── Models ─────────────────────────────────────────────────────

class SummarizeRequest(BaseModel):
    url: str
    language: str = "auto"   # default: ikuti bahasa video
    force_refresh: bool = False  # True = abaikan cache, proses ulang

class SummarizeResponse(BaseModel):
    summary: str
    word_count: int
    transcript_word_count: int
    source: str        # "subtitle" atau "whisper"
    language: str      # bahasa yang dipakai
    from_cache: bool   # True kalau hasil dari cache


# ── Helper ─────────────────────────────────────────────────────

def is_valid_youtube_url(url: str) -> bool:
    pattern = r"(https?://)?(www\.)?(youtube\.com/watch\?v=|youtu\.be/)[\w\-]+"
    return bool(re.match(pattern, url.strip()))


# ── Endpoints ──────────────────────────────────────────────────

@app.get("/health")
def health_check():
    """Cek apakah server berjalan."""
    return {"status": "ok", "version": "2.0.0"}


@app.get("/languages")
def get_languages():
    """Daftar bahasa output yang didukung."""
    return {
        "languages": [
            {"code": code, "label": label}
            for code, label in SUPPORTED_LANGUAGES.items()
        ]
    }


@app.get("/cache/stats")
def get_cache_stats():
    """Info jumlah entry cache."""
    return cache_module.stats()


@app.delete("/cache")
def clear_cache():
    """Hapus seluruh cache."""
    cache_module.clear()
    return {"message": "Cache berhasil dihapus"}


@app.post("/summarize", response_model=SummarizeResponse)
async def summarize_video(request: SummarizeRequest):
    """
    Terima URL YouTube + bahasa, return ringkasan.

    Flow:
      1. Validasi URL & bahasa
      2. Cek cache — kalau ada & force_refresh=False, langsung return
      3. Ambil transkrip (subtitle → Whisper)
      4. Ringkas dengan AI dalam bahasa yang diminta
      5. Simpan ke cache
      6. Return hasil
    """
    url = request.url.strip()
    language = request.language.strip()

    # Validasi URL
    if not is_valid_youtube_url(url):
        raise HTTPException(status_code=400, detail="URL YouTube tidak valid")

    # Validasi bahasa
    if language not in SUPPORTED_LANGUAGES:
        raise HTTPException(
            status_code=400,
            detail=f"Bahasa '{language}' tidak didukung. Pilih dari: {list(SUPPORTED_LANGUAGES.keys())}"
        )

    # Cek cache dulu (kalau tidak force refresh)
    if not request.force_refresh:
        cached = cache_module.get(url, language)
        if cached:
            return SummarizeResponse(
                summary=cached["summary"],
                word_count=cached["word_count"],
                transcript_word_count=cached["transcript_word_count"],
                source=cached["source"],
                language=language,
                from_cache=True,
            )

    # Ambil transkrip
    result = get_transcript(url)
    if result is None:
        raise HTTPException(
            status_code=422,
            detail="Gagal mendapatkan transkrip. Video mungkin privat atau tidak ada audio."
        )

    transcript, source = result

    if len(transcript.strip()) < 50:
        raise HTTPException(status_code=422, detail="Transkrip terlalu pendek untuk diringkas.")

    # Tentukan bahasa untuk prompt
    summary_language = "same as the video language" if language == "auto" else language

    # Ringkas
    summary = summarize(transcript, language=summary_language)
    if summary is None:
        raise HTTPException(
            status_code=503,
            detail="Gagal meringkas. Cek API key OpenRouter di config.py."
        )

    # Simpan ke cache
    result_data = {
        "summary": summary,
        "word_count": len(summary.split()),
        "transcript_word_count": len(transcript.split()),
        "source": source,
    }
    cache_module.set(url, language, result_data)

    return SummarizeResponse(
        **result_data,
        language=language,
        from_cache=False,
    )
