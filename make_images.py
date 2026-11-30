import struct
import zlib


def png(path, w, h, rgb):
    raw = b"".join(b"\x00" + bytes(rgb) * w for _ in range(h))

    def ch(t, d):
        c = struct.pack(">I", len(d)) + t + d
        return c + struct.pack(">I", zlib.crc32(t + d) & 0xFFFFFFFF)

    with open(path, "wb") as f:
        f.write(
            b"\x89PNG\r\n\x1a\n"
            + ch(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
            + ch(b"IDAT", zlib.compress(raw))
            + ch(b"IEND", b"")
        )


png("images/icon_hd.png", 336, 210, (124, 91, 245))
png("images/icon_sd.png", 248, 140, (124, 91, 245))
png("images/splash_hd.png", 1280, 720, (12, 11, 26))
