#!/usr/bin/env node
/**
 * Hell Gate — GĐ0 Deterministic Pixel-Art Asset Generator
 * Pure Node.js (fs, path, zlib) — 0 external dependencies.
 * Generates 100% original placeholder pixel-art PNGs into:
 *   godot/art/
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
  ihdr[8] = 8;  // bit depth
  ihdr[9] = 6;  // color type: RGBA
  ihdr[10] = 0; // compression
  ihdr[11] = 0; // filter
  ihdr[12] = 0; // interlace

  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    const rowStart = y * (stride + 1);
    raw[rowStart] = 0; // filter type 0 (None)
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

function rgba(r, g, b, a = 255) {
  return [
    Math.max(0, Math.min(255, Math.round(r))),
    Math.max(0, Math.min(255, Math.round(g))),
    Math.max(0, Math.min(255, Math.round(b))),
    Math.max(0, Math.min(255, Math.round(a))),
  ];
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

// Deterministic 2D hash in [0, 1)
function hash2(x, y, seed = 1337) {
  let n = (Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(seed, 1442695041)) | 0;
  n = Math.imul(n ^ (n >>> 13), 1274126177);
  n = (n ^ (n >>> 16)) >>> 0;
  return n / 4294967296;
}

const BAYER4 = [
  [0, 8, 2, 10],
  [12, 4, 14, 6],
  [3, 11, 1, 9],
  [15, 7, 13, 5],
];

function bayerThreshold(x, y) {
  return (BAYER4[((y % 4) + 4) % 4][((x % 4) + 4) % 4] + 0.5) / 16;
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

  cloakDark:   hex('#171d2c'),
  cloakMid:    hex('#26314a'),
  cloakRim:    hex('#42567d'),
  outline:     hex('#090c14'),
};

// ---------------------------------------------------------------------------
// 4. Asset 1: player_sheet.png (288x288, 6x6 cells of 48x48)
// ---------------------------------------------------------------------------
function drawSword(c, hx, hy, angle, len = 14) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;

  // Pommel & grip
  const gx = hx - cos * 3;
  const gy = hy - sin * 3;
  c.drawLine(gx, gy, hx, hy, PAL.woodMid, 1);
  c.setPx(gx, gy, PAL.stoneRim);

  // Crossguard
  c.drawLine(hx - px * 2.5, hy - py * 2.5, hx + px * 2.5, hy + py * 2.5, PAL.ironMid, 1);
  c.setPx(hx + px * 2, hy + py * 2, PAL.steelEdge);

  // Blade body + bright top edge + rust spots
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx + cos * 1.5, hy + sin * 1.5, tx, ty, PAL.ironMid, 2);
  c.drawLine(hx + cos * 2 + px * 0.6, hy + sin * 2 + py * 0.6, tx, ty, PAL.steelEdge, 1);

  // Rust speckles along blade
  for (const t of [0.35, 0.62, 0.8]) {
    const rx = hx + cos * len * t - px * 0.4;
    const ry = hy + sin * len * t - py * 0.4;
    c.setPx(rx, ry, PAL.rust);
  }
}

function drawPlayerCell(pose) {
  const c = new PixelCanvas(48, 48);

  if (pose.mode === 'roll') {
    // Tucked spinning dodge roll centered low near y=37
    const cx = pose.cx ?? 24;
    const cy = pose.cy ?? 38;
    // Swirling dark cloak ball
    c.fillEllipse(cx, cy, 7.5, 6.5, PAL.cloakDark);
    c.fillEllipse(cx + 1, cy - 1, 5.5, 4.5, PAL.cloakMid);
    // Highlight rim & crimson scarf swirl
    c.drawLine(cx - 5, cy - 4, cx + 3, cy - 5, PAL.cloakRim, 1);
    c.drawLine(cx - 6, cy + 1, cx + 2, cy - 2, PAL.bloodMid, 2);
    c.drawLine(cx - 2, cy - 3, cx + 4, cy + 1, PAL.bloodBright, 1);
    c.applyOutline(PAL.outline);

    // Arcane jade dodge motion trails behind (left)
    c.drawLine(cx - 13, cy - 3, cx - 7, cy - 3, PAL.jadeDeep, 1);
    c.drawLine(cx - 15, cy + 1, cx - 8, cy + 1, PAL.jadeBright, 1);
    c.drawLine(cx - 11, cy + 4, cx - 6, cy + 4, PAL.jadeDeep, 1);
    return c;
  }

  const hipX = pose.hipX ?? 22;
  const hipY = pose.hipY ?? 35;
  const lean = pose.lean ?? 0;
  const groundY = 45;

  // 1. Back leg (darker)
  const bKneeX = hipX + (pose.backKneeX ?? -2);
  const bKneeY = hipY + (pose.backKneeY ?? 5);
  const bFootX = hipX + (pose.backFootX ?? -3);
  const bFootY = Math.min(groundY, hipY + (pose.backFootY ?? 10));
  c.drawLine(hipX - 1, hipY, bKneeX, bKneeY, PAL.void, 2);
  c.drawLine(bKneeX, bKneeY, bFootX, bFootY, PAL.cloakDark, 2);
  c.fillRect(bFootX - 1, bFootY - 1, 3, 2, PAL.ironDark);

  // 2. Trailing cloak & tattered crimson scarf (behind torso)
  const neckX = hipX + lean;
  const neckY = hipY - 9;
  const cloakTailX = neckX + (pose.cloakTailX ?? -7);
  const cloakTailY = hipY + (pose.cloakTailY ?? 3);
  c.drawLine(neckX - 1, neckY + 2, cloakTailX, cloakTailY, PAL.cloakDark, 3);
  c.drawLine(neckX - 2, neckY + 1, cloakTailX + 1, cloakTailY - 2, PAL.cloakMid, 2);

  // Scarf ribbon (3 control points)
  const s1x = neckX - 4 + (pose.scarfDx ?? 0);
  const s1y = neckY + 1 + (pose.scarfDy1 ?? 0);
  const s2x = neckX - 9 + (pose.scarfDx ?? 0);
  const s2y = neckY + 2 + (pose.scarfDy2 ?? 1);
  c.drawLine(neckX, neckY + 1, s1x, s1y, PAL.bloodMid, 2);
  c.drawLine(s1x, s1y, s2x, s2y, PAL.bloodDeep, 2);
  c.drawLine(neckX - 1, neckY, s1x, s1y - 1, PAL.bloodBright, 1);

  // 3. Front leg (lit)
  const fKneeX = hipX + (pose.frontKneeX ?? 2);
  const fKneeY = hipY + (pose.frontKneeY ?? 5);
  const fFootX = hipX + (pose.frontFootX ?? 3);
  const fFootY = Math.min(groundY, hipY + (pose.frontFootY ?? 10));
  c.drawLine(hipX + 1, hipY, fKneeX, fKneeY, PAL.cloakMid, 2);
  c.drawLine(fKneeX, fKneeY, fFootX, fFootY, PAL.cloakMid, 2);
  c.fillRect(fFootX - 1, fFootY - 1, 3, 2, PAL.ironMid);
  c.setPx(fFootX + 1, fFootY - 1, PAL.cloakRim);

  // 4. Torso / Tunic + Cloak drape
  for (let row = 0; row <= 9; row++) {
    const t = row / 9;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row;
    const halfW = row < 3 ? 3 : (row < 7 ? 3 : 2);
    c.fillRect(tx - halfW, ty, halfW * 2 + 1, 1, PAL.cloakDark);
    c.fillRect(tx - halfW + 1, ty, halfW + 1, 1, PAL.cloakMid);
    c.setPx(tx + halfW, ty, PAL.cloakRim);
  }
  // Crimson scarf wrap at collar
  c.fillRect(neckX - 3, neckY, 7, 2, PAL.bloodMid);
  c.fillRect(neckX - 2, neckY, 4, 1, PAL.bloodBright);

  // 5. Hooded head
  const headX = neckX + (pose.headDx ?? 1);
  const headY = neckY - 5 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 4.5, 4.5, PAL.cloakMid);
  // Pointed hood tip at back-top
  c.drawLine(headX - 2, headY - 3, headX - 6, headY - 2, PAL.cloakDark, 2);
  c.setPx(headX - 5, headY - 3, PAL.cloakRim);
  // Hood rim highlight
  c.drawLine(headX - 2, headY - 4, headX + 3, headY - 3, PAL.cloakRim, 1);
  // Deep dark shadow cavity inside hood
  c.fillRect(headX, headY - 2, 4, 4, PAL.outline);

  // 6. Sword & Arm
  const handX = neckX + (pose.handDx ?? 3);
  const handY = neckY + 3 + (pose.handDy ?? 0);
  drawSword(c, handX, handY, pose.swordAngle ?? 0.5, pose.swordLen ?? 13);
  // Cloak sleeve / gauntlet over hand
  c.fillRect(handX - 1, handY - 1, 3, 2, PAL.cloakRim);

  // 7. Apply 1px dark gothic silhouette outline around whole body
  c.applyOutline(PAL.outline);

  // 8. Re-stamp glowing spirit eyes ON TOP of dark face cavity (never outlined out)
  const eyeCol = pose.eyeCol ?? PAL.jadeBright;
  const eyeGlow = pose.eyeGlow ?? PAL.jadeDeep;
  c.setPx(headX + 1, headY - 1, eyeGlow);
  c.setPx(headX + 2, headY - 1, eyeCol);
  c.setPx(headX + 3, headY - 1, eyeCol);

  // 9. Optional attack slash smear / dodge trail (rendered cleanly outside outline)
  if (pose.slash === 'cut') {
    // Wide crescent arc forward
    const ox = handX + 2;
    const oy = handY - 2;
    for (let a = -1.15; a <= 0.65; a += 0.08) {
      const rOuter = 16;
      const rInner = 12;
      const sx1 = ox + Math.cos(a) * rOuter;
      const sy1 = oy + Math.sin(a) * rOuter;
      const sx2 = ox + Math.cos(a) * rInner;
      const sy2 = oy + Math.sin(a) * rInner;
      const col = a > -0.35 ? PAL.slashPeak : PAL.torchCore;
      c.drawLine(sx2, sy2, sx1, sy1, col, 1);
      if (a > -0.8) {
        c.setPx(ox + Math.cos(a) * (rOuter + 1), oy + Math.sin(a) * (rOuter + 1), PAL.torchMid);
      }
    }
  } else if (pose.slash === 'down') {
    const ox = handX + 1;
    const oy = handY - 1;
    for (let a = 0.0; a <= 0.85; a += 0.12) {
      const sx = ox + Math.cos(a) * 14;
      const sy = oy + Math.sin(a) * 14;
      c.setPx(sx, sy, PAL.torchMid);
      c.setPx(sx - 1, sy, PAL.torchEmber);
    }
  } else if (pose.trail === 'slide') {
    c.drawLine(hipX - 15, hipY + 3, hipX - 6, hipY + 3, PAL.jadeDeep, 1);
    c.drawLine(hipX - 12, hipY + 6, hipX - 5, hipY + 6, PAL.jadeBright, 1);
  }

  return c;
}

function generatePlayerSheet() {
  const sheet = new PixelCanvas(288, 288); // 6x6 grid of 48x48

  const animations = [
    // Row 0: idle (4f)
    [
      { hipX: 22, hipY: 35, lean: 0, scarfDy1: 0, scarfDy2: 1, swordAngle: 0.48 },
      { hipX: 22, hipY: 35, lean: 0, scarfDy1: -1, scarfDy2: 0, swordAngle: 0.48 },
      { hipX: 22, hipY: 36, lean: 0, headDy: 1, scarfDy1: 0, scarfDy2: 2, swordAngle: 0.54, handDy: 1 },
      { hipX: 22, hipY: 35, lean: 0, scarfDy1: 1, scarfDy2: 1, swordAngle: 0.50 },
    ],
    // Row 1: run (6f)
    [
      { hipX: 23, hipY: 34, lean: 2, frontKneeX: 4, frontKneeY: 5, frontFootX: 5, frontFootY: 11, backKneeX: -3, backKneeY: 5, backFootX: -6, backFootY: 10, cloakTailX: -10, cloakTailY: -1, scarfDx: -3, scarfDy1: -1, scarfDy2: -2, swordAngle: 2.50, handDx: 1 },
      { hipX: 23, hipY: 33, lean: 3, frontKneeX: 2, frontKneeY: 5, frontFootX: 1, frontFootY: 12, backKneeX: -1, backKneeY: 4, backFootX: -4, backFootY: 8, cloakTailX: -11, cloakTailY: -2, scarfDx: -4, scarfDy1: -2, scarfDy2: 0, swordAngle: 2.55, handDx: 0 },
      { hipX: 23, hipY: 34, lean: 3, frontKneeX: -2, frontKneeY: 5, frontFootX: -5, frontFootY: 10, backKneeX: 3, backKneeY: 4, backFootX: 4, backFootY: 9, cloakTailX: -10, cloakTailY: -1, scarfDx: -3, scarfDy1: 0, scarfDy2: -2, swordAngle: 2.46, handDx: 1 },
      { hipX: 23, hipY: 34, lean: 2, frontKneeX: -3, frontKneeY: 5, frontFootX: -6, frontFootY: 10, backKneeX: 4, backKneeY: 5, backFootX: 6, backFootY: 11, cloakTailX: -11, cloakTailY: -1, scarfDx: -4, scarfDy1: -1, scarfDy2: -1, swordAngle: 2.52, handDx: 1 },
      { hipX: 23, hipY: 33, lean: 3, frontKneeX: -1, frontKneeY: 4, frontFootX: -4, frontFootY: 8, backKneeX: 2, backKneeY: 5, backFootX: 1, backFootY: 12, cloakTailX: -11, cloakTailY: -2, scarfDx: -4, scarfDy1: -2, scarfDy2: 1, swordAngle: 2.58, handDx: 0 },
      { hipX: 23, hipY: 34, lean: 3, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, backFootY: 10, frontFootY: 9, backKneeX: -2, backKneeY: 5, backFootX: -5, cloakTailX: -10, cloakTailY: -1, scarfDx: -3, scarfDy1: 0, scarfDy2: -1, swordAngle: 2.48, handDx: 1 },
    ],
    // Row 2: jump (2f)
    [
      { hipX: 22, hipY: 32, lean: 1, frontKneeX: 4, frontKneeY: 3, frontFootX: 3, frontFootY: 8, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 9, cloakTailX: -6, cloakTailY: 6, scarfDy1: 2, scarfDy2: 5, swordAngle: 2.25, handDx: 1 },
      { hipX: 22, hipY: 30, lean: 1, frontKneeX: 4, frontKneeY: 2, frontFootX: 2, frontFootY: 7, backKneeX: -1, backKneeY: 5, backFootX: -3, backFootY: 10, cloakTailX: -5, cloakTailY: 8, scarfDy1: 3, scarfDy2: 7, swordAngle: 2.15, handDx: 1 },
    ],
    // Row 3: fall (2f)
    [
      { hipX: 22, hipY: 31, lean: -1, frontKneeX: 2, frontKneeY: 5, frontFootX: 3, frontFootY: 11, backKneeX: -3, backKneeY: 5, backFootX: -4, backFootY: 11, cloakTailX: -7, cloakTailY: -8, scarfDx: -2, scarfDy1: -4, scarfDy2: -8, swordAngle: 1.90, handDx: 2, handDy: -1 },
      { hipX: 22, hipY: 31, lean: -1, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 10, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 11, cloakTailX: -8, cloakTailY: -10, scarfDx: -3, scarfDy1: -5, scarfDy2: -10, swordAngle: 1.75, handDx: 2, handDy: -1 },
    ],
    // Row 4: dodge (4f)
    [
      { hipX: 21, hipY: 38, lean: 3, frontKneeX: 3, frontKneeY: 3, frontFootX: 4, frontFootY: 7, backKneeX: -3, backKneeY: 4, backFootX: -5, backFootY: 7, cloakTailX: -9, cloakTailY: 2, scarfDy1: 0, scarfDy2: 1, swordAngle: 2.8, handDx: 0, handDy: 2 },
      { mode: 'roll', cx: 24, cy: 38 },
      { hipX: 26, hipY: 38, lean: 4, frontKneeX: 4, frontKneeY: 3, frontFootX: 6, frontFootY: 7, backKneeX: -4, backKneeY: 4, backFootX: -7, backFootY: 7, cloakTailX: -11, cloakTailY: 0, scarfDx: -4, scarfDy1: -1, scarfDy2: -1, swordAngle: 2.75, handDx: 2, handDy: 1, trail: 'slide' },
      { hipX: 24, hipY: 36, lean: 1, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 9, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 9, cloakTailX: -8, cloakTailY: 2, swordAngle: 0.70 },
    ],
    // Row 5: attack (4f: windup -> cut -> down -> recovery)
    [
      { hipX: 19, hipY: 35, lean: -2, frontKneeX: 3, frontKneeY: 5, frontFootX: 4, frontFootY: 10, backKneeX: -3, backKneeY: 5, backFootX: -5, backFootY: 10, cloakTailX: -8, cloakTailY: 1, scarfDx: -2, scarfDy1: -1, scarfDy2: 0, swordAngle: -2.25, swordLen: 14, handDx: -1, handDy: -3, eyeCol: PAL.torchCore, eyeGlow: PAL.torchMid },
      { hipX: 26, hipY: 35, lean: 4, frontKneeX: 4, frontKneeY: 5, frontFootX: 6, frontFootY: 10, backKneeX: -4, backKneeY: 5, backFootX: -7, backFootY: 10, cloakTailX: -12, cloakTailY: -1, scarfDx: -5, scarfDy1: -2, scarfDy2: -1, swordAngle: 0.12, swordLen: 16, handDx: 5, handDy: 0, eyeCol: PAL.torchCore, eyeGlow: PAL.torchMid, slash: 'cut' },
      { hipX: 26, hipY: 36, lean: 3, frontKneeX: 4, frontKneeY: 4, frontFootX: 5, frontFootY: 9, backKneeX: -4, backKneeY: 5, backFootX: -6, backFootY: 9, cloakTailX: -10, cloakTailY: 1, scarfDx: -3, scarfDy1: 0, scarfDy2: 2, swordAngle: 0.85, swordLen: 15, handDx: 4, handDy: 2, eyeCol: PAL.torchMid, eyeGlow: PAL.torchEmber, slash: 'down' },
      { hipX: 23, hipY: 35, lean: 1, frontKneeX: 3, frontKneeY: 5, frontFootX: 4, frontFootY: 10, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 10, cloakTailX: -7, cloakTailY: 2, swordAngle: 0.55, swordLen: 14, handDx: 3, handDy: 1, eyeCol: PAL.jadeDeep, eyeGlow: PAL.jadeDeep },
    ],
  ];

  for (let row = 0; row < animations.length; row++) {
    for (let col = 0; col < animations[row].length; col++) {
      const cell = drawPlayerCell(animations[row][col]);
      sheet.blit(cell, col * 48, row * 48);
    }
  }

  sheet.writePNG(path.join(OUT_DIR, 'player_sheet.png'));
}

// ---------------------------------------------------------------------------
// 5. Asset 2: prison_tileset.png (128x64, 8x4 tiles of 16x16)
// ---------------------------------------------------------------------------
function drawStoneBlockTile(c, ox, oy, opts = {}) {
  const dark = opts.bg ? PAL.void : PAL.void;
  const base = opts.bg ? PAL.bgDark : PAL.stoneMid;
  const lit = opts.bg ? PAL.stoneMid : PAL.stoneLit;
  const rim = opts.bg ? PAL.stoneLit : PAL.stoneRim;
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
        else if (n < 0.14) col = mix(base, dark, 0.45);
        else if (n > 0.88) col = mix(base, lit, 0.35);
        c.setPx(px, py, col);
      }
    }
  }

  if (opts.crack) {
    c.drawLine(ox + 3, oy + 2, ox + 7, oy + 6, dark, 1);
    c.drawLine(ox + 7, oy + 6, ox + 6, oy + 12, dark, 1);
    c.setPx(ox + 4, oy + 2, rim);
  }
  if (opts.moss) {
    for (let x = 2; x < 14; x++) {
      if (hash2(ox + x, oy, 99) > 0.4) {
        c.setPx(ox + x, oy + 1, PAL.mossDark);
        if (hash2(ox + x, oy + 2, 77) > 0.55) c.setPx(ox + x, oy + 2, PAL.mossLit);
      }
    }
  }
}

function generateTileset() {
  const ts = new PixelCanvas(128, 64);

  // Helper to paint walkable top stone slab cap (y=0..3)
  const addFloorCap = (tx, ty, leftCorner, rightCorner, moss) => {
    const ox = tx * 16;
    const oy = ty * 16;
    ts.fillRect(ox, oy, 16, 1, PAL.stoneRim);
    ts.fillRect(ox, oy + 1, 16, 2, PAL.stoneLit);
    ts.fillRect(ox, oy + 3, 16, 1, PAL.void);
    // Stone slab vertical joints
    if (!leftCorner && !rightCorner) {
      ts.fillRect(ox + 7, oy, 1, 3, PAL.void);
      ts.setPx(ox + 8, oy, PAL.mistCold);
    }
    if (leftCorner) {
      ts.fillRect(ox, oy, 1, 16, PAL.stoneRim);
      ts.fillRect(ox + 1, oy + 1, 1, 15, PAL.stoneLit);
    }
    if (rightCorner) {
      ts.fillRect(ox + 15, oy, 1, 16, PAL.void);
      ts.fillRect(ox + 14, oy + 1, 1, 15, PAL.stoneMid);
    }
    if (moss) {
      ts.fillRect(ox + 2, oy, 5, 1, PAL.mossLit);
      ts.fillRect(ox + 3, oy + 1, 4, 2, PAL.mossDark);
      ts.fillRect(ox + 10, oy, 4, 1, PAL.mossLit);
    }
  };

  // Row 0: Col 0..4 Floor tops
  drawStoneBlockTile(ts, 0, 0, { seed: 10 }); addFloorCap(0, 0, true, false, false);
  drawStoneBlockTile(ts, 16, 0, { seed: 11 }); addFloorCap(1, 0, false, false, false);
  drawStoneBlockTile(ts, 32, 0, { alt: true, crack: true, seed: 12 }); addFloorCap(2, 0, false, false, false);
  drawStoneBlockTile(ts, 48, 0, { seed: 13 }); addFloorCap(3, 0, false, true, false);
  drawStoneBlockTile(ts, 64, 0, { crack: true, moss: true, seed: 14 }); addFloorCap(4, 0, false, false, true);

  // Row 0: Col 5..7 One-way wooden/iron platforms (top half y=0..6)
  for (let i = 0; i < 3; i++) {
    const ox = (5 + i) * 16;
    ts.fillRect(ox, 0, 16, 1, PAL.woodLit);
    ts.fillRect(ox, 1, 16, 3, PAL.woodMid);
    ts.fillRect(ox, 4, 16, 2, PAL.woodDark);
    ts.fillRect(ox, 6, 16, 1, PAL.void);
    // Plank seams & iron rivets
    ts.setPx(ox + 4, 2, PAL.stoneRim);
    ts.setPx(ox + 11, 2, PAL.stoneRim);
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
  drawStoneBlockTile(ts, 0, 16, { seed: 20 });
  ts.fillRect(0, 16, 1, 16, PAL.stoneRim);
  ts.fillRect(1, 16, 1, 16, PAL.stoneLit);

  drawStoneBlockTile(ts, 16, 16, { seed: 21 });
  drawStoneBlockTile(ts, 32, 16, { alt: true, seed: 22 });

  drawStoneBlockTile(ts, 48, 16, { seed: 23 });
  ts.fillRect(63, 16, 1, 16, PAL.void);
  ts.fillRect(62, 16, 1, 16, PAL.bgDark);

  drawStoneBlockTile(ts, 64, 16, { crack: true, moss: true, seed: 24 });

  // (5,1) Ceiling Trim
  drawStoneBlockTile(ts, 80, 16, { seed: 25 });
  ts.fillRect(80, 29, 16, 2, PAL.stoneLit);
  ts.fillRect(80, 31, 16, 1, PAL.void);

  // (6,1) Iron Grate
  ts.fillRect(96, 16, 16, 16, PAL.abyss);
  ts.fillRect(96, 16, 16, 2, PAL.stoneLit);
  ts.fillRect(96, 30, 16, 2, PAL.stoneMid);
  for (let bx = 2; bx < 16; bx += 4) {
    ts.fillRect(96 + bx, 18, 2, 12, PAL.ironMid);
    ts.fillRect(96 + bx, 18, 1, 12, PAL.stoneRim);
  }

  // (7,1) Deep Void Rock
  ts.fillRect(112, 16, 16, 16, PAL.void);
  for (let y = 0; y < 16; y++) {
    for (let x = 0; x < 16; x++) {
      if (hash2(x, y, 50) > 0.85) ts.setPx(112 + x, 16 + y, PAL.bgDark);
    }
  }

  // Row 2: Background Bricks & Chains
  drawStoneBlockTile(ts, 0, 32, { bg: true, seed: 30 });
  drawStoneBlockTile(ts, 16, 32, { bg: true, alt: true, seed: 31 });
  drawStoneBlockTile(ts, 32, 32, { bg: true, crack: true, seed: 32 });
  drawStoneBlockTile(ts, 48, 32, { bg: true, moss: true, seed: 33 });

  // (4,2) & (5,2) Arch Base L & R
  drawStoneBlockTile(ts, 64, 32, { bg: true, seed: 34 });
  ts.fillRect(64, 32, 5, 16, PAL.stoneMid);
  ts.fillRect(69, 32, 1, 16, PAL.stoneRim);
  drawStoneBlockTile(ts, 80, 32, { bg: true, seed: 35 });
  ts.fillRect(91, 32, 5, 16, PAL.stoneMid);
  ts.fillRect(90, 32, 1, 16, PAL.void);

  // (6,2) Hanging Chain Top
  ts.fillRect(96 + 5, 32, 6, 3, PAL.ironMid);
  ts.fillRect(96 + 6, 33, 4, 2, PAL.stoneRim);
  for (let y = 35; y < 48; y += 3) {
    ts.fillRect(96 + 7, y, 2, 2, PAL.ironMid);
    ts.setPx(96 + 7, y, PAL.steelEdge);
    ts.setPx(96 + 8, y + 2, PAL.ironDark);
  }

  // (7,2) Hanging Chain Mid
  for (let y = 32; y < 48; y += 3) {
    ts.fillRect(112 + 7, y, 2, 2, PAL.ironMid);
    ts.setPx(112 + 7, y, PAL.steelEdge);
    ts.setPx(112 + 8, y + 2, PAL.ironDark);
  }

  // Row 3: Pillars & Props
  // (0,3) Pillar Cap
  ts.fillRect(1, 48, 14, 4, PAL.stoneLit);
  ts.fillRect(1, 48, 14, 1, PAL.stoneRim);
  ts.fillRect(2, 52, 12, 3, PAL.stoneMid);
  ts.fillRect(3, 55, 10, 9, PAL.stoneMid);
  ts.fillRect(4, 55, 2, 9, PAL.stoneLit);
  ts.fillRect(11, 55, 2, 9, PAL.bgDark);

  // (1,3) Pillar Shaft
  ts.fillRect(16 + 3, 48, 10, 16, PAL.stoneMid);
  ts.fillRect(16 + 4, 48, 2, 16, PAL.stoneLit);
  ts.fillRect(16 + 7, 48, 1, 16, PAL.bgDark);
  ts.fillRect(16 + 11, 48, 2, 16, PAL.bgDark);
  ts.fillRect(16 + 3, 55, 10, 1, PAL.void);

  // (2,3) Pillar Base
  ts.fillRect(32 + 3, 48, 10, 9, PAL.stoneMid);
  ts.fillRect(32 + 4, 48, 2, 9, PAL.stoneLit);
  ts.fillRect(32 + 2, 57, 12, 3, PAL.stoneLit);
  ts.fillRect(32 + 1, 60, 14, 4, PAL.stoneMid);
  ts.fillRect(32 + 1, 60, 14, 1, PAL.stoneRim);

  // (3,3) Iron Wall Sconce Bracket
  ts.fillRect(48 + 6, 52, 4, 8, PAL.ironDark);
  ts.fillRect(48 + 5, 51, 6, 2, PAL.ironMid);
  ts.setPx(48 + 5, 51, PAL.steelEdge);
  ts.fillRect(48 + 7, 53, 2, 6, PAL.ironMid);

  // (4,3) Hanging Chain End
  for (let y = 48; y < 56; y += 3) {
    ts.fillRect(64 + 7, y, 2, 2, PAL.ironMid);
    ts.setPx(64 + 7, y, PAL.steelEdge);
  }
  ts.fillRect(64 + 6, 56, 4, 4, PAL.ironDark);
  ts.fillRect(64 + 6, 56, 1, 4, PAL.ironMid);
  ts.fillRect(64 + 9, 56, 1, 4, PAL.ironMid);

  // (5,3) Stone Rubble
  ts.fillRect(80 + 2, 61, 5, 3, PAL.stoneMid);
  ts.fillRect(80 + 3, 60, 3, 1, PAL.stoneRim);
  ts.fillRect(80 + 9, 62, 4, 2, PAL.stoneLit);
  ts.fillRect(80 + 8, 63, 2, 1, PAL.bgDark);

  // (6,3) Iron Bar Post
  ts.fillRect(96 + 7, 48, 2, 16, PAL.ironDark);
  ts.fillRect(96 + 7, 48, 1, 16, PAL.ironMid);
  ts.fillRect(96 + 4, 54, 8, 2, PAL.ironMid);

  ts.writePNG(path.join(OUT_DIR, 'prison_tileset.png'));
}

// ---------------------------------------------------------------------------
// 6. Asset 3: barred_window.png (48x64)
// ---------------------------------------------------------------------------
function generateBarredWindow() {
  const c = new PixelCanvas(48, 64);

  // Pointed gothic arch silhouette helper
  const isInsideOpening = (x, y) => {
    if (x < 10 || x > 37 || y > 54) return false;
    if (y >= 22) return true;
    // Pointed arch top from y=8 (x=23.5) down to y=22 (x=10..37)
    const t = Math.max(0, (22 - y) / 14);
    const halfSpan = 14 * Math.sqrt(Math.max(0, 1 - t * t * 0.88));
    return Math.abs(x - 23.5) <= halfSpan;
  };

  const isInsideFrame = (x, y) => {
    if (x < 2 || x > 45 || y > 62) return false;
    if (y >= 22) return true;
    const t = Math.max(0, (22 - y) / 20);
    const halfSpan = 22 * Math.sqrt(Math.max(0, 1 - t * t * 0.85));
    return Math.abs(x - 23.5) <= halfSpan;
  };

  for (let y = 0; y < 64; y++) {
    for (let x = 0; x < 48; x++) {
      if (isInsideOpening(x, y)) {
        // Subtle moonlit glass/air tint so parallax shows behind
        c.setPx(x, y, [30, 44, 72, 46]);
      } else if (isInsideFrame(x, y)) {
        const n = hash2(x, y, 404);
        let col = PAL.stoneMid;
        if (y >= 55 && y <= 57) col = PAL.stoneLit;
        if (y === 55 && x >= 6 && x <= 41) col = PAL.stoneRim;
        else if (n < 0.18) col = PAL.bgDark;
        else if (n > 0.85) col = PAL.stoneLit;

        // Inner bevel around opening
        if (isInsideOpening(x - 1, y) || isInsideOpening(x + 1, y) || isInsideOpening(x, y + 1)) {
          col = PAL.stoneRim;
        }
        if (y % 9 === 0 && (x < 10 || x > 37)) col = PAL.void;
        c.setPx(x, y, col);
      }
    }
  }

  // Stone sill shadow
  c.fillRect(3, 60, 42, 3, PAL.void);

  // 3 Vertical Wrought Iron Bars (x=15..16, 23..24, 31..32)
  for (const bx of [15, 23, 31]) {
    for (let y = 9; y <= 54; y++) {
      if (isInsideOpening(bx, y) || isInsideOpening(bx + 1, y)) {
        c.setPx(bx, y, PAL.ironMid);
        c.setPx(bx + 1, y, PAL.ironDark);
      }
    }
  }

  // 2 Horizontal Crossbars (y=26..27, y=41..42)
  for (const by of [26, 41]) {
    c.fillRect(10, by, 28, 1, PAL.ironMid);
    c.fillRect(10, by + 1, 28, 1, PAL.ironDark);
    for (const bx of [15, 23, 31]) {
      c.setPx(bx, by, PAL.stoneRim);
    }
  }

  c.writePNG(path.join(OUT_DIR, 'barred_window.png'));
}

// ---------------------------------------------------------------------------
// 7. Asset 4: bg_parallax_far.png (480x270, seamless horizontal)
// ---------------------------------------------------------------------------
function generateParallaxFar() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  const skyTop = PAL.abyss;
  const skyBot = hex('#121a2d');
  const moonCx = 340;
  const moonCy = 58;

  for (let y = 0; y < h; y++) {
    const ty = y / h;
    for (let x = 0; x < w; x++) {
      // Ordered dither vertical sky gradient
      const d = (bayerThreshold(x, y) - 0.5) * 0.08;
      let col = mix(skyTop, skyBot, ty + d);

      // Soft pale cold moon glow around (340, 58)
      const dx = x - moonCx;
      const dy = y - moonCy;
      const dist = Math.sqrt(dx * dx + dy * dy);
      if (dist < 22) {
        col = mix(col, PAL.mistCold, 0.45);
      } else if (dist < 78) {
        const glow = Math.pow(1 - (dist - 22) / 56, 2) * 0.35;
        if (glow > bayerThreshold(x, y) * 0.4) {
          col = mix(col, PAL.stoneRim, 0.25);
        }
      }
      c.setRaw(x, y, col);
    }
  }

  // Distant repeating gothic prison arches & buttresses (period = 80px -> 6 bays = 480px)
  const archDark = hex('#0c111d');
  const archEdge = hex('#182238');
  for (let x = 0; x < w; x++) {
    const mx = x % 80;
    const isPillar = mx < 18 || mx >= 70;
    for (let y = 40; y < h; y++) {
      if (isPillar) {
        c.setPx(x, y, mx === 17 ? archEdge : archDark);
      } else {
        // Pointed arch vault ceiling from y=40..96
        const localX = mx - 44; // -26..+25
        const archY = 46 + (localX * localX) * 0.065;
        if (y < archY) {
          c.setPx(x, y, Math.abs(y - archY) < 2 ? archEdge : archDark);
        } else if (y > 205) {
          // Distant lower parapet silhouette
          c.setPx(x, y, archDark);
        }
      }
    }
  }

  // Cold bottom mist dither
  for (let y = 175; y < h; y++) {
    const fog = Math.pow((y - 175) / (h - 175), 1.6) * 0.42;
    for (let x = 0; x < w; x++) {
      if (fog > bayerThreshold(x, y) * 0.65) {
        const cur = c.getPx(x, y);
        c.setRaw(x, y, mix(cur, hex('#1a253d'), 0.45));
      }
    }
  }

  c.writePNG(path.join(OUT_DIR, 'bg_parallax_far.png'));
}

// ---------------------------------------------------------------------------
// 8. Asset 5: bg_parallax_mid.png (480x270, seamless horizontal, transparent)
// ---------------------------------------------------------------------------
function generateParallaxMid() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  const colDark = hex('#0e1320');
  const colMid = hex('#172033');
  const colRim = hex('#283654');

  // 4 bays of 120px across 480px
  for (let bay = 0; bay < 4; bay++) {
    const px = bay * 120 + 12; // Pillar at x=12..30 in each bay

    // Pillar shaft
    c.fillRect(px, 0, 18, h, colDark);
    c.fillRect(px + 2, 0, 12, h, colMid);
    c.fillRect(px + 14, 0, 1, h, colRim);
    // Stone horizontal joints on pillar
    for (let y = 24; y < h; y += 28) {
      c.fillRect(px, y, 18, 1, PAL.abyss);
      c.fillRect(px + 1, y + 1, 14, 1, colRim);
    }

    // Capital & base flare
    c.fillRect(px - 3, 52, 24, 6, colMid);
    c.fillRect(px - 3, 52, 24, 1, colRim);
    c.fillRect(px - 4, 244, 26, 26, colDark);
    c.fillRect(px - 4, 244, 26, 1, colRim);

    // Overhead ribbed arch spanning to next bay (102px gap)
    for (let ax = 0; ax <= 102; ax++) {
      const gx = (px + 18 + ax) % w;
      const t = (ax - 51) / 51;
      const archBottom = Math.round(14 + t * t * 44);
      c.fillRect(gx, 0, 1, archBottom, colDark);
      c.fillRect(gx, Math.max(0, archBottom - 4), 1, 3, colMid);
      c.setPx(gx, archBottom, colRim);
    }

    // Hanging iron chains between pillars
    const chainX = (px + 68) % w;
    const chainLen = bay % 2 === 0 ? 128 : 96;
    for (let y = 14; y < chainLen; y += 4) {
      c.fillRect(chainX, y, 2, 3, PAL.ironDark);
      c.setPx(chainX, y, colRim);
    }
    // Small hanging cage/shackle silhouette at chain tip
    c.fillRect(chainX - 2, chainLen, 6, 8, PAL.ironDark);
    c.setPx(chainX - 2, chainLen, colRim);
    c.setPx(chainX + 3, chainLen, colRim);
  }

  c.writePNG(path.join(OUT_DIR, 'bg_parallax_mid.png'));
}

// ---------------------------------------------------------------------------
// 9. Asset 6: soft_shadow.png (24x8)
// ---------------------------------------------------------------------------
function generateSoftShadow() {
  const w = 24;
  const h = 8;
  const c = new PixelCanvas(w, h);
  const cx = 11.5;
  const cy = 3.5;

  for (let y = 0; y < h; y++) {
    for (let x = 0; x < w; x++) {
      const nx = (x - cx) / 11.0;
      const ny = (y - cy) / 3.4;
      const d = Math.sqrt(nx * nx + ny * ny);
      if (d < 1.0) {
        const a = Math.round(Math.pow(1 - d, 1.8) * 165);
        c.setRaw(x, y, [5, 7, 13, a]);
      }
    }
  }

  c.writePNG(path.join(OUT_DIR, 'soft_shadow.png'));
}

// ---------------------------------------------------------------------------
// 10. Asset 7: light_radial.png (128x128)
// ---------------------------------------------------------------------------
function generateLightRadial() {
  const size = 128;
  const c = new PixelCanvas(size, size);
  const half = (size - 1) / 2;
  const maxR = 60.0;

  for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
      const dx = x - half;
      const dy = y - half;
      const d = Math.sqrt(dx * dx + dy * dy) / maxR;
      if (d < 1.0) {
        const falloff = Math.pow(1 - d, 2.2);
        const a = Math.round(falloff * 255);
        c.setRaw(x, y, [255, 255, 255, a]);
      }
    }
  }

  c.writePNG(path.join(OUT_DIR, 'light_radial.png'));
}

// ---------------------------------------------------------------------------
// 11. Asset 8: god_ray.png (128x256)
// ---------------------------------------------------------------------------
function generateGodRay() {
  const w = 128;
  const h = 256;
  const c = new PixelCanvas(w, h);

  for (let y = 0; y < h; y++) {
    const v = y / (h - 1);
    // Vertical envelope: fade in near top (0..0.06), fade out smoothly toward bottom
    const vFade = v < 0.06 ? v / 0.06 : Math.pow(1 - (v - 0.06) / 0.94, 1.35);

    // Beam center drifts diagonally down-right; beam width widens cleanly
    const centerX = 34 + v * 58;
    const halfWidth = 14 + v * 28;

    for (let x = 0; x < w; x++) {
      const dist = Math.abs(x - centerX) / halfWidth;
      if (dist < 1.0) {
        const hFade = Math.pow(1 - dist, 2.0);
        // 3 subtle internal volumetric shafts (representing barred window gaps)
        const shaftNorm = (x - centerX) / halfWidth;
        const streak = 0.72 + 0.28 * Math.cos(shaftNorm * Math.PI * 3.0);
        const alpha = Math.round(Math.max(0, Math.min(1, vFade * hFade * streak)) * 220);
        c.setRaw(x, y, [255, 255, 255, alpha]);
      }
    }
  }

  c.writePNG(path.join(OUT_DIR, 'god_ray.png'));
}

// ---------------------------------------------------------------------------
// Main Execution
// ---------------------------------------------------------------------------
function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  generatePlayerSheet();
  generateTileset();
  generateBarredWindow();
  generateParallaxFar();
  generateParallaxMid();
  generateSoftShadow();
  generateLightRadial();
  generateGodRay();

  console.log(`[Hell Gate GĐ0] Generated 8 pixel-art PNG assets in: ${OUT_DIR}`);
}

main();
