# ============================================================
#  cache.py — Cache ringkasan berdasarkan video ID + bahasa
#
#  Disimpan sebagai JSON di disk supaya tetap ada walau
#  server restart. Cache key = video_id + language.
#
#  Struktur file cache.json:
#  {
#    "dQw4w9WgXcQ:Indonesian": { "summary": "...", "source": "...", ... },
#    "dQw4w9WgXcQ:English":    { "summary": "...", "source": "...", ... }
#  }
# ============================================================

import json
import re
import os
from datetime import datetime
from pathlib import Path

CACHE_FILE = Path("cache.json")


def _load() -> dict:
    """Baca cache dari disk. Return dict kosong kalau belum ada."""
    if CACHE_FILE.exists():
        try:
            return json.loads(CACHE_FILE.read_text(encoding="utf-8"))
        except Exception:
            return {}
    return {}


def _save(data: dict):
    """Tulis cache ke disk."""
    CACHE_FILE.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def _extract_video_id(url: str) -> str | None:
    """Ekstrak video ID dari URL YouTube."""
    match = re.search(r"(?:v=|youtu\.be/)([\w\-]+)", url)
    return match.group(1) if match else None


def _make_key(url: str, language: str) -> str | None:
    """Buat cache key dari video ID + bahasa."""
    video_id = _extract_video_id(url)
    if not video_id:
        return None
    return f"{video_id}:{language.lower()}"


# ── Public API ─────────────────────────────────────────────────

def get(url: str, language: str) -> dict | None:
    """
    Ambil hasil dari cache.
    Return dict berisi summary, source, dll — atau None kalau tidak ada.
    """
    key = _make_key(url, language)
    if not key:
        return None
    return _load().get(key)


def set(url: str, language: str, data: dict):
    """
    Simpan hasil ke cache.
    data harus berisi: summary, source, word_count, transcript_word_count
    """
    key = _make_key(url, language)
    if not key:
        return
    cache = _load()
    cache[key] = {**data, "cached_at": datetime.now().isoformat()}
    _save(cache)


def delete(url: str, language: str):
    """Hapus satu entry dari cache."""
    key = _make_key(url, language)
    if not key:
        return
    cache = _load()
    cache.pop(key, None)
    _save(cache)


def clear():
    """Hapus seluruh cache."""
    if CACHE_FILE.exists():
        CACHE_FILE.unlink()


def stats() -> dict:
    """Info jumlah entry cache dan ukuran file."""
    cache = _load()
    size_kb = round(CACHE_FILE.stat().st_size / 1024, 1) if CACHE_FILE.exists() else 0
    return {"total_entries": len(cache), "file_size_kb": size_kb}
