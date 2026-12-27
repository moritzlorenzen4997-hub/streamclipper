// Rauschen: Perlin 2D/3D und Erosionsrauschen (Rinnen, die dem Gefälle folgen).
(function (root) {
  const P = new Uint8Array(512); { let s = 1337; const p = [...Array(256).keys()]; for (let i = 255; i > 0; i--) { s = s * 16807 % 2147483647; const j = s % (i + 1); [p[i], p[j]] = [p[j], p[i]]; } for (let i = 0; i < 512; i++) P[i] = p[i & 255]; }
  const fade = t => t * t * t * (t * (t * 6 - 15) + 10), mod = (a, n) => ((a % n) + n) % n, G2 = Array.from({ length: 16 }, (_, i) => [Math.cos(i * 0.3927), Math.sin(i * 0.3927)]);
  function noise2(x, y, w = 256) { const X = Math.floor(x), Y = Math.floor(y), fx = x - X, fy = y - Y, a = mod(X, w), b = mod(Y, w), a1 = (a + 1) % w, b1 = (b + 1) % w, u = fade(fx), v = fade(fy), g = (i, j, dx, dy) => { const q = G2[P[P[i & 255] + (j & 255)] & 15]; return q[0] * dx + q[1] * dy; }; const s = g(a, b, fx, fy), t = g(a1, b, fx - 1, fy), p = g(a, b1, fx, fy - 1), q = g(a1, b1, fx - 1, fy - 1); return 1.5 * (s + (t - s) * u + (p + (q - p) * u - s - (t - s) * u) * v); }
  function noise3(x, y, z, w = 256) {
    const X = Math.floor(x), Y = Math.floor(y), Z = Math.floor(z), fx = x - X, fy = y - Y, fz = z - Z, u = fade(fx), v = fade(fy), t = fade(fz), m = i => mod(i, w) & 255;
    const g = (i, j, k, a, b, c) => { const h = P[P[P[m(i)] + m(j)] + m(k)] & 15, p = h < 8 ? a : b, q = h < 4 ? b : h === 12 || h === 14 ? a : c; return (h & 1 ? -p : p) + (h & 2 ? -q : q); }, L = (a, b, k) => a + (b - a) * k;
    return L(L(L(g(X, Y, Z, fx, fy, fz), g(X + 1, Y, Z, fx - 1, fy, fz), u), L(g(X, Y + 1, Z, fx, fy - 1, fz), g(X + 1, Y + 1, Z, fx - 1, fy - 1, fz), u), v), L(L(g(X, Y, Z + 1, fx, fy, fz - 1), g(X + 1, Y, Z + 1, fx - 1, fy, fz - 1), u), L(g(X, Y + 1, Z + 1, fx, fy - 1, fz - 1), g(X + 1, Y + 1, Z + 1, fx - 1, fy - 1, fz - 1), u), v), t);
  }
  const fbm2 = (x, y, o, w) => { let s = 0, a = 0.5; for (let i = 0; i < o; i++) { s += a * noise2(x, y, w); x *= 2; y *= 2; if (w) w *= 2; a *= 0.5; } return s; };
  const h2 = (i, j, w) => { const a = P[P[mod(i, w) & 255] + (mod(j, w) & 255)]; return [a / 255 - 0.5, P[a + 37] / 255 - 0.5]; };
  // Je Oktave: Streifen quer zum Gefälle, zellweise überblendet; die Ableitung lenkt die nächste, feinere Oktave.
  function erosion(x, y, sx, sy, oct, w = 256) {
    let h = 0, a = 0.5, dx = sx, dy = sy, f = 1;
    for (let o = 0; o < oct; o++) {
      const px = x * f, py = y * f, X = Math.floor(px), Y = Math.floor(py), l = Math.hypot(dx, dy) || 1e-6, ux = -dy / l, uy = dx / l, st = Math.min(1, l); let c = 0, s = 0, W = 0;
      for (let i = -1; i <= 1; i++) for (let j = -1; j <= 1; j++) { const r = h2(X + i, Y + j, w), vx = px - X - i - 0.5 - r[0] * 0.8, vy = py - Y - j - 0.5 - r[1] * 0.8, k = Math.exp(-(vx * vx + vy * vy) * 2.2), t = (vx * ux + vy * uy) * 6.283; c += Math.cos(t) * k; s -= Math.sin(t) * k; W += k; }
      c /= W; s /= W; h += c * a * st; dx += s * ux * a * f * 1.6 * st; dy += s * uy * a * f * 1.6 * st; f *= 2; w *= 2; a *= 0.5;
    }
    return h;
  }
  root.KF = Object.assign(root.KF || {}, { noise2, noise3, fbm2, erosion });
})(typeof window !== 'undefined' ? window : globalThis);
