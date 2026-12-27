"""What happens to a take after the engine: the throwaway tail is cut off, it is finished (effect, trim, loudness) and judged
(clarity.py). generate.py runs this in a few processes of its own, each with its own Whisper."""
import difflib, os, re, shutil, subprocess, sys, tempfile
os.environ.setdefault('HF_HUB_OFFLINE', '1'); os.environ.setdefault('OMP_NUM_THREADS', '1'); sys.dont_write_bytecode = True
import torch, torchaudio
import clarity
from clarity import norm
FFMPEG = shutil.which('ffmpeg')
OUT_SR = 32000
TARGET_LUFS = -18.0
PEAK = 10 ** (-1.5 / 20)
asr = None; HINT = ''
def start(hint, names):
    global asr, HINT
    import ctypes, signal; ctypes.CDLL(None).prctl(1, signal.SIGKILL)          # when generate.py goes, its judges go with it
    import warnings; warnings.filterwarnings('ignore')
    torch.set_num_threads(1); HINT = hint; clarity.NAMES |= {n.lower() for n in names}; asr = clarity.load_asr('auto')
def last_word(t):
    ws = re.findall(r"[A-Za-z0-9']+", t)
    return norm(ws[-1]) if ws else ''

# ---- ends and gaps -------------------------------------------------------------------------------
# Zonos tends to stop mid-way through the last word. So every line is voiced with a throwaway tail
# ("... and so on."), and Whisper's word timings cut the take just after the real last word.
# Lines of one or two words are voiced alone: the tail trick swallows them.
TAIL = ' ... and so on.'
def gen_text(t, tail):
    t = t.strip()
    t = t if t[-1] in '.!?' else t + '.'
    return t + TAIL if tail else t

def transcribe(path, **kw):
    segs, _ = asr.transcribe(path, language='en', beam_size=1, initial_prompt=HINT, condition_on_previous_text=False, **kw)
    return list(segs)

def cut_take(audio, path, want, sr):
    words = [w for sg in transcribe(path, word_timestamps=True) for w in sg.words]
    clean = [re.sub(r"[^a-z']", '', w.word.lower()) for w in words]
    idx = None
    for k in range(len(clean) - 3, -1, -1):          # last "and so on"
        if clean[k:k + 3] == ['and', 'so', 'on']: idx = k; break
    n_want = len(re.findall(r"[A-Za-z0-9']+", want))
    if idx is None:                                  # no tail heard: keep everything said
        idx = len(words)
    keep = words[:idx]
    if not keep: return audio, False
    # Whisper's word END times run early, so never cut on them. Cut on the audio instead: find the
    # pause the "..." puts between the real line and the tail, and cut inside it, after the last
    # word has fully died away.
    blk = int(sr * 0.01); mono = audio.abs().mean(0); nb = mono.shape[-1] // blk
    rms = mono[:nb * blk].reshape(nb, blk).pow(2).mean(1).sqrt()
    gate = max(1e-4, float(rms.max()) * 0.05)
    quiet = (rms < gate).tolist()
    lo = int(keep[-1].start / 0.01)                       # search from the start of the last word...
    hi = int(words[idx].start / 0.01) + 15 if idx < len(words) else nb   # ...to just into the tail
    hi = min(hi, nb)
    # The "..." pause is the quiet run that ends CLOSEST to where the tail begins (not the longest one:
    # a dramatic pause before the final word would otherwise win, and the final word would be cut off).
    runs, run = [], None
    for i in range(lo, hi):
        if quiet[i]: run = (run[0], i) if run else (i, i)
        else:
            if run: runs.append(run)
            run = None
    if run: runs.append(run)
    tail_at = int(words[idx].start / 0.01) if idx < len(words) else None
    runs = [r for r in runs if r[1] - r[0] >= 3]          # >= 30 ms
    whole = tail_at is None                                # does the take end in a pause of its own?
    if tail_at is not None and runs:
        r = min(runs, key=lambda r: abs(r[1] - tail_at))   # the pause right before the tail
        end = min(r[0] * 0.01 + 0.16, (r[1] + 1) * 0.01 - 0.01); whole = r[1] - r[0] >= 4 and abs(r[1] - tail_at) < 25
    elif idx >= len(words):                               # no tail heard: speech runs to the end
        voiced = [i for i in range(nb) if not quiet[i]]
        end = (voiced[-1] + 1) * 0.01 + 0.16 if voiced else nb * 0.01
    else:                                                 # no pause at all: cut at the quietest point
        k = min(range(lo, hi), key=lambda i: rms[i]); end = k * 0.01
    # Start by SOUND too: a stretched or made-up first word may not be transcribed at all.
    # (An F or a Th is thirty times softer than the vowels: a low gate, or 'fifty' becomes 'ifty'.)
    soft = max(1e-4, float(rms.max()) * 0.012); first_voiced = next((i for i in range(nb) if float(rms[i]) >= soft), 0)
    start = max(0.0, min(first_voiced * 0.01 - 0.08, keep[0].start - 0.06))
    a = audio[:, int(start * sr):int(end * sr)].clone()
    a = squeeze_silence(a, sr)
    n = min(int(sr * 0.04), a.shape[-1] // 4)        # soft fade-out, short fade-in
    if n > 1: a[:, -n:] *= torch.linspace(1, 0, n)
    m = min(int(sr * 0.01), a.shape[-1] // 4)
    if m > 1: a[:, :m] *= torch.linspace(0, 1, m)
    return a, whole

def end_level(a, sr):
    """Loudness of the last 60-160 ms relative to the take's peak: high means the last word was chopped."""
    blk = int(sr * 0.02); mono = a.abs().mean(0); nb = mono.shape[-1] // blk
    if nb < 10: return 0.0
    rms = mono[:nb * blk].reshape(nb, blk).pow(2).mean(1).sqrt()
    return float(rms[-8:-3].max() / (rms.max() + 1e-9))

def squeeze_silence(a, sr, longest=0.45, keep=0.3):
    # Shorten any pause inside a take longer than `longest` s down to `keep` s.
    blk = int(sr * 0.02); mono = a.abs().mean(0); nb = mono.shape[-1] // blk
    if nb < 3: return a
    rms = mono[:nb * blk].reshape(nb, blk).pow(2).mean(1).sqrt()
    quiet = (rms < max(1e-4, float(rms.max()) * 0.04)).tolist()
    pieces, i, cur = [], 0, 0
    while i < nb:
        if quiet[i]:
            j = i
            while j < nb and quiet[j]: j += 1
            if (j - i) * 0.02 > longest and i > 0 and j < nb:
                cut_a = i * blk + int(sr * keep / 2); cut_b = j * blk - int(sr * keep / 2)
                pieces.append(a[:, cur:cut_a]); cur = cut_b
            i = j
        else:
            i += 1
    pieces.append(a[:, cur:])
    return torch.cat(pieces, dim=-1)

# ---- finishing: effect, trim, loudness, FLAC -----------------------------------------------
def run(cmd):
    r = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
    if r.returncode: raise RuntimeError('ffmpeg failed: %s\n%s' % (' '.join(cmd), r.stderr.decode()[-600:]))

def trim(a, sr, pad=0.05):
    """Cut the silence off both ends (keeps `pad` s of air)."""
    blk = int(sr * 0.01); mono = a.abs().mean(0); nb = mono.shape[-1] // blk
    if nb < 3: return a
    rms = mono[:nb * blk].reshape(nb, blk).pow(2).mean(1).sqrt()
    loud = (rms > max(1e-4, float(rms.max()) * 0.012)).nonzero().flatten()
    if len(loud) == 0: return a
    s = max(0, int(loud[0]) * blk - int(sr * pad)); e = min(a.shape[-1], (int(loud[-1]) + 1) * blk + int(sr * pad * 3))
    return a[:, s:e]

def drop_click(a, sr):
    """A take sometimes opens with a click or two: under 100 ms of sound, then a quarter of a second or
    more of nothing, then the line. Cut them off (the first-word check makes sure it was not a word)."""
    blk = int(sr * 0.01); mono = a.abs().mean(0); nb = mono.shape[-1] // blk
    if nb < 60: return a
    rms = mono[:nb * blk].reshape(nb, blk).pow(2).mean(1).sqrt()
    quiet = (rms < max(1e-4, float(rms.max()) * 0.03)).tolist()
    i, loud = 0, 0
    while i < min(30, nb):                               # the first long gap that starts in the first 0.3 s
        if not quiet[i]:
            loud += 1; i += 1; continue
        j = i
        while j < nb and quiet[j]: j += 1
        if j - i >= 25 and j < nb:
            return a[:, max(0, j * blk - int(sr * 0.04)):] if 0 < loud <= 10 else a
        i = j
    return a

def loudness_gain(a, sr):
    """The gain that brings a take to TARGET_LUFS (it may push peaks over PEAK: finish() limits those)."""
    try:
        lufs = float(torchaudio.functional.loudness(a, sr))
    except Exception:
        lufs = float('nan')
    if lufs != lufs or lufs < -70:                          # too short to measure: by RMS
        rms = float(a.pow(2).mean().sqrt()) + 1e-9
        lufs = 20 * torch.log10(torch.tensor(rms)).item() - 0.7
    return 10 ** ((TARGET_LUFS - lufs) / 20)

def finish(takes, fx, dest, tmpdir):
    """takes: [wav paths] (more than one = a crowd, mixed). Writes dest (.flac). Returns seconds."""
    mixed = os.path.join(tmpdir, 'mix.wav')
    if len(takes) > 1:
        cmd = [FFMPEG, '-y', '-v', 'error']
        for i, t in enumerate(takes): cmd += ['-i', t]
        delays = ''.join('[%d:a]adelay=%d[d%d];' % (i, 70 * i, i) for i in range(len(takes)))
        cmd += ['-filter_complex', delays + ''.join('[d%d]' % i for i in range(len(takes))) +
                'amix=inputs=%d:duration=longest:normalize=0%s' % (len(takes), (',' + fx) if fx else ''), '-ac', '1', mixed]
        run(cmd)
    elif fx:
        run([FFMPEG, '-y', '-v', 'error', '-i', takes[0], '-af', fx, '-ac', '1', mixed])
    else:
        mixed = takes[0]
    a, sr = torchaudio.load(mixed)
    if float(a.abs().max()) < 1e-3:
        raise RuntimeError('the effect chain produced silence: %s' % fx)      #
    a = trim(a.mean(0, keepdim=True), sr)
    a = drop_click(a, sr)
    a = a * loudness_gain(a, sr)
    # Every line at the same loudness: a take with one loud burst (they often start with one) used to be
    # turned DOWN until the burst fitted, and came out 3-10 dB quieter than the rest. Now the burst is
    # limited instead (a look-ahead limiter touches only the few peaks over the ceiling).
    over = float(a.abs().max()) / PEAK
    limit = ['-af', 'alimiter=limit=%.3f:attack=3:release=60:level=false' % PEAK] if over > 1.0 else []
    if over > 4.0: a = a * (4.0 / over)                    # more than 12 dB over: something is wrong with the take; stay sane
    norm_wav = os.path.join(tmpdir, 'norm.wav'); torchaudio.save(norm_wav, a, sr, encoding='PCM_F', bits_per_sample=32)
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    run([FFMPEG, '-y', '-v', 'error', '-i', norm_wav] + limit + ['-ac', '1', '-ar', str(OUT_SR), '-c:a', 'flac', '-sample_fmt', 's16', dest])
    return a.shape[-1] / sr

# ---- judging ----------------------------------------------------------------------------------------
def judge_take(raw, sr, text, fx):
    """A raw take, as the engine made it -> (measurements with "why": what is wrong with it, [] = nothing; how good it is; the finished FLAC)"""
    m = {'why': ['nothing was said'], 'heard': '', 'clean': 0.0}; q = -9.0; sound = None
    with tempfile.TemporaryDirectory(prefix='ashvoice_') as tmpdir:
        if raw is not None:
            raw = torch.from_numpy(raw)
            tmp = os.path.join(tmpdir, 'cand.wav'); torchaudio.save(tmp, raw, sr)
            audio, whole = cut_take(raw, tmp, text, sr)
            cand = os.path.join(tmpdir, 'cand.flac')
            if audio.shape[-1] >= sr * 0.2:
                torchaudio.save(tmp, audio, sr); finish([tmp], fx, cand, tmpdir)
                m = clarity.judge(asr, cand, text, hint=HINT, tmpdir=tmpdir); tempo = 1.0
                while m['why'] and all(w.startswith('too fast') for w in m['why']) and tempo > 0.8:
                    tempo = max(0.8, tempo * clarity.MAX_SYL_S * 0.92 / m['syl_s'])          # every word is there, only hurried: stretch it, pitch kept
                    finish([tmp], 'rubberband=tempo=%.3f' % tempo + (',' + fx if fx else ''), cand, tmpdir)
                    m = clarity.judge(asr, cand, text, hint=HINT, tmpdir=tmpdir); m['stretched'] = round(tempo, 3)
                th = norm(' '.join(m['heard'].split()[-3:])); lw = last_word(text)
                if lw not in clarity.NOISES and not (th.endswith(lw) or difflib.SequenceMatcher(None, th[-len(lw):], lw).ratio() >= 0.6): m['why'].append('last word missing')
                if re.search(r'\b(and|and so|so on)\W*$', m['heard'].lower()) and not re.search(r'\b(and|so|on)\W*$', text.lower()): m['why'].append('the tail left in')
                if not whole and end_level(audio, sr) > 0.2 and audio.shape[-1] > sr * 1.2: m['why'].append('cut off at the end')
                q = (clarity.quality(m) if 'n' in m else 0) - 0.3 * len(m['why'])
                sound = open(cand, 'rb').read()
    m['why'] = list(m['why']); m.pop('wp', None)
    return m, q, sound
