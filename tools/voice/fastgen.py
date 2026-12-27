"""Zonos, many lines at a time. The library's own loop makes one batch of equally long prompts and spends its time in Python;
this one takes prompts of any length side by side (padded on the left, and masked), and records one step of the model as a
CUDA graph that is then only replayed. The sampling (min-p, repetition penalty, guidance, the delay between codebooks) is
the library's own, step for step. Used by generate.py and voice_search.py."""
import torch
from torch.nn import functional as F
from zonos.backbone._torch import apply_rotary_emb, precompute_freqs_cis

CFG, MIN_P, PENALTY = 2.0, 0.1, 3.0
STRETCH = 288                    # steps to a graph (86 are a second of sound)
class Fast:
    def __init__(s, model):
        s.m = model; b = model.backbone; c = b.config; s.layers = list(b.layers); s.dev = next(model.parameters()).device
        s.h, s.kv = c.attn_cfg['num_heads'], c.attn_cfg['num_heads_kv']; s.hd = c.d_model // s.h; s.r = s.h // s.kv
        s.freqs = precompute_freqs_cis(16384, s.hd).to(s.dev); s.eos, s.masked = model.eos_token_id, model.masked_token_id

    def _body(s, x, pos, mask, write):
        """x [N, S, D]; pos [N, S]; mask [N, 1, S, far]; write: the columns of the cache these steps go to"""
        n, S, _ = x.shape; f = s.freqs[pos]
        for i, l in enumerate(s.layers):
            a = l.mixer; q, k, v = a.in_proj(l.norm(x)).split([s.h * s.hd, s.kv * s.hd, s.kv * s.hd], dim=-1)
            q = apply_rotary_emb(q.view(n, S, s.h, s.hd), f); k = apply_rotary_emb(k.view(n, S, s.kv, s.hd), f)
            s.K[i].index_copy_(2, write, k.transpose(1, 2)); s.V[i].index_copy_(2, write, v.view(n, S, s.kv, s.hd).transpose(1, 2))
            # heads that share a key are asked as one longer row of questions: no copies of the cache
            q = q.view(n, S, s.kv, s.r, s.hd).permute(0, 2, 1, 3, 4).reshape(n, s.kv, S * s.r, s.hd)
            y = F.scaled_dot_product_attention(q, s.K[i][:, :, :s.far], s.V[i][:, :, :s.far], attn_mask=mask if S == 1 else mask.repeat_interleave(s.r, dim=2))
            y = y.view(n, s.kv, S, s.r, s.hd).permute(0, 2, 1, 3, 4).reshape(n, S, s.h * s.hd)
            x = x + a.out_proj(y); x = x + l.mlp(l.norm2(x))
        z = s.m.apply_heads(s.m.backbone.norm_f(x)[:, -1:, :]).squeeze(2).float()
        c, u = z.chunk(2); z = u + (c - u) * CFG
        z[..., 1025:] = -torch.inf
        return z
    def _sample(s, z, seen=None):
        if seen is not None:
            g = seen.clamp_max(z.shape[-1] - 1)
            k = torch.ones_like(z).scatter_reduce(2, g, torch.full_like(z, PENALTY), reduce='prod')
            z = torch.where(z <= 0, z * k, z / k)
        p = torch.softmax(z, dim=-1); p = p.masked_fill(p < MIN_P * p.amax(-1, keepdim=True), 0.0); p = p / p.sum(-1, keepdim=True)
        return torch.argmax(p / torch.empty_like(p).exponential_(1), dim=-1, keepdim=True)

    def _step(s):
        cur = s.codes.index_select(2, s.at - 1)
        x = s.m.embed_codes(cur).repeat(2, 1, 1)
        w = s.pre + s.at - 1
        s.mask.index_fill_(3, w, True)
        z = s._body(x, (w - s.pad).unsqueeze(1), s.mask[..., :s.far], w)
        z = z + s.bias
        t = s._sample(z, s.codes.index_select(2, torch.cat([s.at - 2, s.at - 1]).clamp_min(0)))
        ends = t[:, 0, 0] == s.eos
        s.left.copy_(torch.where(ends, s.left.clamp_max(9), s.left)); s.stop.logical_or_(ends)
        idx = (9 - s.left).clamp(max=8).unsqueeze(1); col = s.nine.unsqueeze(0)
        fixed = torch.where(col < idx, s.masked, torch.where(col == idx, s.eos, t[..., 0]))
        t = torch.where(s.stop.unsqueeze(1), fixed, t[..., 0])
        t = torch.where(s.nine.unsqueeze(0) >= s.at, s.masked, t)          # the delay: codebook k starts k steps late
        s.codes.index_copy_(2, s.at, t.unsqueeze(2)); s.left.sub_(1); s.at.add_(1)

    @torch.inference_mode()
    def generate(s, prefixes, seconds, seed, sizes=None):
        """prefixes: [2, P, D] each (with the prompt, without it). sizes: about how long each should come out, in any unit. -> per prompt the codes [1, 9, n], or None if it never came to an end"""
        torch.manual_seed(seed); torch.cuda.manual_seed(seed)
        B = len(prefixes); P = max(p.shape[1] for p in prefixes); steps = int(86 * seconds); L = P + steps + 12; N = 2 * B; d = s.dev
        s.K = torch.zeros(len(s.layers), N, s.kv, L, s.hd, dtype=torch.bfloat16, device=d); s.V = torch.zeros_like(s.K)
        pads = [P - p.shape[1] for p in prefixes]
        x = torch.stack([F.pad(p[h], (0, 0, w, 0)) for h in (0, 1) for p, w in zip(prefixes, pads)]).to(d)
        s.pad = torch.tensor(pads * 2, device=d); s.pre = P
        s.codes = torch.full((B, 9, steps + 12), s.masked, device=d)
        x = torch.cat([x, s.m.embed_codes(s.codes[:N, :, :1]).repeat(2, 1, 1)], dim=1); S = P + 1
        ok = torch.arange(L, device=d)[None, :] >= s.pad[:, None]                        # columns that are words, not padding
        tri = torch.arange(L, device=d)[None, :] <= torch.arange(S, device=d)[:, None]
        m = ok[:, None, None, :] & tri[None, None]
        m = m | torch.eye(S, L, dtype=torch.bool, device=d)[None, None]                   # (padding looks at itself, so nothing is a NaN)
        pos = (torch.arange(S, device=d)[None] - s.pad[:, None]).clamp_min(0)
        s.far = S; z = s._body(x, pos, m[..., :S], torch.arange(S, device=d))
        t = s._sample(z)[..., 0]
        s.nine = torch.arange(9, device=d); t[:, 1:] = s.masked; s.codes[:, :, 1] = t
        s.bias = torch.zeros_like(z); s.bias[:, 1:, s.eos] = -torch.inf
        s.mask = (ok & (torch.arange(L, device=d)[None] < S))[:, None, None, :].clone()
        s.left = torch.full((B,), steps, device=d); s.stop = torch.zeros(B, dtype=torch.bool, device=d); s.at = torch.tensor([2], device=d)
        # One graph sees the cache only as far as it will be filled while that graph is used: short looks back are quick ones.
        size = sizes or [1.0] * B; took = {}; done = 0; state = (s.codes, s.left, s.stop, s.at, s.mask)
        while done < steps:
            n = min(STRETCH, steps - done); s.far = min(L, P + 2 + done + n + 1)
            keep = [v.clone() for v in state]; s._step()                                 # (once by hand: everything is warmed up)
            for v, k in zip(state, keep): v.copy_(k)
            torch.cuda.synchronize(); g = torch.cuda.CUDAGraph()
            with torch.cuda.graph(g): s._step()
            for v, k in zip(state, keep): v.copy_(k)
            for i in range(n):
                g.replay(); done += 1
                if done % 24 == 0:
                    over = (s.left <= 0).tolist()
                    for k in range(B):
                        if over[k] and k not in took: took[k] = done / size[k]
                    slow = sorted(took.values())[len(took) // 2] if len(took) >= max(5, B // 3) else 1e9
                    if all(over[k] or done > 1.5 * slow * size[k] + 60 for k in range(B)): n = -1; break       # (those left are lost: they babble)
            torch.cuda.synchronize(); del g
            if n < 0: break
        torch.cuda.synchronize()
        codes = s.codes.cpu(); out = []
        for i in range(B):
            e = (codes[i, 0] == s.eos).nonzero().flatten()
            n = int(e[0]) - 1 if len(e) else 0
            if n < 10: out.append(None); continue
            c = torch.stack([codes[i, k, 1 + k:1 + k + n] for k in range(9)])
            out.append(c.masked_fill(c >= 1024, 0).unsqueeze(0))
        del s.K, s.V
        return out
