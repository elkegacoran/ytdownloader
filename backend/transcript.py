# ============================================================
#  transcript.py — Ambil teks dari video YouTube
#
#  Return: tuple (transcript_text, source) atau None
#    source = "subtitle" kalau dari YouTube subtitle
#    source = "whisper"  kalau dari audio + Whisper
# ============================================================

import re
import os
import shutil
import tempfile
import subprocess
from pathlib import Path

from config import WHISPER_MODEL, YTDLP_COOKIES_BROWSER


def extract_video_id(url: str) -> str | None:
    match = re.search(r"(?:v=|youtu\.be/)([\w\-]+)", url)
    return match.group(1) if match else None


# ── Metode 1: Subtitle YouTube ─────────────────────────────────

def get_subtitle(url: str) -> str | None:
    try:
        from youtube_transcript_api import YouTubeTranscriptApi
    except ImportError:
        return None

    video_id = extract_video_id(url)
    if not video_id:
        return None

    try:
        transcript_list = YouTubeTranscriptApi.list_transcripts(video_id)
        for lang in ["id", "en"]:
            try:
                t = transcript_list.find_transcript([lang])
                data = t.fetch()
                return " ".join(chunk["text"] for chunk in data)
            except Exception:
                pass
        t = next(iter(transcript_list))
        data = t.fetch()
        return " ".join(chunk["text"] for chunk in data)
    except Exception:
        return None


# ── Metode 2: Download Audio + Whisper ────────────────────────

def _build_ytdlp_cmd(url: str, output_template: str) -> list[str]:
    cmd = [
        "yt-dlp",
        "--extract-audio",
        "--audio-format", "mp3",
        "--audio-quality", "5",
        "-f", "bestaudio/best",
        "--js-runtimes", "node:/usr/bin/node",
        "--remote-components", "ejs:github",
        "--output", output_template,
        "--no-playlist",
        "--quiet",
        "--no-warnings",
    ]
    if YTDLP_COOKIES_BROWSER:
        cmd += ["--cookies-from-browser", YTDLP_COOKIES_BROWSER]
    cmd.append(url)
    return cmd


def _download_audio(url: str, output_dir: str) -> str | None:
    if not shutil.which("yt-dlp"):
        return None

    output_template = os.path.join(output_dir, "audio.%(ext)s")
    cmd = _build_ytdlp_cmd(url, output_template)
    result = subprocess.run(cmd, capture_output=True, text=True)

    if result.returncode != 0:
        return None

    for f in Path(output_dir).glob("audio.*"):
        return str(f)
    return None


def _transcribe_audio(audio_path: str) -> str | None:
    try:
        import whisper
    except ImportError:
        return None

    import warnings
    model = whisper.load_model(WHISPER_MODEL)
    with warnings.catch_warnings():
        warnings.filterwarnings("ignore", message="FP16 is not supported on CPU")
        result = model.transcribe(audio_path)
    return result["text"]


# ── Fungsi Utama ───────────────────────────────────────────────

def get_transcript(url: str) -> tuple[str, str] | None:
    """
    Return (transcript_text, source) atau None kalau gagal.
    source: "subtitle" atau "whisper"
    """
    # Coba subtitle dulu
    transcript = get_subtitle(url)
    if transcript and len(transcript.strip()) > 50:
        return (transcript, "subtitle")

    # Fallback: download audio + Whisper
    with tempfile.TemporaryDirectory() as tmpdir:
        audio_path = _download_audio(url, tmpdir)
        if not audio_path:
            return None
        transcript = _transcribe_audio(audio_path)
        if transcript and len(transcript.strip()) > 50:
            return (transcript, "whisper")

    return None
