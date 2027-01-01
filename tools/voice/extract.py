"""Finds every page the text box can show, and writes tools/voice/lines.json.

    python3 tools/voice/extract.py [--report]        (--report: what was left out, and why)

Reads the GDScript itself. Every string expression in scripts/ is worked out as far as it can be without running the
game: "a" + "b", "x" if c else "y", "%s doesn't do doors" % NAME (constants and enums of plain values are looked up),
arrays of lines. Each choice gives a page of its own. What only the running game knows (a count, a time) is listed in
tools/voice/overrides.json ("fills": the finite ones spelled out; the rest stay text only).

A page is parted at "---" lines as the game does, and filed under Voice.page_id(): the first 12 hex digits of the md5
of its text, spaces and line ends counting as one space, as written in the source ({jump} and friends included).

A page is said in PARTS, each by one voice:  Name: "..."  is that person, without the name; everything else is the
narrator, quotes inside narration included. The parts are joined into one file per page.

Two lists looked up with the same index ([..][n] and [..][n]; SAYS[id][0] and NAMES[id]) go together: the first of one
is never shown with the second of the other. A page that the text allows but the game never comes to (the "" that is
there only so that counting starts at one) is named under "never" in overrides.json.

A popup for something picked up (GameState.found, a chest's or a cache's words; "silent_calls" and "silent_in" in
overrides.json) is a page like any other, so that it is measured, but it is marked "silent": it gets no recording.

What is not prose for the text box (toasts, prompts, objectives, menu words, control tips) is left out: see UI_CALLS, and
"skip" in overrides.json. A line voiced although nothing shows it costs a little disk; a page shown without a file is
written to user://voice_missing.txt by the game when it is run with "-- voicelog".
"""
import glob, hashlib, itertools, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE))
OV = json.load(open(os.path.join(HERE, 'overrides.json')))

# ---------------------------------------------------------------- tokens
TOK = re.compile(r'''(?P<com>\#[^\n]*)|(?P<cont>\\\n)|(?P<str>[&^]?(?:"""(?:[^\\]|\\.)*?"""|"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*'))
|(?P<num>\d[\d_]*(?:\.\d+)?(?:e-?\d+)?)|(?P<id>[A-Za-z_]\w*)|(?P<nl>\n)|(?P<ws>[ \t\r]+)|(?P<op>:=|==|!=|<=|>=|->|\+=|-=|\*=|/=|%=|&&|\|\||\*\*|<<|>>|.)''', re.X | re.S)
ESC = {'n': '\n', 't': '\t', '"': '"', "'": "'", '\\': '\\', 'r': '\r'}
def unquote(s):
    s = s.lstrip('&^')
    s = s[3:-3] if s.startswith('"""') else s[1:-1]
    return re.sub(r'\\(u[0-9a-fA-F]{4}|.)', lambda m: chr(int(m.group(1)[1:], 16)) if m.group(1)[0] == 'u' and len(m.group(1)) == 5 else ESC.get(m.group(1), m.group(1)), s, flags=re.S)

class T:
    __slots__ = ('k', 'v', 'line', 'depth', 'mate', 'col', 'ends')
    def __init__(s, k, v, line, col=9): s.k, s.v, s.line, s.depth, s.mate, s.col, s.ends = k, v, line, 0, -1, col, False

def tokens(src):
    out, line, stack = [], 1, []
    for m in TOK.finditer(src):
        k, v = m.lastgroup, m.group(0)
        if k not in ('com', 'cont', 'ws'):
            if not (k == 'nl' and (not out or out[-1].k == 'nl')):
                t = T(k, unquote(v) if k == 'str' else v, line, m.start() - src.rfind('\n', 0, m.start()) - 1); i = len(out)
                if k == 'op' and v in ')]}' and stack: o = stack.pop(); out[o].mate = i; t.mate = o
                t.depth = len(stack)
                if k == 'op' and v in '([{': stack.append(i)
                out.append(t)
        line += v.count('\n')
    # Inside brackets a line end means nothing - except in the body of a function written there, where it ends a statement.
    opened = []
    for i, t in enumerate(out):
        if t.k == 'op' and t.v in '([{': opened.append(i)
        elif t.k == 'op' and t.v in ')]}' and opened: opened.pop()
        elif t.k == 'id' and t.v == 'func' and opened:
            j = i + 1
            while j < len(out) and not (out[j].k == 'op' and out[j].v == ':' and out[j].depth == t.depth): j += 1
            if j + 1 < len(out) and out[j + 1].k == 'nl':
                for q in range(j + 1, max(j + 1, out[opened[-1]].mate)):
                    if out[q].k == 'nl' and out[q].depth == t.depth: out[q].ends = True
        t.ends = t.ends or t.k == 'nl' and t.depth == 0
    return out

# ---------------------------------------------------------------- string expressions
UNK = object()            # a value only the game knows
CONSTS = {}               # 'NAME' (same file first) / 'Class.NAME' -> value

class Eval:
    """Works out the tokens [a, b) as an expression: a list of the values it may have (UNK among them)."""
    def __init__(s, toks, a, b, scope): s.all = toks; s.a = a; s.t = [x for x in toks[a:b] if x.k != 'nl']; s.i = 0; s.scope = scope
    def p(s, o=0): return s.t[s.i + o] if s.i + o < len(s.t) else T('end', '', 0)
    def eat(s, v):
        if s.p().k in ('op', 'id') and s.p().v == v: s.i += 1; return True
        return False
    def full(s):
        r = s.tern()
        return r if s.i >= len(s.t) else None
    def tern(s):
        a = s.cond()
        if s.eat('if'):
            s.cond()
            if s.eat('else'): return a + s.tern()
            return [UNK]
        return a
    def cond(s):
        a = s.add(); 
        while s.p().v in ('==', '!=', '<', '>', '<=', '>=', 'and', 'or', 'in', 'not', 'is', 'as', '&&', '||', '&', '|') and s.p().k != 'str' and s.p().k != 'end':
            op = s.p().v; s.i += 1
            if op == 'as': s.add(); continue
            if op == 'not': s.eat('in')
            if op == 'is': s.eat('not')
            s.add(); a = [UNK]
        return a
    def add(s):
        a = s.mul()
        while s.p().k == 'op' and s.p().v in '+-':
            op = s.p().v; s.i += 1; b = s.mul()
            a = cap([(x + y if op == '+' and isinstance(x, str) and isinstance(y, str) else gap(x, y)) for x in a for y in b])
        return a
    def mul(s):
        a = s.un()
        while s.p().k == 'op' and s.p().v in ('*', '/', '%', '**', '<<', '>>'):
            op = s.p().v; s.i += 1; b = s.un()
            a = cap([fmt(x, y) if op == '%' and isinstance(x, str) else UNK for x in a for y in b])
        return a
    def un(s):
        if s.p().k == 'op' and s.p().v in ('-', '+', '!', '~'):
            m = s.p().v; s.i += 1; r = s.un()
            return [-x if m == '-' and isinstance(x, (int, float)) else UNK for x in r]
        if s.p().k == 'id' and s.p().v in ('not', 'await'): s.i += 1; s.un() ; return [UNK]
        return s.post(s.prim())
    def group(s, close):
        """The comma-parted values up to `close`."""
        out = []
        while not s.eat(close):
            if s.p().k == 'end': return out
            before = s.i
            if s.p().v == 'func' and s.p().k == 'id': s.skip_to(close); out.append([UNK]); continue
            v = s.tern()
            if s.p().k == 'op' and s.p().v in (':', '='): s.i += 1; k = v; v = s.tern(); v = [('kv', k[0], x) for x in v]
            out.append(v)
            if not s.eat(','):
                if s.p().v != close or s.p().k != 'op': s.skip_to(close)
            if s.i == before: s.i += 1
        return out
    def skip_to(s, close):
        d = 0
        while s.p().k != 'end':
            if s.p().k == 'op':
                if s.p().v in '([{': d += 1
                elif s.p().v in ')]}':
                    if d == 0: return
                    d -= 1
                elif s.p().v == ',' and d == 0: s.i += 1; return
            s.i += 1
    def prim(s):
        t = s.p(); s.i += 1
        if t.k == 'str': return [t.v]
        if t.k == 'num': return [float(t.v) if '.' in t.v or 'e' in t.v else int(t.v.replace('_', ''))]
        if t.k == 'id':
            if t.v in ('true', 'false', 'null'): return [t.v == 'true']
            name = t.v
            if name in s.scope.locals: return list(s.scope.locals[name])
            v = CONSTS.get((s.scope.file, name), None)
            return [v] if v is not None else s.local(name) or [('name', name)]
        if t.k == 'op' and t.v == '(': 
            g = s.group(')'); return g[0] if len(g) == 1 else [UNK]
        if t.k == 'op' and t.v == '[':
            g = s.group(']')
            if all(len(x) == 1 for x in g): return [[x[0] for x in g]]
            n = 1
            for x in g: n *= len(x)
            return [list(c) for c in itertools.product(*g)] if n <= 64 else [[UNK for x in g]]
        if t.k == 'op' and t.v == '{':
            g = s.group('}'); d = {}
            for e in g:
                for kv in e:
                    if isinstance(kv, tuple) and kv[0] == 'kv' and isinstance(kv[1], (str, int)): d.setdefault(kv[1], []).append(kv[2])
            return [('dict', d)]
        return [UNK]
    def local(s, name):
        """The values of a variable of the function we are in, from the line that makes it."""
        if s.scope.deep > 3: return None
        ts = s.all; j = s.a - 1
        while j > 0 and not (ts[j].k == 'id' and ts[j].v == 'func' and ts[j].col == 0):
            if ts[j].k == 'id' and ts[j].v == 'for' and ts[j + 1].v == name:                          # for step: Array in [[..], [..]]:
                e = j + 2
                while e < len(ts) and not (ts[e].k == 'id' and ts[e].v == 'in') and ts[e].k != 'nl': e += 1
                b = e + 1
                while b < len(ts) and not (ts[b].k == 'op' and ts[b].v == ':' and ts[b].depth == ts[j].depth): b = ts[b].mate if ts[b].k == 'op' and ts[b].v in '([{' and ts[b].mate > b else b + 1
                sub = Scope(s.scope.file); sub.deep = s.scope.deep + 1
                v = Eval(ts, e + 1, b, sub).full()
                return v[0] if v and len(v) == 1 and isinstance(v[0], list) else None
            if ts[j].k == 'id' and ts[j].v == 'var' and ts[j + 1].v == name and ts[j + 1].k == 'id':
                d = ts[j].depth; e = j + 2
                while e < len(ts) and not (ts[e].k == 'op' and ts[e].v in ('=', ':=')) and ts[e].k != 'nl': e += 1
                if ts[e].k == 'nl': return None
                b = e + 1
                while b < len(ts) and not (ts[b].k == 'nl' and ts[b].depth <= d): b = ts[b].mate if ts[b].k == 'op' and ts[b].v in '([{' and ts[b].mate > b else b + 1
                sub = Scope(s.scope.file); sub.deep = s.scope.deep + 1; vals = Eval(ts, e + 1, b, sub).full()
                for q in range(b, s.a):                               # and what it is changed to on the way
                    if ts[q].k == 'id' and ts[q].v == name and ts[q - 1].v != '.' and ts[q + 1].k == 'op' and ts[q + 1].v in ('=', '+=', ':='):
                        if ts[q + 1].v == '+=' or vals is None: return None
                        d = ts[q].depth; b = q + 2
                        while b < len(ts) and not (ts[b].k == 'nl' and ts[b].depth <= d): b = ts[b].mate if ts[b].k == 'op' and ts[b].v in '([{' and ts[b].mate > b else b + 1
                        more = Eval(ts, q + 2, b, sub).full(); vals = cap(vals + more) if more else None
                return vals
            j -= 1
        return None
    def post(s, a):
        while s.p().k == 'op' and s.p().v in '.([':
            op = s.p().v; s.i += 1
            if op == '.':
                n = s.p().v; s.i += 1; b = []
                call = s.p().k == 'op' and s.p().v == '('
                args = []
                if call: s.i += 1; args = s.group(')')
                for x in a:
                    if isinstance(x, tuple) and x[0] == 'name' and not call:
                        v = CONSTS.get(x[1] + '.' + n); b.append(v if v is not None else UNK)
                    elif isinstance(x, tuple) and x[0] == 'dict' and call and n == 'get' and args:
                        k = args[0][0]; b += x[1].get(k, args[1] if len(args) > 1 else [UNK]) if isinstance(k, (str, int)) else [v for vs in x[1].values() for v in vs]
                    elif isinstance(x, str) and call and n in ('to_upper', 'to_lower', 'strip_edges', 'capitalize'):
                        b.append({'to_upper': x.upper(), 'to_lower': x.lower(), 'strip_edges': x.strip(), 'capitalize': x.capitalize()}[n])
                    elif isinstance(x, str) and call and n == 'split' and args: b.append(x.split(args[0][0]) if isinstance(args[0][0], str) else UNK)
                    elif isinstance(x, list) and n == 'pick_random': b += x
                    else: b.append(UNK)
                a = b
            elif op == '(':
                args = s.group(')')
                a = args[0] if len(args) == 1 and a and a[0] == ('name', 'str') else [UNK]
            else:
                at = s.i; ix = s.group(']'); k = ix[0] if ix else [UNK]; b = []
                name = ' '.join(str(t.v) for t in s.t[at:s.i - 1])
                if len(k) == 1 and not isinstance(k[0], (int, str)) and name:       # (the same unknown index means the same choice)
                    if name in s.scope.pins: k = [s.scope.pins[name]]
                    else:
                        for x in a:
                            if isinstance(x, list): s.scope.asked.setdefault(name, []).append(range(len(x)))
                            elif isinstance(x, tuple) and x[0] == 'dict': s.scope.asked.setdefault(name, []).append(list(x[1]))
                for x in a:
                    for y in k:
                        if isinstance(x, list): b += [x[y]] if isinstance(y, int) and -len(x) <= y < len(x) else x
                        elif isinstance(x, tuple) and x[0] == 'dict': b += x[1].get(y, [UNK]) if isinstance(y, (str, int)) else [v for vs in x[1].values() for v in vs]
                        else: b.append(UNK)
                a = b
        return cap(a)

class Gap(str):
    """A text with a hole in it that only the game can fill."""
def gap(x, y):
    f = lambda v: v if isinstance(v, str) else '\x00'
    return Gap(f(x) + f(y)) if isinstance(x, str) or isinstance(y, str) else UNK
def cap(v):
    out = []
    for x in v:
        if not any(x is y or (type(x) == type(y) and x == y) for y in out): out.append(x)
    return out[:400]
def fmt(f, a):
    a = list(a) if isinstance(a, list) else [a]; n = [0]; hole = [isinstance(f, Gap)]
    def one(m):
        if m.group(0) == '%%': return '%'
        v = a[n[0]] if n[0] < len(a) else UNK; n[0] += 1
        if isinstance(v, (str, int, float)) and not isinstance(v, bool):
            try: return m.group(0).replace('s', 's') % v
            except (TypeError, ValueError): pass
        hole[0] = True; return '\x00'
    r = re.sub(r'%%|%[-+0 ]*\d*(?:\.\d+)?[sdfcxv]', one, f)
    return Gap(r) if hole[0] else r

class Scope:
    def __init__(s, file): s.file, s.locals, s.deep, s.pins, s.asked = file, {}, 0, {}, {}

def values(ts, a, b, file):
    """All an expression may be; an index that is used more than once is given one value at a time."""
    sc = Scope(file); vals = Eval(ts, a, b, sc).full()
    twice = [n for n, ks in sc.asked.items() if len(ks) > 1]
    if vals is None or not twice: return vals
    out = []
    for combo in itertools.product(*[sorted({k for ks in sc.asked[n] for k in ks}, key=str) for n in twice]):
        one = Scope(file); one.pins = dict(zip(twice, combo)); out += Eval(ts, a, b, one).full() or []
    return cap(out)

# ---------------------------------------------------------------- where a string stands
UI_CALLS = set(OV['ui_calls'])
SILENT_CALLS = set(OV['silent_calls'])
POPUP_STARTS = r'You (found|got|bought|gained) '     # (GameState.POPUP_STARTS: such a page is a popup wherever it is shown)     # popups for what is picked up: shown, never said (GameState.found)
STARTERS = {'return', 'in', 'and', 'or', 'not', 'if', 'elif', 'else', 'match', 'while', 'await', 'const', 'var', 'when'}
def region(ts, i):
    """The widest expression around the string at i: [a, b), and what it is given to."""
    a, b = i, i + 1
    while True:
        cond = False                                               # (between the if and the else of "x" if a == b else "y")
        while a > 0:                                               # leftwards on this level
            p = ts[a - 1]
            if p.k == 'id' and p.v == 'else': cond = True
            elif cond and p.k == 'id' and p.v == 'if': cond = False; a -= 1; continue
            elif cond and (p.k == 'id' or p.k == 'op' and p.v in ('==', '!=', '<', '>', '<=', '>=')): a -= 1; continue
            if p.k == 'nl' and not p.ends: a -= 1; continue
            if p.k == 'nl' or (p.k == 'op' and p.v in (',', '=', ':=', ':', '+=', '(', '[', '{', '->')) or (p.k == 'id' and p.v in ('return', 'in', 'match', 'when', 'and', 'or', 'not')): break
            if p.k == 'op' and p.v in ('==', '!=', '<', '>', '<=', '>='): break
            if p.k == 'id' and p.v in ('if', 'elif', 'while') and (a < 2 or ts[a - 2].k == 'nl' and ts[a - 2].ends): break
            a = p.mate if p.k == 'op' and p.v in ')]}' and p.mate >= 0 else a - 1
        cond = False
        while b < len(ts):
            n = ts[b]
            if n.k == 'id' and n.v in ('if', 'else'): cond = n.v == 'if'
            elif cond and (n.k == 'id' or n.k == 'op' and n.v in ('==', '!=', '<', '>', '<=', '>=')): b += 1; continue
            if n.k == 'nl' and not n.ends: b += 1; continue
            if n.k == 'nl' or (n.k == 'op' and n.v in (',', '=', ':=', ':', ')', ']', '}', '==', '!=')): break
            if n.k == 'id' and n.v in ('and', 'or'): break
            b = n.mate + 1 if n.k == 'op' and n.v in '([{' and n.mate > b else b + 1
        o = a - 1                                                  # a bracket that only groups, or an array that is indexed on the spot: look wider
        if o >= 0 and ts[o].k == 'op' and ts[o].v == '(' and not (o > 0 and (ts[o - 1].k == 'id' and ts[o - 1].v not in STARTERS or ts[o - 1].v in (')', ']') and ts[o - 1].k == 'op')) and ts[o].mate >= b:
            a, b = o, ts[o].mate + 1; continue
        # inside an array: when the array is itself part of a bigger string expression ([a, b][i], "..." % [..]), widen
        o = enclosing(ts, i if a == i else a)
        if o >= 0 and ts[o].v in '[{' and ts[o].mate > 0:
            nx = ts[ts[o].mate + 1] if ts[o].mate + 1 < len(ts) else None; pv = ts[o - 1] if o else None
            if (nx and nx.k == 'op' and nx.v in '[' ) or (ts[o].v == '{' and nx and nx.k == 'op' and nx.v == '.') or (pv and pv.k == 'op' and pv.v == '%'):
                a, b = o, ts[o].mate + 1; continue
        return a, b
def enclosing(ts, i):
    d = ts[i].depth; j = i - 1
    while j >= 0:
        if ts[j].k == 'op' and ts[j].v in '([{' and ts[j].depth < d and (ts[j].mate > i or ts[j].mate < 0): return j
        j -= 1
    return -1
def given_to(ts, a):
    """(name of the call the expression is an argument of, which argument)"""
    o = enclosing(ts, a)
    while o >= 0 and ts[o].v != '(': o = enclosing(ts, o)
    if o < 0: return '', 0
    d = ts[o].depth + 1
    arg = sum(1 for t in ts[o + 1:a] if t.k == 'op' and t.v == ',' and t.depth == d)
    n = []; j = o - 1
    while j >= 0 and (ts[j].k == 'id' or ts[j].v == '.') and len(n) < 3: n.insert(0, ts[j].v); j -= 1
    return ''.join(n), arg

# ---------------------------------------------------------------- text
def page_id(t): return hashlib.md5(re.sub(r'\s+', ' ', t).strip().encode()).hexdigest()[:12]
def pages(t): return [p for p in t.split('\n---\n') if p.strip()]
LABEL = re.compile(r'(?:(?<=\n)|^)([A-Z][\w\'’.\- ]{1,40}?)(, [^:"\n]{2,60}| \([^)\n]{2,60}\))?: (?:\([^)\n]{2,60}\) )?"')
def parts(t, src):
    """-> [[speaker, text], ...]"""
    names = OV['names']; out = []; i = 0
    t = t.strip(); who = None                    # whose the quotes without a name are: the last one named on the page,
    for r in OV['quotes']:                       # or whoever overrides.json says
        if src.startswith(r[0]) and re.search(r[1], t): who = r[2]; break
    def tell(x):
        bits = re.split(r'"([^"]*)"?', x) if who else [x]
        for k, y in enumerate(bits):
            if re.search(r'[A-Za-z0-9]', y): out.append([who if k % 2 else 'narrator', y.strip()])
    for m in LABEL.finditer(t):
        if m.start() < i or m.group(1) not in names: continue
        tell(t[i:m.start()]); who = names[m.group(1)]
        e = t.find('"', m.end()); e = len(t) if e < 0 else e
        out.append([who, t[m.end():e]]); i = e + 1
    tell(t[i:])
    return out

PROSE = re.compile(r"[A-Za-z']+(?:[ ,;:.!?\-]+[A-Za-z']+)")
def prose(t, told=False):
    if LABEL.match(t.strip()) or told and re.search(r'[a-z]{2}|[A-Z]{3}', t): return True
    if not PROSE.search(t) or 'res://' in t or 'user://' in t: return False
    return len(t) >= 12 and (bool(re.search(r'[.!?"\')…]\s*$', t.strip())) or len(t) > 60 or '\n' in t)

def main():
    files = sorted(glob.glob(os.path.join(ROOT, 'scripts', '**', '*.gd'), recursive=True))
    toks = {f: tokens(open(f, encoding='utf-8').read()) for f in files}
    # constants, twice over (they may lean on each other)
    for _ in range(3):
        for f, ts in toks.items():
            cls = next((ts[i + 1].v for i, t in enumerate(ts[:-1]) if t.k == 'id' and t.v == 'class_name'), None)
            if f.endswith('game_state.gd'): cls = 'GameState'
            for i, t in enumerate(ts):
                if t.k == 'id' and t.v == 'const' and i + 2 < len(ts):
                    j = i + 2; d = t.depth
                    while j < len(ts) and not (ts[j].k == 'op' and ts[j].v in ('=', ':=')): j += 1
                    e = j + 1
                    while e < len(ts) and not (ts[e].k == 'nl' and ts[e].depth <= d): e = ts[e].mate if ts[e].k == 'op' and ts[e].v in '([{' and ts[e].mate > e else e + 1
                    try: v = Eval(ts, j + 1, e, Scope(f)).full()
                    except RecursionError: v = None
                    if v and len(v) == 1 and v[0] is not UNK and not (isinstance(v[0], tuple) and v[0][0] == 'name'):
                        CONSTS[(f, ts[i + 1].v)] = v[0]
                        if cls: CONSTS[cls + '.' + ts[i + 1].v] = v[0]
    found, left, holes, never = {}, [], {}, set()
    squash = lambda t: re.sub(r'[^a-z]', '', t.lower())
    for f, ts in toks.items():
        rel = os.path.relpath(f, os.path.join(ROOT, 'scripts')); done = set(); fn = ''
        if rel in OV['skip_files']: continue
        for i, t in enumerate(ts):
            if t.k == 'id' and t.v == 'func' and i + 1 < len(ts) and ts[i + 1].k == 'id': fn = ts[i + 1].v
            if t.k == 'id' and t.v in ('const', 'var') and t.col == 0: fn = ts[i + 1].v
            if t.k != 'str': continue
            a, b = region(ts, i)
            if (a, b) in done: continue
            done.add((a, b))
            if a > 1 and ts[a - 1].v == ':' and ts[a - 2].k == 'str' and ts[a - 2].v in ('what', 'name', 'title'): continue       # (labels in a shop)
            call, arg = given_to(ts, a); tail = call.split('.')[-1]
            vals = values(ts, a, b, f)
            if vals is None: vals = [t.v]
            flat = []
            def walk(v):
                if isinstance(v, str): flat.append(v)
                elif isinstance(v, list): [walk(x) for x in v]
                elif isinstance(v, tuple) and v[0] == 'dict': [walk(x) for xs in v[1].values() for x in xs]
            for v in vals: walk(v)
            src = '%s:%s' % (rel[:-3], fn)
            for v in flat:
                tablet = bool(re.fullmatch(r'T_[A-Z0-9_]+', fn)) and t.depth == 0       # (const T_MILL := "THE WATER WHEEL": a carving, however short)
                if not prose(v, tablet or tail in ('show_message', 'say', '_say', 'tell') and arg == 0 and not re.fullmatch(r'[a-z0-9_]*', v)): continue
                if src in OV['skip_in'] or any(src.startswith(x) for x in OV['skip_in']): continue
                ui = call in UI_CALLS or tail in UI_CALLS or '%s#%d' % (tail, arg) in UI_CALLS or any(re.search(p, v) for p in OV['skip'])
                if not ui and not tablet and not re.search(r'[.!?"\')\n]', v): ui = True         # (no stop, no quote, one line: a goal or a name)
                if ui: left.append((src, call, arg, v)); continue
                hush = call in SILENT_CALLS or tail in SILENT_CALLS or '%s#%d' % (tail, arg) in SILENT_CALLS or '%s#%d' % (call, arg) in SILENT_CALLS or any(src == x or src.startswith(x + ':') for x in OV['silent_in'])
                for pg in pages(v):
                    pg = pg.strip()
                    pg = re.sub(r'%\d*\.?\d*[sdf]', '\x00', pg)
                    if '\x00' in pg: holes.setdefault(pg, (src, t.line, hush)); continue
                    if len(re.findall(r'\w+', pg)) < 1: continue
                    if any(src == w and re.search(r, pg) for w, r in OV['never']): never.add(squash(pg)); continue
                    e = found.setdefault(page_id(pg), {'text': pg, 'src': src, 'line': t.line, 'call': call, 'silent': hush})
                    e['silent'] = e['silent'] and hush                  # (said, if it is said anywhere)
    filled = set(); gone = set()
    for h, (src, line, hush) in list(holes.items()):
        for mark, *vals in OV['fills']:
            if mark not in h: continue
            filled.add(mark); sets = []
            for v in vals:
                if isinstance(v, str) and v.startswith('@'):          # what another function returns
                    got = [e for e in found.values() if e['src'].endswith(v[1:])]; gone |= {page_id(e['text']) for e in got}; sets.append([e['text'] for e in got])
                elif isinstance(v, str): x, y = v.split('..'); sets.append([str(n) for n in range(int(x), int(y) + 1)])
                else: sets.append(v)
            for combo in itertools.product(*sets):
                pg = h
                for c in combo:
                    for d in (c if isinstance(c, list) else [c]): pg = pg.replace('\x00', d, 1)
                if '\x00' not in pg: found.setdefault(page_id(pg), {'text': pg, 'src': src, 'line': line, 'call': '', 'silent': hush}); holes.pop(h, None)
            break
    for k in gone: found.pop(k, None)
    for k, e in list(found.items()):                         # words that are only ever shown with a name before them
        if any(page_id('%s: "%s"' % (n, e['text'])) in found for n in ('Flick',)): found.pop(k)
    for r in OV['extra']:
        found.setdefault(page_id(r), {'text': r, 'src': 'extra', 'line': 0, 'call': ''})
    for m in OV['fills']:
        if m[0] not in filled: print('nothing in the game matches the fill', repr(m[0]))
    prio = OV['tiers']; lines = []
    for k, e in found.items():
        resay = next((v for m, v in OV['resay'] if e['text'] == m or len(m) > 24 and e['text'].startswith(m)), None)
        if resay == '': continue
        say = re.sub(r'\{([a-z_]+)\}', lambda m: OV['keys'].get(m.group(1), m.group(0)), resay or e['text'])
        if re.search(r'\{[a-z_]+\}', say): left.append((e['src'], 'KEYS', 0, e['text'])); continue
        ps = parts(say, e['src'])
        if not ps: continue
        who = [p[0] for p in ps]
        tier = min([n for n, pats in enumerate(prio, 1) if any(re.search(p, e['src']) for p in pats)] or [len(prio) + 1])
        if tier > 3 and set(who) != {'narrator'}: tier = 3
        lines.append({'id': k, 'text': e['text'], 'parts': ps, 'speaker': next((w for w in who if w != 'narrator'), 'narrator'), 'tier': tier, 'src': e['src']})
        if e.get('silent') or set(who) == {'narrator'} and any(e['src'] == x for x in OV['silent_narration_in']) or re.match(POPUP_STARTS, e['text']): lines[-1]['silent'] = True
    # nothing may slip through unseen: every piece of prose in the source must have turned up somewhere
    known = squash(' '.join([e['text'] for e in found.values()] + list(holes) + [x[3] for x in left])) + ''.join(never) + squash(' '.join(OV['skip_text']))
    for f, ts in toks.items():
        rel = os.path.relpath(f, os.path.join(ROOT, 'scripts'))
        if rel in OV['skip_files']: continue
        for i, t in enumerate(ts):
            if t.k == 'str' and prose(t.v) and not any(re.search(p, t.v) for p in OV['skip']) and not (i > 1 and ts[i - 1].v == ':' and ts[i - 2].k == 'str' and ts[i - 2].v in ('what', 'name', 'title')):
                for pg in pages(t.v):
                    k = squash(re.split(r'%[\d.]*[sdf]|\{', pg)[0])[:30]
                    if len(k) > 8 and k not in known: print('  not taken in: %s:%d  %r' % (rel, t.line, pg[:90]))
    lines.sort(key=lambda l: l['tier'])
    out = os.path.join(HERE, 'lines.json')
    json.dump(lines, open(out + '.tmp', 'w'), indent=1, ensure_ascii=False); os.replace(out + '.tmp', out)
    chars = {}
    for l in lines:
        if l.get('silent'): continue
        for s, x in l['parts']: c = chars.setdefault(s, [0, 0]); c[0] += 1; c[1] += len(x)
    print('%d pages (%d of them silent popups), %d characters of speech' % (len(lines), sum(1 for l in lines if l.get('silent')), sum(c[1] for c in chars.values())))
    for s, c in sorted(chars.items(), key=lambda x: -x[1][1]): print('  %-14s %4d parts %7d characters' % (s, c[0], c[1]))
    print('by tier:', {n: sum(l['tier'] == n for l in lines) for n in sorted({l['tier'] for l in lines})})
    unlabelled = {}
    for l in lines:
        for m in LABEL.finditer(l['text']):
            if m.group(1) not in OV['names']: unlabelled.setdefault(m.group(1), []).append(l['src'])
    if unlabelled: print('names with no voice (read by the narrator, label and all):', {k: (len(v), v[0]) for k, v in unlabelled.items()})
    if '--report' in sys.argv:
        print('\n== shapes with a hole only the game can fill'); [print('  %s:%d  %r' % (s[0], s[1], h)) for h, s in holes.items()]
        print('\n== left out as interface text'); [print('  %s %s#%d  %r' % (s, c, n, v[:110])) for s, c, n, v in left]
if __name__ == '__main__': main()
