"""Gera os recursos visuais do Sofa: degrades do destaque da home e a moldura de foco (9-patch).

Uso: python3 make_gradients.py
Saida: images/hero_fade_bottom.png, images/hero_fade_left.png, images/focus.9.png
"""
import struct
import zlib

BG = (12, 11, 26)  # mesma cor de fundo do app (0C0B1A)
ACCENT = (155, 130, 255)  # roxo do app (9B82FF)


def write_png(path, width, height, pixel):
    """pixel(x, y) devolve (r, g, b, a)."""
    raw = bytearray()
    for y in range(height):
        raw.append(0)
        for x in range(width):
            raw.extend(bytes(pixel(x, y)))

    def chunk(kind, data):
        body = struct.pack(">I", len(data)) + kind + data
        return body + struct.pack(">I", zlib.crc32(kind + data) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(
            b"\x89PNG\r\n\x1a\n"
            + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
            + chunk(b"IEND", b"")
        )


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3 - 2 * t)


# Texturas MINUSCULAS esticadas pela tela (leve pro Roku Express): o degrade so varia em um eixo.
# Degrade de baixo: transparente no alto, fundo opaco a partir de y=430 (tela de 720).
write_png(
    "images/hero_fade_bottom.png",
    4,
    360,
    lambda x, y: (*BG, int(255 * smooth((y * 2 - 170) / 260))),
)

# Degrade da esquerda: escurece o lado do texto, some em x=800 (tela de 1280).
write_png(
    "images/hero_fade_left.png",
    640,
    4,
    # minimo de 85: escurece a imagem toda; no lado do texto chega a 245
    lambda x, y: (*BG, int(85 + 160 * (1 - smooth(x * 2 / 900)))),
)

# Placeholder escuro enquanto o poster carrega (antes era um quadrado roxo).
write_png("images/poster_placeholder.png", 8, 8, lambda x, y: (30, 28, 52, 255))


def ninepatch(path, inner, stretch, pixel):
    """9-patch: 1 px de marcadores em volta; `stretch` e a faixa esticavel (coordenadas internas)."""
    size = inner + 2

    def px(x, y):
        if x == 0 or y == 0:
            if x == 0 and y == 0:
                return (0, 0, 0, 0)
            coord = (x if y == 0 else y) - 1
            return (0, 0, 0, 255) if stretch[0] <= coord <= stretch[1] else (0, 0, 0, 0)
        return pixel(x - 1, y - 1)

    write_png(path, size, size, px)


# Foco invisivel: o destaque do foco passa a ser o pôster crescer (estilo Apple TV), sem moldura.
ninepatch("images/focus_none.9.png", 5, (2, 2), lambda x, y: (0, 0, 0, 0))

# Mascara de cantos arredondados: so os 4 cantos, na cor do fundo, o miolo e transparente.
R = 6
INNER = 16


def corner_pixel(x, y):
    cx = x if x < R else (INNER - 1 - x if x >= INNER - R else None)
    cy = y if y < R else (INNER - 1 - y if y >= INNER - R else None)
    if cx is None or cy is None:
        return (0, 0, 0, 0)
    dist2 = (R - (cx + 0.5)) ** 2 + (R - (cy + 0.5)) ** 2
    return (*BG, 255) if dist2 > R * R else (0, 0, 0, 0)


ninepatch("images/corner_mask.9.png", INNER, (R, INNER - 1 - R), corner_pixel)


def coverage(px, py, w, h, radius):
    """Cobertura (0..1) de um retangulo arredondado, com borda suave."""
    cx = min(max(px, radius), w - radius)
    cy = min(max(py, radius), h - radius)
    d = ((px - cx) ** 2 + (py - cy) ** 2) ** 0.5
    return max(0.0, min(1.0, radius - d + 0.5))


def pill(path, w, h, color, alpha):
    """Pilula/retangulo arredondado como 9-patch (estica no meio, cantos fixos)."""
    radius = h / 2

    def px(x, y):
        a = coverage(x + 0.5, y + 0.5, w, h, radius)
        return (*color, int(alpha * a))

    ninepatch(path, w, (int(radius), w - 1 - int(radius)), px) if w == h else _pill9(path, w, h, px, int(radius))


def _pill9(path, w, h, pixel, radius):
    """9-patch retangular (w x h): marcadores de 1 px em volta."""

    def px(x, y):
        if x == 0 or y == 0:
            if x == 0 and y == 0:
                return (0, 0, 0, 0)
            if y == 0:
                coord, lo, hi = x - 1, radius, w - 1 - radius
            else:
                coord, lo, hi = y - 1, radius, radius
            return (0, 0, 0, 255) if lo <= coord <= hi else (0, 0, 0, 0)
        return pixel(x - 1, y - 1)

    write_png(path, w + 2, h + 2, px)


# Pilula suave (fundo discreto) e pilula de foco (clara, texto escuro por cima).
pill("images/pill_soft.9.png", 96, 48, (255, 255, 255), 36)
pill("images/pill_focus.9.png", 96, 48, (240, 238, 255), 235)


# Barra de progresso da tela de espera: trilho suave e preenchimentos coloridos (14 px de altura).
pill("images/bar_bg.9.png", 40, 14, (255, 255, 255), 50)
pill("images/bar_green.9.png", 40, 14, (91, 227, 138), 255)
pill("images/bar_yellow.9.png", 40, 14, (255, 209, 102), 255)
pill("images/bar_accent.9.png", 40, 14, ACCENT, 255)


def supersample(fn, x, y, n=3):
    total = 0.0
    for i in range(n):
        for j in range(n):
            total += fn(x + (i + 0.5) / n, y + (j + 0.5) / n)
    return total / (n * n)


def in_triangle(px, py, a, b, c):
    def sign(p1, p2, p3):
        return (p1[0] - p3[0]) * (p2[1] - p3[1]) - (p2[0] - p3[0]) * (p1[1] - p3[1])

    p = (px, py)
    d1, d2, d3 = sign(p, a, b), sign(p, b, c), sign(p, c, a)
    neg = d1 < 0 or d2 < 0 or d3 < 0
    pos = d1 > 0 or d2 > 0 or d3 > 0
    return 1.0 if not (neg and pos) else 0.0


def mark(path, width, height, size):
    """Marca do app: quadrado arredondado roxo com um triangulo de 'play' branco, no centro."""
    x0, y0 = (width - size) / 2, (height - size) / 2
    radius = size * 0.22
    tri = (
        (x0 + size * 0.38, y0 + size * 0.28),
        (x0 + size * 0.38, y0 + size * 0.72),
        (x0 + size * 0.74, y0 + size * 0.50),
    )

    def pixel(x, y):
        sq = supersample(lambda a, b: coverage(a - x0, b - y0, size, size, radius) if 0 <= a - x0 <= size and 0 <= b - y0 <= size else 0.0, x, y)
        if sq <= 0:
            return (*BG, 255)
        t = max(0.0, min(1.0, (y - y0) / size))
        base = tuple(int(c0 + (c1 - c0) * t) for c0, c1 in zip((140, 104, 250), (96, 66, 210)))
        play = supersample(lambda a, b: in_triangle(a, b, *tri), x, y)
        mixed = tuple(int(b + (255 - b) * play) for b in base)
        out = tuple(int(bg + (m - bg) * sq) for bg, m in zip(BG, mixed))
        return (*out, 255)

    write_png(path, width, height, pixel)


mark("images/icon_hd.png", 336, 210, 130)
mark("images/icon_sd.png", 248, 140, 88)
mark("images/splash_hd.png", 1280, 720, 200)
print("ok")
