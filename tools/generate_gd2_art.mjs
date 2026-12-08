#!/usr/bin/env node
/**
 * Hell Gate — GĐ2 Deterministic Pixel-Art Asset Generator
 * (Boss Malakor, Biome 2 "Hầm Mộ Tro Tàn", Shop / Mutation / Cells / Rune / Secret / Blueprint #1)
 * Pure Node.js (fs, path, zlib) — 0 external dependencies.
 * Generates 100% original pixel-art PNGs into:
 *   godot/art/
 *
 * Run: node tools/generate_gd2_art.mjs
 */

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const OUT_DIR = path.resolve(__dirname, '..', 'godot', 'art');

// ---------------------------------------------------------------------------
// 1. Minimal Valid RGBA PNG Encoder (8-bit RGBA, ColorType 6)
// ---------------------------------------------------------------------------
const CRC_TABLE = new Uint32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) {
    c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  }
  CRC_TABLE[n] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const typeBuf = Buffer.from(type, 'ascii');
  const crcInput = Buffer.concat([typeBuf, data]);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(crcInput), 0);
  return Buffer.concat([len, typeBuf, data, crcBuf]);
}

function encodePNG(width, height, rgba) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);

  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;
  ihdr[9] = 6;
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    const rowStart = y * (stride + 1);
    raw[rowStart] = 0;
    raw.set(rgba.subarray(y * stride, (y + 1) * stride), rowStart + 1);
  }

  const compressed = zlib.deflateSync(raw, { level: 9 });
  return Buffer.concat([
    signature,
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', compressed),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

// ---------------------------------------------------------------------------
// 2. Color, Dither & PixelCanvas Helpers
// ---------------------------------------------------------------------------
function hex(str, a = 255) {
  const clean = str.startsWith('#') ? str.slice(1) : str;
  const r = parseInt(clean.slice(0, 2), 16);
  const g = parseInt(clean.slice(2, 4), 16);
  const b = parseInt(clean.slice(4, 6), 16);
  return [r, g, b, a];
}

function mix(c1, c2, t) {
  const u = Math.max(0, Math.min(1, t));
  return [
    Math.round(c1[0] + (c2[0] - c1[0]) * u),
    Math.round(c1[1] + (c2[1] - c1[1]) * u),
    Math.round(c1[2] + (c2[2] - c1[2]) * u),
    Math.round(c1[3] + (c2[3] - c1[3]) * u),
  ];
}

function withAlpha(col, a) {
  return [col[0], col[1], col[2], Math.max(0, Math.min(255, Math.round(a)))];
}

function hash2(x, y, seed = 1337) {
  let n = (Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(seed, 1442695041)) | 0;
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  n = (n ^ (n >>> 16)) >>> 0;
  return n / 4294967296;
}

const BAYER4 = [
  [0 / 16, 8 / 16, 2 / 16, 10 / 16],
  [12 / 16, 4 / 16, 14 / 16, 6 / 16],
  [3 / 16, 11 / 16, 1 / 16, 9 / 16],
  [15 / 16, 7 / 16, 13 / 16, 5 / 16],
];

function bayerThreshold(x, y) {
  return BAYER4[((y % 4) + 4) % 4][((x % 4) + 4) % 4];
}

class PixelCanvas {
  constructor(width, height) {
    this.width = width;
    this.height = height;
    this.data = new Uint8Array(width * height * 4);
  }

  inBounds(x, y) {
    return x >= 0 && x < this.width && y >= 0 && y < this.height;
  }

  getPx(x, y) {
    const ix = Math.round(x);
    const iy = Math.round(y);
    if (!this.inBounds(ix, iy)) return [0, 0, 0, 0];
    const i = (iy * this.width + ix) * 4;
    return [this.data[i], this.data[i + 1], this.data[i + 2], this.data[i + 3]];
  }

  setPx(x, y, col) {
    const ix = Math.round(x);
    const iy = Math.round(y);
    if (!this.inBounds(ix, iy)) return;
    const i = (iy * this.width + ix) * 4;
    const sa = col[3] / 255;
    if (sa >= 1) {
      this.data[i] = col[0];
      this.data[i + 1] = col[1];
      this.data[i + 2] = col[2];
      this.data[i + 3] = col[3];
      return;
    }
    if (sa <= 0) return;
    const da = this.data[i + 3] / 255;
    const outA = sa + da * (1 - sa);
    if (outA <= 0) return;
    this.data[i] = Math.round((col[0] * sa + this.data[i] * da * (1 - sa)) / outA);
    this.data[i + 1] = Math.round((col[1] * sa + this.data[i + 1] * da * (1 - sa)) / outA);
    this.data[i + 2] = Math.round((col[2] * sa + this.data[i + 2] * da * (1 - sa)) / outA);
    this.data[i + 3] = Math.round(outA * 255);
  }

  setRaw(x, y, col) {
    const ix = Math.round(x);
    const iy = Math.round(y);
    if (!this.inBounds(ix, iy)) return;
    const i = (iy * this.width + ix) * 4;
    this.data[i] = col[0];
    this.data[i + 1] = col[1];
    this.data[i + 2] = col[2];
    this.data[i + 3] = col[3];
  }

  fillRect(x, y, w, h, col) {
    const x0 = Math.round(x);
    const y0 = Math.round(y);
    for (let py = y0; py < y0 + h; py++) {
      for (let px = x0; px < x0 + w; px++) {
        this.setPx(px, py, col);
      }
    }
  }

  drawLine(x0, y0, x1, y1, col, thickness = 1) {
    let ix0 = Math.round(x0);
    let iy0 = Math.round(y0);
    const ix1 = Math.round(x1);
    const iy1 = Math.round(y1);
    const dx = Math.abs(ix1 - ix0);
    const dy = Math.abs(iy1 - iy0);
    const sx = ix0 < ix1 ? 1 : -1;
    const sy = iy0 < iy1 ? 1 : -1;
    let err = dx - dy;

    while (true) {
      if (thickness <= 1) {
        this.setPx(ix0, iy0, col);
      } else {
        const half = Math.floor(thickness / 2);
        this.fillRect(ix0 - half, iy0 - half, thickness, thickness, col);
      }
      if (ix0 === ix1 && iy0 === iy1) break;
      const e2 = 2 * err;
      if (e2 > -dy) { err -= dy; ix0 += sx; }
      if (e2 < dx) { err += dx; iy0 += sy; }
    }
  }

  fillEllipse(cx, cy, rx, ry, col) {
    const xMin = Math.floor(cx - rx);
    const xMax = Math.ceil(cx + rx);
    const yMin = Math.floor(cy - ry);
    const yMax = Math.ceil(cy + ry);
    for (let y = yMin; y <= yMax; y++) {
      for (let x = xMin; x <= xMax; x++) {
        const nx = (x - cx) / rx;
        const ny = (y - cy) / ry;
        if (nx * nx + ny * ny <= 1.0) {
          this.setPx(x, y, col);
        }
      }
    }
  }

  applyOutline(outlineCol) {
    const snap = new Uint8Array(this.data);
    const w = this.width;
    const h = this.height;
    const isOpaque = (x, y) => {
      if (x < 0 || x >= w || y < 0 || y >= h) return false;
      return snap[(y * w + x) * 4 + 3] >= 180;
    };
    for (let y = 0; y < h; y++) {
      for (let x = 0; x < w; x++) {
        const idx = (y * w + x) * 4;
        if (snap[idx + 3] === 0) {
          if (isOpaque(x - 1, y) || isOpaque(x + 1, y) || isOpaque(x, y - 1) || isOpaque(x, y + 1)) {
            this.setRaw(x, y, outlineCol);
          }
        }
      }
    }
  }

  applyHurtFlash(amount = 0.72) {
    for (let i = 0; i < this.data.length; i += 4) {
      if (this.data[i + 3] > 20) {
        this.data[i] = Math.round(this.data[i] + (255 - this.data[i]) * amount);
        this.data[i + 1] = Math.round(this.data[i + 1] + (235 - this.data[i + 1]) * amount);
        this.data[i + 2] = Math.round(this.data[i + 2] + (235 - this.data[i + 2]) * amount);
      }
    }
  }

  applyAlphaScale(scale) {
    for (let i = 3; i < this.data.length; i += 4) {
      this.data[i] = Math.round(this.data[i] * scale);
    }
  }

  blit(src, dx, dy) {
    for (let y = 0; y < src.height; y++) {
      for (let x = 0; x < src.width; x++) {
        const c = src.getPx(x, y);
        if (c[3] > 0) this.setPx(dx + x, dy + y, c);
      }
    }
  }

  writePNG(filePath) {
    const buf = encodePNG(this.width, this.height, this.data);
    fs.writeFileSync(filePath, buf);
  }
}

// ---------------------------------------------------------------------------
// 3. Shared Gothic Palette (Biome 1 + Biome 2 "Hầm Mộ Tro Tàn" per GAME-DESIGN.md)
// ---------------------------------------------------------------------------
const PAL = {
  // Biome 1 tokens (used for Boss Malakor & shared accents)
  abyss:       hex('#070910'),
  void:        hex('#0e121c'),
  bgDark:      hex('#161c2a'),
  stoneMid:    hex('#222a3d'),
  stoneLit:    hex('#2f3a52'),
  stoneRim:    hex('#455678'),
  mistCold:    hex('#6b84ad'),

  // Biome 2 Ashen Catacombs tokens (#0a0812 -> #6d6385)
  b2Abyss:     hex('#0a0812'),
  b2Void:      hex('#110e1b'),
  b2Dark:      hex('#181523'),
  b2Mid:       hex('#292438'),
  b2Lit:       hex('#39324d'),
  b2Rim:       hex('#4c4363'),
  b2Mist:      hex('#6d6385'),
  b2Moon:      hex('#b2a6ff'),

  // Hot Accents & Gameplay Readability
  torchCore:   hex('#ffc23d'),
  torchMid:    hex('#ff8a2a'),
  torchEmber:  hex('#c9281f'),

  bloodDeep:   hex('#6e121b'),
  bloodMid:    hex('#9e1b24'),
  bloodBright: hex('#e03c3c'),

  jadeDeep:    hex('#1aa89e'),
  jadeBright:  hex('#5ef2d6'),

  // Metals, Bones & Ash
  ironDark:    hex('#13111c'),
  ironMid:     hex('#2c283b'),
  rust:        hex('#8c3b20'),
  steelEdge:   hex('#9ab0c4'),
  slashPeak:   hex('#f2f6fa'),

  bronzeDark:  hex('#3d2a18'),
  bronzeMid:   hex('#7a5328'),
  bronzeLit:   hex('#b8853e'),

  boneDark:    hex('#4c4654'),
  boneMid:     hex('#8a818f'),
  boneLit:     hex('#cfc6d1'),

  ashDark:     hex('#1e1a29'),
  ashMid:      hex('#352f45'),
  ashRim:      hex('#574f6b'),

  woodDark:    hex('#291b14'),
  woodMid:     hex('#4a3123'),
  woodLit:     hex('#694632'),

  outline:     hex('#090810'),
};

// ---------------------------------------------------------------------------
// 4. Biome 2 Tileset: catacombs_tileset.png (128x64, 8x4 tiles of 16x16)
//    Exact same atlas layout as prison_tileset.png!
// ---------------------------------------------------------------------------
function drawCatacombStoneTile(c, ox, oy, opts = {}) {
  const dark = PAL.b2Void;
  const base = opts.bg ? PAL.b2Dark : PAL.b2Mid;
  const lit = opts.bg ? PAL.b2Mid : PAL.b2Lit;
  const rim = opts.bg ? PAL.b2Lit : PAL.b2Rim;
  const seed = opts.seed ?? 1;

  c.fillRect(ox, oy, 16, 16, dark);

  const bricks = opts.alt
    ? [[0, 0, 10, 7], [11, 0, 5, 7], [0, 8, 5, 8], [6, 8, 10, 8]]
    : [[0, 0, 7, 7], [8, 0, 8, 7], [0, 8, 11, 8], [12, 8, 4, 8]];

  for (const [bx, by, bw, bh] of bricks) {
    for (let y = 0; y < bh - 1; y++) {
      for (let x = 0; x < bw - 1; x++) {
        const px = ox + bx + x;
        const py = oy + by + y;
        const n = hash2(px, py, seed);
        let col = base;
        if (y === 0) col = lit;
        else if (x === 0 && !opts.bg) col = mix(base, lit, 0.5);
        else if (n < 0.16) col = mix(base, dark, 0.5);
        else if (n > 0.86) col = mix(base, lit, 0.38);
        c.setPx(px, py, col);
      }
    }
  }

  if (opts.carvedBone) {
    // Carved skeletal relief motif in catacomb stone
    c.fillRect(ox + 3, oy + 2, 4, 3, PAL.b2Lit);
    c.setPx(ox + 4, oy + 3, PAL.b2Void);
    c.setPx(ox + 6, oy + 3, PAL.b2Void);
    c.drawLine(ox + 8, oy + 11, ox + 13, oy + 11, PAL.b2Lit, 1);
  }

  if (opts.crack) {
    c.drawLine(ox + 3, oy + 2, ox + 7, oy + 7, PAL.b2Abyss, 1);
    c.drawLine(ox + 7, oy + 7, ox + 6, oy + 13, PAL.b2Abyss, 1);
    c.setPx(ox + 4, oy + 2, rim);
    if (opts.emberCrack) {
      c.setPx(ox + 7, oy + 7, PAL.torchEmber);
      c.setPx(ox + 6, oy + 10, PAL.torchMid);
    }
  }

  if (opts.ash) {
    for (let x = 2; x < 14; x++) {
      if (hash2(ox + x, oy, 203) > 0.45) {
        c.setPx(ox + x, oy + 1, PAL.b2Rim);
        if (hash2(ox + x, oy + 2, 209) > 0.6) c.setPx(ox + x, oy + 2, PAL.b2Mist);
      }
    }
  }
}

function generateCatacombsTileset() {
  const ts = new PixelCanvas(128, 64);

  const addFloorCap = (tx, ty, leftCorner, rightCorner, ashPile) => {
    const ox = tx * 16;
    const oy = ty * 16;
    ts.fillRect(ox, oy, 16, 1, PAL.b2Rim);
    ts.fillRect(ox, oy + 1, 16, 2, PAL.b2Lit);
    ts.fillRect(ox, oy + 3, 16, 1, PAL.b2Void);
    if (!leftCorner && !rightCorner) {
      ts.fillRect(ox + 7, oy, 1, 3, PAL.b2Void);
      ts.setPx(ox + 8, oy, PAL.b2Mist);
    }
    if (leftCorner) {
      ts.fillRect(ox, oy, 1, 16, PAL.b2Rim);
      ts.fillRect(ox + 1, oy + 1, 1, 15, PAL.b2Lit);
    }
    if (rightCorner) {
      ts.fillRect(ox + 15, oy, 1, 16, PAL.b2Void);
      ts.fillRect(ox + 14, oy + 1, 1, 15, PAL.b2Mid);
    }
    if (ashPile) {
      ts.fillRect(ox + 2, oy, 5, 1, PAL.b2Mist);
      ts.fillRect(ox + 3, oy + 1, 4, 1, PAL.b2Rim);
      ts.setPx(ox + 11, oy, PAL.boneMid);
      ts.setPx(ox + 12, oy, PAL.boneLit);
    }
  };

  // Row 0: Col 0..4 Floor tops
  drawCatacombStoneTile(ts, 0, 0, { seed: 301 }); addFloorCap(0, 0, true, false, false);
  drawCatacombStoneTile(ts, 16, 0, { carvedBone: true, seed: 302 }); addFloorCap(1, 0, false, false, false);
  drawCatacombStoneTile(ts, 32, 0, { alt: true, crack: true, seed: 303 }); addFloorCap(2, 0, false, false, false);
  drawCatacombStoneTile(ts, 48, 0, { seed: 304 }); addFloorCap(3, 0, false, true, false);
  drawCatacombStoneTile(ts, 64, 0, { crack: true, ash: true, seed: 305 }); addFloorCap(4, 0, false, false, true);

  // Row 0: Col 5..7 One-way bone & iron platforms (top y=0..6 matches prison_tileset)
  for (let i = 0; i < 3; i++) {
    const ox = (5 + i) * 16;
    ts.fillRect(ox, 0, 16, 1, PAL.boneLit);
    ts.fillRect(ox, 1, 16, 2, PAL.boneMid);
    ts.fillRect(ox, 3, 16, 3, PAL.ironMid);
    ts.fillRect(ox, 6, 16, 1, PAL.b2Void);
    // Bone rib notches
    ts.setPx(ox + 4, 1, PAL.b2Void);
    ts.setPx(ox + 11, 1, PAL.b2Void);
    ts.setPx(ox + 7, 4, PAL.b2Rim);
    if (i === 0) {
      ts.fillRect(ox, 0, 2, 7, PAL.ironMid);
      ts.fillRect(ox + 1, 6, 2, 4, PAL.ironDark);
    }
    if (i === 2) {
      ts.fillRect(ox + 14, 0, 2, 7, PAL.ironMid);
      ts.fillRect(ox + 13, 6, 2, 4, PAL.ironDark);
    }
  }

  // Row 1: Solid walls & fills
  drawCatacombStoneTile(ts, 0, 16, { seed: 310 });
  ts.fillRect(0, 16, 1, 16, PAL.b2Rim);
  ts.fillRect(1, 16, 1, 16, PAL.b2Lit);

  drawCatacombStoneTile(ts, 16, 16, { seed: 311 });
  drawCatacombStoneTile(ts, 32, 16, { alt: true, carvedBone: true, seed: 312 });

  drawCatacombStoneTile(ts, 48, 16, { seed: 313 });
  ts.fillRect(63, 16, 1, 16, PAL.b2Void);
  ts.fillRect(62, 16, 1, 16, PAL.b2Dark);

  drawCatacombStoneTile(ts, 64, 16, { crack: true, emberCrack: true, seed: 314 });

  // (5,1) Ceiling trim
  drawCatacombStoneTile(ts, 80, 16, { seed: 315 });
  ts.fillRect(80, 29, 16, 2, PAL.b2Lit);
  ts.fillRect(80, 31, 16, 1, PAL.b2Abyss);

  // (6,1) Catacomb ossuary grate
  ts.fillRect(96, 16, 16, 16, PAL.b2Abyss);
  ts.fillRect(96, 16, 16, 2, PAL.b2Lit);
  ts.fillRect(96, 30, 16, 2, PAL.b2Mid);
  for (let bx = 2; bx < 16; bx += 4) {
    ts.fillRect(96 + bx, 18, 2, 12, PAL.ironMid);
    ts.fillRect(96 + bx, 18, 1, 12, PAL.b2Rim);
  }

  // (7,1) Deep Void Rock
  ts.fillRect(112, 16, 16, 16, PAL.b2Void);
  for (let y = 0; y < 16; y++) {
    for (let x = 0; x < 16; x++) {
      if (hash2(x, y, 320) > 0.84) ts.setPx(112 + x, 16 + y, PAL.b2Dark);
    }
  }

  // Row 2: Background Bricks & Chains
  drawCatacombStoneTile(ts, 0, 32, { bg: true, seed: 330 });
  drawCatacombStoneTile(ts, 16, 32, { bg: true, alt: true, carvedBone: true, seed: 331 });
  drawCatacombStoneTile(ts, 32, 32, { bg: true, crack: true, seed: 332 });
  drawCatacombStoneTile(ts, 48, 32, { bg: true, ash: true, seed: 333 });

  // (4,2) & (5,2) Arch Base L & R
  drawCatacombStoneTile(ts, 64, 32, { bg: true, seed: 334 });
  ts.fillRect(64, 32, 5, 16, PAL.b2Mid);
  ts.fillRect(69, 32, 1, 16, PAL.b2Rim);
  drawCatacombStoneTile(ts, 80, 32, { bg: true, seed: 335 });
  ts.fillRect(91, 32, 5, 16, PAL.b2Mid);
  ts.fillRect(90, 32, 1, 16, PAL.b2Void);

  // (6,2) & (7,2) Hanging Catacomb Chain Top & Mid
  ts.fillRect(96 + 5, 32, 6, 3, PAL.ironMid);
  ts.fillRect(96 + 6, 33, 4, 2, PAL.b2Rim);
  for (let y = 35; y < 48; y += 3) {
    ts.fillRect(96 + 7, y, 2, 2, PAL.ironMid);
    ts.setPx(96 + 7, y, PAL.boneMid);
  }
  for (let y = 32; y < 48; y += 3) {
    ts.fillRect(112 + 7, y, 2, 2, PAL.ironMid);
    ts.setPx(112 + 7, y, PAL.boneMid);
  }

  // Row 3: Pillars & Catacomb Props
  // (0,3) Pillar Cap
  ts.fillRect(1, 48, 14, 4, PAL.b2Lit);
  ts.fillRect(1, 48, 14, 1, PAL.b2Rim);
  ts.fillRect(2, 52, 12, 3, PAL.b2Mid);
  ts.fillRect(3, 55, 10, 9, PAL.b2Mid);
  ts.fillRect(4, 55, 2, 9, PAL.b2Lit);
  ts.fillRect(11, 55, 2, 9, PAL.b2Dark);

  // (1,3) Pillar Shaft (with bone band)
  ts.fillRect(16 + 3, 48, 10, 16, PAL.b2Mid);
  ts.fillRect(16 + 4, 48, 2, 16, PAL.b2Lit);
  ts.fillRect(16 + 11, 48, 2, 16, PAL.b2Dark);
  ts.fillRect(16 + 3, 55, 10, 2, PAL.boneDark);
  ts.setPx(16 + 6, 55, PAL.boneMid);
  ts.setPx(16 + 9, 55, PAL.boneMid);

  // (2,3) Pillar Base
  ts.fillRect(32 + 3, 48, 10, 9, PAL.b2Mid);
  ts.fillRect(32 + 4, 48, 2, 9, PAL.b2Lit);
  ts.fillRect(32 + 2, 57, 12, 3, PAL.b2Lit);
  ts.fillRect(32 + 1, 60, 14, 4, PAL.b2Mid);
  ts.fillRect(32 + 1, 60, 14, 1, PAL.b2Rim);

  // (3,3) Iron Wall Lantern Bracket
  ts.fillRect(48 + 6, 52, 4, 8, PAL.ironDark);
  ts.fillRect(48 + 5, 51, 6, 2, PAL.ironMid);
  ts.setPx(48 + 5, 51, PAL.b2Rim);
  c_setGlowPx(ts, 48 + 7, 54, PAL.torchEmber);

  // (4,3) Hanging Chain End (censer silhouette)
  for (let y = 48; y < 55; y += 3) {
    ts.fillRect(64 + 7, y, 2, 2, PAL.ironMid);
  }
  ts.fillRect(64 + 5, 55, 6, 5, PAL.ironDark);
  ts.fillRect(64 + 6, 56, 4, 3, PAL.ironMid);
  ts.setPx(64 + 7, 57, PAL.jadeDeep);

  // (5,3) Ash Mound & Bone Rubble
  ts.fillRect(80 + 2, 61, 6, 3, PAL.b2Rim);
  ts.fillRect(80 + 3, 60, 4, 1, PAL.b2Mist);
  ts.drawLine(80 + 9, 62, 80 + 13, 60, PAL.boneMid, 1);
  ts.setPx(80 + 10, 62, PAL.boneLit);

  // (6,3) Tomb Iron Spear Post
  ts.fillRect(96 + 7, 48, 2, 16, PAL.ironDark);
  ts.fillRect(96 + 7, 48, 1, 16, PAL.b2Rim);
  ts.fillRect(96 + 4, 53, 8, 2, PAL.ironMid);

  ts.writePNG(path.join(OUT_DIR, 'catacombs_tileset.png'));
}

function c_setGlowPx(c, x, y, col) {
  c.setPx(x, y, col);
  c.setPx(x + 1, y, col);
}

// ---------------------------------------------------------------------------
// 5. Biome 2 Parallax Backgrounds (480x270, seamless horizontal)
//    Palette: #0a0812 -> #6d6385
// ---------------------------------------------------------------------------
function generateBiome2ParallaxFar() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  const skyTop = PAL.b2Abyss;        // #0a0812
  const skyBot = hex('#1d182b');
  const riftCx = 240;
  const riftCy = 52;

  for (let y = 0; y < h; y++) {
    const ty = y / h;
    for (let x = 0; x < w; x++) {
      const d = (bayerThreshold(x, y) - 0.5) * 0.08;
      let col = mix(skyTop, skyBot, ty + d);

      // Pale violet-ash skylight glow filtering into catacomb vault
      const dx = x - riftCx;
      const dy = y - riftCy;
      const dist = Math.sqrt(dx * dx + dy * dy);
      if (dist < 26) {
        col = mix(col, PAL.b2Mist, 0.36);
      } else if (dist < 90) {
        const glow = Math.pow(1 - (dist - 26) / 64, 2) * 0.30;
        if (glow > bayerThreshold(x, y) * 0.45) {
          col = mix(col, PAL.b2Rim, 0.28);
        }
      }
      c.setRaw(x, y, col);
    }
  }

  // Distant catacomb crypt arches & ossuary alcoves (period = 80px -> 6 bays = 480px)
  const archDark = hex('#120f1c');
  const archMid = hex('#1c182b');
  const archEdge = hex('#342d4a');

  for (let x = 0; x < w; x++) {
    const mx = x % 80;
    const isPillar = mx < 16 || mx >= 72;
    for (let y = 26; y < h; y++) {
      if (isPillar) {
        c.setPx(x, y, mx === 15 ? archEdge : (mx < 6 ? archDark : archMid));
      } else {
        const localX = mx - 44; // -28..+27
        const archY = 38 + (localX * localX) * 0.068;
        if (y < archY) {
          c.setPx(x, y, Math.abs(y - archY) < 2 ? archEdge : archDark);
        } else if (y > 194) {
          // Distant tomb sarcophagus silhouettes & ash dunes
          const sill = 194 + Math.round(Math.sin((x / 480) * Math.PI * 12) * 4);
          if (y >= sill) c.setPx(x, y, archDark);
        } else if (y > 120 && y < 176 && Math.abs(localX) < 12) {
          // Faint distant skull/urn niche silhouette
          if (y % 18 === 0) c.setPx(x, y, archMid);
        }
      }
    }
  }

  // Drifting purple-ash mist near floor (#292438 -> #6d6385)
  for (let y = 165; y < h; y++) {
    const fog = Math.pow((y - 165) / (h - 165), 1.55) * 0.50;
    for (let x = 0; x < w; x++) {
      if (fog > bayerThreshold(x, y) * 0.65) {
        const cur = c.getPx(x, y);
        c.setRaw(x, y, mix(cur, PAL.b2Mist, 0.34));
      }
    }
  }

  // Subtle floating ash motes (tiled cleanly)
  for (let i = 0; i < 42; i++) {
    const ax = Math.floor(hash2(i, 1, 901) * w);
    const ay = 35 + Math.floor(hash2(i, 2, 901) * 185);
    c.setPx(ax, ay, i % 7 === 0 ? PAL.torchEmber : PAL.b2Mist);
  }

  c.writePNG(path.join(OUT_DIR, 'bg_biome2_far.png'));
}

function generateBiome2ParallaxMid() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  const colDark = PAL.b2Dark; // #181523
  const colMid = PAL.b2Mid;   // #292438
  const colRim = PAL.b2Rim;   // #4c4363

  // 4 bays of 120px across 480px (seamless)
  for (let bay = 0; bay < 4; bay++) {
    const px = bay * 120 + 14;

    // Heavy cracked catacomb pillar
    c.fillRect(px, 0, 20, h, colDark);
    c.fillRect(px + 2, 0, 14, h, colMid);
    c.fillRect(px + 15, 0, 1, h, colRim);

    // Carved ossuary bands & cracks
    for (let y = 28; y < h; y += 34) {
      c.fillRect(px, y, 20, 1, PAL.b2Abyss);
      c.fillRect(px + 1, y + 1, 16, 1, colRim);
      // Bone relief studs
      c.fillRect(px + 5, y - 4, 2, 2, PAL.boneDark);
      c.fillRect(px + 11, y - 4, 2, 2, PAL.boneDark);
    }

    // Capital & stepped tomb base
    c.fillRect(px - 4, 50, 28, 6, colMid);
    c.fillRect(px - 4, 50, 28, 1, colRim);
    c.fillRect(px - 5, 240, 30, 30, colDark);
    c.fillRect(px - 5, 240, 30, 1, colRim);

    // Overhead gothic rib vault
    for (let ax = 0; ax <= 100; ax++) {
      const gx = (px + 20 + ax) % w;
      const t = (ax - 50) / 50;
      const archBottom = Math.round(12 + t * t * 48);
      c.fillRect(gx, 0, 1, archBottom, colDark);
      c.fillRect(gx, Math.max(0, archBottom - 4), 1, 3, colMid);
      c.setPx(gx, archBottom, colRim);
    }

    // Hanging iron censer / skull lantern between pillars
    const cx = (px + 70) % w;
    const len = bay % 2 === 0 ? 116 : 92;
    for (let y = 12; y < len; y += 4) {
      c.fillRect(cx, y, 2, 3, PAL.ironDark);
      c.setPx(cx, y, colRim);
    }
    // Iron censer cage + dim jade/ember wisp
    c.fillRect(cx - 3, len, 8, 9, PAL.ironDark);
    c.fillRect(cx - 2, len + 2, 6, 5, colMid);
    c.setPx(cx - 3, len, colRim);
    c.setPx(cx + 4, len, colRim);
    c.fillRect(cx, len + 3, 2, 3, bay % 2 === 0 ? PAL.jadeDeep : PAL.torchEmber);
  }

  c.writePNG(path.join(OUT_DIR, 'bg_biome2_mid.png'));
}

// ---------------------------------------------------------------------------
// 6. Boss Biome 1: boss_malakor_sheet.png
//    96x96 / frame, Grid 6 cols x 9 rows (576x864 px)
//    Row 0: idle (4f)
//    Row 1: walk (4f)
//    Row 2: windup (4f)
//    Row 3: cleave (5f)
//    Row 4: slam (5f)
//    Row 5: chain (5f)
//    Row 6: phase (4f)
//    Row 7: hurt (2f)
//    Row 8: death (6f)
//    Pivot foot: (48, 92)
// ---------------------------------------------------------------------------
function drawMalakorMace(c, hx, hy, angle, len = 34, fiery = true) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;

  // Heavy spiked iron haft
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 6, hy - sin * 6, tx, ty, PAL.ironDark, 3);
  c.drawLine(hx, hy, tx, ty, PAL.ironMid, 2);

  // Massive flanged mace / furnace head
  const mx = hx + cos * (len - 5);
  const my = hy + sin * (len - 5);
  c.fillEllipse(mx, my, 8, 8, PAL.ironDark);
  c.fillEllipse(mx, my, 6.5, 6.5, PAL.ironMid);
  // Spikes
  for (const angOff of [-1.57, -0.7, 0, 0.7, 1.57, 2.4, -2.4]) {
    const a = angle + angOff;
    c.drawLine(mx + Math.cos(a) * 6, my + Math.sin(a) * 6, mx + Math.cos(a) * 10, my + Math.sin(a) * 10, PAL.steelEdge, 1);
  }
  // Glowing furnace core inside mace head
  if (fiery) {
    c.fillEllipse(mx, my, 3.2, 3.2, PAL.torchEmber);
    c.fillEllipse(mx, my, 1.8, 1.8, PAL.torchCore);
  }
}

function drawBossMalakorCell(pose) {
  const c = new PixelCanvas(96, 96);

  if (pose.deathStage !== undefined) {
    // Dedicated collapsing death sequence (y grounded near 91)
    const d = pose.deathStage; // 0..5
    const drop = d * 6;
    const baseY = 91;
    const hipY = Math.min(baseY - 4, 66 + drop);
    const lean = 4 + d * 4;
    if (d < 4) {
      // Kneeling/collapsing armor
      c.fillEllipse(44, hipY, 13 - d, 10 - d, PAL.ironDark);
      c.fillEllipse(45, hipY - 2, 9, 7, PAL.ironMid);
      c.fillRect(42 + lean * 0.4, hipY - 16 + d * 2, 10, 10, PAL.ironMid);
      c.fillRect(36, hipY + 4, 18, 4, PAL.bloodDeep);
      if (d <= 2) {
        c.fillEllipse(45, hipY - 4, 3, 3, PAL.torchEmber);
      }
      c.applyOutline(PAL.outline);
    } else {
      // Collapsed armor & ash pile
      c.fillEllipse(48, 87, 18, 5, PAL.ashDark);
      c.fillEllipse(48, 86, 12, 3, PAL.ironMid);
      c.fillRect(54, 83, 8, 5, PAL.ironDark);
      c.setPx(58, 85, d === 4 ? PAL.torchEmber : PAL.ashRim);
      c.applyOutline(PAL.outline);
    }
    // Rising ash motes
    for (let k = 0; k < 7; k++) {
      const ax = 34 + Math.round(hash2(k, d, 811) * 28);
      const ay = 86 - d * 5 - Math.round(hash2(k, d + 10, 811) * 22);
      c.setPx(ax, ay, k % 2 === 0 ? PAL.ashRim : PAL.torchEmber);
    }
    return c;
  }

  const hipX = pose.hipX ?? 44;
  const hipY = pose.hipY ?? 67;
  const lean = pose.lean ?? 0;
  const groundY = 91;

  // Tattered Crimson Cloak behind
  const capeX = hipX - 18 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 4, hipY - 22, capeX, groundY - 4, PAL.bloodDeep, 8);
  c.drawLine(hipX + lean - 2, hipY - 22, capeX + 4, groundY - 6, PAL.bloodMid, 5);

  // Dragging Hellfire Chain behind
  const chX = hipX - 22 + (pose.chainBackDx ?? 0);
  c.drawLine(hipX - 6, hipY + 2, chX, groundY - 2, PAL.ironMid, 2);
  c.setPx(chX, groundY - 2, PAL.torchMid);

  // Heavy Armored Legs
  const bFootX = hipX + (pose.bFootX ?? -8);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 24));
  c.drawLine(hipX - 4, hipY, bFootX, bFootY, PAL.ironDark, 6);

  const fFootX = hipX + (pose.fFootX ?? 8);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 24));
  c.drawLine(hipX + 4, hipY, fFootX, fFootY, PAL.ironMid, 6);
  c.fillRect(fFootX - 3, fFootY - 3, 7, 4, PAL.steelEdge);

  // Massive Hulking Furnace-Armored Torso
  const neckX = hipX + lean;
  const neckY = hipY - 24 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 24; row++) {
    const t = row / 24;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 7 ? 9 : (row < 19 ? 13 : 10);
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ironDark);
    c.fillRect(tx - hw + 3, ty, hw + 3, 1, PAL.ironMid);
    c.setPx(tx + hw, ty, PAL.steelEdge);
  }

  // Chest Furnace Grate (glowing)
  c.fillRect(neckX - 3, neckY + 8, 8, 9, PAL.abyss);
  for (let gy = neckY + 9; gy <= neckY + 15; gy += 2) {
    c.fillRect(neckX - 2, gy, 6, 1, pose.phaseGlow ? PAL.torchCore : PAL.torchEmber);
  }
  // Diagonal heavy chain bandolier
  c.drawLine(neckX - 9, neckY + 3, hipX + 9, hipY - 3, PAL.steelEdge, 2);

  // Huge Horned Pauldrons
  c.fillEllipse(neckX - 10, neckY + 4, 8, 6, PAL.ironMid);
  c.drawLine(neckX - 14, neckY + 1, neckX - 20, neckY - 6, PAL.steelEdge, 2);
  c.fillEllipse(neckX + 9, neckY + 4, 7, 6, PAL.ironMid);
  c.drawLine(neckX + 12, neckY + 1, neckX + 17, neckY - 5, PAL.steelEdge, 2);

  // Crowned Iron Cage-Helm
  const headX = neckX + 2;
  const headY = neckY - 9 + (pose.headDy ?? 0);
  c.fillRect(headX - 7, headY - 9, 14, 15, PAL.ironMid);
  // Horned Crown
  c.drawLine(headX - 6, headY - 9, headX - 10, headY - 16, PAL.steelEdge, 2);
  c.drawLine(headX + 6, headY - 9, headX + 10, headY - 16, PAL.steelEdge, 2);
  c.fillRect(headX - 2, headY - 13, 4, 4, PAL.bloodMid);
  // Barred visor plate
  c.fillRect(headX - 1, headY - 5, 8, 9, PAL.ironDark);

  // Weapon Arm + Great Mace (unless chain-cast replaces)
  const handX = neckX + (pose.handDx ?? 10);
  const handY = neckY + 8 + (pose.handDy ?? 0);
  if (!pose.hideMace) {
    drawMalakorMace(c, handX, handY, pose.maceAngle ?? 0.52, 34, true);
  }
  c.fillRect(handX - 3, handY - 3, 6, 6, PAL.steelEdge);

  c.applyOutline(PAL.outline);

  // Glowing Visor Eyes (on top of dark plate)
  const eyeCol = pose.phaseGlow ? PAL.slashPeak : PAL.torchCore;
  c.fillRect(headX + 1, headY - 3, 2, 4, eyeCol);
  c.fillRect(headX + 4, headY - 3, 2, 4, PAL.torchMid);

  // Cleave fire arc
  if (pose.cleaveArc) {
    const ox = handX + 4;
    const oy = handY - 6;
    for (let a = -1.35; a <= 0.65; a += 0.05) {
      const r1 = 42;
      const r2 = 30;
      const col = a > -0.1 ? PAL.slashPeak : (a > -0.6 ? PAL.torchCore : PAL.bloodBright);
      c.drawLine(ox + Math.cos(a) * r2, oy + Math.sin(a) * r2, ox + Math.cos(a) * r1, oy + Math.sin(a) * r1, col, 3);
      c.setPx(ox + Math.cos(a) * (r1 + 1), oy + Math.sin(a) * (r1 + 1), PAL.torchMid);
    }
  }

  // Ground slam shock flare
  if (pose.slamImpact) {
    c.fillRect(handX + 8, groundY - 5, 28, 5, PAL.torchMid);
    c.fillRect(handX + 12, groundY - 8, 18, 4, PAL.torchCore);
    c.fillRect(handX + 16, groundY - 10, 8, 3, PAL.slashPeak);
  }

  // Chain throw / ceiling summon VFX
  if (pose.chainForward) {
    for (let cx = handX + 4; cx <= Math.min(92, handX + 36); cx += 4) {
      c.fillRect(cx, handY - 1, 3, 3, PAL.ironMid);
      c.setPx(cx + 1, handY - 1, PAL.torchCore);
    }
    // Hook tip
    const tipX = Math.min(93, handX + 36);
    c.fillRect(tipX - 2, handY - 4, 5, 8, PAL.steelEdge);
    c.setPx(tipX + 2, handY, PAL.bloodBright);
  }

  // Phase transition roar aura
  if (pose.phaseAura) {
    for (let k = 0; k < 18; k++) {
      const ang = (k / 18) * Math.PI * 2;
      const rx = 26 + (k % 3) * 6;
      const ry = 30 + (k % 2) * 6;
      const ax = Math.round(hipX + Math.cos(ang) * rx);
      const ay = Math.round(hipY - 14 + Math.sin(ang) * ry);
      c.fillRect(ax, ay, 3, 3, k % 2 === 0 ? PAL.torchCore : PAL.bloodBright);
    }
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateBossMalakor() {
  const sheet = new PixelCanvas(576, 864); // 6 cols x 9 rows of 96x96
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 44, hipY: 67, maceAngle: 0.52 },
      { hipX: 44, hipY: 67, torsoDy: 1, headDy: 1, handDy: 1, maceAngle: 0.56 },
      { hipX: 44, hipY: 68, torsoDy: 2, headDy: 2, handDy: 2, maceAngle: 0.58 },
      { hipX: 44, hipY: 67, torsoDy: 1, headDy: 1, handDy: 1, maceAngle: 0.54 },
    ],
    // Row 1: walk (4f)
    [
      { hipX: 45, hipY: 66, lean: 3, fFootX: 11, bFootX: -10, capeDx: -4, maceAngle: 0.70 },
      { hipX: 45, hipY: 67, lean: 4, fFootX: 3, bFootX: -4, capeDx: -6, maceAngle: 0.78 },
      { hipX: 45, hipY: 66, lean: 3, fFootX: -9, bFootX: 10, capeDx: -4, maceAngle: 0.68 },
      { hipX: 45, hipY: 67, lean: 3, fFootX: 3, bFootX: -5, capeDx: -3, maceAngle: 0.74 },
    ],
    // Row 2: windup (4f: 2 overhead + 2 draw-back)
    [
      { hipX: 40, hipY: 67, lean: -3, handDx: -4, handDy: -12, maceAngle: -2.1, phaseGlow: true },
      { hipX: 38, hipY: 68, lean: -5, handDx: -7, handDy: -16, maceAngle: -2.55, phaseGlow: true },
      { hipX: 39, hipY: 69, lean: -4, handDx: -10, handDy: 2, maceAngle: 2.85, phaseGlow: true },
      { hipX: 38, hipY: 70, lean: -5, handDx: -12, handDy: 4, maceAngle: 2.95, phaseGlow: true },
    ],
    // Row 3: cleave (5f)
    [
      { hipX: 40, hipY: 68, lean: -4, handDx: -8, handDy: -12, maceAngle: -2.4, phaseGlow: true },
      { hipX: 50, hipY: 67, lean: 7, fFootX: 13, bFootX: -11, handDx: 14, handDy: 2, maceAngle: 0.15, cleaveArc: true, phaseGlow: true },
      { hipX: 52, hipY: 68, lean: 8, fFootX: 14, bFootX: -12, handDx: 16, handDy: 6, maceAngle: 0.55, cleaveArc: true },
      { hipX: 49, hipY: 69, lean: 5, fFootX: 11, bFootX: -9, handDx: 12, handDy: 9, maceAngle: 0.92 },
      { hipX: 46, hipY: 67, lean: 2, handDx: 10, handDy: 4, maceAngle: 0.65 },
    ],
    // Row 4: slam (5f)
    [
      { hipX: 41, hipY: 64, lean: -3, handDx: 0, handDy: -18, maceAngle: -1.6, phaseGlow: true },
      { hipX: 48, hipY: 70, lean: 7, fFootX: 12, bFootX: -10, handDx: 16, handDy: 14, maceAngle: 0.72, slamImpact: true, phaseGlow: true },
      { hipX: 48, hipY: 71, lean: 6, fFootX: 12, bFootX: -10, handDx: 16, handDy: 15, maceAngle: 0.78, slamImpact: true },
      { hipX: 46, hipY: 69, lean: 4, handDx: 13, handDy: 10, maceAngle: 0.85 },
      { hipX: 44, hipY: 67, lean: 1, handDx: 10, handDy: 2, maceAngle: 0.58 },
    ],
    // Row 5: chain (5f: hook throw / ceiling chains)
    [
      { hipX: 42, hipY: 67, lean: -2, handDx: -4, handDy: -2, maceAngle: 1.9, hideMace: true },
      { hipX: 47, hipY: 67, lean: 5, handDx: 15, handDy: -3, hideMace: true, chainForward: true, phaseGlow: true },
      { hipX: 48, hipY: 67, lean: 6, handDx: 17, handDy: -4, hideMace: true, chainForward: true, phaseGlow: true },
      { hipX: 43, hipY: 68, lean: -2, handDx: 6, handDy: -1, hideMace: true, chainForward: true },
      { hipX: 44, hipY: 67, lean: 0, handDx: 10, handDy: 0, maceAngle: 0.55 },
    ],
    // Row 6: phase (4f: roar + pulse)
    [
      { hipX: 44, hipY: 71, lean: 2, torsoDy: 3, handDx: 8, handDy: 6, maceAngle: 0.9, phaseGlow: true },
      { hipX: 44, hipY: 66, lean: -4, headDy: -3, handDx: -6, handDy: -10, maceAngle: -2.2, phaseGlow: true, phaseAura: true },
      { hipX: 44, hipY: 65, lean: -3, headDy: -4, handDx: 10, handDy: -10, maceAngle: -1.2, phaseGlow: true, phaseAura: true },
      { hipX: 44, hipY: 67, lean: 1, handDx: 10, handDy: 0, maceAngle: 0.5, phaseGlow: true },
    ],
    // Row 7: hurt (2f)
    [
      { hipX: 40, hipY: 67, lean: -4, handDx: 5, handDy: 2, hurt: true },
      { hipX: 41, hipY: 68, lean: -2, handDx: 7, handDy: 3 },
    ],
    // Row 8: death (6f)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
      { deathStage: 4 },
      { deathStage: 5 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBossMalakorCell(rows[r][col]), col * 96, r * 96);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'boss_malakor_sheet.png'));
}

// ---------------------------------------------------------------------------
// 7. Biome 2 Enemy 1: bone_spearman_sheet.png (192x240, 4x5 of 48x48)
//    Row 0: idle (4f), Row 1: move (4f), Row 2: attack (4f), Row 3: hurt (2f), Row 4: death (4f)
// ---------------------------------------------------------------------------
function drawBoneSpearmanCell(pose) {
  const c = new PixelCanvas(48, 48);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    if (d < 2) {
      c.fillEllipse(22, 34 + d * 4, 5, 4, PAL.boneMid);
      c.drawLine(14, 42, 34, 38 + d * 3, PAL.woodMid, 1);
      c.fillRect(28, 37 + d * 3, 5, 2, PAL.steelEdge);
    } else {
      // Scattered bones + skull on floor
      c.fillEllipse(20, 42, 4, 3.5, PAL.boneLit);
      c.setPx(22, 42, PAL.abyss);
      c.drawLine(12, 44, 35, 43, PAL.woodDark, 1);
      c.fillRect(32, 42, 4, 2, PAL.ironMid);
      c.fillRect(24, 43, 6, 2, PAL.boneDark);
    }
    c.applyOutline(PAL.outline);
    return c;
  }

  const hipX = pose.hipX ?? 20;
  const hipY = pose.hipY ?? 34;
  const lean = pose.lean ?? 0;
  const groundY = 45;

  // Skeletal legs
  const bFootX = hipX + (pose.bFootX ?? -3);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 11));
  c.drawLine(hipX - 1, hipY, bFootX, bFootY, PAL.boneDark, 1);

  const fFootX = hipX + (pose.fFootX ?? 3);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 11));
  c.drawLine(hipX + 1, hipY, fFootX, fFootY, PAL.boneMid, 1);
  c.fillRect(fFootX - 1, fFootY - 1, 3, 1, PAL.boneLit);

  // Tattered crypt waistcloth
  c.fillRect(hipX - 3, hipY - 2, 7, 4, PAL.ashMid);
  c.fillRect(hipX - 2, hipY, 4, 4, PAL.b2Rim);

  // Ribcage & spine
  const neckX = hipX + lean;
  const neckY = hipY - 10 + (pose.torsoDy ?? 0);
  c.drawLine(hipX, hipY - 1, neckX, neckY, PAL.boneMid, 2);
  for (let ry = neckY + 2; ry <= hipY - 4; ry += 2) {
    c.fillRect(neckX - 3, ry, 7, 1, PAL.boneLit);
  }
  // Rusted pauldron
  c.fillRect(neckX - 4, neckY, 5, 4, PAL.ironMid);
  c.setPx(neckX - 3, neckY, PAL.rust);

  // Skull head
  const headX = neckX + 1;
  const headY = neckY - 4 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 3.6, 4.0, PAL.boneLit);
  c.fillRect(headX, headY + 1, 3, 2, PAL.boneMid);

  // Long Bone Spear
  const handX = neckX + (pose.handDx ?? 3);
  const handY = neckY + 4 + (pose.handDy ?? 0);
  const ang = pose.spearAngle ?? 0.08;
  const sx0 = handX - Math.cos(ang) * 10;
  const sy0 = handY - Math.sin(ang) * 10;
  const sx1 = handX + Math.cos(ang) * 17;
  const sy1 = handY + Math.sin(ang) * 17;
  c.drawLine(sx0, sy0, sx1, sy1, PAL.woodMid, 1);
  // Spearhead
  const tipX = sx1 + Math.cos(ang) * 5;
  const tipY = sy1 + Math.sin(ang) * 5;
  c.drawLine(sx1, sy1, tipX, tipY, PAL.steelEdge, 2);

  c.applyOutline(PAL.outline);

  // Eye glow
  c.setPx(headX + 2, headY - 1, pose.telegraph ? PAL.bloodBright : PAL.jadeBright);
  if (pose.telegraph) {
    c.setPx(tipX, tipY, PAL.bloodBright);
    c.setPx(tipX + 1, tipY, PAL.torchCore);
  }
  if (pose.thrustTrail) {
    c.drawLine(sx1 - 2, sy1, tipX + 4, tipY, PAL.slashPeak, 1);
    c.drawLine(sx1, sy1 - 1, tipX + 2, tipY - 1, PAL.bloodBright, 1);
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateBoneSpearman() {
  const sheet = new PixelCanvas(192, 240); // 4x5 of 48x48
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 20, hipY: 34, spearAngle: 0.08 },
      { hipX: 20, hipY: 34, torsoDy: 1, headDy: 1, handDy: 1, spearAngle: 0.12 },
      { hipX: 20, hipY: 34, torsoDy: 1, headDy: 1, handDy: 1, spearAngle: 0.12 },
      { hipX: 20, hipY: 34, spearAngle: 0.08 },
    ],
    // Row 1: move (4f)
    [
      { hipX: 21, hipY: 33, lean: 2, fFootX: 5, bFootX: -5, spearAngle: 0.16 },
      { hipX: 21, hipY: 34, lean: 2, fFootX: 1, bFootX: -2, spearAngle: 0.18 },
      { hipX: 21, hipY: 33, lean: 2, fFootX: -4, bFootX: 5, spearAngle: 0.14 },
      { hipX: 21, hipY: 34, lean: 2, fFootX: 2, bFootX: -3, spearAngle: 0.17 },
    ],
    // Row 2: attack (4f: windup -> lunge thrust -> extend -> recover)
    [
      { hipX: 17, hipY: 35, lean: -2, handDx: -3, handDy: 1, spearAngle: -0.08, telegraph: true },
      { hipX: 25, hipY: 34, lean: 5, fFootX: 6, bFootX: -6, handDx: 8, handDy: 0, spearAngle: 0.0, thrustTrail: true },
      { hipX: 25, hipY: 35, lean: 4, fFootX: 5, bFootX: -5, handDx: 7, handDy: 1, spearAngle: 0.04 },
      { hipX: 20, hipY: 34, lean: 0, handDx: 3, handDy: 0, spearAngle: 0.10 },
    ],
    // Row 3: hurt (2f)
    [
      { hipX: 18, hipY: 34, lean: -3, handDx: 1, spearAngle: -0.25, hurt: true },
      { hipX: 19, hipY: 35, lean: -1, handDx: 2 },
    ],
    // Row 4: death (4f)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBoneSpearmanCell(rows[r][col]), col * 48, r * 48);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'bone_spearman_sheet.png'));
}

// ---------------------------------------------------------------------------
// 8. Biome 2 Enemy 2: lantern_wraith_sheet.png (192x192, 4x4 of 48x48)
//    Row 0: hover/idle (4f), Row 1: attack double_shot (4f), Row 2: phase_drift(2f)+hurt(2f), Row 3: death(4f)
// ---------------------------------------------------------------------------
function drawLanternWraithCell(pose) {
  const c = new PixelCanvas(48, 48);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    // Dissolving spectral wisps + falling lantern
    for (let k = 0; k < 10 - d * 2; k++) {
      const wx = 18 + Math.round(hash2(k, d, 612) * 14);
      const wy = 16 + d * 4 + Math.round(hash2(k, d + 5, 612) * 16);
      c.fillRect(wx, wy, 2, 2, k % 2 === 0 ? PAL.jadeDeep : PAL.b2Rim);
    }
    c.fillRect(28, 28 + d * 4, 4, 5, PAL.ironMid);
    c.setPx(29, 30 + d * 4, d < 2 ? PAL.jadeBright : PAL.ashDark);
    c.applyOutline(PAL.outline);
    return c;
  }

  const cx = pose.cx ?? 22;
  const cy = pose.cy ?? 22;
  const sway = pose.sway ?? 0;

  // Floating tattered spectral shroud (no legs)
  for (let row = 0; row <= 18; row++) {
    const t = row / 18;
    const y = cy - 4 + row;
    const hw = Math.round(4 + Math.sin(t * Math.PI * 0.85) * 3 - (row > 14 ? (row - 14) : 0));
    const rx = cx + Math.round(sway * t);
    c.fillRect(rx - hw, y, hw * 2 + 1, 1, PAL.ashDark);
    c.fillRect(rx - hw + 1, y, hw + 1, 1, PAL.b2Mid);
    if (row > 12) c.setPx(rx - hw, y, PAL.jadeDeep);
  }

  // Hooded phantom skull-void head
  c.fillEllipse(cx + 1, cy - 7, 4.5, 5, PAL.b2Lit);
  c.fillRect(cx, cy - 9, 4, 5, PAL.b2Abyss);

  // Crooked iron staff + hanging soul lantern
  const staffX = cx + (pose.staffDx ?? 10);
  const staffY = cy - 6 + (pose.staffDy ?? 0);
  c.drawLine(cx + 3, cy, staffX - 2, staffY, PAL.ironMid, 1);
  c.drawLine(staffX - 2, staffY, staffX + 2, staffY - 2, PAL.ironMid, 1);
  // Hanging Lantern
  const lx = staffX + 2;
  const ly = staffY + 3 + (pose.lanternDy ?? 0);
  c.drawLine(staffX + 2, staffY - 2, lx, ly - 3, PAL.ironDark, 1);
  c.fillRect(lx - 3, ly - 3, 6, 7, PAL.ironDark);
  c.fillRect(lx - 2, ly - 2, 4, 5, pose.castBright ? PAL.torchCore : PAL.jadeDeep);
  c.fillRect(lx - 1, ly - 1, 2, 3, pose.castBright ? PAL.slashPeak : PAL.jadeBright);

  c.applyOutline(PAL.outline);

  // Phantom eyes
  c.setPx(cx + 2, cy - 7, pose.castBright ? PAL.bloodBright : PAL.jadeBright);
  c.setPx(cx + 3, cy - 7, PAL.slashPeak);

  if (pose.castArc) {
    c.setPx(lx + 4, ly - 2, PAL.jadeBright);
    c.setPx(lx + 5, ly + 1, PAL.bloodBright);
  }

  if (pose.phaseAlpha) c.applyAlphaScale(0.45);
  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateLanternWraith() {
  const sheet = new PixelCanvas(192, 192); // 4x4 of 48x48
  const rows = [
    // Row 0: hover / idle (4f)
    [
      { cy: 22, sway: -1, lanternDy: 0 },
      { cy: 21, sway: 0, lanternDy: -1 },
      { cy: 22, sway: 1, lanternDy: 0 },
      { cy: 23, sway: 0, lanternDy: 1 },
    ],
    // Row 1: attack double_shot (4f)
    [
      { cx: 21, cy: 22, staffDx: 9, staffDy: -2, castBright: true },
      { cx: 24, cy: 21, staffDx: 12, staffDy: -3, castBright: true, castArc: true },
      { cx: 23, cy: 22, staffDx: 11, staffDy: -1, castBright: true },
      { cx: 22, cy: 22, staffDx: 10, staffDy: 0 },
    ],
    // Row 2: phase_drift (c0..1) + hurt (c2..3)
    [
      { cx: 20, cy: 22, sway: -3, phaseAlpha: true },
      { cx: 25, cy: 22, sway: 3, phaseAlpha: true },
      { cx: 19, cy: 22, sway: -2, hurt: true },
      { cx: 20, cy: 23, sway: -1 },
    ],
    // Row 3: death (4f)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawLanternWraithCell(rows[r][col]), col * 48, r * 48);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'lantern_wraith_sheet.png'));
}

// ---------------------------------------------------------------------------
// 9. Biome 2 Enemy 3: bell_cursed_sheet.png (256x320, 4x5 of 64x64)
//    Row 0: idle (4f), Row 1: move (4f), Row 2: bell_slam (4f), Row 3: hurt (2f), Row 4: death (4f)
// ---------------------------------------------------------------------------
function drawBellCursedCell(pose) {
  const c = new PixelCanvas(64, 64);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    const y0 = 46 + d * 4;
    c.fillEllipse(28, Math.min(59, y0), 10, 6, PAL.ashDark);
    // Fallen cracked bronze bell on ground
    c.fillEllipse(42, 57, 7, 5, PAL.bronzeMid);
    c.fillRect(38, 56, 8, 5, PAL.bronzeDark);
    c.setPx(42, 55, d < 2 ? PAL.bloodBright : PAL.ashRim);
    c.applyOutline(PAL.outline);
    return c;
  }

  const hipX = pose.hipX ?? 28;
  const hipY = pose.hipY ?? 46;
  const lean = pose.lean ?? 2;
  const groundY = 61;

  // Heavy shrouded legs
  const bFootX = hipX + (pose.bFootX ?? -5);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 15));
  c.drawLine(hipX - 2, hipY, bFootX, bFootY, PAL.b2Dark, 4);

  const fFootX = hipX + (pose.fFootX ?? 5);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 15));
  c.drawLine(hipX + 2, hipY, fFootX, fFootY, PAL.ashMid, 4);

  // Broad hunched shroud body
  const neckX = hipX + lean;
  const neckY = hipY - 16 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 16; row++) {
    const t = row / 16;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 6 ? 7 : 9;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ashDark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.ashMid);
    c.setPx(tx + hw, ty, PAL.ashRim);
  }
  // Iron chain wrapping torso
  c.drawLine(neckX - 6, neckY + 3, hipX + 6, hipY - 3, PAL.ironMid, 2);

  // Drooping veiled head
  const headX = neckX + 3;
  const headY = neckY - 3 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 5, 5, PAL.ashMid);
  c.fillRect(headX + 1, headY - 2, 3, 4, PAL.b2Abyss);

  // Massive Cursed Bronze Bell
  const bx = neckX + (pose.bellDx ?? 11);
  const by = neckY + 5 + (pose.bellDy ?? 0);
  c.fillEllipse(bx, by - 2, 7, 7, PAL.bronzeMid);
  c.fillRect(bx - 8, by + 1, 16, 5, PAL.bronzeLit);
  c.fillRect(bx - 7, by + 2, 14, 3, PAL.bronzeDark);
  // Glowing cursed crack on bell
  c.drawLine(bx - 1, by - 4, bx + 1, by + 3, pose.slamWave ? PAL.torchCore : PAL.bloodBright, 1);

  // Arms gripping bell handle
  c.drawLine(neckX + 2, neckY + 3, bx, by - 6, PAL.ashRim, 2);

  c.applyOutline(PAL.outline);

  // Glowing cursed eyes
  c.setPx(headX + 2, headY - 1, pose.slamWave ? PAL.torchCore : PAL.bloodBright);

  // Acoustic shockwave rings when slamming bell on floor
  if (pose.slamWave) {
    for (const r of [12, 18]) {
      c.drawLine(bx - r, groundY - 2, bx - r + 4, groundY - 6, PAL.bloodBright, 1);
      c.drawLine(bx + r, groundY - 2, bx + r - 4, groundY - 6, PAL.torchCore, 1);
    }
    c.fillRect(bx - 10, groundY - 2, 20, 2, PAL.torchMid);
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateBellCursed() {
  const sheet = new PixelCanvas(256, 320); // 4x5 of 64x64
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 28, hipY: 46, bellDx: 11, bellDy: 1 },
      { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1, bellDx: 11, bellDy: 2 },
      { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1, bellDx: 11, bellDy: 2 },
      { hipX: 28, hipY: 46, bellDx: 11, bellDy: 1 },
    ],
    // Row 1: move (4f)
    [
      { hipX: 29, hipY: 45, lean: 3, fFootX: 7, bFootX: -6, bellDx: 12, bellDy: 0 },
      { hipX: 29, hipY: 46, lean: 3, fFootX: 2, bFootX: -2, bellDx: 12, bellDy: 2 },
      { hipX: 29, hipY: 45, lean: 3, fFootX: -5, bFootX: 6, bellDx: 11, bellDy: 0 },
      { hipX: 29, hipY: 46, lean: 3, fFootX: 2, bFootX: -3, bellDx: 12, bellDy: 2 },
    ],
    // Row 2: attack bell_slam (4f)
    [
      { hipX: 25, hipY: 45, lean: -2, bellDx: 3, bellDy: -16, slamWave: false },
      { hipX: 32, hipY: 47, lean: 5, fFootX: 7, bFootX: -6, bellDx: 14, bellDy: 10, slamWave: true },
      { hipX: 32, hipY: 48, lean: 4, fFootX: 6, bFootX: -5, bellDx: 14, bellDy: 11, slamWave: true },
      { hipX: 29, hipY: 46, lean: 2, bellDx: 11, bellDy: 3 },
    ],
    // Row 3: hurt (2f)
    [
      { hipX: 25, hipY: 46, lean: -2, bellDx: 8, hurt: true },
      { hipX: 26, hipY: 47, lean: 0, bellDx: 9 },
    ],
    // Row 4: death (4f)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBellCursedCell(rows[r][col]), col * 64, r * 64);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'bell_cursed_sheet.png'));
}

// ---------------------------------------------------------------------------
// 10. Biome 2 Elite: ashen_judge_sheet.png (384x448, 6x7 of 64x64)
//     Row 0: idle (4f), Row 1: move (4f), Row 2: cleave_combo (6f),
//     Row 3: shadow_step (4f), Row 4: ash_rain (4f), Row 5: hurt (2f), Row 6: death (4f)
// ---------------------------------------------------------------------------
function drawInquisitorScythe(c, hx, hy, angle, len = 26) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;

  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 8, hy - sin * 8, tx, ty, PAL.ironDark, 2);
  c.drawLine(hx, hy, tx, ty, PAL.ironMid, 1);

  // Curved ember-edged scythe blade
  for (let s = 0; s <= 12; s++) {
    const u = s / 12;
    const bx = tx + px * s * 1.1 - cos * (u * u * 6);
    const by = ty + py * s * 1.1 - sin * (u * u * 6);
    c.fillRect(bx, by, 2, 2, PAL.ironMid);
    c.setPx(bx + cos * 1.5, by + sin * 1.5, u > 0.4 ? PAL.torchCore : PAL.steelEdge);
  }
}

function drawAshenJudgeCell(pose) {
  const c = new PixelCanvas(64, 64);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(30, 56 + d, 11 - d, 4, PAL.ashDark);
    c.drawLine(18, 56, 44, 54 + d, PAL.ironMid, 1);
    for (let k = 0; k < 10; k++) {
      const ax = 20 + Math.round(hash2(k, d, 720) * 24);
      const ay = 55 - d * 5 - Math.round(hash2(k, d + 4, 720) * 14);
      c.setPx(ax, ay, k % 2 === 0 ? PAL.b2Mist : PAL.torchEmber);
    }
    c.applyOutline(PAL.outline);
    return c;
  }

  const hipX = pose.hipX ?? 30;
  const hipY = pose.hipY ?? 45;
  const lean = pose.lean ?? 0;
  const groundY = 61;

  // Flowing ashen-violet inquisitor cloak
  const capeX = hipX - 13 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 2, hipY - 14, capeX, groundY - 2, PAL.b2Mid, 5);
  c.drawLine(hipX + lean, hipY - 14, capeX + 3, groundY - 3, PAL.bloodDeep, 3);

  // Tall armored legs
  const bFootX = hipX + (pose.bFootX ?? -4);
  const fFootX = hipX + (pose.fFootX ?? 4);
  c.drawLine(hipX - 1, hipY, bFootX, groundY, PAL.ironDark, 3);
  c.drawLine(hipX + 1, hipY, fFootX, groundY, PAL.ironMid, 3);

  // Slender tall torso
  const neckX = hipX + lean;
  const neckY = hipY - 17 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 17; row++) {
    const t = row / 17;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 5 ? 4 : 6;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.b2Dark);
    c.fillRect(tx - hw + 1, ty, hw + 1, 1, PAL.b2Lit);
  }
  c.fillRect(neckX - 1, neckY + 2, 2, 13, PAL.bloodMid);

  // Tall Pointed Iron Miter Helm
  const headX = neckX + 1;
  const headY = neckY - 6 + (pose.headDy ?? 0);
  c.fillRect(headX - 4, headY - 6, 8, 10, PAL.ironMid);
  c.drawLine(headX - 3, headY - 6, headX, headY - 13, PAL.steelEdge, 2);
  c.drawLine(headX + 3, headY - 6, headX, headY - 13, PAL.ironMid, 2);
  c.fillRect(headX, headY - 4, 4, 6, PAL.b2Abyss);

  // Weapon Arm + Halberd-Scythe
  const handX = neckX + (pose.handDx ?? 6);
  const handY = neckY + 5 + (pose.handDy ?? 0);
  drawInquisitorScythe(c, handX, handY, pose.scytheAngle ?? -0.45, 25);

  c.applyOutline(PAL.outline);

  // Glowing ember eyes inside miter
  c.setPx(headX + 2, headY - 2, PAL.torchCore);
  c.setPx(headX + 3, headY - 2, PAL.bloodBright);

  if (pose.slashArc) {
    const ox = handX + 2;
    const oy = handY - 3;
    for (let a = -1.2; a <= 0.7; a += 0.06) {
      const r1 = 26;
      const r2 = 18;
      const col = a > -0.1 ? PAL.slashPeak : PAL.torchMid;
      c.drawLine(ox + Math.cos(a) * r2, oy + Math.sin(a) * r2, ox + Math.cos(a) * r1, oy + Math.sin(a) * r1, col, 2);
    }
  }

  if (pose.ashBurst) {
    for (let k = 0; k < 12; k++) {
      const ax = hipX - 12 + Math.round(hash2(k, 3, 733) * 24);
      const ay = 14 + Math.round(hash2(k, 7, 733) * 44);
      c.fillRect(ax, ay, 2, 2, k % 2 === 0 ? PAL.b2Mist : PAL.torchCore);
    }
  }

  if (pose.fadeAlpha) c.applyAlphaScale(pose.fadeAlpha);
  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateAshenJudge() {
  const sheet = new PixelCanvas(384, 448); // 6 cols x 7 rows of 64x64
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 30, hipY: 45, scytheAngle: -0.45 },
      { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, scytheAngle: -0.42 },
      { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, scytheAngle: -0.42 },
      { hipX: 30, hipY: 45, scytheAngle: -0.45 },
    ],
    // Row 1: move (4f)
    [
      { hipX: 31, hipY: 44, lean: 3, fFootX: 6, bFootX: -5, capeDx: -3, scytheAngle: -0.25 },
      { hipX: 31, hipY: 45, lean: 3, fFootX: 2, bFootX: -2, capeDx: -4, scytheAngle: -0.20 },
      { hipX: 31, hipY: 44, lean: 3, fFootX: -4, bFootX: 5, capeDx: -3, scytheAngle: -0.28 },
      { hipX: 31, hipY: 45, lean: 3, fFootX: 2, bFootX: -3, capeDx: -2, scytheAngle: -0.22 },
    ],
    // Row 2: cleave_combo (6f: w1, hit1, w2, hit2, rec1, rec2)
    [
      { hipX: 27, hipY: 45, lean: -3, handDx: -2, handDy: -6, scytheAngle: -2.2 },
      { hipX: 34, hipY: 45, lean: 5, fFootX: 7, bFootX: -6, handDx: 8, handDy: 1, scytheAngle: 0.35, slashArc: true },
      { hipX: 32, hipY: 46, lean: -2, handDx: 2, handDy: 5, scytheAngle: 2.3 },
      { hipX: 36, hipY: 44, lean: 6, fFootX: 8, bFootX: -7, handDx: 10, handDy: -2, scytheAngle: -0.45, slashArc: true },
      { hipX: 32, hipY: 45, lean: 2, handDx: 7, handDy: 2, scytheAngle: -0.2 },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: 0, scytheAngle: -0.45 },
    ],
    // Row 3: shadow_step (4f: vanish -> fade -> appear -> ambush)
    [
      { hipX: 30, hipY: 45, lean: 2, ashBurst: true, fadeAlpha: 0.75 },
      { hipX: 30, hipY: 45, lean: 3, ashBurst: true, fadeAlpha: 0.25 },
      { hipX: 30, hipY: 44, lean: -2, handDx: 0, handDy: -7, scytheAngle: -2.1, ashBurst: true },
      { hipX: 34, hipY: 45, lean: 6, fFootX: 7, bFootX: -6, handDx: 9, handDy: 1, scytheAngle: 0.4, slashArc: true },
    ],
    // Row 4: ash_rain (4f)
    [
      { hipX: 30, hipY: 45, lean: -1, handDx: 4, handDy: -10, scytheAngle: -1.57 },
      { hipX: 30, hipY: 44, lean: -2, handDx: 4, handDy: -13, scytheAngle: -1.57, ashBurst: true },
      { hipX: 30, hipY: 44, lean: -1, handDx: 4, handDy: -12, scytheAngle: -1.57, ashBurst: true },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: -2, scytheAngle: -0.6 },
    ],
    // Row 5: hurt (2f)
    [
      { hipX: 27, hipY: 45, lean: -3, hurt: true },
      { hipX: 28, hipY: 46, lean: -1 },
    ],
    // Row 6: death (4f)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawAshenJudgeCell(rows[r][col]), col * 64, r * 64);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'ashen_judge_sheet.png'));
}

// ---------------------------------------------------------------------------
// 11. Shop / Cells / Rune Door / Rune Switch / Secret Wall / Blueprint #1 / 3 Mutations
// ---------------------------------------------------------------------------
function generateShopAltar() {
  // 48x48 static altar prop (pivot foot (24, 46))
  const c = new PixelCanvas(48, 48);

  // Carved stone altar pedestal
  c.fillRect(6, 40, 36, 6, PAL.b2Mid);
  c.fillRect(6, 40, 36, 1, PAL.b2Rim);
  c.fillRect(10, 26, 28, 14, PAL.b2Dark);
  c.fillRect(11, 27, 26, 12, PAL.b2Mid);
  // Tabletop slab
  c.fillRect(7, 23, 34, 4, PAL.b2Lit);
  c.fillRect(7, 23, 34, 1, PAL.b2Rim);
  // Cloth runner down center
  c.fillRect(18, 24, 12, 16, PAL.bloodDeep);
  c.fillRect(20, 24, 8, 14, PAL.bloodMid);
  c.fillRect(22, 27, 4, 4, PAL.torchCore); // gold merchant sigil

  // Soul-Scale & Lantern + Vial on altar top
  // Left: Crimson Vial
  c.fillRect(11, 17, 5, 6, PAL.bloodMid);
  c.fillRect(12, 15, 3, 2, PAL.steelEdge);
  c.setPx(12, 18, PAL.bloodBright);
  // Center: Hanging Soul Lantern / Forge Flame
  c.drawLine(24, 8, 24, 23, PAL.ironMid, 2);
  c.drawLine(20, 10, 28, 10, PAL.ironMid, 1);
  c.fillEllipse(24, 14, 3.5, 4, PAL.jadeDeep);
  c.fillEllipse(24, 14, 2, 2.5, PAL.jadeBright);
  c.setPx(24, 14, PAL.slashPeak);
  // Right: Scroll / Gold Cell Bowl
  c.fillRect(31, 18, 7, 5, PAL.bronzeMid);
  c.fillRect(32, 16, 5, 2, PAL.torchCore);

  c.applyOutline(PAL.outline);
  c.writePNG(path.join(OUT_DIR, 'shop_altar.png'));
}

function generateCellOrb() {
  // 64x16 (4x1 of 16x16), pulsing soul-cell orb
  const sheet = new PixelCanvas(64, 16);
  for (let f = 0; f < 4; f++) {
    const c = new PixelCanvas(16, 16);
    const dy = (f === 1 ? -1 : (f === 3 ? 1 : 0));
    const r = (f === 1 || f === 2) ? 4.2 : 3.6;
    c.fillEllipse(8, 8 + dy, r + 1, r + 1, withAlpha(PAL.jadeDeep, 140));
    c.fillEllipse(8, 8 + dy, r, r, PAL.jadeDeep);
    c.fillEllipse(8, 8 + dy, r - 1.2, r - 1.2, PAL.jadeBright);
    c.setPx(7, 7 + dy, PAL.slashPeak);
    c.setPx(8, 7 + dy, PAL.slashPeak);
    c.applyOutline(PAL.outline);
    sheet.blit(c, f * 16, 0);
  }
  sheet.writePNG(path.join(OUT_DIR, 'cell_orb.png'));
}

function generateRuneDoor() {
  // 96x64 (3x1 of 32x64): f0 sealed, f1 unlocking flash, f2 open archway
  const sheet = new PixelCanvas(96, 64);

  for (let f = 0; f < 3; f++) {
    const c = new PixelCanvas(32, 64);
    // Stone doorframe outer
    c.fillRect(2, 2, 28, 60, PAL.b2Mid);
    c.fillRect(2, 2, 28, 2, PAL.b2Rim);
    c.fillRect(2, 2, 3, 60, PAL.b2Lit);
    c.fillRect(27, 2, 3, 60, PAL.b2Dark);

    if (f < 2) {
      // Heavy sealed slab inside frame
      c.fillRect(6, 6, 20, 56, PAL.b2Dark);
      c.fillRect(7, 7, 18, 54, PAL.ironDark);
      // Carved glowing rune sigil down center
      const runeCol = f === 0 ? PAL.jadeDeep : PAL.torchCore;
      const runeBright = f === 0 ? PAL.jadeBright : PAL.slashPeak;
      c.drawLine(16, 14, 16, 50, runeCol, 2);
      c.drawLine(11, 22, 21, 22, runeCol, 2);
      c.drawLine(11, 22, 16, 14, runeBright, 1);
      c.drawLine(21, 22, 16, 14, runeBright, 1);
      c.drawLine(12, 36, 20, 44, runeBright, 1);
      c.drawLine(20, 36, 12, 44, runeBright, 1);
    } else {
      // Open darkened passage + faint threshold rim
      c.fillRect(6, 6, 20, 56, PAL.b2Abyss);
      c.fillRect(6, 6, 20, 2, PAL.jadeDeep);
    }

    c.applyOutline(PAL.outline);
    sheet.blit(c, f * 32, 0);
  }
  sheet.writePNG(path.join(OUT_DIR, 'rune_door.png'));
}

function generateRuneSwitch() {
  // 48x24 (2x1 of 24x24): f0 inactive, f1 activated
  const sheet = new PixelCanvas(48, 24);
  for (let f = 0; f < 2; f++) {
    const c = new PixelCanvas(24, 24);
    // Stone obelisk base
    c.fillRect(5, 19, 14, 4, PAL.b2Lit);
    c.fillRect(5, 19, 14, 1, PAL.b2Rim);
    c.fillRect(7, 6, 10, 13, PAL.b2Mid);
    c.fillRect(9, 3, 6, 3, PAL.b2Lit);
    // Rune crystal
    if (f === 0) {
      c.fillRect(10, 9, 4, 6, PAL.ironDark);
      c.fillRect(11, 10, 2, 4, PAL.jadeDeep);
    } else {
      c.fillRect(9, 8, 6, 8, PAL.jadeDeep);
      c.fillRect(10, 9, 4, 6, PAL.jadeBright);
      c.fillRect(11, 11, 2, 2, PAL.slashPeak);
      c.setPx(12, 2, PAL.torchCore);
    }
    c.applyOutline(PAL.outline);
    sheet.blit(c, f * 24, 0);
  }
  sheet.writePNG(path.join(OUT_DIR, 'rune_switch.png'));
}

function generateSecretWallCrack() {
  // 48x48 (3x1 of 16x48): f0 subtle crack, f1 strong-torch jade shimmer, f2 damaged half-broken
  const sheet = new PixelCanvas(48, 48);
  for (let f = 0; f < 3; f++) {
    const ox = f * 16;
    for (let ty = 0; ty < 3; ty++) {
      drawCatacombStoneTile(sheet, ox, ty * 16, { seed: 550 + ty });
    }
    // Diagonal crack through 3 tiles
    const crackCol = f === 1 ? PAL.jadeBright : PAL.b2Abyss;
    sheet.drawLine(ox + 11, 4, ox + 5, 18, crackCol, 1);
    sheet.drawLine(ox + 5, 18, ox + 10, 32, crackCol, 1);
    sheet.drawLine(ox + 10, 32, ox + 4, 44, crackCol, 1);
    if (f === 1) {
      // Shimmering rune hint when Torch >= 50%
      sheet.setPx(ox + 8, 12, PAL.jadeDeep);
      sheet.setPx(ox + 7, 25, PAL.slashPeak);
      sheet.setPx(ox + 6, 38, PAL.jadeDeep);
    }
    if (f === 2) {
      // Half-crumbled gap revealing abyss behind
      sheet.fillRect(ox + 4, 14, 8, 18, PAL.b2Abyss);
      sheet.drawLine(ox + 3, 14, ox + 12, 32, PAL.b2Rim, 1);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'secret_wall_crack.png'));
}

function generateIconGreatsword() {
  // 16x16 Blueprint #1 Weapon Icon: Đại Kiếm Lửa Ngục (Hellfire Greatsword)
  const c = new PixelCanvas(16, 16);
  // Broad heavy blade diagonally from (3,12) to (13,2)
  c.drawLine(3, 12, 13, 2, PAL.ironDark, 3);
  c.drawLine(4, 11, 13, 2, PAL.ironMid, 2);
  c.drawLine(5, 10, 13, 2, PAL.steelEdge, 1);
  // Fiery hellfire fuller vein down blade
  c.drawLine(6, 10, 11, 5, PAL.torchEmber, 1);
  c.setPx(8, 8, PAL.torchMid);
  c.setPx(10, 6, PAL.torchCore);
  c.setPx(12, 3, PAL.slashPeak);
  // Heavy horned crossguard & pommel
  c.drawLine(3, 8, 7, 12, PAL.ironMid, 2);
  c.setPx(2, 8, PAL.torchCore);
  c.setPx(7, 13, PAL.torchCore);
  c.drawLine(2, 13, 4, 11, PAL.bloodMid, 1);
  c.applyOutline(PAL.outline);
  c.writePNG(path.join(OUT_DIR, 'icon_greatsword.png'));
}

function generateMutationIcons() {
  // 1. icon_mut_flame.png (16x16) — Ngọn Lửa Không Tắt (Unquenchable Ember)
  const f = new PixelCanvas(16, 16);
  f.fillEllipse(8, 10, 4.5, 4.5, PAL.torchEmber);
  f.drawLine(8, 13, 8, 3, PAL.torchMid, 3);
  f.drawLine(6, 10, 5, 5, PAL.torchEmber, 1);
  f.drawLine(10, 10, 11, 6, PAL.torchEmber, 1);
  f.fillEllipse(8, 10, 2.5, 3, PAL.torchCore);
  f.fillRect(7, 7, 2, 3, PAL.slashPeak);
  f.applyOutline(PAL.outline);
  f.writePNG(path.join(OUT_DIR, 'icon_mut_flame.png'));

  // 2. icon_mut_blood.png (16x16) — Huyết Tế Bóng Tối (Bloodlust Pact)
  const b = new PixelCanvas(16, 16);
  // Crimson blood droplet + twin dark crescent fangs
  b.fillEllipse(8, 10, 4.2, 4.2, PAL.bloodDeep);
  b.drawLine(8, 11, 8, 3, PAL.bloodMid, 2);
  b.fillEllipse(8, 10, 2.5, 2.5, PAL.bloodBright);
  b.setPx(7, 8, PAL.slashPeak);
  b.drawLine(3, 12, 5, 5, PAL.steelEdge, 1);
  b.drawLine(13, 12, 11, 5, PAL.steelEdge, 1);
  b.applyOutline(PAL.outline);
  b.writePNG(path.join(OUT_DIR, 'icon_mut_blood.png'));

  // 3. icon_mut_ash.png (16x16) — Phản Đòn Tro Tàn (Ashen Retaliation)
  const a = new PixelCanvas(16, 16);
  // Gothic ash shield cracked with exploding retaliation sparks
  a.fillRect(4, 3, 8, 7, PAL.b2Mid);
  a.fillRect(5, 10, 6, 2, PAL.b2Dark);
  a.fillRect(7, 12, 2, 2, PAL.b2Dark);
  a.fillRect(4, 3, 8, 1, PAL.b2Rim);
  // Cracked ember burst inside shield
  a.drawLine(6, 5, 10, 9, PAL.torchMid, 1);
  a.drawLine(10, 5, 6, 9, PAL.torchCore, 1);
  a.setPx(8, 7, PAL.slashPeak);
  a.setPx(3, 4, PAL.jadeBright);
  a.setPx(12, 4, PAL.jadeBright);
  a.applyOutline(PAL.outline);
  a.writePNG(path.join(OUT_DIR, 'icon_mut_ash.png'));
}

// ---------------------------------------------------------------------------
// Main Execution
// ---------------------------------------------------------------------------
function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  generateCatacombsTileset();
  generateBiome2ParallaxFar();
  generateBiome2ParallaxMid();
  generateBossMalakor();
  generateBoneSpearman();
  generateLanternWraith();
  generateBellCursed();
  generateAshenJudge();
  generateShopAltar();
  generateCellOrb();
  generateRuneDoor();
  generateRuneSwitch();
  generateSecretWallCrack();
  generateIconGreatsword();
  generateMutationIcons();

  console.log(`[Hell Gate GĐ2] Generated Biome 2, Boss & Roguelike pixel-art PNGs in: ${OUT_DIR}`);
}

main();
