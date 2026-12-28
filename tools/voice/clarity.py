"""How clearly a voice take can be understood: the strict check used by generate.py, on the FINISHED sound (after the
speaker's effect chain, at the loudness it will have). A take can have roughly the right letters and still be slurred,
because Whisper is very good at guessing, so it is judged four ways:

 1. words     Every word must be heard, in order, by Whisper (small, greedy, with the list of names as a spelling hint).
              A word counts as heard if what was written in its place is at least 60 % the same letters. Missing words are
              counted, not averaged away.
 2. doubt     Whisper gives every word a probability; slurred words come back with a low one even when the guess is
              right. Words under LOW_P count as doubtful (made-up names aside).
 3. pace      Syllables per second while actually speaking (pauses taken out): not over MAX_SYL_S.
 4. listener  The same take under pink noise at LISTEN_SNR dB, without the names hint: the stand-in for a player with
              music and wind in the background.

verdict() has the exact limits. generate.py adds two of its own: the last word must be there, and the take must not end
abruptly.
"""
import difflib, os, re, sys, tempfile

LOW_P = 0.4            # a word Whisper is less sure of than this is doubtful
MAX_SYL_S = 5.6         # syllables per second of speech: the ceiling
LISTEN_SNR = 12.0       # dB, speech over pink noise in the listener pass
MIN_CLEAN = 0.90
MIN_LISTEN = 0.85

ONES = ['zero', 'one', 'two', 'three', 'four', 'five', 'six', 'seven', 'eight', 'nine', 'ten', 'eleven', 'twelve', 'thirteen',
        'fourteen', 'fifteen', 'sixteen', 'seventeen', 'eighteen', 'nineteen']
TENS = ['', '', 'twenty', 'thirty', 'forty', 'fifty', 'sixty', 'seventy', 'eighty', 'ninety']
SAME = {'gaol': 'jail', 'gaols': 'jails', 'gaoler': 'jailer', 'fairy': 'ferry', 'cole': 'coal', 'sloose': 'sluice', 'weigh': 'way', 'mirr': 'mere', 'meer': 'mere','oh': 'o', 'draught': 'draft', 'draughts': 'drafts', 'mam': 'mum', 'mom': 'mum', 'storeys': 'stories', 'ploughed': 'plowed', 'neighbourly': 'neighborly', 'colourless': 'colorless', 'ageing': 'aging', 'jewelled': 'jeweled', 'levelled': 'leveled', 'traveller': 'traveler', 'grandad': 'granddad', 'ay': 'aye','metres': 'meters', 'centimetres': 'centimeters', 'okay': 'ok', 'doctor': 'dr', 'professor': 'prof', 'licence': 'license',
        'and': '', 'apologised': 'apologized', 'colour': 'color', 'favourite': 'favorite', 'authorise': 'authorize',
        'catalogue': 'catalog', 'sceptic': 'skeptic', 'scepticism': 'skepticism', 'practising': 'practicing', 'labelled': 'labeled',
        'grey': 'gray', 'honour': 'honor', 'neighbour': 'neighbor', 'programme': 'program', '1st': 'first', '2nd': 'second', '3rd': 'third',
        'authorised': 'authorized', 'catalogued': 'cataloged', 'colours': 'colors', 'neighbours': 'neighbors', 'realise': 'realize',
        'realised': 'realized', 'recognise': 'recognize', 'organised': 'organized', 'theatre': 'theater', 'centre': 'center',
        'millimetre': 'millimeter', 'millimetres': 'millimeters', 'kilometres': 'kilometers', 'mister': 'mr', 'missus': 'mrs',
        'alright': 'allright', 'till': 'until', 'til': 'until', 'cheque': 'check', 'tonne': 'ton', 'tyre': 'tire', 'tyres': 'tires',
        'mould': 'mold', 'plough': 'plow', 'storey': 'story', 'cosy': 'cozy', 'pyjamas': 'pajamas', 'moustache': 'mustache',
        'aeroplane': 'airplane', 'doughnut': 'donut', 'doughnuts': 'donuts', 'yoghurt': 'yogurt', 'whisky': 'whiskey',
        'jewellery': 'jewelry', 'travelling': 'traveling', 'cancelled': 'canceled', 'marvellous': 'marvelous', 'rumours': 'rumors',
        'rumour': 'rumor', 'flavour': 'flavor', 'flavours': 'flavors', 'humour': 'humor', 'armour': 'armor', 'harbour': 'harbor',
        'apologise': 'apologize', 'sulphur': 'sulfur', 'litre': 'liter', 'litres': 'liters', 'metre': 'meter', 'ok': 'ok',
        'gonna': 'goingto', 'em': 'them', 'cause': 'because', 'yeah': 'yes', 'yep': 'yes', 'ya': 'you', 'whoa': 'woah'}
def wnorm(w):
    w = w.replace("'", '')
    return SAME.get(w, w)
def digits(tokens):
    """Numbers as single digits, however they were written: 'ninety four' = '94' = '9 4', '4:15' = '415',
    'cloud nine' = 'cloud9', 'three one four' = '314'. (Whisper writes numbers as figures when it likes.)"""
    tokens = ['1' if w == 'a' and tokens[k + 1:k + 2] in (['hundred'], ['thousand']) else w for k, w in enumerate(tokens)]
    # first the long ones: 'two thousand nine hundred (and) fourteen' = '2914'
    def little(k):                                      # 'ninety eight', 'nine', '98' -> (its value, where it ends)
        w = tokens[k] if k < len(tokens) else ''
        if w in TENS and w:
            v = TENS.index(w) * 10
            return (v + ONES.index(tokens[k + 1]), k + 2) if k + 1 < len(tokens) and tokens[k + 1] in ONES[1:10] else (v, k + 1)
        return (ONES.index(w), k + 1) if w in ONES else (int(w), k + 1) if w.isdigit() and len(w) < 4 else (None, k)
    ts, k = [], 0
    while k < len(tokens):
        cur, e = little(k)
        if cur is None or e >= len(tokens) or tokens[e] not in ('hundred', 'thousand'): ts.append(tokens[k]); k += 1; continue
        total = 0
        while e < len(tokens) and tokens[e] in ('hundred', 'thousand'):
            if tokens[e] == 'hundred': cur = max(1, cur) * 100
            else: total += max(1, cur) * 1000; cur = 0
            v, e2 = little(e + 1); e += 1
            if v is not None:
                if e2 < len(tokens) and tokens[e2] == 'hundred' and total: cur = v; e = e2
                else: cur += v; e = e2
        ts.append(str(total + cur)); k = e
    tokens = ts
    out, i = [], 0
    while i < len(tokens):
        w = tokens[i]
        if w in ONES: out.append(str(ONES.index(w)))
        elif w in TENS and w:
            v = TENS.index(w) * 10
            if i + 1 < len(tokens) and tokens[i + 1] in ONES[1:10]:
                v += ONES.index(tokens[i + 1]); i += 1
            out.append(str(v))
        elif w == 'hundred' and out and out[-1].isdigit(): out[-1] += '00'
        elif w == 'thousand' and out and out[-1].isdigit(): out[-1] += '000'
        else: out.append(w)
        i += 1
    flat = []
    for w in out:
        for part in re.findall(r'\d+|[^\d]+', w):
            flat += list(part) if part.isdigit() else [part]
    return flat
def words(t):
    """The words of a text, normalised, empty ones ('and') dropped, numbers as digits."""
    t = t.lower().replace('-', ' ').replace(',', '').replace('%', ' percent ').replace('&', ' and ')
    out = [wnorm(w) for w in re.findall(r"[a-z0-9']+", t)]
    return digits([w for w in out if w])
def norm(t):
    return ''.join(words(t))
def score(want, got):
    return difflib.SequenceMatcher(None, norm(want), norm(got)).ratio()

def syllables(t):
    n = 0
    for w in re.findall(r"[a-z']+", t.lower()):
        w = w.replace("'", '')
        if not w: continue
        k = len(re.findall(r'[aeiouy]+', w))
        if w.endswith('e') and not w.endswith(('le', 'ee')) and k > 1: k -= 1
        if w.endswith('ed') and len(w) > 3 and w[-3] not in 'td' and k > 1: k -= 1
        n += max(1, k)
    for d in re.findall(r'\d+', t):
        n += len(d) + 1
    return max(1, n)

def missing(want, got):
    """-> (wanted words that were not heard, extra words heard). Fuzzy: 'zibit' is 'zibbet'.
    Joined and split words ('super user' / 'superuser') are matched by letters."""
    a, b = words(want), words(got)
    sm = difflib.SequenceMatcher(None, a, b, autojunk=False)
    lost, extra = [], 0
    for op, i1, i2, j1, j2 in sm.get_opcodes():
        if op == 'equal': continue
        wa, wb = a[i1:i2], b[j1:j2]
        if not wa:
            extra += len(wb); continue
        if not wb:
            lost += wa; continue
        ja, jb = ''.join(wa), ''.join(wb)
        if difflib.SequenceMatcher(None, ja, jb).ratio() >= 0.8:
            continue
        # word by word inside the block
        used = [False] * len(wb)
        for w in wa:
            best, bk = 0.0, -1
            for k, v in enumerate(wb):
                if used[k]: continue
                r = difflib.SequenceMatcher(None, w, v).ratio()
                if r > best: best, bk = r, k
            if best >= 0.6 or (len(w) <= 3 and best >= 0.5 and len(wb) >= len(wa)):
                used[bk] = True
            else:
                lost.append(w)
        extra += used.count(False)
    return lost, extra

def speech_seconds(samples, sr):
    """Seconds of actual speech: the take minus its pauses (runs of 120 ms or more under 4 % of peak)."""
    import numpy as np
    x = np.abs(np.asarray(samples, dtype=np.float32))
    blk = int(sr * 0.02); nb = len(x) // blk
    if nb < 3: return len(x) / sr
    rms = np.sqrt((x[:nb * blk].reshape(nb, blk) ** 2).mean(1))
    quiet = rms < max(1e-4, float(rms.max()) * 0.04)
    sil, run = 0, 0
    for q in list(quiet) + [False]:
        if q: run += 1
        else:
            if run >= 6: sil += run
            run = 0
    return max(0.2, (nb - sil) * 0.02)

def to_wav(src, dest):
    """A mono 16 kHz copy, which is what Whisper listens to, with a little silence round it (it is hard of hearing at the very edges)."""
    import torch, torchaudio
    a, sr = torchaudio.load(src)
    torchaudio.save(dest, torch.nn.functional.pad(torchaudio.functional.resample(a.mean(0, keepdim=True), sr, 16000), (4000, 4800)), 16000)

def listener_copy(src, dest, snr=LISTEN_SNR, seed=7):
    """src with pink noise under it. 16 kHz wav."""
    import numpy as np, soundfile as sf
    x, sr = sf.read(src, dtype='float32')
    if x.ndim > 1: x = x.mean(1)
    rng = np.random.default_rng(seed)
    w = rng.standard_normal(len(x) + 16)
    f = np.fft.rfft(w); k = np.arange(len(f)); k[0] = 1
    pink = np.fft.irfft(f / np.sqrt(k), n=len(w))[:len(x)].astype(np.float32)
    loud = x[np.abs(x) > 0.05 * (np.abs(x).max() + 1e-9)]
    p_s = float((loud ** 2).mean()) if len(loud) else 1e-6
    pink *= np.sqrt(p_s / (10 ** (snr / 10)) / (float((pink ** 2).mean()) + 1e-12))
    y = x + pink
    y /= max(1.0, float(np.abs(y).max()) / 0.98)
    sf.write(dest, y, sr)

def hear(asr, path, hint=None):
    """-> (text, [(word, probability)])"""
    segs, _ = asr.transcribe(path, language='en', beam_size=1, initial_prompt=hint, condition_on_previous_text=False,
                             word_timestamps=True, temperature=0.0)
    segs = list(segs)
    return ' '.join(s.text.strip() for s in segs), [(w.word.strip(), float(w.probability)) for s in segs for w in (s.words or [])]

def judge(asr, path, want, hint=None, tmpdir=None, noise=True):
    """path: the finished take (any format ffmpeg reads). -> a dict of measurements + 'ok', 'why'."""
    import soundfile as sf
    tmpdir = tmpdir or tempfile.gettempdir()
    clean = os.path.join(tmpdir, 'clar_clean_%d.wav' % os.getpid()); lis = os.path.join(tmpdir, 'clar_listen_%d.wav' % os.getpid())
    to_wav(path, clean)
    x, sr = sf.read(clean, dtype='float32')
    heard, wp = hear(asr, clean, hint)
    n = max(1, len(words(want)))
    lost, extra = missing(want, heard)
    low = [w for w, p in wp[1:] if p < LOW_P and re.search(r'[A-Za-z0-9]', w) and re.sub(r'[^a-z]', '', w.lower()) not in NAMES]     # not the first word: Whisper always doubts it
    secs = speech_seconds(x, sr)
    ww, hw = words(want), words(heard)
    first = bool(ww and lost and lost[0] == ww[0] and hw[:1] != ww[:1] and ww[0] not in NOISES)
    m = {'clean': round(score(want, heard), 3), 'heard': heard, 'lost': lost, 'extra': extra, 'low': low, 'first_lost': first,
         'wp': [[w, round(p, 2)] for w, p in wp], 'n': n, 'secs': round(len(x) / sr, 2),
         'syl_s': round(syllables(want) / secs, 2), 'wps': round(n / secs, 2)}
    if noise and not verdict(m):                 # a take that already fails is not worth the second pass
        listener_copy(clean, lis)
        heard2, _ = hear(asr, lis, None)
        lost2, _ = missing(want, heard2)
        m.update({'listen': round(score(want, heard2), 3), 'heard_listen': heard2, 'lost_listen': lost2})
    for f in (clean, lis):
        if os.path.exists(f): os.remove(f)
    m['why'] = verdict(m); m['ok'] = not m['why']
    return m

STOP = set("a an the is are was were am be been it its of to in on at and or but for with as by that this you your i we he she they his her our my me us do does did not no so if then than there here have has had will would can could just very".split())
NOISES = set("shh mm mmm hm pff ha hah oh oof ow aagh om ooh uh um hmm".split())      # however they come out is fine
STOP |= NOISES
# Names a listener learns from the subtitles; without the spelling hint Whisper writes them any old way.
NAMES = set()            # filled from cast.json by generate.py
def content(ws, names=True):
    return [w for w in ws if w not in STOP and (names or w not in NAMES)]

def verdict(m, max_syl=MAX_SYL_S):
    """Why a take fails ([] = it passes)."""
    n = m['n']; why = []
    if n <= 2:                                   # "Help!", "Thank you!": just the letters
        return ['clean %.2f' % m['clean']] if m['clean'] < 0.8 else []
    lost, small = content(m['lost']), len(m['lost']) - len(content(m['lost']))
    if len(lost) > n // 12 or small > 1 + n // 12: why.append('words lost: ' + ' '.join(m['lost']))
    if m.get('first_lost'): why.append('first word missing')        # the engine likes to swallow an opening "A" or "You"
    if m['clean'] < MIN_CLEAN: why.append('clean %.2f' % m['clean'])
    if len(m['low']) > max(1, n // 8): why.append('doubtful: ' + ' '.join(m['low']))
    if m['syl_s'] > max_syl and n >= 6: why.append('too fast: %.1f syllables/s' % m['syl_s'])
    if 'listen' in m:
        lost2 = content(m['lost_listen'], names=False)
        if len(lost2) > 1 + n // 10: why.append('listener lost: ' + ' '.join(m['lost_listen']))
        if m['listen'] < (MIN_LISTEN if n >= 8 else MIN_LISTEN - 0.05):     # on a short line one changed word moves the score a long way
            why.append('listener %.3f' % m['listen'])
    return why

def quality(m):
    """One number to rank takes of the same line by (higher is better)."""
    n = m['n']
    q = min(m['clean'], m.get('listen', m['clean']) + 0.05)
    q -= 0.6 * len(content(m['lost'])) / n + 0.3 * len(content(m.get('lost_listen', []))) / n + 0.15 * len(m['low']) / n
    if m['syl_s'] > MAX_SYL_S and n >= 6: q -= 0.05 * (m['syl_s'] - MAX_SYL_S)
    return round(q, 3)

def load_asr(device='auto', workers=1):
    import ctypes, glob
    from faster_whisper import WhisperModel
    def cudnn_ready():
        roots = [os.path.join(p, 'nvidia') for p in sys.path] + glob.glob(os.path.expanduser('~/.pyenv/versions/*/lib/python*/site-packages/nvidia'))
        for root in roots:
            if not os.path.exists(os.path.join(root, 'cudnn', 'lib', 'libcudnn_ops.so.9')): continue
            try:
                for lib in sorted(glob.glob(os.path.join(root, 'cublas', 'lib', 'libcublas*.so.12')), reverse=True) + \
                           sorted(glob.glob(os.path.join(root, 'cudnn', 'lib', 'libcudnn*.so.9'))):
                    ctypes.CDLL(lib, mode=ctypes.RTLD_GLOBAL)
                return True
            except OSError:
                continue
        return False
    if device != 'cpu' and cudnn_ready():
        return WhisperModel('small', device='cuda', compute_type='float16', local_files_only=True, num_workers=workers)
    print('Whisper on the CPU (cuDNN not found): the check is slower, the result is the same.', flush=True)
    return WhisperModel('small', device='cpu', compute_type='int8', local_files_only=True, num_workers=workers)

