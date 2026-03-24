# ============================================================
#  summarizer.py — Ringkas teks menggunakan OpenRouter API
#
#  Free tier OpenRouter: 50 req/hari (gagal tetap terhitung!)
#  Strategi: usahakan 1 request per run.
# ============================================================

import time
import requests

from config import (
    OPENROUTER_API_KEY,
    AI_MODEL,
    SUMMARY_MAX_WORDS,
    RETRY_MAX_ATTEMPTS,
    RETRY_BASE_DELAY,
)

API_URL = "https://openrouter.ai/api/v1/chat/completions"

HEADERS = {
    "Authorization": f"Bearer {OPENROUTER_API_KEY}",
    "Content-Type": "application/json",
    "HTTP-Referer": "https://github.com/yt-summarizer",
}

SAFE_CHAR_LIMIT = 80_000


# ── Helper: Request ke OpenRouter ─────────────────────────────

def _call_api(prompt: str) -> str | None:
    for attempt in range(1, RETRY_MAX_ATTEMPTS + 1):
        try:
            response = requests.post(
                API_URL,
                headers=HEADERS,
                json={
                    "model": AI_MODEL,
                    "messages": [{"role": "user", "content": prompt}],
                    "max_tokens": 1024,
                },
                timeout=90,
            )
            response.raise_for_status()
            return response.json()["choices"][0]["message"]["content"].strip()

        except requests.exceptions.HTTPError as e:
            status = e.response.status_code
            if status == 429:
                if attempt < RETRY_MAX_ATTEMPTS:
                    wait = RETRY_BASE_DELAY * (2 ** (attempt - 1))
                    print(f"  ⏳  Rate limit, tunggu {wait}s...")
                    time.sleep(wait)
                    continue
                print(f"  ❌  Rate limit setelah {RETRY_MAX_ATTEMPTS}x retry.")
            elif status == 401:
                print("  ❌  API Key tidak valid.")
            else:
                print(f"  ❌  HTTP {status}: {e.response.text[:200]}")
            return None

        except requests.exceptions.ConnectionError:
            print("  ❌  Tidak bisa koneksi ke OpenRouter.")
            return None

        except requests.exceptions.Timeout:
            if attempt < RETRY_MAX_ATTEMPTS:
                time.sleep(5)
                continue
            return None

        except Exception as e:
            print(f"  ❌  Error: {e}")
            return None

    return None


# ── Prompt Templates ───────────────────────────────────────────

def _prompt_full(transcript: str, language: str) -> str:
    return f"""You are an assistant that summarizes YouTube video transcripts.

Transcript:
---
{transcript}
---

Create a summary that:
- Covers all main points
- MUST be written in: {language}
- Clear and easy to understand
- Maximum {SUMMARY_MAX_WORDS} words

Summary:"""


def _prompt_chunk(chunk: str, part: int, total: int, language: str) -> str:
    return f"""Summarize part {part}/{total} of this YouTube transcript.

Transcript:
---
{chunk}
---

Key points only, concise. Written in: {language}
"""


def _prompt_merge(partial_summaries: list[str], language: str) -> str:
    combined = "\n\n".join(
        f"[Part {i+1}]\n{s}" for i, s in enumerate(partial_summaries)
    )
    return f"""Merge these partial summaries into one cohesive final summary.

{combined}

Requirements:
- Written in: {language}
- Maximum {SUMMARY_MAX_WORDS} words
- No repetition, reads as one piece

Final summary:"""


# ── Fungsi Utama ───────────────────────────────────────────────

def summarize(transcript: str, language: str = "same as the video language") -> str | None:
    """
    Ringkas transkrip dalam bahasa yang diminta.

    language: string bahasa, misal "Indonesian", "English", "same as the video language"
    """
    char_count = len(transcript)

    if char_count <= SAFE_CHAR_LIMIT:
        return _call_api(_prompt_full(transcript, language))

    # Transkrip panjang: potong & gabung
    words = transcript.split()
    chunks, current, current_len = [], [], 0
    for word in words:
        current.append(word)
        current_len += len(word) + 1
        if current_len >= SAFE_CHAR_LIMIT:
            chunks.append(" ".join(current))
            current, current_len = [], 0
    if current:
        chunks.append(" ".join(current))

    partial_summaries = []
    for i, chunk in enumerate(chunks, 1):
        result = _call_api(_prompt_chunk(chunk, i, len(chunks), language))
        if result is None:
            return None
        partial_summaries.append(result)
        if i < len(chunks):
            time.sleep(3)

    return _call_api(_prompt_merge(partial_summaries, language))
