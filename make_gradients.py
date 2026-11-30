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
print("ok")
