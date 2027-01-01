"""Gives every page of lines.json a voice, with Zonos (a text-to-speech model that runs on this machine).

    ~/.venvs/zonos/bin/python tools/voice/generate.py [--minutes M] [--tier 1 2] [--speaker NAME ...] [--only ID ...]
                                                      [--batch 48] [--tries 6] [--retry-weak] [--prune] [--dry]

- lines.json (tools/voice/extract.py) has the pages: an id, and the parts each speaker says. cast.json has the voices:
  a reference in refs/, a delivery [emotion, speaking rate, pitch range], how far a line's mood moves it ("range"), and
  an ffmpeg effect baked in ("fx").
- A part is cut at sentence ends into pieces of up to 170 characters (the engine loses its way in longer ones). Four
  dozen of about the same length are voiced together, whoever says them (fastgen.py): many times faster than one by one.
- Each take is finished (effect, trim, loudness) and then judged as it will be heard, by clarity.py: every word there,
  Whisper sure of them, not too fast, still understood under noise. A take that fails is tried again; from the third
  try a little slower. A piece that fails all its tries is cut into shorter pieces, and they are tried.
  If something still fails the page is NOT shipped: it stays text only, and is listed in weak.txt with what was heard.
- Good pieces are kept in the cache (~/.cache/ashes-voice), so nothing is ever voiced twice; a page whose pieces are all
  there is joined, with pauses, into voice/<id>.ogg (mono Ogg Vorbis).
- Stop it whenever you like and run the same command to carry on: only what is new, or changed, is done. --minutes stops
  it by itself. --prune takes away the files of pages that are no longer in the game.
- Afterwards:  ./godot --headless --path . --import

Everything runs on this machine. Nothing is sent anywhere.
"""
import argparse, collections, concurrent.futures as cf, glob, hashlib, json, multiprocessing, os, re, shutil, sys, tempfile, time
os.environ.setdefault('HF_HUB_OFFLINE', '1')       # the models are already on disk: never call out
os.environ.setdefault('OMP_NUM_THREADS', '1')

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE); sys.dont_write_bytecode = True
ap = argparse.ArgumentParser()
ap.add_argument('--lines', default=os.path.join(HERE, 'lines.json')); ap.add_argument('--cast', default=os.path.join(HERE, 'cast.json'))
ap.add_argument('--refs', default=os.path.join(HERE, 'refs')); ap.add_argument('--out', default=os.path.join(ROOT, 'voice'))
ap.add_argument('--cache', default=os.path.expanduser('~/.cache/ashes-voice'))
ap.add_argument('--tier', nargs='*', type=int, default=[]); ap.add_argument('--only', nargs='*', default=[]); ap.add_argument('--speaker', nargs='*', default=[])
ap.add_argument('--limit', type=int, default=0, help='only the first N pages of the work list')
ap.add_argument('--batch', type=int, default=48); ap.add_argument('--tries', type=int, default=6); ap.add_argument('--judges', type=int, default=4)
ap.add_argument('--retry-weak', action='store_true', help='give what failed before as many tries again')
ap.add_argument('--minutes', type=float, default=0.0); ap.add_argument('--prune', action='store_true'); ap.add_argument('--dry', action='store_true')
ap.add_argument('--verbose', action='store_true')
args = ap.parse_args()
FFMPEG = shutil.which('ffmpeg') or sys.exit('ffmpeg is needed')

OUT_SR = 32000
BITRATE = '48k'
LONG, SHORT = 170, 80                    # characters in a piece; and in a piece of a piece that failed
GAP, GAP_PARA, GAP_PART = 0.22, 0.45, 0.40

#               happy sad  disg fear surp angr othr neut
EMO = {
 'neutral':   [.05, .05, .05, .05, .05, .05, .10, .90],
 'happy':     [.85, .02, .02, .02, .25, .02, .10, .15],
 'sad':       [.02, .85, .02, .10, .02, .02, .10, .20],
 'bored':     [.02, .45, .05, .02, .02, .05, .10, .60],
 'fear':      [.02, .15, .02, .85, .30, .02, .10, .05],
 'surprise':  [.15, .02, .02, .20, .90, .02, .10, .15],
 'anger':     [.02, .05, .20, .05, .10, .85, .10, .05],
 'warm':      [.45, .05, .02, .02, .05, .02, .10, .50],
 'excited':   [.70, .02, .02, .02, .60, .02, .10, .05],
 'curious':   [.25, .02, .02, .05, .45, .02, .15, .45],
 'disgust':   [.02, .05, .85, .02, .10, .15, .10, .10],
}
# A line's mood (mood_of): emotion, change in speaking rate,
# pitch range. A speaker's "range" (0..1, cast.json) says how far the mood moves them off their default.
# Excitement goes into the pitch, hardly into the pace: hurried lines were the slurred ones.
MOOD = {
 'shouting': ('excited', 0.4, 95), 'excited': ('excited', 0.3, 85), 'cheerful': ('happy', 0.0, 70),
 'curious': ('curious', 0.0, 65), 'wondering': ('curious', -1.0, 55), 'stunned': ('surprise', -1.5, 50),
 'small': ('sad', -1.5, 18),          # a line written all in lower case : always applied in full
}

def style(cast, how):
    """-> (emotion vector, speaking rate, pitch std) for a speaker's line."""
    emo, rate, pstd = cast.get('style', ['neutral', 14, 40])
    vec = list(EMO[emo]); k = float(cast.get('range', 0.6))
    if how == 'small': k = 1.0
    if how in MOOD and k > 0:
        m_emo, d_rate, m_pstd = MOOD[how]
        vec = [a + (b - a) * k for a, b in zip(vec, EMO[m_emo])]
        rate = rate + d_rate * k; pstd = pstd + (m_pstd - pstd) * k
    return vec, float(rate), float(pstd)

def mood_of(t):
    """How a piece is said, from its writing."""
    caps = [w for w in re.findall(r"[A-Z][A-Z']{2,}", t)]
    if t.rstrip(' "').endswith('!'): return 'shouting' if len(caps) >= 2 else 'excited' if caps else 'cheerful'
    if t.startswith('...'): return 'wondering'
    if t.rstrip(' "').endswith('?'): return 'curious'
    return ''

# ---- the words the engine is given ----------------------------------------------------------------
WORDS = [(r"([Yy]ou've) (\d)", r'\1 got \2'), (r'\bNo\. ?(\d)', r'Number \1'), (r'\bNo\.? (?=\d)', 'Number '), (r'(\d) ?%', r'\1 percent'), (r'#(\d)', r'number \1'), (r' & ', ' and '), (r' \+ ', ' and '), (r' = ', ' is '), (r'\b3/4\b', 'three quarters'), (r'\b1/2\b', 'one half'), (r'\b1/4\b', 'one quarter'), (r'\b1/8\b', 'one eighth'),
         (r'\b1st\b', 'first'), (r'\bMrs\b\.?', 'Missus'), (r'\bMr\b\.?', 'Mister'), (r'\b9th\b', 'ninth'),
         (r'\s+-+\s+', ', '), (r'\s+-+([\s.,!?]|$)', r'...\1'), (r'^-+\s*', ''), (r'[()"“”\[\]*]', ''),
         (r"([.!?,])'", r'\1'), (r"(^|\s)'(\w)", r'\1\2'), (r"(\w)'([\s.,!?]|$)", r'\1\2'), (r'\bOK\b', 'okay')]
KEEP_CAPS = {'I', 'A'}
def speak_text(t):
    """The text as it is SAID: no shouting capitals, no brackets and quotes, line ends as pauses."""
    t = re.sub(r'(?<=[A-Za-z0-9])\s*\n\s*(?=\S)', ', ', t.strip()); t = re.sub(r'\s*\n\s*', ' ', t)
    t = re.sub(r"\b([A-Z])\.([A-Z])\.", lambda m: m.group(1) + ' ' + m.group(2) + '.', t)             # O.P.
    names = CAST['names_caps']
    def uncap(m):
        w = m.group(0); b = w.split("'")[0]
        return w if b in KEEP_CAPS or len(b) < 2 else (w.capitalize() if b in names else w.lower())
    for pat, rep in WORDS: t = re.sub(pat, rep, t)
    t = re.sub(r"\b[A-Z][A-Z']+\b", uncap, t)
    t = re.sub(r"\bi\b(?!\.)", 'I', t); t = re.sub(r"\bi'", "I'", t)
    t = re.sub(r'\.{3,}', '... ', t); t = re.sub(r'\s+', ' ', t); t = re.sub(r'\s+([.,!?;:])', r'\1', t); t = re.sub(r'([,;:]),+', r'\1', t); t = re.sub(r',([.!?])', r'\1', t); t = re.sub(r'([.!?])[,;:]', r'\1', t)
    t = re.sub(r'^[.,;:\s]+', '', t).strip(' ,;')
    return re.sub(r'(^|[.!?]\s+)([a-z])', lambda m: m.group(1) + m.group(2).upper(), t)
def engine_text(t):
    for pat, rep in CAST['say']: t = re.sub(pat, rep, t)
    return t

COUNTS = re.compile(r"[Yy]ou(?:'ve got|'ve| have) \d|\d bands|^Year \d|^\d+ of \w+\.")       # sentences that come with many numbers stand alone: the rest is voiced once
def cut(t, limit):
    """Sentences, put together again up to `limit` characters; a sentence longer than that is cut at a pause."""
    bits = [b for b in re.split(r'(?<=[.!?])\s+(?=[A-Z0-9])', t) if b]
    out = []
    for b in bits:
        while len(b) > limit * 1.25:
            at = [m.end() for m in re.finditer(r'[;:,]\s|\.\.\.\s', b) if limit * 0.35 < m.end() < min(limit * 1.1, len(b) - 20)]
            if not at: break
            k = max(at, key=lambda p: (b[p - 2] in ';:', p)); out.append(b[:k].strip()); b = b[k:].strip()
        out.append(b)
    res = []
    for b in out:
        if res and len(res[-1]) + len(b) + 1 <= limit and not (COUNTS.search(b) or COUNTS.search(res[-1])): res[-1] += ' ' + b
        else: res.append(b)
    return res

class Piece:
    """Some words in somebody's voice."""
    def __init__(s, who, text, raw):
        s.who, s.text = who, text; s.cast = CAST['speakers'][who]; s.how = mood_of(raw)
        s.engine = engine_text(text)
        s.key = hashlib.md5(json.dumps([s.cast['ref'], s.cast.get('style'), s.cast.get('range', 0.6), s.cast.get('fx', ''), s.engine, s.how]).encode()).hexdigest()
        s.wav = os.path.join(args.cache, s.key[:2], s.key + '.flac'); s.note = s.wav[:-5] + '.json'
        s.n_words = len(re.findall(r"[A-Za-z0-9']+", text)); s.tries = 0; s.first = 0; s.best = None; s.tier = 9; s.busy = 0; s.cond = {}
    def done(s): return os.path.exists(s.wav)
    def failed(s):
        if s.done() or not os.path.exists(s.note): return False
        return True
PIECES = {}
def piece(who, text, raw):
    p = Piece(who, text, raw); return PIECES.setdefault(p.key, p)
def split_failed(p):
    c = cut(p.text, SHORT)
    if len(c) < 2: c = cut(p.text, 45)
    return [piece(p.who, x, x) for x in c] if len(c) > 1 else []
def plan(l):
    """-> [(gap before, piece)], or None and what is wrong with it. Pieces that failed are replaced by smaller ones."""
    seq = []; first_part = True
    for who, text in l['parts']:
        paras = [x for x in re.split(r'\n\s*\n', text) if re.search(r'[A-Za-z0-9]', x)]
        for i, para in enumerate(paras):
            for j, c in enumerate(cut(speak_text(para), LONG)):
                gap = GAP if j else GAP_PARA if i else 0.0 if first_part else GAP_PART
                raw = para if len(c) > 0.6 * len(para) else c
                todo = [piece(who, c, raw)]
                while todo:
                    p = todo.pop(0)
                    if p.failed() and p not in RETRY:
                        small = split_failed(p)
                        if small: todo = small + todo; continue
                    seq.append((gap, p)); gap = GAP
            first_part = False
    return seq
RETRY = set()
def signature(seq): return hashlib.md5('|'.join('%.2f%s' % (g, p.key) for g, p in seq).encode()).hexdigest()[:16]
def ogg_path(l): return os.path.join(args.out, l['id'] + '.ogg')


CAST = json.load(open(args.cast))
ALL = [l for l in json.load(open(args.lines)) if not l.get('silent')]      # (a popup for what is picked up is never said)
for l in ALL: l['who'] = {w for w, _ in l['parts']}
lost = sorted({w for l in ALL for w in l['who'] if w not in CAST['speakers']})
if lost: sys.exit('no voice in cast.json for: ' + ', '.join(lost))
BUILT_PATH = os.path.join(os.path.dirname(args.lines), 'built.json')
BUILT = json.load(open(BUILT_PATH)) if os.path.exists(BUILT_PATH) else {}
def save_built():
    tmp = BUILT_PATH + '.tmp'; json.dump(BUILT, open(tmp, 'w'), indent=0, sort_keys=True); os.replace(tmp, BUILT_PATH)
if args.prune:
    ids = {l['id'] for l in ALL}; n = 0
    for f in glob.glob(os.path.join(args.out, '*.ogg')):
        k = os.path.basename(f)[:-4]
        if k not in ids:
            os.remove(f); n += 1; BUILT.pop(k, None)
            if os.path.exists(f + '.import'): os.remove(f + '.import')
    save_built(); print('%d files of pages that are gone taken away' % n)
work = [l for l in ALL if (not args.tier or l['tier'] in args.tier) and (not args.only or l['id'] in args.only) and (not args.speaker or l['who'] & set(args.speaker))]
work.sort(key=lambda l: l['tier'])
plans = {}
for l in work: plans[l['id']] = plan(l)
work = [l for l in work if not (os.path.exists(ogg_path(l)) and BUILT.get(l['id'], {}).get('sig') == signature(plans[l['id']]))]
if args.limit: work = work[:args.limit]
if args.retry_weak:
    for l in work: RETRY |= {p for _, p in plans[l['id']] if p.failed()}
def want(l):
    for _, p in plans[l['id']]:
        p.tier = min(p.tier, l['tier'])
        if not p.done() and (not p.failed() or p in RETRY): queue.setdefault(p.key, p)
queue = collections.OrderedDict()
for l in work: want(l)
print('%d pages in the game, %d with a voice; %d pages to do, %d pieces to voice (%d characters)' % (len(ALL), sum(os.path.exists(ogg_path(l)) for l in ALL),
      len(work), len(queue), sum(len(p.text) for p in queue.values())), flush=True)
if args.dry:
    for l in work: print(l['id'], l['tier'], ' / '.join('%s: %s' % (p.who, p.engine) for _, p in plans[l['id']]))
    sys.exit(0)

import torch, torchaudio
torch.set_num_threads(1)
from zonos.model import Zonos
from zonos.conditioning import make_cond_dict
from zonos.speaker_cloning import SpeakerEmbeddingLDA
from fastgen import Fast
from takes import gen_text, run
import takes
dev = 'cuda'
if queue:
    model = Zonos.from_pretrained('Zyphra/Zonos-v0.1-transformer', device=dev)
    SR = model.autoencoder.sampling_rate; fast = Fast(model)
    lda = SpeakerEmbeddingLDA(device='cpu')
spk_cache = {}
def speaker(ref):
    if ref not in spk_cache:                                                  # (slow on the processor, so kept in the cache too)
        kept = os.path.join(args.cache, 'voices', '%s_%d.pt' % (ref, os.path.getsize(os.path.join(args.refs, ref))))
        if os.path.exists(kept): emb = torch.load(kept)
        else:
            w, sr = torchaudio.load(os.path.join(args.refs, ref)); _, emb = lda(w.to('cpu'), sr)
            os.makedirs(os.path.dirname(kept), exist_ok=True); torch.save(emb.detach().cpu(), kept)
        spk_cache[ref] = emb.unsqueeze(0).bfloat16().to(dev)
    return spk_cache[ref]

# ---- voicing --------------------------------------------------------------------------------------
SLOWER = [1.0, 1.0, 0.94, 0.94, 0.88, 0.88, 0.84, 0.84, 0.8]      # the delivery, try by try
KEEP = ('clean', 'listen', 'syl_s', 'heard', 'why', 'secs', 'stretched')
stats = collections.Counter(); t0 = time.time()
def rate_step(t): return SLOWER[min(t, len(SLOWER) - 1)]
def has_tail(p): return p.n_words > 2
def cond_of(p, t):
    """The engine's prompt for try t of a piece (its length depends only on the words)."""
    k = rate_step(t)
    if k not in p.cond:
        vec, rate, pstd = style(p.cast, p.how)
        with torch.inference_mode():
            p.cond[k] = model.prepare_conditioning(make_cond_dict(text=gen_text(p.engine, has_tail(p)), speaker=speaker(p.cast['ref']), language='en-us', emotion=vec,
                speaking_rate=rate * k, pitch_std=pstd, device=dev)).cpu()
    return p.cond[k]
def make(batch):
    """batch: [(piece, try)] -> [(piece, try, sound)]"""
    longest = max(len(p.engine) for p, _ in batch) + 14; slowest = min(p.cast['style'][1] for p, _ in batch)
    seed = int(hashlib.md5(''.join(p.key[:8] + str(t) for p, t in batch).encode()).hexdigest()[:7], 16)
    t1 = time.time(); conds = [cond_of(p, t) for p, t in batch]; t2 = time.time()
    torch.cuda.empty_cache()
    codes = fast.generate(conds, min(29.0, 3.0 + longest / (0.7 * slowest)), seed, [(len(p.engine) + 14) / p.cast['style'][1] for p, _ in batch]); t3 = time.time()
    out = []
    for (p, t), c in zip(batch, codes):
        with torch.inference_mode(): out.append((p, t, model.autoencoder.decode(c.to(dev)).cpu()[0] if c is not None else None))
    if True: print('batch of %d: prompts %.1f s, voices %.1f s, sound %.1f s' % (len(batch), t2 - t1, t3 - t2, time.time() - t3), flush=True)
    return out

def judged(p, t, res):
    """Takes in what a judge (takes.py) says of a take: the best so far is kept, a good one goes to the cache."""
    m, q, sound = res
    ok = not m['why']; p.tries += 1; stats['takes'] += 1
    if args.verbose: print('  %s try %d %s | %s' % (p.who, t + 1, '; '.join(m['why']) or 'ok', m['heard'][:100]), flush=True)
    if p.best is None or (ok, q) > (p.best[0], p.best[1]): p.best = (ok, q, m, sound)
    if ok and not p.done():
        os.makedirs(os.path.dirname(p.wav), exist_ok=True)
        open(p.wav + '.tmp', 'wb').write(sound); os.replace(p.wav + '.tmp', p.wav); stats['pieces'] += 1; stats['secs'] += m['secs']
        write_note(p, m)
    return ok
def write_note(p, m):
    e = {k: m[k] for k in KEEP if k in m}; e.update(who=p.who, text=p.text, engine=p.engine, tries=p.first + p.tries)
    json.dump(e, open(p.note, 'w'))

def join(l):
    """The pieces of a page, with pauses between them -> voice/<id>.ogg"""
    seq = plans[l['id']]; out = []
    for gap, p in seq:
        a, sr = torchaudio.load(p.wav)
        if gap: out.append(torch.zeros(1, int(gap * sr)))
        out.append(a)
    a = torch.cat(out, dim=1)
    with tempfile.TemporaryDirectory(prefix='ashvoice_') as d:
        w = os.path.join(d, 'a.wav'); torchaudio.save(w, a, sr); os.makedirs(args.out, exist_ok=True)
        run([FFMPEG, '-y', '-v', 'error', '-i', w, '-ac', '1', '-ar', str(OUT_SR), '-c:a', 'libvorbis', '-b:a', BITRATE, '-map_metadata', '-1', os.path.join(d, 'a.ogg')])
        shutil.move(os.path.join(d, 'a.ogg'), ogg_path(l))
    BUILT[l['id']] = {'sig': signature(seq), 'secs': round(a.shape[-1] / sr, 2), 'who': sorted(l['who'])}
    stats['pages'] += 1

waiting = {}                                    # piece key -> pages that want it
open_pages = {l['id']: l for l in work}
for l in work:
    for _, p in plans[l['id']]: waiting.setdefault(p.key, set()).add(l['id'])
def settle(p):
    """A piece is finished with (good, or out of tries): write what can be written."""
    for i in list(waiting.get(p.key, ())):
        l = open_pages.get(i)
        if not l: continue
        if not p.done():                         # it failed: smaller pieces, if there are any
            plans[i] = plan(l)
            for _, q in plans[i]:
                waiting.setdefault(q.key, set()).add(i); q.tier = min(q.tier, l['tier'])
                if not q.done() and not q.failed() and q.key not in queue and not q.busy: queue[q.key] = q
        if all(q.done() for _, q in plans[i]): join(l); del open_pages[i]
for l in work:
    if l['id'] in open_pages and all(q.done() for _, q in plans[l['id']]): join(l); del open_pages[l['id']]
save_built()

def pick():
    """The next batch: the piece that matters most, and those that matter next and are about as long. Too few: spare takes."""
    ks = sorted(queue.values(), key=lambda p: (p.tier, -p.tries))[:12 * args.batch]
    n = len(ks[0].engine); batch = sorted(ks, key=lambda p: (p.tier != ks[0].tier, abs(len(p.engine) - n)))[:args.batch]
    out = [(p, p.first + p.tries) for p in batch]; k = 0
    while len(out) < min(args.batch, 3 * len(batch)):          # spare places: a second and third take
        p = batch[k % len(batch)]; out.append((p, p.first + p.tries + 1 + k // len(batch))); k += 1
    return out

if queue:
    for p in queue.values():
        if p in RETRY and os.path.exists(p.note): p.first = json.load(open(p.note)).get('tries', 0)
    del sys.modules['__main__'].__file__                 # else each judge would run this whole file again, engine and all
    pool = cf.ProcessPoolExecutor(args.judges, mp_context=multiprocessing.get_context('spawn'), initializer=takes.start, initargs=(CAST['hint'], CAST['names'])); pending = {}; last = time.time()
    try:
        while queue or pending:
            late = args.minutes and time.time() - t0 > args.minutes * 60
            if late and not pending: print('time is up'); break
            if queue and not late and len(pending) < 2 * args.batch:
                batch = pick()
                for p, _ in batch: p.busy += 1; queue.pop(p.key, None)
                try: made = make(batch)
                except torch.OutOfMemoryError: made = None
                if made is None:                              # somebody else is using the card: smaller batches from here on
                    fast.K = fast.V = fast.codes = fast.mask = None; torch.cuda.empty_cache()
                    for p, _ in batch:
                        p.busy -= 1
                        if not p.busy: queue[p.key] = p
                    if args.batch <= 6: raise SystemExit('no room on the graphics card')
                    args.batch = max(6, args.batch * 2 // 3); print('the graphics card is full: batches of %d now' % args.batch, flush=True); time.sleep(5); continue
                for p, t, raw in made: pending[pool.submit(takes.judge_take, None if raw is None else raw.numpy(), SR, p.text, p.cast.get('fx', ''))] = (p, t)
            done = [f for f in pending if f.done()] or (list(cf.wait(list(pending), return_when=cf.FIRST_COMPLETED)[0]) if pending and (late or not queue or len(pending) >= 2 * args.batch) else [])
            for f in done:
                p, t = pending.pop(f); p.busy -= 1
                if isinstance(f.exception(), RuntimeError) and 'memory' in str(f.exception()):             # the card is full just now: this take is lost, no more
                    if args.batch > 12: args.batch = args.batch * 3 // 4
                    torch.cuda.empty_cache(); time.sleep(3)
                    if not p.busy: queue[p.key] = p
                    continue
                judged(p, t, f.result())
                if p.busy: continue
                if p.done(): settle(p)
                elif p.tries >= args.tries:
                    os.makedirs(os.path.dirname(p.note), exist_ok=True); write_note(p, p.best[2]); stats['weak'] += 1; RETRY.discard(p)
                    print('weak: %s: %s | %s | heard: %s' % (p.who, p.text, '; '.join(p.best[2]['why']), p.best[2]['heard']), flush=True); settle(p)
                elif not late: queue[p.key] = p
            if time.time() - last > 60:
                last = time.time(); save_built(); m = (last - t0) / 60
                print('%5.1f min: %d pages written, %d to go; %d pieces done, %d failed, %d to go (%.2f takes a piece, %.1f s of speech a second)' % (m, stats['pages'], len(open_pages),
                      stats['pieces'], stats['weak'], len(queue) + len({p.key for p, _ in pending.values()}), stats['takes'] / max(1, stats['pieces']), stats['secs'] / (last - t0)), flush=True)
    finally:
        save_built(); pool.shutdown(cancel_futures=True)

# ---- the end of it --------------------------------------------------------------------------------
missing = []
for l in ALL:
    if os.path.exists(ogg_path(l)): continue
    bad = [p for _, p in plan(l) if p.failed()]
    if bad: missing.append((l, bad))
with open(os.path.join(os.path.dirname(args.lines), 'weak.txt'), 'w') as f:
    f.write('Pages that stay text only: something in them failed the clarity check every time.\n')
    for l, bad in missing:
        f.write('\n%s  %s\n' % (l['id'], l['src']))
        for p in bad: e = json.load(open(p.note)); f.write('  %s: %s\n     heard: %s\n     why: %s\n' % (p.who, p.text, e['heard'], '; '.join(e['why'])))
files = glob.glob(os.path.join(args.out, '*.ogg'))
print('done in %.1f min: %d pages and %d pieces this time, %d pieces failed. %d of %d pages have a voice (%.1f MB); %d stay text only for now (weak.txt)' % (
    (time.time() - t0) / 60, stats['pages'], stats['pieces'], stats['weak'], sum(os.path.exists(ogg_path(l)) for l in ALL), len(ALL), sum(map(os.path.getsize, files)) / 1e6, len(missing)))
