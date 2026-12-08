#!/usr/bin/env node
/**
 * Hell Gate — GĐ1 Deterministic Pixel-Art Asset Generator (Biome 1: Ngục Tối)
 * Pure Node.js (fs, path, zlib) — 0 external dependencies.
 * Generates 100% original pixel-art PNGs into:
 *   godot/art/
 *
 * Run: node tools/generate_gd1_art.mjs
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
// 2. Color & PixelCanvas Helpers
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
// 3. Shared Gothic Prison Palette (Matches docs/DESIGN.md)
// ---------------------------------------------------------------------------
const PAL = {
  abyss:       hex('#070910'),
  void:        hex('#0e121c'),
  bgDark:      hex('#161c2a'),
  stoneMid:    hex('#222a3d'),
  stoneLit:    hex('#2f3a52'),
  stoneRim:    hex('#455678'),
  mistCold:    hex('#6b84ad'),
  mossDark:    hex('#1f3d38'),
  mossLit:     hex('#2c5950'),

  torchCore:   hex('#ffc23d'),
  torchMid:    hex('#ff8a2a'),
  torchEmber:  hex('#c9281f'),

  bloodDeep:   hex('#6e121b'),
  bloodMid:    hex('#9e1b24'),
  bloodBright: hex('#e03c3c'),

  jadeDeep:    hex('#1aa89e'),
  jadeBright:  hex('#5ef2d6'),

  ironDark:    hex('#111520'),
  ironMid:     hex('#283145'),
  rust:        hex('#8c3b20'),
  steelEdge:   hex('#9ab0c4'),
  slashPeak:   hex('#f2f6fa'),

  woodDark:    hex('#2d1e14'),
  woodMid:     hex('#4f3524'),
  woodLit:     hex('#6e4b34'),

  huskDark:    hex('#293245'),
  huskSkin:    hex('#4d5b73'),
  huskLit:     hex('#6b7a94'),

  boneDark:    hex('#5e5a55'),
  boneMid:     hex('#9e978b'),
  boneLit:     hex('#d4ccc0'),

  ashDark:     hex('#1b1d28'),
  ashMid:      hex('#333647'),
  ashRim:      hex('#535870'),

  cloakDark:   hex('#171d2c'),
  cloakMid:    hex('#26314a'),
  cloakRim:    hex('#42567d'),

  outline:     hex('#090c14'),
};

function smoothstep(edge0, edge1, x) {
  const t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)));
  return t * t * (3 - 2 * t);
}

// ---------------------------------------------------------------------------
// 4. BUG-01 Fix: light_godray_cone.png (256x256, texture_scale=2.0)
//    Center (128, 128) placed at BarredWindow local (-16, -22).
//    Strictly 0 alpha before/above/left of window opening -> ZERO leak!
// ---------------------------------------------------------------------------
function generateGodRayConeLight() {
  const size = 256;
  const c = new PixelCanvas(size, size);
  const cx = 128;
  const cy = 128;
  const scale = 2.0; // texture_scale in Godot
  const maxR = 124.0;

  // Window opening relative to L(-16, -22):
  //   x in [10, 37] -> dx in [26, 53]
  //   arch top (23.5, 8) -> (39.5, 30); right shoulder (37, 22) -> (53, 44)
  //   sill bottom (10, 55) -> (26, 77)
  // Ray angles from L(0, 0):
  //   Top boundary (slightly generous to include right bevel): atan2(30, 44) ~ 0.598 rad
  //   Bottom boundary (to sill left corner): atan2(77, 26) ~ 1.245 rad
  const thetaMin = 0.56;
  const thetaMax = 1.28;

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const tx = x - cx;
      const ty = y - cy;
      const rTex = Math.sqrt(tx * tx + ty * ty);
      if (rTex >= maxR || tx <= 0 || ty <= 0) continue;

      const wx = tx * scale;
      const wy = ty * scale;

      // Hard pre-window gate: zero light in the cavity between light origin and window frame
      const gateX = smoothstep(21.0, 27.0, wx);
      const gateY = smoothstep(26.0, 32.0, wy);
      const preWindow = gateX * gateY;
      if (preWindow <= 0.001) continue;

      const theta = Math.atan2(wy, wx);
      const angTop = smoothstep(thetaMin - 0.05, thetaMin + 0.07, theta);
      const angBot = 1.0 - smoothstep(thetaMax - 0.07, thetaMax + 0.06, theta);
      const angMask = angTop * angBot;
      if (angMask <= 0.001) continue;

      const radial = Math.pow(1.0 - rTex / maxR, 1.85);
      const a = Math.round(Math.max(0, Math.min(1, preWindow * angMask * radial)) * 255);
      if (a > 0) c.setRaw(x, y, [255, 255, 255, a]);
    }
  }

  c.writePNG(path.join(OUT_DIR, 'light_godray_cone.png'));
}

// ---------------------------------------------------------------------------
// 5. Biome 1 Props & Architectural Tiles: prison_props.png (128x64, 8x4 x 16x16)
//    Row 0: Gothic Arch (L, Keystone, R), Heavy Pillar (Cap, Shaft, Base), Wall Crack, Wall Moss
//    Row 1: Iron Arena Gate Closed (Top, Mid, Bot), Open Gate (Top, Bot), Torch Sconce Lit, Bone Pile, Skull Niche
//    Row 2: Blood-stained Floor (A, B), Sewer Drain, Iron Spike Hazard, Shackle Wall, Carved Rune Brick (A, B, Empty)
//    Row 3: Thick Door Frame (L, Top, R), Stone Pedestal (L, Mid, R), Stone Step (L, R)
// ---------------------------------------------------------------------------
function drawBgBrickBase(c, ox, oy, seed) {
  c.fillRect(ox, oy, 16, 16, PAL.void);
  const bricks = [[0, 0, 7, 7], [8, 0, 8, 7], [0, 8, 11, 8], [12, 8, 4, 8]];
  for (const [bx, by, bw, bh] of bricks) {
    for (let y = 0; y < bh - 1; y++) {
      for (let x = 0; x < bw - 1; x++) {
        const px = ox + bx + x;
        const py = oy + by + y;
        const n = hash2(px, py, seed);
        let col = PAL.bgDark;
        if (y === 0) col = PAL.stoneMid;
        else if (n < 0.16) col = PAL.void;
        else if (n > 0.86) col = PAL.stoneMid;
        c.setPx(px, py, col);
      }
    }
  }
}

function generatePrisonProps() {
  const c = new PixelCanvas(128, 64);

  // Row 0, Col 0..2: Pointed Gothic Arch Span (L, Keystone, R)
  // (0,0) Arch L
  for (let y = 0; y < 16; y++) {
    for (let x = 0; x < 16; x++) {
      if (y < 6 || x < 5 || (x + y < 17)) {
        c.setPx(x, y, y < 3 ? PAL.stoneLit : PAL.stoneMid);
        if (x + y === 16 || x + y === 17) c.setPx(x, y, PAL.stoneRim);
      }
    }
  }
  c.fillRect(0, 0, 16, 1, PAL.stoneRim);
  // (1,0) Arch Keystone
  c.fillRect(16, 0, 16, 6, PAL.stoneMid);
  c.fillRect(16, 0, 16, 1, PAL.stoneRim);
  c.fillRect(21, 1, 6, 8, PAL.stoneLit);
  c.fillRect(22, 1, 4, 7, PAL.stoneRim);
  c.fillRect(21, 9, 6, 1, PAL.void);
  // (2,0) Arch R
  for (let y = 0; y < 16; y++) {
    for (let x = 0; x < 16; x++) {
      if (y < 6 || x > 10 || ((15 - x) + y < 17)) {
        c.setPx(32 + x, y, y < 3 ? PAL.stoneLit : PAL.stoneMid);
        if ((15 - x) + y === 16 || (15 - x) + y === 17) c.setPx(32 + x, y, PAL.stoneRim);
      }
    }
  }
  c.fillRect(32, 0, 16, 1, PAL.stoneRim);

  // (3,0) Heavy Pillar Cap, (4,0) Shaft, (5,0) Base (full 14px wide)
  c.fillRect(48, 0, 16, 5, PAL.stoneLit);
  c.fillRect(48, 0, 16, 1, PAL.stoneRim);
  c.fillRect(49, 5, 14, 11, PAL.stoneMid);
  c.fillRect(50, 5, 3, 11, PAL.stoneLit);
  c.fillRect(60, 5, 2, 11, PAL.bgDark);

  c.fillRect(65, 0, 14, 16, PAL.stoneMid);
  c.fillRect(66, 0, 3, 16, PAL.stoneLit);
  c.fillRect(76, 0, 2, 16, PAL.bgDark);
  c.fillRect(65, 7, 14, 1, PAL.void);

  c.fillRect(81, 0, 14, 10, PAL.stoneMid);
  c.fillRect(82, 0, 3, 10, PAL.stoneLit);
  c.fillRect(80, 10, 16, 6, PAL.stoneLit);
  c.fillRect(80, 10, 16, 1, PAL.stoneRim);
  c.fillRect(80, 15, 16, 1, PAL.void);

  // (6,0) Deep Cracked Stone Bg
  drawBgBrickBase(c, 96, 0, 101);
  c.drawLine(99, 2, 104, 8, PAL.abyss, 1);
  c.drawLine(104, 8, 102, 14, PAL.abyss, 1);
  c.setPx(100, 2, PAL.stoneRim);

  // (7,0) Mossy Wall Bg
  drawBgBrickBase(c, 112, 0, 102);
  c.fillRect(114, 1, 5, 3, PAL.mossDark);
  c.fillRect(115, 1, 3, 2, PAL.mossLit);
  c.fillRect(121, 9, 5, 4, PAL.mossDark);
  c.fillRect(122, 9, 2, 2, PAL.mossLit);

  // Row 1, Col 0..2: Arena Iron Portcullis Gate Closed (Top, Mid, Bottom)
  for (let row = 0; row < 3; row++) {
    const ox = row * 16;
    const oy = 16;
    c.fillRect(ox + 1, oy, 14, 16, PAL.abyss);
    for (const bx of [3, 7, 11]) {
      c.fillRect(ox + bx, oy, 2, 16, PAL.ironMid);
      c.fillRect(ox + bx, oy, 1, 16, PAL.steelEdge);
    }
    if (row === 0) {
      c.fillRect(ox, oy, 16, 3, PAL.stoneLit);
      c.fillRect(ox, oy + 3, 16, 2, PAL.ironDark);
    }
    if (row === 1) {
      c.fillRect(ox + 1, oy + 6, 14, 3, PAL.ironDark);
      c.fillRect(ox + 1, oy + 6, 14, 1, PAL.ironMid);
    }
    if (row === 2) {
      // Spiked bottom teeth
      c.fillRect(ox + 1, oy + 10, 14, 2, PAL.ironDark);
      for (const bx of [3, 7, 11]) {
        c.fillRect(ox + bx, oy + 12, 2, 3, PAL.steelEdge);
        c.setPx(ox + bx, oy + 15, PAL.rust);
      }
    }
  }

  // (3,1) Open Gate Raised Top & (4,1) Empty Open Gateway Frame
  c.fillRect(48, 16, 16, 4, PAL.stoneLit);
  c.fillRect(49, 20, 14, 3, PAL.ironDark);
  for (const bx of [51, 55, 59]) {
    c.fillRect(bx, 23, 2, 2, PAL.steelEdge);
  }
  c.fillRect(64, 16, 2, 16, PAL.stoneMid);
  c.fillRect(78, 16, 2, 16, PAL.stoneMid);

  // (5,1) Ornate Wall Brazier Bracket
  drawBgBrickBase(c, 80, 16, 108);
  c.fillRect(85, 22, 6, 3, PAL.ironMid);
  c.fillRect(84, 21, 8, 2, PAL.steelEdge);
  c.fillRect(87, 25, 2, 6, PAL.ironDark);

  // (6,1) Bone Pile
  c.fillRect(98, 29, 12, 3, PAL.boneDark);
  c.drawLine(99, 28, 105, 30, PAL.boneMid, 1);
  c.drawLine(104, 29, 109, 27, PAL.boneLit, 1);
  c.fillRect(102, 26, 4, 4, PAL.boneLit);
  c.setPx(103, 28, PAL.abyss);
  c.setPx(105, 28, PAL.abyss);

  // (7,1) Skull Wall Niche
  drawBgBrickBase(c, 112, 16, 110);
  c.fillRect(116, 20, 8, 9, PAL.abyss);
  c.fillRect(117, 22, 6, 5, PAL.boneMid);
  c.fillRect(118, 21, 4, 4, PAL.boneLit);
  c.setPx(118, 24, PAL.abyss);
  c.setPx(121, 24, PAL.abyss);

  // Row 2: Blood-stained floor, grate, spikes, shackle wall, rune stone
  // (0,2) & (1,2) Blood-splattered stone top
  for (let i = 0; i < 2; i++) {
    const ox = i * 16;
    c.fillRect(ox, 32, 16, 1, PAL.stoneRim);
    c.fillRect(ox, 33, 16, 2, PAL.stoneLit);
    c.fillRect(ox, 35, 16, 13, PAL.stoneMid);
    c.fillRect(ox + 3, 32, 6, 2, PAL.bloodMid);
    c.fillRect(ox + 5, 34, 3, 3 + i * 2, PAL.bloodDeep);
    c.setPx(ox + 4, 32, PAL.bloodBright);
  }
  // (2,2) Floor Grate Drain
  c.fillRect(32, 32, 16, 16, PAL.abyss);
  c.fillRect(32, 32, 16, 2, PAL.ironMid);
  for (let bx = 34; bx < 48; bx += 3) {
    c.fillRect(bx, 34, 1, 14, PAL.ironMid);
  }
  // (3,2) Iron Floor Spikes (warning hazard accent)
  for (let sx = 49; sx < 63; sx += 4) {
    c.fillRect(sx, 40, 3, 8, PAL.ironMid);
    c.fillRect(sx + 1, 36, 1, 12, PAL.steelEdge);
    c.setPx(sx + 1, 36, PAL.bloodBright);
  }
  // (4,2) Wall Shackle Ring
  drawBgBrickBase(c, 64, 32, 115);
  c.fillRect(70, 37, 4, 4, PAL.ironMid);
  c.fillRect(71, 38, 2, 2, PAL.abyss);
  c.fillRect(71, 41, 2, 6, PAL.ironDark);
  // (5,2) & (6,2) Glowing Jade Rune Brick (hints portal/lore)
  drawBgBrickBase(c, 80, 32, 118);
  c.drawLine(85, 36, 85, 43, PAL.jadeDeep, 1);
  c.drawLine(85, 38, 90, 36, PAL.jadeBright, 1);
  c.drawLine(85, 40, 90, 42, PAL.jadeDeep, 1);

  drawBgBrickBase(c, 96, 32, 119);
  c.fillRect(101, 36, 6, 6, PAL.void);
  c.fillRect(102, 37, 4, 4, PAL.torchEmber);
  c.fillRect(103, 38, 2, 2, PAL.torchMid);

  // Row 3: Stone Pedestal (L, Mid, R) & Steps
  for (let i = 0; i < 3; i++) {
    const ox = i * 16;
    c.fillRect(ox, 48, 16, 3, PAL.stoneRim);
    c.fillRect(ox, 51, 16, 13, PAL.stoneMid);
    if (i === 0) c.fillRect(ox, 48, 2, 16, PAL.stoneLit);
    if (i === 2) c.fillRect(ox + 14, 48, 2, 16, PAL.bgDark);
  }

  c.writePNG(path.join(OUT_DIR, 'prison_props.png'));
}

// ---------------------------------------------------------------------------
// 6. Brazier (24x32 static + 48x32 unlit/lit sheet)
// ---------------------------------------------------------------------------
function drawBrazierFrame(lit) {
  const c = new PixelCanvas(24, 32);

  // Stone pedestal base (y=22..31)
  c.fillRect(5, 27, 14, 4, PAL.stoneMid);
  c.fillRect(5, 27, 14, 1, PAL.stoneRim);
  c.fillRect(7, 21, 10, 6, PAL.stoneMid);
  c.fillRect(8, 21, 3, 6, PAL.stoneLit);
  c.fillRect(14, 21, 2, 6, PAL.bgDark);

  // Wrought-iron stem & tripod legs (y=14..22)
  c.fillRect(10, 14, 4, 8, PAL.ironDark);
  c.fillRect(11, 14, 1, 8, PAL.ironMid);
  c.drawLine(7, 21, 10, 15, PAL.ironMid, 1);
  c.drawLine(16, 21, 13, 15, PAL.ironMid, 1);

  // Wide iron fire bowl (y=7..14, x=3..20)
  c.fillRect(3, 8, 18, 3, PAL.ironMid);
  c.fillRect(5, 11, 14, 3, PAL.ironDark);
  c.fillRect(7, 14, 10, 2, PAL.ironDark);
  // Bowl spikes / rim rivets
  c.fillRect(2, 7, 20, 2, PAL.steelEdge);
  c.fillRect(4, 9, 16, 1, PAL.ironDark);
  for (const rx of [4, 9, 14, 19]) {
    c.setPx(rx, 9, PAL.stoneRim);
  }

  // Coals inside bowl
  if (lit) {
    c.fillRect(5, 6, 14, 2, PAL.torchEmber);
    c.fillRect(7, 5, 10, 2, PAL.torchMid);
    c.fillRect(9, 4, 6, 2, PAL.torchCore);
    c.setPx(11, 3, PAL.slashPeak);
  } else {
    c.fillRect(6, 7, 12, 1, PAL.ashDark);
    c.setPx(9, 7, PAL.torchEmber);
    c.setPx(13, 7, PAL.ashRim);
  }

  c.applyOutline(PAL.outline);
  return c;
}

function generateBrazier() {
  const lit = drawBrazierFrame(true);
  lit.writePNG(path.join(OUT_DIR, 'brazier.png'));

  const sheet = new PixelCanvas(48, 32);
  sheet.blit(drawBrazierFrame(false), 0, 0);
  sheet.blit(lit, 24, 0);
  sheet.writePNG(path.join(OUT_DIR, 'brazier_states.png'));
}

// ---------------------------------------------------------------------------
// 7. Hell Gate Exit Portal (48x64 static + 192x64 4-frame sheet)
// ---------------------------------------------------------------------------
function drawHellGatePortalFrame(phase) {
  // phase: 0 = sealed/idle, 1..3 = active pulsing portal
  const c = new PixelCanvas(48, 64);

  const isInsideArch = (x, y) => {
    if (x < 10 || x > 37 || y > 57) return false;
    if (y >= 24) return true;
    const t = Math.max(0, (24 - y) / 16);
    const halfSpan = 14 * Math.sqrt(Math.max(0, 1 - t * t * 0.88));
    return Math.abs(x - 23.5) <= halfSpan;
  };

  const isFrame = (x, y) => {
    if (x < 2 || x > 45 || y > 62) return false;
    if (y >= 24) return true;
    const t = Math.max(0, (24 - y) / 22);
    const halfSpan = 22 * Math.sqrt(Math.max(0, 1 - t * t * 0.85));
    return Math.abs(x - 23.5) <= halfSpan;
  };

  for (let y = 0; y < 64; y++) {
    for (let x = 0; x < 48; x++) {
      if (isInsideArch(x, y)) {
        if (phase === 0) {
          c.setPx(x, y, PAL.abyss);
        } else {
          // Swirling Hell Gate rift: dark outer void -> jade edge -> fiery amber core
          const dx = (x - 23.5) / 14.0;
          const dy = (y - 36.0) / 22.0;
          const r = Math.sqrt(dx * dx + dy * dy);
          const swirl = Math.sin(r * 7.0 - phase * 2.1 + Math.atan2(dy, dx) * 2.0);
          let col = PAL.void;
          if (r < 0.35 + swirl * 0.08) col = PAL.torchCore;
          else if (r < 0.58 + swirl * 0.08) col = PAL.torchMid;
          else if (r < 0.80) col = PAL.jadeBright;
          else col = PAL.jadeDeep;
          c.setPx(x, y, col);
        }
      } else if (isFrame(x, y)) {
        const n = hash2(x, y, 777);
        let col = PAL.stoneMid;
        if (y >= 58) col = PAL.stoneLit;
        else if (n < 0.2) col = PAL.bgDark;
        else if (n > 0.85) col = PAL.stoneLit;
        if (isInsideArch(x - 1, y) || isInsideArch(x + 1, y) || isInsideArch(x, y + 1)) {
          col = phase > 0 ? PAL.jadeDeep : PAL.stoneRim;
        }
        c.setPx(x, y, col);
      }
    }
  }

  // Carved glowing runes on stone pillars
  const runeCol = phase === 0 ? PAL.bloodMid : PAL.jadeBright;
  for (const ry of [28, 36, 44, 52]) {
    c.fillRect(5, ry, 2, 3, runeCol);
    c.fillRect(41, ry, 2, 3, runeCol);
  }
  // Keystone sigil at top arch
  c.fillRect(22, 3, 4, 4, phase === 0 ? PAL.bloodBright : PAL.torchCore);

  // If sealed (phase 0), draw locked iron gate bars across arch
  if (phase === 0) {
    for (const bx of [15, 23, 31]) {
      for (let y = 10; y <= 57; y++) {
        if (isInsideArch(bx, y)) {
          c.setPx(bx, y, PAL.ironMid);
          c.setPx(bx + 1, y, PAL.ironDark);
        }
      }
    }
    c.fillRect(10, 32, 28, 2, PAL.ironMid);
    c.fillRect(10, 46, 28, 2, PAL.ironMid);
  }

  // Stone step threshold at base
  c.fillRect(1, 58, 46, 4, PAL.stoneLit);
  c.fillRect(1, 58, 46, 1, PAL.stoneRim);
  c.fillRect(0, 62, 48, 2, PAL.void);

  c.applyOutline(PAL.outline);
  return c;
}

function generateHellGatePortal() {
  const active = drawHellGatePortalFrame(1);
  active.writePNG(path.join(OUT_DIR, 'hell_gate_portal.png'));

  const sheet = new PixelCanvas(192, 64);
  for (let f = 0; f < 4; f++) {
    sheet.blit(drawHellGatePortalFrame(f), f * 48, 0);
  }
  sheet.writePNG(path.join(OUT_DIR, 'hell_gate_portal_sheet.png'));
}

// ---------------------------------------------------------------------------
// 8. Enemy 1: enemy_shackled_husk.png (192x192, 4x4 of 48x48)
//    Row 0: idle (4f), Row 1: move (4f), Row 2: attack (4f), Row 3: hurt (2f)
// ---------------------------------------------------------------------------
function drawShackledHuskCell(pose) {
  const c = new PixelCanvas(48, 48);
  const hipX = pose.hipX ?? 22;
  const hipY = pose.hipY ?? 35;
  const hunch = pose.hunch ?? 2;
  const groundY = 45;

  // Back leg
  const bFootX = hipX + (pose.bFootX ?? -3);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 10));
  c.drawLine(hipX - 1, hipY, bFootX, bFootY, PAL.bgDark, 2);

  // Dragging iron chain & shackle ball behind
  const chainEndX = hipX - 10 + (pose.chainDx ?? 0);
  const chainEndY = groundY - 1;
  c.drawLine(hipX - 3, hipY + 3, chainEndX, chainEndY, PAL.ironMid, 1);
  c.fillEllipse(chainEndX, chainEndY - 1, 2.5, 2.5, PAL.ironDark);
  c.setPx(chainEndX - 1, chainEndY - 2, PAL.steelEdge);

  // Front leg
  const fFootX = hipX + (pose.fFootX ?? 3);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 10));
  c.drawLine(hipX + 1, hipY, fFootX, fFootY, PAL.huskDark, 2);
  c.fillRect(fFootX - 1, fFootY - 1, 3, 2, PAL.ironMid);

  // Tattered hunched torso
  const neckX = hipX + hunch;
  const neckY = hipY - 9 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 9; row++) {
    const t = row / 9;
    const tx = Math.round(hipX + hunch * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 4 ? 3 : 4;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.huskDark);
    c.fillRect(tx - hw + 2, ty, hw, 1, PAL.huskSkin);
  }
  // Rusted iron collar / chest strap
  c.fillRect(neckX - 3, neckY + 1, 7, 2, PAL.ironMid);
  c.setPx(neckX + 2, neckY + 1, PAL.rust);

  // Gaunt skull-like prisoner head
  const headX = neckX + 2;
  const headY = neckY - 3 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 3.8, 3.8, PAL.huskSkin);
  c.fillRect(headX, headY - 2, 3, 2, PAL.huskLit);
  c.fillRect(headX + 1, headY + 1, 3, 2, PAL.void);

  // Shackled arms reaching/swiping forward
  const armX = neckX + (pose.armDx ?? 5);
  const armY = neckY + 2 + (pose.armDy ?? 2);
  c.drawLine(neckX + 1, neckY + 2, armX, armY, PAL.huskSkin, 2);
  // Heavy wrist shackle + dangling chain link
  c.fillRect(armX - 1, armY - 1, 3, 3, PAL.ironMid);
  c.setPx(armX, armY - 1, PAL.steelEdge);
  c.drawLine(armX, armY + 2, armX + (pose.chainSwing ?? -1), armY + 6, PAL.rust, 1);

  c.applyOutline(PAL.outline);

  // Glowing threat eye
  const eyeCol = pose.eyeCol ?? PAL.bloodMid;
  c.setPx(headX + 2, headY - 1, eyeCol);
  c.setPx(headX + 3, headY - 1, pose.eyeBright ?? PAL.bloodBright);

  // Claw / chain swipe smear
  if (pose.swipe) {
    c.drawLine(armX + 2, armY - 4, armX + 9, armY + 2, PAL.bloodBright, 2);
    c.drawLine(armX + 4, armY - 5, armX + 11, armY, PAL.slashPeak, 1);
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateShackledHusk() {
  const sheet = new PixelCanvas(192, 192);
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 22, hipY: 35, torsoDy: 0 },
      { hipX: 22, hipY: 35, torsoDy: 1, headDy: 1, armDy: 3 },
      { hipX: 22, hipY: 35, torsoDy: 1, headDy: 1, armDy: 3 },
      { hipX: 22, hipY: 35, torsoDy: 0, armDy: 2 },
    ],
    // Row 1: move (4f)
    [
      { hipX: 23, hipY: 34, hunch: 3, fFootX: 5, bFootX: -5, armDx: 6, armDy: 1, chainDx: -2 },
      { hipX: 23, hipY: 35, hunch: 4, fFootX: 1, bFootX: -2, armDx: 7, armDy: 2, chainDx: 0 },
      { hipX: 23, hipY: 34, hunch: 3, fFootX: -4, bFootX: 4, armDx: 5, armDy: 2, chainDx: -1 },
      { hipX: 23, hipY: 35, hunch: 3, fFootX: 2, bFootX: -3, armDx: 6, armDy: 3, chainDx: -3 },
    ],
    // Row 2: attack (4f: windup -> swipe -> follow -> recover)
    [
      { hipX: 19, hipY: 35, hunch: -1, armDx: -2, armDy: -5, chainSwing: -3, eyeCol: PAL.bloodBright, eyeBright: PAL.torchCore },
      { hipX: 26, hipY: 35, hunch: 5, fFootX: 6, bFootX: -5, armDx: 10, armDy: 0, chainSwing: 3, swipe: true, eyeCol: PAL.torchCore, eyeBright: PAL.slashPeak },
      { hipX: 26, hipY: 36, hunch: 4, fFootX: 5, bFootX: -4, armDx: 8, armDy: 4, chainSwing: 2 },
      { hipX: 23, hipY: 35, hunch: 2, armDx: 5, armDy: 2 },
    ],
    // Row 3: hurt (2f)
    [
      { hipX: 20, hipY: 35, hunch: -2, headDy: -1, armDx: 2, armDy: -2, hurt: true },
      { hipX: 19, hipY: 36, hunch: -1, armDx: 3, armDy: 2 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawShackledHuskCell(rows[r][col]), col * 48, r * 48);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'enemy_shackled_husk.png'));
}

// ---------------------------------------------------------------------------
// 9. Enemy 2: enemy_nightblood_bat.png (128x128, 4x4 of 32x32)
//    Row 0: idle (4f), Row 1: move (4f), Row 2: attack/dive (4f), Row 3: hurt (2f)
// ---------------------------------------------------------------------------
function drawNightbloodBatCell(pose) {
  const c = new PixelCanvas(32, 32);
  const cx = pose.cx ?? 16;
  const cy = pose.cy ?? 16;
  const wingY = pose.wingY ?? 0;
  const wingSpread = pose.wingSpread ?? 11;

  // Wings (dark leather exterior + crimson blood membrane)
  if (pose.tucked) {
    c.drawLine(cx - 2, cy - 2, cx - 8, cy - 6, PAL.ironMid, 2);
    c.drawLine(cx - 3, cy, cx - 7, cy - 3, PAL.bloodMid, 2);
    c.drawLine(cx + 2, cy - 2, cx + 8, cy - 6, PAL.ironMid, 2);
    c.drawLine(cx + 3, cy, cx + 7, cy - 3, PAL.bloodMid, 2);
  } else {
    // Left wing
    c.drawLine(cx - 2, cy - 1, cx - wingSpread, cy + wingY - 4, PAL.cloakMid, 2);
    c.drawLine(cx - 3, cy + 1, cx - wingSpread + 2, cy + wingY + 2, PAL.bloodDeep, 3);
    c.drawLine(cx - 3, cy, cx - wingSpread + 1, cy + wingY - 1, PAL.bloodMid, 2);
    // Right wing
    c.drawLine(cx + 2, cy - 1, cx + wingSpread, cy + wingY - 4, PAL.cloakMid, 2);
    c.drawLine(cx + 3, cy + 1, cx + wingSpread - 2, cy + wingY + 2, PAL.bloodDeep, 3);
    c.drawLine(cx + 3, cy, cx + wingSpread - 1, cy + wingY - 1, PAL.bloodMid, 2);
  }

  // Fuzzy dark body & pointed bat ears
  c.fillEllipse(cx, cy, 4, 5, PAL.cloakDark);
  c.fillEllipse(cx + 1, cy - 1, 2.5, 3, PAL.cloakMid);
  c.drawLine(cx - 2, cy - 4, cx - 3, cy - 8, PAL.cloakMid, 1);
  c.drawLine(cx + 2, cy - 4, cx + 3, cy - 8, PAL.cloakMid, 1);
  // Bone fangs
  c.setPx(cx - 1, cy + 3, PAL.boneLit);
  c.setPx(cx + 2, cy + 3, PAL.boneLit);

  c.applyOutline(PAL.outline);

  // Glowing crimson sensory eyes
  const eye = pose.telegraph ? PAL.torchCore : PAL.bloodBright;
  c.setPx(cx - 1, cy - 1, eye);
  c.setPx(cx + 2, cy - 1, eye);

  if (pose.diveStreak) {
    c.drawLine(cx - 10, cy - 6, cx - 4, cy - 2, PAL.bloodBright, 1);
    c.drawLine(cx - 9, cy + 5, cx - 3, cy + 2, PAL.bloodMid, 1);
  }
  if (pose.telegraph) {
    c.setPx(cx - 8, cy - 6, PAL.bloodBright);
    c.setPx(cx + 8, cy - 6, PAL.bloodBright);
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateNightbloodBat() {
  const sheet = new PixelCanvas(128, 128);
  const rows = [
    // Row 0: idle hover (4f)
    [
      { cy: 16, wingY: -4, wingSpread: 11 },
      { cy: 15, wingY: 0, wingSpread: 12 },
      { cy: 16, wingY: 5, wingSpread: 10 },
      { cy: 17, wingY: 0, wingSpread: 12 },
    ],
    // Row 1: move / aggro hover (4f)
    [
      { cx: 17, cy: 15, wingY: -5, wingSpread: 11 },
      { cx: 18, cy: 16, wingY: 2, wingSpread: 12 },
      { cx: 17, cy: 17, wingY: 6, wingSpread: 9 },
      { cx: 16, cy: 16, wingY: -1, wingSpread: 12 },
    ],
    // Row 2: attack (telegraph -> dive -> dive -> recover)
    [
      { cx: 14, cy: 15, tucked: true, telegraph: true },
      { cx: 19, cy: 17, tucked: true, diveStreak: true },
      { cx: 20, cy: 18, tucked: true, diveStreak: true },
      { cx: 16, cy: 15, wingY: -3, wingSpread: 12 },
    ],
    // Row 3: hurt (2f)
    [
      { cx: 14, cy: 16, wingY: 3, wingSpread: 10, hurt: true },
      { cx: 15, cy: 17, wingY: 5, wingSpread: 9 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawNightbloodBatCell(rows[r][col]), col * 32, r * 32);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'enemy_nightblood_bat.png'));
}

// ---------------------------------------------------------------------------
// 10. Enemy 3: enemy_ashen_cultist.png (192x192, 4x4 of 48x48) + projectile_ember.png (64x16)
// ---------------------------------------------------------------------------
function drawAshenCultistCell(pose) {
  const c = new PixelCanvas(48, 48);
  const cx = pose.cx ?? 22;
  const baseY = 45;
  const sway = pose.sway ?? 0;

  // Flowing charred cultist robe skirt (y=26..45)
  for (let row = 0; row <= 19; row++) {
    const t = row / 19;
    const y = baseY - row;
    const hw = Math.round(6 - t * 3);
    const rx = cx + Math.round(sway * (1 - t));
    c.fillRect(rx - hw, y, hw * 2 + 1, 1, PAL.ashDark);
    c.fillRect(rx - hw + 2, y, hw + 1, 1, PAL.ashMid);
    c.setPx(rx + hw, y, PAL.ashRim);
  }
  // Crimson ritual stole down center
  c.fillRect(cx + 1, 29, 2, 14, PAL.bloodDeep);
  c.fillRect(cx + 2, 30, 1, 11, PAL.bloodMid);

  // Tall pointed cultist cowl & bone mask
  const headX = cx + (pose.headDx ?? 1);
  const headY = 20 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 4.5, 5.5, PAL.ashMid);
  c.drawLine(headX - 1, headY - 4, headX - 5, headY - 8, PAL.ashDark, 2);
  c.setPx(headX - 4, headY - 8, PAL.ashRim);
  // Bone mask plate on front
  c.fillRect(headX + 1, headY - 2, 3, 5, PAL.boneMid);
  c.fillRect(headX + 2, headY - 2, 2, 3, PAL.boneLit);

  // Censer / Ember Staff
  const staffX = cx + (pose.staffDx ?? 8);
  const staffTopY = 14 + (pose.staffTopDy ?? 0);
  c.drawLine(staffX, staffTopY, staffX - 2, 44, PAL.woodMid, 1);
  c.fillRect(staffX - 1, staffTopY - 2, 3, 3, PAL.ironMid);

  // Casting hand & orb
  const handX = cx + (pose.handDx ?? 5);
  const handY = 26 + (pose.handDy ?? 0);
  c.drawLine(cx + 2, 26, handX, handY, PAL.ashRim, 2);

  c.applyOutline(PAL.outline);

  // Glowing ember eyes inside bone mask
  c.setPx(headX + 2, headY - 1, PAL.torchMid);
  c.setPx(headX + 3, headY - 1, PAL.torchCore);

  // Staff ember tip
  c.setPx(staffX, staffTopY - 3, PAL.torchEmber);
  c.setPx(staffX, staffTopY - 4, PAL.torchMid);
  if (pose.orbSize && pose.orbSize > 0) {
    const ox = pose.orbDx ?? handX + 3;
    const oy = pose.orbDy ?? handY - 2;
    c.fillEllipse(ox, oy, pose.orbSize, pose.orbSize, PAL.torchEmber);
    c.fillEllipse(ox, oy, Math.max(1, pose.orbSize - 1.2), Math.max(1, pose.orbSize - 1.2), PAL.torchCore);
    c.setPx(ox, oy, PAL.slashPeak);
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateAshenCultist() {
  const sheet = new PixelCanvas(192, 192);
  const rows = [
    // Row 0: idle (4f)
    [
      { sway: 0, headDy: 0 },
      { sway: -1, headDy: 0, staffTopDy: -1 },
      { sway: 0, headDy: 1, staffTopDy: 0 },
      { sway: 1, headDy: 0, staffTopDy: 1 },
    ],
    // Row 1: move / step (4f)
    [
      { cx: 23, sway: -2, staffDx: 7 },
      { cx: 23, sway: -1, headDy: -1, staffDx: 8 },
      { cx: 23, sway: -2, staffDx: 9 },
      { cx: 23, sway: -1, headDy: 0, staffDx: 8 },
    ],
    // Row 2: attack (cast windup -> gather -> shoot -> recover)
    [
      { cx: 21, headDx: 0, staffDx: 6, staffTopDy: -3, handDx: 4, handDy: -5, orbSize: 2.0 },
      { cx: 21, headDx: 1, staffDx: 7, staffTopDy: -4, handDx: 6, handDy: -6, orbSize: 3.4 },
      { cx: 24, sway: 2, headDx: 2, staffDx: 9, staffTopDy: 0, handDx: 10, handDy: -2, orbSize: 2.6, orbDx: 38, orbDy: 24 },
      { cx: 22, headDx: 1, staffDx: 8, handDx: 5, handDy: 0 },
    ],
    // Row 3: hurt (2f)
    [
      { cx: 19, sway: -2, headDx: -1, staffDx: 5, staffTopDy: 2, hurt: true },
      { cx: 20, sway: -1, staffDx: 6 },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawAshenCultistCell(rows[r][col]), col * 48, r * 48);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'enemy_ashen_cultist.png'));
}

function generateProjectileEmber() {
  const sheet = new PixelCanvas(64, 16);
  for (let f = 0; f < 4; f++) {
    const ox = f * 16;
    const pulse = (f % 2 === 0) ? 0.5 : 0.0;
    // Trailing ember tail (left)
    sheet.fillRect(ox + 1, 7, 5, 2, PAL.bloodMid);
    sheet.setPx(ox + 2 + (f % 2), 5, PAL.torchEmber);
    sheet.setPx(ox + 3, 10, PAL.torchEmber);
    // Core fireball (centered near x=10, y=8)
    sheet.fillEllipse(ox + 10, 8, 4.2 + pulse, 4.0 + pulse, PAL.torchEmber);
    sheet.fillEllipse(ox + 10, 8, 3.0, 2.8, PAL.torchMid);
    sheet.fillEllipse(ox + 10, 8, 1.8, 1.8, PAL.torchCore);
    sheet.setPx(ox + 11, 8, PAL.slashPeak);
  }
  sheet.writePNG(path.join(OUT_DIR, 'projectile_ember.png'));
}

// ---------------------------------------------------------------------------
// 11. Enemy 4 (Elite): enemy_faceless_warden.png (384x320, 6x5 of 64x64)
//     Row 0: idle (4f), Row 1: move (4f), Row 2: cleave attack (6f),
//     Row 3: charge (4f), Row 4: hurt (2f) + frenzy roar (2f)
// ---------------------------------------------------------------------------
function drawGreatCleaver(c, hx, hy, angle, len = 24) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;

  // Long heavy haft
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 4, hy - sin * 4, tx, ty, PAL.woodDark, 2);
  c.drawLine(hx, hy, tx, ty, PAL.ironMid, 2);

  // Massive broad axe/cleaver head near tip
  const bx = hx + cos * (len - 6);
  const by = hy + sin * (len - 6);
  for (let s = 0; s <= 7; s++) {
    const sx = bx + cos * s;
    const sy = by + sin * s;
    c.drawLine(sx, sy, sx + px * 7, sy + py * 7, PAL.ironMid, 2);
    c.setPx(sx + px * 8, sy + py * 8, PAL.steelEdge);
    if (s >= 2 && s <= 5) {
      c.setPx(sx + px * 7, sy + py * 7, PAL.bloodMid);
    }
  }
}

function drawFacelessWardenCell(pose) {
  const c = new PixelCanvas(64, 64);
  const hipX = pose.hipX ?? 30;
  const hipY = pose.hipY ?? 45;
  const lean = pose.lean ?? 0;
  const groundY = 61;

  // Crimson executioner cape behind
  const capeTailX = hipX - 11 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 2, hipY - 14, capeTailX, groundY - 3, PAL.bloodDeep, 5);
  c.drawLine(hipX + lean - 1, hipY - 14, capeTailX + 3, groundY - 4, PAL.bloodMid, 3);

  // Heavy armored legs
  const bFootX = hipX + (pose.bFootX ?? -5);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 15));
  c.drawLine(hipX - 2, hipY, bFootX, bFootY, PAL.ironDark, 4);

  const fFootX = hipX + (pose.fFootX ?? 5);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 15));
  c.drawLine(hipX + 2, hipY, fFootX, fFootY, PAL.ironMid, 4);
  c.fillRect(fFootX - 2, fFootY - 2, 5, 3, PAL.steelEdge);

  // Hulking chestplate
  const neckX = hipX + lean;
  const neckY = hipY - 16 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 16; row++) {
    const t = row / 16;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 5 ? 6 : (row < 13 ? 8 : 6);
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ironDark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.ironMid);
    c.setPx(tx + hw, ty, PAL.stoneRim);
  }
  // Iron chain bandolier across chest
  c.drawLine(neckX - 5, neckY + 2, hipX + 5, hipY - 3, PAL.steelEdge, 1);

  // Spiked pauldron shoulder
  c.fillEllipse(neckX - 5, neckY + 3, 5, 4, PAL.ironMid);
  c.drawLine(neckX - 7, neckY + 1, neckX - 10, neckY - 3, PAL.steelEdge, 1);
  c.fillEllipse(neckX + 5, neckY + 3, 4.5, 4, PAL.ironMid);

  // Faceless Iron Barred Helm (tall, imposing)
  const headX = neckX + 1;
  const headY = neckY - 6 + (pose.headDy ?? 0);
  c.fillRect(headX - 5, headY - 7, 10, 12, PAL.ironMid);
  c.fillRect(headX - 4, headY - 9, 8, 3, PAL.ironMid);
  c.fillRect(headX - 3, headY - 8, 6, 2, PAL.steelEdge);
  // Faceless vertical prison slit plate
  c.fillRect(headX, headY - 4, 5, 8, PAL.ironDark);

  // Weapon arm + Great-Cleaver
  const handX = neckX + (pose.handDx ?? 5);
  const handY = neckY + 5 + (pose.handDy ?? 0);
  drawGreatCleaver(c, handX, handY, pose.axeAngle ?? 0.55, 22);
  c.fillRect(handX - 2, handY - 2, 4, 4, PAL.stoneRim);

  c.applyOutline(PAL.outline);

  // Glowing vertical visor slits on faceless helm
  const slitCol = pose.frenzy ? PAL.torchCore : PAL.bloodBright;
  c.fillRect(headX + 1, headY - 3, 1, 5, slitCol);
  c.fillRect(headX + 3, headY - 3, 1, 5, slitCol);

  // Cleave arc smear
  if (pose.cleaveArc) {
    const ox = handX + 2;
    const oy = handY - 4;
    for (let a = -1.3; a <= 0.6; a += 0.06) {
      const r1 = 24;
      const r2 = 17;
      const col = a > -0.2 ? PAL.slashPeak : PAL.bloodBright;
      c.drawLine(ox + Math.cos(a) * r2, oy + Math.sin(a) * r2, ox + Math.cos(a) * r1, oy + Math.sin(a) * r1, col, 2);
      c.setPx(ox + Math.cos(a) * (r1 + 1), oy + Math.sin(a) * (r1 + 1), PAL.torchMid);
    }
  }
  if (pose.frenzyAura) {
    for (let k = 0; k < 10; k++) {
      const fx = hipX - 14 + Math.round(hash2(k, 1, 91) * 28);
      const fy = groundY - 4 - Math.round(hash2(k, 2, 91) * 44);
      c.fillRect(fx, fy, 2, 3, PAL.torchMid);
      c.setPx(fx, fy - 1, PAL.torchCore);
    }
  }

  if (pose.hurt) c.applyHurtFlash(0.75);
  return c;
}

function generateFacelessWarden() {
  const sheet = new PixelCanvas(384, 320); // 6x5 of 64x64
  const rows = [
    // Row 0: idle (4f)
    [
      { hipX: 30, hipY: 45, axeAngle: 0.55 },
      { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, handDy: 1, axeAngle: 0.58 },
      { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, handDy: 1, axeAngle: 0.58 },
      { hipX: 30, hipY: 45, axeAngle: 0.55 },
    ],
    // Row 1: move / stalk (4f)
    [
      { hipX: 31, hipY: 44, lean: 2, fFootX: 7, bFootX: -6, capeDx: -3, axeAngle: 0.72 },
      { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -2, capeDx: -4, axeAngle: 0.78 },
      { hipX: 31, hipY: 44, lean: 2, fFootX: -5, bFootX: 6, capeDx: -3, axeAngle: 0.70 },
      { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -3, capeDx: -2, axeAngle: 0.75 },
    ],
    // Row 2: Pattern A — Cleave (6f: windup1, windup2, active slam, impact embedded, recover1, recover2)
    [
      { hipX: 27, hipY: 45, lean: -2, handDx: -2, handDy: -8, axeAngle: -2.2, frenzy: true },
      { hipX: 26, hipY: 46, lean: -4, handDx: -4, handDy: -10, axeAngle: -2.6, frenzy: true },
      { hipX: 34, hipY: 45, lean: 5, fFootX: 8, bFootX: -7, handDx: 8, handDy: 2, axeAngle: 0.35, cleaveArc: true, frenzy: true },
      { hipX: 34, hipY: 47, lean: 4, fFootX: 8, bFootX: -6, handDx: 9, handDy: 6, axeAngle: 0.95 },
      { hipX: 32, hipY: 46, lean: 2, handDx: 7, handDy: 4, axeAngle: 0.85 },
      { hipX: 30, hipY: 45, lean: 1, handDx: 5, handDy: 1, axeAngle: 0.62 },
    ],
    // Row 3: Pattern B — Charge (4f: crouch windup -> charge 1 -> charge 2 -> skid recover)
    [
      { hipX: 26, hipY: 48, lean: 4, handDx: 2, handDy: 3, axeAngle: 2.5, frenzy: true },
      { hipX: 35, hipY: 46, lean: 7, fFootX: 8, bFootX: -8, capeDx: -8, handDx: 7, handDy: 1, axeAngle: 2.8, frenzy: true },
      { hipX: 36, hipY: 45, lean: 7, fFootX: -6, bFootX: 7, capeDx: -9, handDx: 8, handDy: 0, axeAngle: 2.75, frenzy: true },
      { hipX: 31, hipY: 46, lean: 2, handDx: 5, handDy: 2, axeAngle: 0.9 },
    ],
    // Row 4: hurt (2f) + frenzy roar (2f)
    [
      { hipX: 27, hipY: 45, lean: -2, hurt: true },
      { hipX: 28, hipY: 46, lean: -1 },
      { hipX: 30, hipY: 45, lean: -2, headDy: -2, handDx: -3, handDy: -6, axeAngle: -2.1, frenzy: true, frenzyAura: true },
      { hipX: 30, hipY: 44, lean: -1, headDy: -2, handDx: 7, handDy: -4, axeAngle: -1.4, frenzy: true, frenzyAura: true },
    ],
  ];

  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawFacelessWardenCell(rows[r][col]), col * 64, r * 64);
    }
  }
  sheet.writePNG(path.join(OUT_DIR, 'enemy_faceless_warden.png'));
}

function generateProjectileShockwave() {
  const sheet = new PixelCanvas(48, 16);
  for (let f = 0; f < 3; f++) {
    const ox = f * 16;
    const h = 7 + (f === 1 ? 3 : 0);
    // Low crawling prison shockwave crest
    for (let x = 2; x < 14; x++) {
      const t = 1 - Math.abs(x - 8) / 6;
      const colH = Math.max(2, Math.round(t * h));
      sheet.fillRect(ox + x, 15 - colH, 1, colH, PAL.bloodMid);
      sheet.setPx(ox + x, 15 - colH, PAL.torchCore);
      if (colH > 3) sheet.setPx(ox + x, 16 - colH, PAL.bloodBright);
    }
    sheet.fillRect(ox + 1, 14, 14, 2, PAL.ironMid);
  }
  sheet.writePNG(path.join(OUT_DIR, 'projectile_shockwave.png'));
}

// ---------------------------------------------------------------------------
// 12. Weapons HUD Icons (64x16 = 4x16x16), Held Sprites (128x32), Bolt, FX
// ---------------------------------------------------------------------------
function generateWeaponIconsAndSprites() {
  // A. weapons_icons.png (64x16, 4 cells of 16x16)
  const icons = new PixelCanvas(64, 16);

  // Icon 0: Kiếm Gác Ngục (Warden's Rusted Blade)
  const i0 = new PixelCanvas(16, 16);
  i0.drawLine(3, 12, 13, 2, PAL.ironMid, 2);
  i0.drawLine(4, 11, 13, 2, PAL.steelEdge, 1);
  i0.setPx(8, 7, PAL.rust);
  i0.setPx(10, 5, PAL.rust);
  i0.drawLine(3, 9, 6, 12, PAL.ironMid, 1); // crossguard
  i0.drawLine(2, 13, 4, 11, PAL.woodMid, 1); // grip
  i0.setPx(2, 13, PAL.torchCore);
  i0.applyOutline(PAL.outline);
  icons.blit(i0, 0, 0);

  // Icon 1: Nỏ Xương Đen (Blackbone Crossbow)
  const i1 = new PixelCanvas(16, 16);
  i1.drawLine(3, 12, 12, 3, PAL.boneMid, 2); // stock
  i1.drawLine(4, 4, 12, 12, PAL.boneLit, 1); // bow prod curve
  i1.drawLine(4, 4, 4, 7, PAL.steelEdge, 1);
  i1.drawLine(9, 12, 12, 12, PAL.steelEdge, 1);
  i1.drawLine(4, 5, 11, 11, PAL.ironMid, 1); // bowstring
  i1.drawLine(8, 7, 13, 2, PAL.jadeBright, 1); // loaded bolt tip
  i1.applyOutline(PAL.outline);
  icons.blit(i1, 16, 0);

  // Icon 2: Song Đao Bóng Tối (Twin Shadowfangs)
  const i2 = new PixelCanvas(16, 16);
  i2.drawLine(2, 13, 12, 3, PAL.ironMid, 2);
  i2.drawLine(3, 12, 12, 3, PAL.jadeBright, 1);
  i2.drawLine(13, 13, 3, 3, PAL.ironMid, 2);
  i2.drawLine(12, 12, 3, 3, PAL.steelEdge, 1);
  i2.setPx(4, 11, PAL.bloodMid);
  i2.setPx(11, 11, PAL.bloodMid);
  i2.applyOutline(PAL.outline);
  icons.blit(i2, 32, 0);

  // Icon 3: Rìu Phán Xử (Executioner's Cleaver)
  const i3 = new PixelCanvas(16, 16);
  i3.drawLine(3, 13, 12, 4, PAL.woodMid, 2); // haft
  i3.fillRect(6, 2, 6, 6, PAL.ironMid); // broad axe head
  i3.drawLine(8, 2, 13, 7, PAL.steelEdge, 2); // sharp edge
  i3.setPx(12, 5, PAL.bloodBright);
  i3.setPx(11, 6, PAL.bloodMid);
  i3.applyOutline(PAL.outline);
  icons.blit(i3, 48, 0);

  icons.writePNG(path.join(OUT_DIR, 'weapons_icons.png'));

  // B. weapons_sprites.png (128x32, 4 cells of 32x32, horizontal right-facing)
  const sprites = new PixelCanvas(128, 32);

  // 0: Sword
  const s0 = new PixelCanvas(32, 32);
  s0.fillRect(3, 15, 5, 2, PAL.woodMid);
  s0.fillRect(8, 12, 2, 8, PAL.ironMid);
  s0.fillRect(10, 14, 18, 3, PAL.ironMid);
  s0.fillRect(10, 14, 18, 1, PAL.steelEdge);
  s0.setPx(28, 15, PAL.slashPeak);
  s0.setPx(16, 16, PAL.rust);
  s0.setPx(22, 15, PAL.rust);
  s0.applyOutline(PAL.outline);
  sprites.blit(s0, 0, 0);

  // 1: Crossbow
  const s1 = new PixelCanvas(32, 32);
  s1.fillRect(5, 15, 18, 3, PAL.boneMid);
  s1.fillRect(4, 17, 4, 4, PAL.woodDark);
  s1.drawLine(19, 8, 23, 16, PAL.boneLit, 2);
  s1.drawLine(23, 16, 19, 24, PAL.boneLit, 2);
  s1.drawLine(19, 8, 19, 24, PAL.ironMid, 1);
  s1.fillRect(15, 15, 13, 1, PAL.jadeBright);
  s1.applyOutline(PAL.outline);
  sprites.blit(s1, 32, 0);

  // 2: Twin Daggers
  const s2 = new PixelCanvas(32, 32);
  s2.fillRect(5, 11, 4, 2, PAL.bloodMid);
  s2.fillRect(9, 10, 14, 2, PAL.ironMid);
  s2.fillRect(10, 10, 14, 1, PAL.jadeBright);
  s2.fillRect(8, 19, 4, 2, PAL.bloodMid);
  s2.fillRect(12, 18, 14, 2, PAL.ironMid);
  s2.fillRect(13, 18, 14, 1, PAL.steelEdge);
  s2.applyOutline(PAL.outline);
  sprites.blit(s2, 64, 0);

  // 3: Executioner's Cleaver
  const s3 = new PixelCanvas(32, 32);
  s3.fillRect(3, 15, 21, 2, PAL.woodMid);
  s3.fillRect(16, 7, 10, 16, PAL.ironMid);
  s3.fillRect(25, 8, 2, 14, PAL.steelEdge);
  s3.fillRect(24, 17, 2, 5, PAL.bloodBright);
  s3.applyOutline(PAL.outline);
  sprites.blit(s3, 96, 0);

  sprites.writePNG(path.join(OUT_DIR, 'weapons_sprites.png'));

  // C. projectile_bolt.png (32x8, 2 frames of 16x8, facing right)
  const bolt = new PixelCanvas(32, 8);
  for (let f = 0; f < 2; f++) {
    const ox = f * 16;
    bolt.fillRect(ox + 1, 3, 4, 2, withAlpha(PAL.jadeDeep, 170));
    bolt.fillRect(ox + 4, 3, 7, 2, PAL.boneLit);
    bolt.fillRect(ox + 11, 2, 3, 4, PAL.steelEdge);
    bolt.fillRect(ox + 13, 3, 2, 2, f === 0 ? PAL.jadeBright : PAL.slashPeak);
  }
  bolt.writePNG(path.join(OUT_DIR, 'projectile_bolt.png'));

  // D. fx_dagger_slash.png (192x48, 4 frames of 48x48, twin fast jade-white X-slash)
  const dagFx = new PixelCanvas(192, 48);
  for (let f = 0; f < 4; f++) {
    const ox = f * 48;
    const cx = ox + 22;
    const cy = 24;
    if (f === 0) {
      dagFx.drawLine(cx - 4, cy - 10, cx + 14, cy + 8, PAL.slashPeak, 2);
      dagFx.drawLine(cx - 2, cy - 8, cx + 12, cy + 6, PAL.jadeBright, 1);
    } else if (f === 1) {
      dagFx.drawLine(cx - 6, cy - 12, cx + 16, cy + 10, PAL.jadeBright, 2);
      dagFx.drawLine(cx - 6, cy + 12, cx + 16, cy - 10, PAL.slashPeak, 2);
      dagFx.fillEllipse(cx + 6, cy, 4, 4, PAL.jadeBright);
    } else if (f === 2) {
      dagFx.drawLine(cx - 4, cy + 10, cx + 16, cy - 10, PAL.jadeDeep, 2);
      dagFx.drawLine(cx - 2, cy - 10, cx + 14, cy + 6, PAL.jadeDeep, 1);
    } else {
      dagFx.setPx(cx + 12, cy - 6, PAL.jadeDeep);
      dagFx.setPx(cx + 15, cy + 4, PAL.jadeBright);
    }
  }
  dagFx.writePNG(path.join(OUT_DIR, 'fx_dagger_slash.png'));

  // E. fx_axe_cleave.png (320x64, 5 frames of 64x64, heavy fiery-crimson cleave)
  const axeFx = new PixelCanvas(320, 64);
  for (let f = 0; f < 5; f++) {
    const ox = f * 64;
    const cx = ox + 20;
    const cy = 44;
    if (f <= 2) {
      const span = f === 0 ? 0.5 : (f === 1 ? 1.0 : 0.85);
      for (let a = -1.4; a <= 0.35; a += 0.05) {
        const rOut = 28 * span + 4;
        const rIn = rOut - (f === 1 ? 9 : 6);
        const col = f === 1 && a > -0.4 ? PAL.slashPeak : (a > -0.7 ? PAL.torchCore : PAL.bloodBright);
        axeFx.drawLine(
          cx + Math.cos(a) * rIn,
          cy + Math.sin(a) * rIn,
          cx + Math.cos(a) * rOut,
          cy + Math.sin(a) * rOut,
          col,
          2
        );
      }
      if (f >= 1) {
        // Ground impact shock sparks
        axeFx.fillRect(cx + 12, 54, 18, 3, PAL.torchMid);
        axeFx.fillRect(cx + 16, 52, 10, 2, PAL.torchCore);
      }
    } else if (f === 3) {
      axeFx.fillRect(cx + 10, 53, 22, 2, PAL.bloodMid);
      axeFx.setPx(cx + 18, 49, PAL.torchEmber);
      axeFx.setPx(cx + 26, 47, PAL.torchCore);
    } else {
      axeFx.setPx(cx + 22, 50, PAL.bloodDeep);
      axeFx.setPx(cx + 28, 46, PAL.torchEmber);
    }
  }
  axeFx.writePNG(path.join(OUT_DIR, 'fx_axe_cleave.png'));
}

// ---------------------------------------------------------------------------
// Main Execution
// ---------------------------------------------------------------------------
function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  generateGodRayConeLight();
  generatePrisonProps();
  generateBrazier();
  generateHellGatePortal();
  generateShackledHusk();
  generateNightbloodBat();
  generateAshenCultist();
  generateProjectileEmber();
  generateFacelessWarden();
  generateProjectileShockwave();
  generateWeaponIconsAndSprites();

  console.log(`[Hell Gate GĐ1] Generated Biome 1 pixel-art PNG assets in: ${OUT_DIR}`);
}

main();
