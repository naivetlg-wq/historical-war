#!/usr/bin/env python3
"""Asker seslerini üretir (doğal insan sesi, robotik değil).
 - GEMINI_API_KEY varsa: Gemini TTS (en iyisi, bağıran komutan sesi).
 - Yoksa: Microsoft Edge sinir ağı sesleri (edge-tts, anahtarsız, doğal).
Sadece eksik dosyaları üretir (FORCE_GEMINI=1 ile Edge seslerinin yerine Gemini yazılır).
Satırlar: tools/voice_lines.json
Çıktı: assets/audio/v_<ses_seti>_<anahtar>.wav (44.1 kHz mono)
"""
import base64, json, os, sys, time, wave, urllib.request, urllib.error
import numpy as np

OUT = sys.argv[1] if len(sys.argv) > 1 else "assets/audio"
KEY = os.environ.get("GEMINI_API_KEY", "").strip()
MODELS = [m for m in os.environ.get("GEMINI_TTS_MODELS", "").split(",") if m] or [
    "gemini-2.5-pro-preview-tts", "gemini-2.5-flash-preview-tts"]
VOICE = os.environ.get("GEMINI_VOICE", "Algenib")
LIMIT = int(os.environ.get("VOICE_LIMIT", "200"))


def tts(text, lang, model):
    prompt = ("You are a battlefield commander in a historical war. Shout this line in %s, "
              "loud, rough and full of energy, like a real soldier rallying his troops in battle "
              "(natural human voice, no narration, say only the line): %s" % (lang, text))
    body = {
        "contents": [{"parts": [{"text": prompt}]}],
        "generationConfig": {
            "responseModalities": ["AUDIO"],
            "speechConfig": {"voiceConfig": {"prebuiltVoiceConfig": {"voiceName": VOICE}}},
        },
    }
    url = "https://generativelanguage.googleapis.com/v1beta/models/%s:generateContent" % model
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={
        "Content-Type": "application/json", "x-goog-api-key": KEY})
    with urllib.request.urlopen(req, timeout=120) as r:
        data = json.loads(r.read())
    part = data["candidates"][0]["content"]["parts"][0]["inlineData"]
    mime = part.get("mimeType", "")
    rate = 24000
    if "rate=" in mime:
        rate = int(mime.split("rate=")[1].split(";")[0])
    pcm = np.frombuffer(base64.b64decode(part["data"]), dtype=np.int16).astype(np.float64) / 32768
    return pcm, rate


def finish(pcm, rate, path):
    # Sessiz baş/son kırpılır, 44.1 kHz'e çevrilir, ses seviyesi eşitlenir
    thr = 0.02
    idx = np.where(np.abs(pcm) > thr)[0]
    if len(idx):
        pcm = pcm[max(0, idx[0] - int(rate * 0.03)): min(len(pcm), idx[-1] + int(rate * 0.15))]
    n = int(len(pcm) * 44100 / rate)
    x = np.interp(np.linspace(0, len(pcm) - 1, n), np.arange(len(pcm)), pcm)
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.92
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(44100)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


EDGE_VOICES = {
    "Turkish": "tr-TR-AhmetNeural",
    "Arabic": "ar-SA-HamedNeural",
    "French": "fr-FR-HenriNeural",
    "English": "en-GB-RyanNeural",
    "Latin (Classical Latin pronunciation)": "it-IT-DiegoNeural",
    "Italian": "it-IT-DiegoNeural",
    "German": "de-DE-ConradNeural",
}


def edge(text, lang, path):
    """edge-tts ile üret, savaş alanı için işle (hafif sertlik + açık hava yankısı)."""
    import asyncio, subprocess, tempfile
    import edge_tts
    voice = EDGE_VOICES.get(lang, "en-GB-RyanNeural")
    tmp = tempfile.mktemp(suffix=".mp3")
    comm = edge_tts.Communicate(text, voice, rate="+8%", pitch="-4Hz", volume="+20%")
    asyncio.run(comm.save(tmp))
    raw = tmp + ".wav"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ac", "1", "-ar", "24000", raw], check=True)
    with wave.open(raw) as w:
        pcm = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768
    # Bağırış hissi: hafif doygunluk + kısa açık hava yankısı
    x = np.tanh(pcm * 2.2) / np.tanh(2.2)
    ir = np.zeros(int(24000 * 0.5))
    for d, g in ((0.045, 0.22), (0.11, 0.14), (0.19, 0.09), (0.31, 0.05)):
        ir[int(24000 * d)] = g
    ir[0] = 1.0
    x = np.convolve(x, ir)[: len(x) + int(24000 * 0.35)]
    finish(x, 24000, path)


def main():
    lines = json.load(open(os.path.join(os.path.dirname(__file__), "voice_lines.json"), encoding="utf-8"))
    force = os.environ.get("FORCE_GEMINI", "") == "1" and KEY
    missing = [l for l in lines if force or not os.path.exists(os.path.join(OUT, l["file"] + ".wav"))]
    print("Eksik ses: %d / %d" % (len(missing), len(lines)))
    if not missing:
        return 0
    if not KEY:
        print("Gemini anahtarı yok: Microsoft Edge doğal sesleriyle üretiliyor.")
        made = 0
        for l in missing:
            for attempt in range(3):
                try:
                    edge(l["text"], l["lang"], os.path.join(OUT, l["file"] + ".wav"))
                    made += 1
                    print("  +", l["file"])
                    break
                except Exception as e:
                    print("::warning::%s: %s" % (l["file"], e))
                    time.sleep(3)
        print("Üretilen: %d" % made)
        return 0
    made = 0
    model_i = 0
    for l in missing[:LIMIT]:
        for attempt in range(6):
            try:
                pcm, rate = tts(l["text"], l["lang"], MODELS[model_i])
                finish(pcm, rate, os.path.join(OUT, l["file"] + ".wav"))
                made += 1
                print("  +", l["file"])
                break
            except urllib.error.HTTPError as e:
                msg = e.read().decode(errors="ignore")[:300]
                if e.code == 429:
                    wait = 20 * (attempt + 1)
                    print("  hız sınırı, %d sn bekleniyor" % wait)
                    time.sleep(wait)
                    continue
                if e.code in (400, 404) and model_i < len(MODELS) - 1:
                    model_i += 1
                    print("  model değişiyor ->", MODELS[model_i], msg)
                    continue
                print("::warning::%s: HTTP %d %s" % (l["file"], e.code, msg))
                break
            except Exception as e:
                print("::warning::%s: %s" % (l["file"], e))
                time.sleep(5)
        time.sleep(6.5)
    print("Üretilen: %d" % made)
    return 0


if __name__ == "__main__":
    sys.exit(main())
