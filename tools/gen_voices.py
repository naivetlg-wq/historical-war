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


# Her dil için birkaç farklı erkek ses: her asker başka biri gibi duyulur.
EDGE_VOICES = {
    "Turkish": ["tr-TR-AhmetNeural"],
    "Arabic": ["ar-SA-HamedNeural", "ar-EG-ShakirNeural", "ar-JO-TaimNeural"],
    "French": ["fr-FR-HenriNeural", "fr-FR-RemyMultilingualNeural", "fr-BE-GerardNeural"],
    "English": ["en-GB-RyanNeural", "en-GB-ThomasNeural", "en-GB-OliverNeural"],
    "Latin (Classical Latin pronunciation)": ["it-IT-DiegoNeural", "it-IT-GiuseppeMultilingualNeural"],
    "Italian": ["it-IT-DiegoNeural", "it-IT-GiuseppeMultilingualNeural", "it-IT-BenignoNeural"],
    "German": ["de-DE-ConradNeural", "de-DE-KillianNeural", "de-AT-JonasNeural"],
}


def _lowpass_hp(x, rate):
    """Basit filtre: 90 Hz altını (uğultu) kes."""
    from scipy import signal
    b, a = signal.butter(2, 90 / (rate / 2), "high")
    return signal.lfilter(b, a, x)


def edge(text, lang, path, idx=0):
    """edge-tts ile üretir. Ses bozulmasın diye sertleştirme YOK; sadece temizleme,
    seviye eşitleme ve çok hafif açık hava yankısı."""
    import asyncio, subprocess, tempfile
    import edge_tts
    voices = EDGE_VOICES.get(lang, ["en-GB-RyanNeural"])
    last = None
    for k in range(len(voices)):
        voice = voices[(idx + k) % len(voices)]
        tmp = tempfile.mktemp(suffix=".mp3")
        try:
            comm = edge_tts.Communicate(text, voice, rate="+5%", volume="+10%")
            asyncio.run(comm.save(tmp))
            break
        except Exception as e:  # bu ses yoksa sıradakini dene
            last = e
            tmp = None
    if tmp is None:
        raise last
    rate = 24000
    raw = tmp + ".wav"
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-ac", "1", "-ar", str(rate), raw], check=True)
    with wave.open(raw) as w:
        pcm = np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.float64) / 32768
    x = _lowpass_hp(pcm, rate)
    # Yumuşak sıkıştırma (bağırış gibi dolu ama bozulmadan)
    env = np.sqrt(np.convolve(x ** 2, np.ones(480) / 480, "same")) + 1e-4
    gain = np.clip((env / env.max()) ** -0.35, 1.0, 3.0)
    x = x * gain
    # Açık hava: kısa ve çok hafif yankı
    ir = np.zeros(int(rate * 0.4))
    ir[0] = 1.0
    for d, g in ((0.06, 0.08), (0.14, 0.05), (0.25, 0.03)):
        ir[int(rate * d)] = g
    x = np.convolve(x, ir)[: len(x) + int(rate * 0.25)]
    finish(x, rate, path)


def main():
    lines = json.load(open(os.path.join(os.path.dirname(__file__), "voice_lines.json"), encoding="utf-8"))
    force = (os.environ.get("FORCE_GEMINI", "") == "1" and KEY) or os.environ.get("FORCE_ALL", "") == "1"
    missing = [l for l in lines if force or not os.path.exists(os.path.join(OUT, l["file"] + ".wav"))]
    print("Eksik ses: %d / %d" % (len(missing), len(lines)))
    if not missing:
        return 0
    if not KEY:
        print("Gemini anahtarı yok: Microsoft Edge doğal sesleriyle üretiliyor.")
        made = 0
        for i, l in enumerate(missing):
            for attempt in range(3):
                try:
                    edge(l["text"], l["lang"], os.path.join(OUT, l["file"] + ".wav"), i)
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
