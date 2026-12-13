"""Küçük, türevlenebilir (tanh) çok katmanlı ağ; saf NumPy.
Çıkışlar: her ufuk için [nokta tahmin, q10, q90] (hedef birimi: (y - mevcut)/SC).
"""
import numpy as np

SC = 40.0


class MLP:
    def __init__(self, nin, hidden=(64, 32), nout=6, seed=0):
        r = np.random.default_rng(seed)
        dims = [nin, *hidden, nout]
        self.W = [r.normal(0, np.sqrt(1.0 / dims[i]), (dims[i], dims[i + 1])) for i in range(len(dims) - 1)]
        self.b = [np.zeros(dims[i + 1]) for i in range(len(dims) - 1)]
        self.mu = np.zeros(nin); self.sd = np.ones(nin)

    def forward(self, Xs, keep=False):
        a = Xs; acts = [a]
        for i in range(len(self.W) - 1):
            a = np.tanh(a @ self.W[i] + self.b[i]); acts.append(a)
        out = a @ self.W[-1] + self.b[-1]
        return (out, acts) if keep else out

    def predict(self, X):
        return self.forward((X - self.mu) / self.sd)

    def jac(self, X, o):
        """d çıkış_o / d X (ham girdi uzayında, çıkış birimi: mg/dL)."""
        Xs = (X - self.mu) / self.sd
        out, acts = self.forward(Xs, keep=True)
        d = np.repeat(self.W[-1][:, o][None, :], len(X), 0)
        for i in range(len(self.W) - 2, -1, -1):
            d = d * (1 - acts[i + 1] ** 2)
            d = d @ self.W[i].T
        return d / self.sd * SC

    def get(self):
        return [w.copy() for w in self.W], [b.copy() for b in self.b]

    def set(self, st):
        self.W = [w.copy() for w in st[0]]; self.b = [b.copy() for b in st[1]]


def loss_grad(out, T, Y, qs, w_point):
    """out,T: (B,nout). Sütun düzeni: ufuk başına (nokta, q_lo, q_hi).
    T: ölçeklenmiş hedef. Y: ham hedef (ağırlık için). Döner: kayıp, d_out."""
    B, no = out.shape
    d = np.zeros_like(out); L = 0.0
    for h in range(no // 3):
        c = 3 * h
        e = out[:, c] - T[:, h]
        w = w_point[:, h]
        L += np.mean(w * e ** 2); d[:, c] = 2 * w * e / B
        for j, q in enumerate(qs):
            u = T[:, h] - out[:, c + 1 + j]
            L += np.mean(np.where(u >= 0, q * u, (q - 1) * u))
            d[:, c + 1 + j] = np.where(u >= 0, -q, 1 - q) / B
    return L, d


def train(Xtr, Ttr, Wtr, Xva, Tva, Wva, hidden=(64, 32), epochs=18, bs=512, lr=2e-3, seed=0, l2=1e-6, verbose=False):
    qs = (0.1, 0.9)
    net = MLP(Xtr.shape[1], hidden, Ttr.shape[1] * 3, seed)
    net.mu = Xtr.mean(0); net.sd = Xtr.std(0) + 1e-6
    Xs = ((Xtr - net.mu) / net.sd).astype(np.float64)
    Xv = ((Xva - net.mu) / net.sd).astype(np.float64)
    r = np.random.default_rng(seed + 1)
    m = [np.zeros_like(w) for w in net.W] + [np.zeros_like(b) for b in net.b]
    v = [np.zeros_like(x) for x in m]
    t = 0; best = (1e18, net.get())
    n = len(Xs); nl = len(net.W)
    for ep in range(epochs):
        lr_e = lr * (0.5 * (1 + np.cos(np.pi * ep / epochs)) * 0.9 + 0.1)
        perm = r.permutation(n)
        for s in range(0, n - bs + 1, bs):
            ix = perm[s:s + bs]
            out, acts = net.forward(Xs[ix], keep=True)
            L, d = loss_grad(out, Ttr[ix], None, qs, Wtr[ix])
            gW = [None] * nl; gb = [None] * nl
            for i in range(nl - 1, -1, -1):
                gW[i] = acts[i].T @ d + l2 * net.W[i]; gb[i] = d.sum(0)
                if i > 0:
                    d = (d @ net.W[i].T) * (1 - acts[i] ** 2)
            t += 1
            g = gW + gb; p = net.W + net.b
            for k in range(len(p)):
                m[k] = 0.9 * m[k] + 0.1 * g[k]
                v[k] = 0.999 * v[k] + 0.001 * g[k] ** 2
                p[k] -= lr_e * (m[k] / (1 - 0.9 ** t)) / (np.sqrt(v[k] / (1 - 0.999 ** t)) + 1e-8)
        ov = net.forward(Xv)
        Lv, _ = loss_grad(ov, Tva, None, qs, Wva)
        if verbose:
            print(ep, round(Lv, 4))
        if Lv < best[0]:
            best = (Lv, net.get())
    net.set(best[1])
    return net
