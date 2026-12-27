"""Invent new synthetic voices (no real person's voice) and measure them, to cast a character.

    ~/.venvs/zonos/bin/python tools/voice/voice_search.py OUTDIR "a line in character" [N] [--first NUMBER]

Zonos with no speaker sample makes up a voice by chance. Voices are made 48 at a time (the numbers 0-47 come from one roll
of the dice, 48-95 from the next...). Each is saved as voice_NNN.wav with its median pitch and how well Whisper understood
it (ranked.json), so a voice can be cast by pitch (low = man, high = woman) and clarity without anyone's real voice being
involved. Runs locally; nothing leaves the machine.
"""
import difflib, json, os, re, sys
os.environ.setdefault('HF_HUB_OFFLINE', '1')       # the models are already on disk: never call out
import numpy as np, torch, torchaudio
from zonos.model import Zonos
from zonos.conditioning import make_cond_dict
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
from fastgen import Fast

out, line = sys.argv[1], sys.argv[2]
N = int(sys.argv[3]) if len(sys.argv) > 3 and not sys.argv[3].startswith('--') else 24
first = int(sys.argv[sys.argv.index('--first') + 1]) if '--first' in sys.argv else 0
os.makedirs(out, exist_ok=True)
dev = 'cuda'
model = Zonos.from_pretrained('Zyphra/Zonos-v0.1-transformer', device=dev)
SR = model.autoencoder.sampling_rate
from clarity import load_asr
asr = load_asr()

def median_f0(wav, sr):
    """Median pitch of voiced frames (simple autocorrelation, 70-500 Hz)."""
    wav = torchaudio.functional.resample(wav, sr, 8000); sr = 8000
    x = wav.mean(0).numpy(); x = x / (np.abs(x).max() + 1e-9)
    hop, win = int(sr * 0.01), int(sr * 0.04); f0s = []
    lo, hi = int(sr / 500), int(sr / 70)
    for i in range(0, len(x) - win, hop):
        f = x[i:i + win] * np.hanning(win)
        if np.sqrt((f ** 2).mean()) < 0.05: continue
        ac = np.correlate(f, f, 'full')[win - 1:]
        k = lo + int(np.argmax(ac[lo:hi]))
        if ac[k] > 0.35 * ac[0]: f0s.append(sr / k)
    return float(np.median(f0s)) if f0s else 0.0

def norm(t): return ''.join(re.findall(r"[a-z0-9]+", t.lower()))

if __name__ == '__main__':
    path = os.path.join(out, 'ranked.json')
    res = json.load(open(path)) if os.path.exists(path) else []
    done = {r['n'] for r in res}
    fast = Fast(model); BATCH = 48
    for lo in range(first // BATCH * BATCH, first + N, BATCH):
        want = [n for n in range(lo, lo + BATCH) if first <= n < first + N and n not in done]
        if not want: continue
        with torch.inference_mode():
            cond = model.prepare_conditioning(make_cond_dict(text=line, speaker=None, language='en-us',
                                  emotion=[0.4, 0.05, 0.02, 0.02, 0.2, 0.02, 0.1, 0.5], speaking_rate=14.0, pitch_std=55.0,
                                  unconditional_keys={'speaker', 'vqscore_8', 'dnsmos_ovrl'}, device=dev))
        for n, codes in zip(range(lo, lo + BATCH), fast.generate([cond] * BATCH, 20, 5000 + lo)):
            if n not in want or codes is None: continue
            with torch.inference_mode(): a = model.autoencoder.decode(codes.to(dev)).cpu()[0]
            p = os.path.join(out, 'voice_%03d.wav' % n); torchaudio.save(p, a, SR)
            heard = ' '.join(s.text.strip() for s in asr.transcribe(p, language='en', beam_size=1)[0])
            clear = difflib.SequenceMatcher(None, norm(line), norm(heard)).ratio(); f0 = median_f0(a, SR)
            res.append({'n': n, 'f0': round(f0, 1), 'clear': round(clear, 3), 'secs': round(a.shape[-1] / SR, 2)})
            print('voice %03d  median pitch %3.0f Hz  clarity %.2f  %.1f s' % (n, f0, clear, a.shape[-1] / SR), flush=True)
        res.sort(key=lambda r: -r['f0']); json.dump(res, open(path, 'w'), indent=1)
    print('highest:', ', '.join('voice_%03d (%.0f Hz)' % (r['n'], r['f0']) for r in res[:6]))
