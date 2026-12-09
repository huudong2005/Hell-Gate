#!/usr/bin/env node
/**
 * Hell Gate — GĐ3 Art Pass & Biome 3 ("Thánh Điện Lò Ngục") Pixel-Art Generator
 * Pure Node.js (fs, path, zlib) — 0 external dependencies.
 * Generates 100% original pixel-art PNGs + SpriteSheetLoader JSON metadata into:
 *   godot/art/
 *
 * Run: node tools/generate_gd3_art.mjs
 */

import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const OUT_DIR = path.resolve(__dirname, '..', 'godot', 'art');

// ---------------------------------------------------------------------------
// 1. Minimal Valid RGBA PNG Encoder & Decoder (8-bit RGBA, ColorType 6)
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

function paethPredictor(a, b, c) {
  const p = a + b - c;
  const pa = Math.abs(p - a);
  const pb = Math.abs(p - b);
  const pc = Math.abs(p - c);
  if (pa <= pb && pa <= pc) return a;
  if (pb <= pc) return b;
  return c;
}

function decodePNG(buf) {
  if (buf.length < 33 || buf[0] !== 137 || buf[1] !== 80 || buf[2] !== 78 || buf[3] !== 71) {
    throw new Error('Invalid PNG signature');
  }
  let offset = 8;
  let width = 0;
  let height = 0;
  const idatParts = [];
  while (offset + 12 <= buf.length) {
    const len = buf.readUInt32BE(offset);
    const type = buf.subarray(offset + 4, offset + 8).toString('ascii');
    const data = buf.subarray(offset + 8, offset + 8 + len);
    offset += 12 + len;
    if (type === 'IHDR') {
      width = data.readUInt32BE(0);
      height = data.readUInt32BE(4);
      if (data[8] !== 8 || data[9] !== 6) {
        throw new Error(`Unsupported PNG format bitDepth=${data[8]} colorType=${data[9]}`);
      }
    } else if (type === 'IDAT') {
      idatParts.push(data);
    } else if (type === 'IEND') {
      break;
    }
  }
  const raw = zlib.inflateSync(Buffer.concat(idatParts));
  const bpp = 4;
  const stride = width * bpp;
  const rgba = new Uint8Array(width * height * 4);
  for (let y = 0; y < height; y++) {
    const rowIn = y * (stride + 1);
    const filter = raw[rowIn];
    const rowOut = y * stride;
    const prevOut = (y - 1) * stride;
    for (let x = 0; x < stride; x++) {
      const val = raw[rowIn + 1 + x];
      const a = x >= bpp ? rgba[rowOut + x - bpp] : 0;
      const b = y > 0 ? rgba[prevOut + x] : 0;
      const c = (x >= bpp && y > 0) ? rgba[prevOut + x - bpp] : 0;
      let recon = val;
      if (filter === 1) recon = (val + a) & 0xff;
      else if (filter === 2) recon = (val + b) & 0xff;
      else if (filter === 3) recon = (val + ((a + b) >> 1)) & 0xff;
      else if (filter === 4) recon = (val + paethPredictor(a, b, c)) & 0xff;
      rgba[rowOut + x] = recon;
    }
  }
  const pc = new PixelCanvas(width, height);
  pc.data.set(rgba);
  return pc;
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

  applyOutline(outlineCol, topRimCol = null) {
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
          const hasAbove = isOpaque(x, y - 1);
          const hasBelow = isOpaque(x, y + 1);
          const hasLeft = isOpaque(x - 1, y);
          const hasRight = isOpaque(x + 1, y);
          if (hasAbove || hasBelow || hasLeft || hasRight) {
            // Selective outline: slightly softer tinted rim on top-facing outer edge
            if (topRimCol && hasBelow && !hasAbove && !hasLeft && !hasRight) {
              this.setRaw(x, y, topRimCol);
            } else {
              this.setRaw(x, y, outlineCol);
            }
          }
        }
      }
    }
  }

  applyHurtFlash(amount = 0.72) {
    for (let i = 0; i < this.data.length; i += 4) {
      if (this.data[i + 3] > 0) {
        this.data[i] = Math.round(this.data[i] + (255 - this.data[i]) * amount);
        this.data[i + 1] = Math.round(this.data[i + 1] + (215 - this.data[i + 1]) * amount);
        this.data[i + 2] = Math.round(this.data[i + 2] + (215 - this.data[i + 2]) * amount);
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

  blitScaled(src, sx, sy, sw, sh, dx, dy, scale = 2) {
    for (let y = 0; y < sh; y++) {
      for (let x = 0; x < sw; x++) {
        const c = src.getPx(sx + x, sy + y);
        if (c[3] > 0) {
          this.fillRect(dx + x * scale, dy + y * scale, scale, scale, c);
        }
      }
    }
  }

  writePNG(filePath) {
    const buf = encodePNG(this.width, this.height, this.data);
    fs.writeFileSync(filePath, buf);
  }
}

function writeSheetWithJson(baseName, canvas, frameSize, pivot, animations) {
  const pngName = `${baseName}.png`;
  const jsonName = `${baseName}.json`;
  canvas.writePNG(path.join(OUT_DIR, pngName));
  const offset = [
    Math.round(frameSize[0] * 0.5 - pivot[0]),
    Math.round(frameSize[1] * 0.5 - pivot[1]),
  ];
  const meta = {
    image: pngName,
    sheet_size: [canvas.width, canvas.height],
    frame_size: frameSize,
    pivot,
    offset,
    animations,
  };
  fs.writeFileSync(path.join(OUT_DIR, jsonName), JSON.stringify(meta, null, 2) + '\n', 'utf8');
}

// ---------------------------------------------------------------------------
// 3. Art Bible Master Palette (3 Biomes + Hot Accents + Colored Outlines)
// ---------------------------------------------------------------------------
const PAL = {
  // Biome 1 (Cold Slate Prison)
  b1Abyss:      hex('#070910'),
  b1Void:       hex('#0e121c'),
  b1Dark:       hex('#161c2a'),
  b1Mid:        hex('#222a3d'),
  b1Lit:        hex('#2f3a52'),
  b1Rim:        hex('#455678'),
  b1Mist:       hex('#6b84ad'),
  b1Outline:    hex('#090c14'),
  b1SelRim:     hex('#1b2234'),

  // Biome 2 (Ashen Catacombs)
  b2Abyss:      hex('#0a0812'),
  b2Void:       hex('#110e1b'),
  b2Dark:       hex('#181523'),
  b2Mid:        hex('#292438'),
  b2Lit:        hex('#39324d'),
  b2Rim:        hex('#4c4363'),
  b2Mist:       hex('#6d6385'),
  b2Outline:    hex('#120b1a'),
  b2SelRim:     hex('#251b33'),

  // Biome 3 (The Infernal Sanctum — Obsidian Red-Black)
  b3Abyss:      hex('#0c0608'),
  b3Void:       hex('#14090d'),
  b3Dark:       hex('#1a0d12'),
  b3Mid:        hex('#2d141a'),
  b3Lit:        hex('#451d24'),
  b3Rim:        hex('#632b31'),
  b3Mist:       hex('#7a3b38'),
  b3Outline:    hex('#17080c'),
  b3SelRim:     hex('#2f1219'),

  // Shared Hot Accents (High contrast across all 3 Biomes)
  torchCore:    hex('#ffc23d'),
  torchMid:     hex('#ff7b29'),
  torchEmber:   hex('#c9281f'),
  emberGlow:    hex('#ffe26b'),

  bloodBright:  hex('#ff5263'),
  bloodMid:     hex('#d92638'),
  bloodDeep:    hex('#6e121b'),

  jadeCore:     hex('#7efce3'),
  jadeBright:   hex('#2ee6c5'),
  jadeDeep:     hex('#1aa89e'),
  jadeShadow:   hex('#0e5c57'),

  // Metals, Bone, Cloth & Gold
  steelPeak:    hex('#f2f6fa'),
  steelEdge:    hex('#9ab0c4'),
  ironLit:      hex('#50617d'),
  ironMid:      hex('#283145'),
  ironDark:     hex('#111520'),
  rust:         hex('#8c3b20'),

  goldPeak:     hex('#fff0a8'),
  goldLit:      hex('#e8b848'),
  goldMid:      hex('#a87324'),
  goldDark:     hex('#593811'),

  bronzeLit:    hex('#b8853e'),
  bronzeMid:    hex('#7a5328'),
  bronzeDark:   hex('#3d2a18'),

  boneLit:      hex('#dcd4de'),
  boneMid:      hex('#948a99'),
  boneDark:     hex('#504857'),

  cloakDeep:    hex('#101522'),
  cloakDark:    hex('#1a2236'),
  cloakMid:     hex('#293654'),
  cloakLit:     hex('#3d5078'),
  cloakRim:     hex('#5972a3'),

  ashDark:      hex('#211d2b'),
  ashMid:       hex('#383247'),
  ashLit:       hex('#574e6b'),

  woodDark:     hex('#291b14'),
  woodMid:      hex('#4f3524'),
  woodLit:      hex('#734e35'),
};

// ---------------------------------------------------------------------------
// 4. Art Pass — Player Character (48x48, ~28px gothic silhouette, pivot 24,46)
// ---------------------------------------------------------------------------
function drawPlayerSword(c, hx, hy, angle, len = 15, hotBlade = false) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;

  // Pommel & leather grip
  const gx = hx - cos * 3.5;
  const gy = hy - sin * 3.5;
  c.drawLine(gx, gy, hx, hy, PAL.woodMid, 1);
  c.setPx(gx, gy, PAL.goldLit);

  // Gothic crossguard
  c.drawLine(hx - px * 3, hy - py * 3, hx + px * 3, hy + py * 3, PAL.ironLit, 1);
  c.setPx(hx + px * 2.5, hy + py * 2.5, PAL.steelEdge);

  // Blade body (3-value cluster: shadow spine, steel body, hot/bright cutting edge)
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx + cos * 1.5, hy + sin * 1.5, tx, ty, PAL.ironMid, 2);
  c.drawLine(hx + cos * 2 + px * 0.6, hy + sin * 2 + py * 0.6, tx, ty, hotBlade ? PAL.torchCore : PAL.steelEdge, 1);
  c.setPx(tx, ty, PAL.steelPeak);

  // Rust & warm ember glints
  for (const t of [0.35, 0.68]) {
    const rx = hx + cos * len * t - px * 0.4;
    const ry = hy + sin * len * t - py * 0.4;
    c.setPx(rx, ry, hotBlade ? PAL.torchMid : PAL.rust);
  }
}

function drawPlayerArtPassCell(pose) {
  const c = new PixelCanvas(48, 48);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage; // 0..5
    if (d <= 1) {
      // Kneeling drop, hood slumped, sword slips forward
      const drop = d * 4;
      c.fillEllipse(21, 37 + drop, 5, 4, PAL.cloakDark);
      c.fillRect(17, 29 + drop, 8, 8, PAL.cloakMid);
      c.fillRect(16, 30 + drop, 5, 2, PAL.bloodMid);
      c.fillEllipse(22, 26 + drop, 4, 4, PAL.cloakMid);
      c.drawLine(25, 42, 37, 45, PAL.steelEdge, 1);
      c.applyOutline(PAL.b1Outline, PAL.b1SelRim);
      if (d === 0) c.setPx(24, 26 + drop, PAL.jadeDeep);
    } else if (d <= 3) {
      // Collapsed cloak heap on prison floor + dying embers
      c.fillEllipse(22, 43, 9, 3.5, PAL.cloakDeep);
      c.fillEllipse(23, 42, 7, 2.5, PAL.cloakMid);
      c.drawLine(14, 43, 21, 41, PAL.bloodDeep, 2);
      c.drawLine(28, 44, 38, 44, PAL.ironMid, 1);
      c.applyOutline(PAL.b1Outline);
      c.setPx(26, 41, d === 2 ? PAL.torchMid : PAL.torchEmber);
    } else {
      // Dissolving into jade spirit motes & ash
      c.drawLine(16, 45, 34, 45, PAL.b1Mid, 1);
      c.drawLine(27, 44, 36, 44, PAL.ironDark, 1);
      const count = d === 4 ? 10 : 6;
      for (let k = 0; k < count; k++) {
        const mx = 14 + Math.round(hash2(k, d, 319) * 18);
        const my = 43 - (d - 3) * 5 - Math.round(hash2(k, d + 3, 319) * 14);
        c.setPx(mx, my, k % 3 === 0 ? PAL.torchEmber : (k % 2 === 0 ? PAL.jadeBright : PAL.jadeDeep));
      }
    }
    return c;
  }

  if (pose.mode === 'roll') {
    const cx = pose.cx ?? 24;
    const cy = pose.cy ?? 38;
    // Tuck-and-roll crescent ball with layered crimson scarf + jade spirit streak
    c.fillEllipse(cx, cy, 7.5, 6.2, PAL.cloakDeep);
    c.fillEllipse(cx + 1, cy - 1, 5.5, 4.5, PAL.cloakMid);
    c.drawLine(cx - 5, cy - 4, cx + 4, cy - 5, PAL.cloakRim, 1);
    c.drawLine(cx - 6, cy + 1, cx + 3, cy - 2, PAL.bloodMid, 2);
    c.drawLine(cx - 2, cy - 3, cx + 4, cy + 1, PAL.bloodBright, 1);
    c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

    // Jade afterimage streaks
    c.drawLine(cx - 16, cy - 3, cx - 8, cy - 3, PAL.jadeDeep, 1);
    c.drawLine(cx - 18, cy + 1, cx - 8, cy + 1, PAL.jadeCore, 1);
    c.drawLine(cx - 13, cy + 4, cx - 7, cy + 4, PAL.jadeBright, 1);
    return c;
  }

  const hipX = pose.hipX ?? 22;
  const hipY = pose.hipY ?? 35;
  const lean = pose.lean ?? 0;
  const groundY = 45; // feet sit at y=45..46 -> baseline 46!

  // 1. Back leg (explicitly darker shadow cluster so stride reads cleanly)
  const bKneeX = hipX + (pose.backKneeX ?? -2);
  const bKneeY = hipY + (pose.backKneeY ?? 5);
  const bFootX = hipX + (pose.backFootX ?? -3);
  const bFootY = Math.min(groundY, hipY + (pose.backFootY ?? 10));
  c.drawLine(hipX - 1, hipY, bKneeX, bKneeY, PAL.b1Void, 2);
  c.drawLine(bKneeX, bKneeY, bFootX, bFootY, PAL.cloakDeep, 2);
  c.fillRect(bFootX - 1, bFootY - 1, 3, 2, PAL.ironDark);

  // 2. Trailing cloak & multi-ribbon crimson scarf (behind torso)
  const neckX = hipX + lean;
  const neckY = hipY - 9 + (pose.torsoDy ?? 0);
  const cloakTailX = neckX + (pose.cloakTailX ?? -8);
  const cloakTailY = hipY + (pose.cloakTailY ?? 3);
  c.drawLine(neckX - 1, neckY + 2, cloakTailX, cloakTailY, PAL.cloakDeep, 4);
  c.drawLine(neckX - 2, neckY + 1, cloakTailX + 1, cloakTailY - 2, PAL.cloakDark, 2);
  // Cold back rim so silhouette pops against dark walls
  c.drawLine(neckX - 3, neckY + 1, cloakTailX - 1, cloakTailY - 2, PAL.b1Rim, 1);

  // Dual flowing crimson scarf ribbons (Art Bible signature accent)
  const s1x = neckX - 4 + (pose.scarfDx ?? 0);
  const s1y = neckY + 1 + (pose.scarfDy1 ?? 0);
  const s2x = neckX - 10 + (pose.scarfDx ?? 0);
  const s2y = neckY + 2 + (pose.scarfDy2 ?? 1);
  c.drawLine(neckX, neckY + 1, s1x, s1y, PAL.bloodMid, 2);
  c.drawLine(s1x, s1y, s2x, s2y, PAL.bloodDeep, 2);
  c.drawLine(neckX - 1, neckY, s1x, s1y - 1, PAL.bloodBright, 1);
  // Lower secondary tail
  c.drawLine(s1x - 1, s1y + 1, s2x + 2, s2y + 3, PAL.bloodMid, 1);

  // 3. Front leg (lit cluster + iron shin guard)
  const fKneeX = hipX + (pose.frontKneeX ?? 2);
  const fKneeY = hipY + (pose.frontKneeY ?? 5);
  const fFootX = hipX + (pose.frontFootX ?? 3);
  const fFootY = Math.min(groundY, hipY + (pose.frontFootY ?? 10));
  c.drawLine(hipX + 1, hipY, fKneeX, fKneeY, PAL.cloakMid, 2);
  c.drawLine(fKneeX, fKneeY, fFootX, fFootY, PAL.cloakLit, 2);
  c.fillRect(fFootX - 1, fFootY - 1, 3, 2, PAL.ironMid);
  c.setPx(fFootX + 1, fFootY - 1, PAL.steelEdge);

  // 4. Torso + Cloak Shoulder Mantle (3-step cluster shading, no pillow shading)
  for (let row = 0; row <= 9; row++) {
    const t = row / 9;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 3 ? 3 : (row < 8 ? 3 : 2);
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.cloakDark);
    c.fillRect(tx - hw + 1, ty, hw + 1, 1, PAL.cloakMid);
    c.setPx(tx + hw, ty, pose.hotRim ? PAL.torchMid : PAL.cloakRim);
  }
  // Belt + small glowing torch ember vial at hip
  c.fillRect(hipX - 3, hipY - 1, 7, 1, PAL.ironMid);
  c.setPx(hipX + 2, hipY - 1, PAL.torchMid);
  c.setPx(hipX + 3, hipY - 1, PAL.torchCore);

  // Crimson scarf wrap at collar
  c.fillRect(neckX - 3, neckY, 7, 2, PAL.bloodMid);
  c.fillRect(neckX - 2, neckY, 4, 1, PAL.bloodBright);

  // 5. Pointed Gothic Hooded Head (~7-8px tall, total height ~28px)
  const headX = neckX + (pose.headDx ?? 1);
  const headY = neckY - 5 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 4.5, 4.5, PAL.cloakMid);
  c.fillEllipse(headX + 1, headY - 1, 3, 3, PAL.cloakLit);
  // Swept pointed hood tail
  c.drawLine(headX - 2, headY - 3, headX - 7, headY - 2 + (pose.hoodDy ?? 0), PAL.cloakDark, 2);
  c.setPx(headX - 6, headY - 3 + (pose.hoodDy ?? 0), PAL.cloakRim);
  // Top-front hood rim light
  c.drawLine(headX - 2, headY - 4, headX + 3, headY - 3, pose.hotRim ? PAL.torchCore : PAL.cloakRim, 1);
  // Deep shadow face cavity
  c.fillRect(headX, headY - 2, 4, 4, PAL.b1Outline);

  // 6. Sword Arm & Rusted Blade
  const handX = neckX + (pose.handDx ?? 3);
  const handY = neckY + 3 + (pose.handDy ?? 0);
  drawPlayerSword(c, handX, handY, pose.swordAngle ?? 0.48, pose.swordLen ?? 14, !!pose.hotRim);
  c.fillRect(handX - 1, handY - 1, 3, 2, pose.hotRim ? PAL.torchMid : PAL.cloakRim);

  // 7. Colored gothic outline + selective soft top rim
  c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

  // 8. Re-stamp glowing spirit eyes ON TOP (never occluded)
  const eyeCol = pose.eyeCol ?? PAL.jadeCore;
  const eyeGlow = pose.eyeGlow ?? PAL.jadeBright;
  c.setPx(headX + 1, headY - 1, eyeGlow);
  c.setPx(headX + 2, headY - 1, eyeCol);
  c.setPx(headX + 3, headY - 1, eyeCol);

  // 9. Smear arcs, dodge trails, landing dust
  if (pose.slash === 'strike0') {
    const ox = handX + 2;
    const oy = handY - 2;
    for (let a = -1.25; a <= 0.72; a += 0.06) {
      const rOut = 17;
      const rIn = 11;
      const col = a > -0.25 ? PAL.steelPeak : (a > -0.7 ? PAL.torchCore : PAL.torchMid);
      c.drawLine(ox + Math.cos(a) * rIn, oy + Math.sin(a) * rIn, ox + Math.cos(a) * rOut, oy + Math.sin(a) * rOut, col, 2);
    }
  } else if (pose.slash === 'strike1') {
    const ox = handX + 1;
    const oy = handY - 1;
    for (let a = -0.35; a <= 0.85; a += 0.1) {
      c.drawLine(ox + Math.cos(a) * 12, oy + Math.sin(a) * 12, ox + Math.cos(a) * 15, oy + Math.sin(a) * 15, PAL.torchMid, 1);
      c.setPx(ox + Math.cos(a) * 16, oy + Math.sin(a) * 16, PAL.torchEmber);
    }
  } else if (pose.trail === 'slide') {
    c.drawLine(hipX - 16, hipY + 3, hipX - 6, hipY + 3, PAL.jadeDeep, 1);
    c.drawLine(hipX - 14, hipY + 6, hipX - 5, hipY + 6, PAL.jadeCore, 1);
  } else if (pose.dust) {
    c.fillRect(hipX - 8, 44, 3, 2, PAL.b1Mist);
    c.fillRect(hipX + 7, 44, 3, 2, PAL.b1Mist);
    c.setPx(hipX - 9, 43, PAL.b1Rim);
    c.setPx(hipX + 10, 43, PAL.b1Rim);
  }

  if (pose.hurt) c.applyHurtFlash(0.68);
  return c;
}

function generatePlayerArtPass() {
  // Backup original GĐ0/GĐ1 player_sheet.png before overwriting backward-compat sheet
  const legacyPath = path.join(OUT_DIR, 'player_sheet.png');
  const backupPath = path.join(OUT_DIR, 'player_sheet_gd0_backup.png');
  if (fs.existsSync(legacyPath) && !fs.existsSync(backupPath)) {
    fs.copyFileSync(legacyPath, backupPath);
  }

  // 12-row Art Pass sheet (6 cols x 12 rows of 48x48 = 288x576) per GAME-DESIGN.md §21.5
  const animRows = [
    // Row 0: idle (4f, 7 FPS)
    [
      { hipX: 22, hipY: 35, scarfDy1: 0, scarfDy2: 1, swordAngle: 0.46 },
      { hipX: 22, hipY: 36, torsoDy: 1, headDy: 1, handDy: 1, scarfDy1: -1, scarfDy2: 1, swordAngle: 0.50 },
      { hipX: 22, hipY: 36, torsoDy: 1, headDy: 1, handDy: 1, scarfDy1: 0, scarfDy2: 2, swordAngle: 0.52 },
      { hipX: 22, hipY: 35, scarfDy1: 1, scarfDy2: 1, swordAngle: 0.48 },
    ],
    // Row 1: run (6f, 12 FPS)
    [
      { hipX: 23, hipY: 34, lean: 2, frontKneeX: 4, frontKneeY: 5, frontFootX: 6, frontFootY: 11, backKneeX: -3, backKneeY: 5, backFootX: -6, backFootY: 10, cloakTailX: -11, cloakTailY: -1, scarfDx: -3, scarfDy1: -1, scarfDy2: -2, swordAngle: 2.52, handDx: 1 },
      { hipX: 23, hipY: 33, lean: 3, frontKneeX: 2, frontKneeY: 5, frontFootX: 1, frontFootY: 12, backKneeX: -1, backKneeY: 4, backFootX: -4, backFootY: 8, cloakTailX: -12, cloakTailY: -2, scarfDx: -4, scarfDy1: -2, scarfDy2: 0, swordAngle: 2.58, handDx: 0 },
      { hipX: 23, hipY: 34, lean: 3, frontKneeX: -2, frontKneeY: 5, frontFootX: -5, frontFootY: 10, backKneeX: 3, backKneeY: 4, backFootX: 5, backFootY: 9, cloakTailX: -11, cloakTailY: -1, scarfDx: -3, scarfDy1: 0, scarfDy2: -2, swordAngle: 2.48, handDx: 1 },
      { hipX: 23, hipY: 34, lean: 2, frontKneeX: -3, frontKneeY: 5, frontFootX: -6, frontFootY: 10, backKneeX: 4, backKneeY: 5, backFootX: 6, backFootY: 11, cloakTailX: -12, cloakTailY: -1, scarfDx: -4, scarfDy1: -1, scarfDy2: -1, swordAngle: 2.54, handDx: 1 },
      { hipX: 23, hipY: 33, lean: 3, frontKneeX: -1, frontKneeY: 4, frontFootX: -4, frontFootY: 8, backKneeX: 2, backKneeY: 5, backFootX: 1, backFootY: 12, cloakTailX: -12, cloakTailY: -2, scarfDx: -4, scarfDy1: -2, scarfDy2: 1, swordAngle: 2.60, handDx: 0 },
      { hipX: 23, hipY: 34, lean: 3, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 9, backKneeX: -2, backKneeY: 5, backFootX: -5, backFootY: 10, cloakTailX: -11, cloakTailY: -1, scarfDx: -3, scarfDy1: 0, scarfDy2: -1, swordAngle: 2.50, handDx: 1 },
    ],
    // Row 2: jump_anticipation (2f, 18 FPS)
    [
      { hipX: 22, hipY: 38, lean: 2, frontKneeX: 4, frontKneeY: 3, frontFootX: 4, frontFootY: 7, backKneeX: -3, backKneeY: 4, backFootX: -4, backFootY: 7, cloakTailX: -9, cloakTailY: 3, scarfDy1: 1, scarfDy2: 2, swordAngle: 0.78, handDy: 2 },
      { hipX: 22, hipY: 34, lean: 1, frontKneeX: 3, frontKneeY: 4, frontFootX: 2, frontFootY: 10, backKneeX: -2, backKneeY: 5, backFootX: -3, backFootY: 10, cloakTailX: -7, cloakTailY: 5, scarfDy1: 2, scarfDy2: 4, swordAngle: 2.15, handDx: 1 },
    ],
    // Row 3: jump_up (2f, 10 FPS)
    [
      { hipX: 22, hipY: 31, lean: 1, frontKneeX: 4, frontKneeY: 2, frontFootX: 3, frontFootY: 7, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 10, cloakTailX: -6, cloakTailY: 7, hoodDy: 1, scarfDy1: 3, scarfDy2: 6, swordAngle: 2.25, handDx: 1 },
      { hipX: 22, hipY: 30, lean: 1, frontKneeX: 4, frontKneeY: 2, frontFootX: 2, frontFootY: 6, backKneeX: -1, backKneeY: 5, backFootX: -3, backFootY: 10, cloakTailX: -5, cloakTailY: 9, hoodDy: 1, scarfDy1: 4, scarfDy2: 7, swordAngle: 2.10, handDx: 1 },
    ],
    // Row 4: fall (2f, 10 FPS)
    [
      { hipX: 22, hipY: 31, lean: -1, frontKneeX: 2, frontKneeY: 5, frontFootX: 3, frontFootY: 11, backKneeX: -3, backKneeY: 5, backFootX: -4, backFootY: 11, cloakTailX: -7, cloakTailY: -9, hoodDy: -2, scarfDx: -2, scarfDy1: -4, scarfDy2: -9, swordAngle: 1.85, handDx: 2, handDy: -1 },
      { hipX: 22, hipY: 31, lean: -1, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 10, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 11, cloakTailX: -8, cloakTailY: -11, hoodDy: -2, scarfDx: -3, scarfDy1: -5, scarfDy2: -11, swordAngle: 1.72, handDx: 2, handDy: -1 },
    ],
    // Row 5: land (2f, 16 FPS)
    [
      { hipX: 22, hipY: 38, lean: 2, frontKneeX: 4, frontKneeY: 3, frontFootX: 4, frontFootY: 7, backKneeX: -3, backKneeY: 4, backFootX: -4, backFootY: 7, cloakTailX: -8, cloakTailY: 4, scarfDy1: 2, scarfDy2: 4, swordAngle: 0.72, handDy: 2, dust: true },
      { hipX: 22, hipY: 35, lean: 0, scarfDy1: 1, scarfDy2: 2, swordAngle: 0.50 },
    ],
    // Row 6: dodge (4f, 16 FPS)
    [
      { hipX: 21, hipY: 38, lean: 3, frontKneeX: 3, frontKneeY: 3, frontFootX: 4, frontFootY: 7, backKneeX: -3, backKneeY: 4, backFootX: -5, backFootY: 7, cloakTailX: -10, cloakTailY: 2, swordAngle: 2.8, handDx: 0, handDy: 2 },
      { mode: 'roll', cx: 24, cy: 38 },
      { hipX: 26, hipY: 38, lean: 4, frontKneeX: 4, frontKneeY: 3, frontFootX: 6, frontFootY: 7, backKneeX: -4, backKneeY: 4, backFootX: -7, backFootY: 7, cloakTailX: -12, cloakTailY: 0, scarfDx: -4, scarfDy1: -1, scarfDy2: -1, swordAngle: 2.75, handDx: 2, handDy: 1, trail: 'slide' },
      { hipX: 24, hipY: 36, lean: 1, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 9, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 9, cloakTailX: -8, cloakTailY: 2, swordAngle: 0.65 },
    ],
    // Row 7: attack_windup (2f)
    [
      { hipX: 20, hipY: 35, lean: -1, frontKneeX: 3, frontKneeY: 5, frontFootX: 4, frontFootY: 10, backKneeX: -3, backKneeY: 5, backFootX: -5, backFootY: 10, cloakTailX: -8, cloakTailY: 1, swordAngle: -1.65, swordLen: 15, handDx: 1, handDy: -3, eyeCol: PAL.torchCore, eyeGlow: PAL.torchMid, hotRim: true },
      { hipX: 19, hipY: 36, lean: -3, frontKneeX: 3, frontKneeY: 4, frontFootX: 4, frontFootY: 9, backKneeX: -4, backKneeY: 5, backFootX: -6, backFootY: 9, cloakTailX: -9, cloakTailY: 1, scarfDx: -2, scarfDy1: -1, scarfDy2: 0, swordAngle: -2.42, swordLen: 15, handDx: -2, handDy: -4, eyeCol: PAL.torchCore, eyeGlow: PAL.torchMid, hotRim: true },
    ],
    // Row 8: attack_strike (2f)
    [
      { hipX: 26, hipY: 35, lean: 5, frontKneeX: 4, frontKneeY: 5, frontFootX: 6, frontFootY: 10, backKneeX: -4, backKneeY: 5, backFootX: -7, backFootY: 10, cloakTailX: -13, cloakTailY: -1, scarfDx: -5, scarfDy1: -2, scarfDy2: -1, swordAngle: 0.08, swordLen: 17, handDx: 6, handDy: 0, eyeCol: PAL.torchCore, eyeGlow: PAL.torchMid, slash: 'strike0', hotRim: true },
      { hipX: 26, hipY: 36, lean: 4, frontKneeX: 4, frontKneeY: 4, frontFootX: 6, frontFootY: 9, backKneeX: -4, backKneeY: 5, backFootX: -6, backFootY: 9, cloakTailX: -11, cloakTailY: 1, scarfDx: -4, scarfDy1: 0, scarfDy2: 2, swordAngle: 0.72, swordLen: 16, handDx: 5, handDy: 2, eyeCol: PAL.torchMid, eyeGlow: PAL.torchEmber, slash: 'strike1', hotRim: true },
    ],
    // Row 9: attack_recovery (2f)
    [
      { hipX: 25, hipY: 36, lean: 2, frontKneeX: 3, frontKneeY: 4, frontFootX: 5, frontFootY: 9, backKneeX: -3, backKneeY: 5, backFootX: -5, backFootY: 9, cloakTailX: -9, cloakTailY: 2, swordAngle: 0.95, swordLen: 15, handDx: 4, handDy: 2, eyeCol: PAL.jadeBright, eyeGlow: PAL.jadeDeep },
      { hipX: 23, hipY: 35, lean: 1, frontKneeX: 3, frontKneeY: 5, frontFootX: 4, frontFootY: 10, backKneeX: -2, backKneeY: 5, backFootX: -4, backFootY: 10, cloakTailX: -7, cloakTailY: 2, swordAngle: 0.52, swordLen: 14, handDx: 3, handDy: 1 },
    ],
    // Row 10: hurt (2f, 12 FPS)
    [
      { hipX: 19, hipY: 35, lean: -3, headDy: -1, cloakTailX: -6, cloakTailY: 2, swordAngle: 0.95, handDx: 1, handDy: 1, hurt: true },
      { hipX: 20, hipY: 36, lean: -1, cloakTailX: -7, cloakTailY: 2, swordAngle: 0.72, handDx: 2, handDy: 1 },
    ],
    // Row 11: death (6f, 10 FPS)
    [
      { deathStage: 0 },
      { deathStage: 1 },
      { deathStage: 2 },
      { deathStage: 3 },
      { deathStage: 4 },
      { deathStage: 5 },
    ],
  ];

  const artPassSheet = new PixelCanvas(288, 576); // 6 cols x 12 rows
  for (let r = 0; r < animRows.length; r++) {
    for (let col = 0; col < animRows[r].length; col++) {
      artPassSheet.blit(drawPlayerArtPassCell(animRows[r][col]), col * 48, r * 48);
    }
  }

  writeSheetWithJson('player_sheet_artpass', artPassSheet, [48, 48], [24, 46], {
    idle:              { row: 0,  col_start: 0, frames: 4, fps: 7,  loop: true },
    run:               { row: 1,  col_start: 0, frames: 6, fps: 12, loop: true },
    jump_anticipation: { row: 2,  col_start: 0, frames: 2, fps: 18, loop: false },
    jump_up:           { row: 3,  col_start: 0, frames: 2, fps: 10, loop: false },
    fall:              { row: 4,  col_start: 0, frames: 2, fps: 10, loop: true },
    land:              { row: 5,  col_start: 0, frames: 2, fps: 16, loop: false },
    dodge:             { row: 6,  col_start: 0, frames: 4, fps: 16, loop: false },
    attack_windup:     { row: 7,  col_start: 0, frames: 2, fps: 14, loop: false },
    attack_strike:     { row: 8,  col_start: 0, frames: 2, fps: 18, loop: false },
    attack_recovery:   { row: 9,  col_start: 0, frames: 2, fps: 12, loop: false },
    hurt:              { row: 10, col_start: 0, frames: 2, fps: 12, loop: false },
    death:             { row: 11, col_start: 0, frames: 6, fps: 10, loop: false },
  });

  // Backward-compatible 6x6 sheet (player_sheet.png + player_sheet.json)
  // Keeps existing GĐ0-GĐ2 row indices intact while upgrading all pixel art!
  const compatSheet = new PixelCanvas(288, 288);
  const compatMap = [
    [animRows[0][0], animRows[0][1], animRows[0][2], animRows[0][3]], // idle
    animRows[1],                                                       // run 6f
    animRows[3],                                                       // jump 2f
    animRows[4],                                                       // fall 2f
    animRows[6],                                                       // dodge 4f
    [animRows[7][1], animRows[8][0], animRows[8][1], animRows[9][1]], // attack 4f (windup->strike->down->recover)
  ];
  for (let r = 0; r < compatMap.length; r++) {
    for (let col = 0; col < compatMap[r].length; col++) {
      compatSheet.blit(drawPlayerArtPassCell(compatMap[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('player_sheet', compatSheet, [48, 48], [24, 46], {
    idle:   { row: 0, col_start: 0, frames: 4, fps: 8,  loop: true },
    run:    { row: 1, col_start: 0, frames: 6, fps: 12, loop: true },
    jump:   { row: 2, col_start: 0, frames: 2, fps: 10, loop: false },
    fall:   { row: 3, col_start: 0, frames: 2, fps: 10, loop: true },
    dodge:  { row: 4, col_start: 0, frames: 4, fps: 16, loop: false },
    attack: { row: 5, col_start: 0, frames: 4, fps: 0,  loop: false },
  });

  // Before/After QA comparison sheet (player_artpass_compare.png, 2x zoomed side-by-side)
  try {
    if (fs.existsSync(backupPath)) {
      const oldSheet = decodePNG(fs.readFileSync(backupPath));
      // 6 rows x 6 cols: left block = GĐ0 (288x288 at 1x -> 576x576 at 2x), gap 16px, right block = ArtPass compat
      const cmp = new PixelCanvas(288 * 2 * 2 + 16, 288 * 2);
      cmp.fillRect(0, 0, cmp.width, cmp.height, PAL.b1Abyss);
      cmp.fillRect(288 * 2 + 7, 0, 2, cmp.height, PAL.torchMid);
      cmp.blitScaled(oldSheet, 0, 0, 288, 288, 0, 0, 2);
      cmp.blitScaled(compatSheet, 0, 0, 288, 288, 288 * 2 + 16, 0, 2);
      cmp.writePNG(path.join(OUT_DIR, 'player_artpass_compare.png'));
    }
  } catch (err) {
    console.warn(`[Warning] Could not generate player_artpass_compare.png: ${err.message}`);
  }
}

// ---------------------------------------------------------------------------
// 5. Art Pass — GĐ1 Enemies (Colored Outline, 3-4 Value Clusters, Smooth Rows)
// ---------------------------------------------------------------------------
function drawShackledHuskArtCell(pose) {
  const c = new PixelCanvas(48, 48);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    const drop = d * 4;
    if (d < 2) {
      c.fillEllipse(21, 36 + drop, 5, 4, PAL.boneDark);
      c.fillEllipse(22, 34 + drop, 4, 3, PAL.boneMid);
      c.drawLine(14, 43, 28, 42, PAL.ironMid, 2);
      c.fillEllipse(13, 43, 2.5, 2.5, PAL.ironDark);
      c.applyOutline(PAL.b1Outline);
    } else {
      c.fillEllipse(22, 43, 8, 3, PAL.ashDark);
      c.fillEllipse(20, 42, 3.5, 3, PAL.boneLit);
      c.setPx(22, 42, PAL.b1Abyss);
      c.drawLine(13, 44, 30, 44, PAL.ironMid, 1);
      c.applyOutline(PAL.b1Outline);
      if (d === 2) c.setPx(24, 41, PAL.bloodMid);
    }
    return c;
  }

  const hipX = pose.hipX ?? 22;
  const hipY = pose.hipY ?? 35;
  const hunch = pose.hunch ?? 2;
  const groundY = 45;

  // Back leg (darker slate)
  const bFootX = hipX + (pose.bFootX ?? -3);
  const bFootY = Math.min(groundY, hipY + (pose.bFootY ?? 10));
  c.drawLine(hipX - 1, hipY, bFootX, bFootY, PAL.b1Dark, 2);

  // Dragging iron shackle ball & chain behind
  const chainEndX = hipX - 11 + (pose.chainDx ?? 0);
  const chainEndY = groundY - 1;
  c.drawLine(hipX - 3, hipY + 3, chainEndX, chainEndY, PAL.ironMid, 1);
  c.fillEllipse(chainEndX, chainEndY - 1, 2.8, 2.8, PAL.ironDark);
  c.setPx(chainEndX - 1, chainEndY - 2, PAL.steelEdge);

  // Front leg (lit cluster)
  const fFootX = hipX + (pose.fFootX ?? 3);
  const fFootY = Math.min(groundY, hipY + (pose.fFootY ?? 10));
  c.drawLine(hipX + 1, hipY, fFootX, fFootY, PAL.boneDark, 2);
  c.fillRect(fFootX - 1, fFootY - 1, 3, 2, PAL.ironMid);
  c.setPx(fFootX + 1, fFootY - 1, PAL.steelEdge);

  // Hunched prisoner torso (3-step cluster shading + rib detail)
  const neckX = hipX + hunch;
  const neckY = hipY - 9 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 9; row++) {
    const t = row / 9;
    const tx = Math.round(hipX + hunch * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 4 ? 3 : 4;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.boneDark);
    c.fillRect(tx - hw + 2, ty, hw, 1, PAL.boneMid);
    c.setPx(tx + hw, ty, PAL.b1Rim);
  }
  // Ragged bloodied prison sash & iron collar
  c.fillRect(hipX - 3, hipY - 2, 7, 3, PAL.bloodDeep);
  c.fillRect(neckX - 3, neckY + 1, 7, 2, PAL.ironMid);
  c.setPx(neckX + 2, neckY + 1, PAL.rust);

  // Gaunt skull head with brow rim
  const headX = neckX + 2;
  const headY = neckY - 3 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 3.8, 3.8, PAL.boneMid);
  c.fillRect(headX, headY - 3, 3, 2, PAL.boneLit);
  c.fillRect(headX + 1, headY + 1, 3, 2, PAL.b1Void);

  // Shackled striking arm + heavy iron wrist cuff & swinging chain
  const armX = neckX + (pose.armDx ?? 5);
  const armY = neckY + 2 + (pose.armDy ?? 2);
  c.drawLine(neckX + 1, neckY + 2, armX, armY, PAL.boneMid, 2);
  c.fillRect(armX - 1, armY - 1, 3, 3, PAL.ironLit);
  c.setPx(armX, armY - 1, PAL.steelEdge);
  c.drawLine(armX, armY + 2, armX + (pose.chainSwing ?? -1), armY + 7, PAL.rust, 1);
  c.setPx(armX + (pose.chainSwing ?? -1), armY + 7, PAL.steelEdge);

  c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

  // Glowing threat eye + windup telegraph rim
  c.setPx(headX + 2, headY - 1, pose.eyeCol ?? PAL.bloodMid);
  c.setPx(headX + 3, headY - 1, pose.eyeBright ?? PAL.bloodBright);
  if (pose.telegraph) {
    c.setPx(armX, armY - 2, PAL.torchCore);
    c.setPx(armX - 1, armY - 1, PAL.bloodBright);
  }
  if (pose.swipe) {
    c.drawLine(armX + 2, armY - 5, armX + 10, armY + 3, PAL.bloodBright, 2);
    c.drawLine(armX + 4, armY - 6, armX + 12, armY + 1, PAL.steelPeak, 1);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateShackledHuskArtPass() {
  const rows = [
    // r0: idle (4f)
    [
      { hipX: 22, hipY: 35, torsoDy: 0 },
      { hipX: 22, hipY: 35, torsoDy: 1, headDy: 1, armDy: 3 },
      { hipX: 22, hipY: 35, torsoDy: 1, headDy: 1, armDy: 3 },
      { hipX: 22, hipY: 35, torsoDy: 0, armDy: 2 },
    ],
    // r1: move (4f compat)
    [
      { hipX: 23, hipY: 34, hunch: 3, fFootX: 5, bFootX: -5, armDx: 6, armDy: 1, chainDx: -2 },
      { hipX: 23, hipY: 35, hunch: 4, fFootX: 1, bFootX: -2, armDx: 7, armDy: 2, chainDx: 0 },
      { hipX: 23, hipY: 34, hunch: 3, fFootX: -4, bFootX: 5, armDx: 5, armDy: 2, chainDx: -1 },
      { hipX: 23, hipY: 35, hunch: 3, fFootX: 2, bFootX: -3, armDx: 6, armDy: 3, chainDx: -3 },
    ],
    // r2: attack (4f compat: windup -> swipe -> follow -> recover)
    [
      { hipX: 19, hipY: 35, hunch: -1, armDx: -3, armDy: -5, chainSwing: -3, eyeCol: PAL.bloodBright, eyeBright: PAL.torchCore, telegraph: true },
      { hipX: 26, hipY: 35, hunch: 5, fFootX: 6, bFootX: -5, armDx: 10, armDy: 0, chainSwing: 3, swipe: true, eyeCol: PAL.torchCore, eyeBright: PAL.steelPeak },
      { hipX: 26, hipY: 36, hunch: 4, fFootX: 5, bFootX: -4, armDx: 8, armDy: 4, chainSwing: 2 },
      { hipX: 23, hipY: 35, hunch: 2, armDx: 5, armDy: 2 },
    ],
    // r3: hurt (2f)
    [
      { hipX: 20, hipY: 35, hunch: -2, headDy: -1, armDx: 2, armDy: -2, hurt: true },
      { hipX: 19, hipY: 36, hunch: -1, armDx: 3, armDy: 2 },
    ],
    // r4: run_smooth (6f)
    [
      { hipX: 23, hipY: 34, hunch: 3, fFootX: 6, bFootX: -6, armDx: 6, armDy: 1, chainDx: -2 },
      { hipX: 23, hipY: 33, hunch: 4, fFootX: 2, bFootX: -3, armDx: 7, armDy: 1, chainDx: -1 },
      { hipX: 23, hipY: 34, hunch: 3, fFootX: -3, bFootX: 4, armDx: 5, armDy: 2, chainDx: 0 },
      { hipX: 23, hipY: 34, hunch: 3, fFootX: -6, bFootX: 6, armDx: 4, armDy: 2, chainDx: -1 },
      { hipX: 23, hipY: 33, hunch: 4, fFootX: -2, bFootX: 2, armDx: 6, armDy: 3, chainDx: -2 },
      { hipX: 23, hipY: 34, hunch: 3, fFootX: 3, bFootX: -4, armDx: 6, armDy: 2, chainDx: -3 },
    ],
    // r5: attack_windup (2f)
    [
      { hipX: 20, hipY: 35, hunch: 0, armDx: -1, armDy: -3, chainSwing: -2, eyeCol: PAL.bloodBright, eyeBright: PAL.torchCore, telegraph: true },
      { hipX: 18, hipY: 36, hunch: -2, armDx: -4, armDy: -6, chainSwing: -4, eyeCol: PAL.torchCore, eyeBright: PAL.steelPeak, telegraph: true },
    ],
    // r6: attack_strike (2f)
    [
      { hipX: 26, hipY: 35, hunch: 5, fFootX: 6, bFootX: -5, armDx: 10, armDy: 0, chainSwing: 3, swipe: true, eyeCol: PAL.torchCore, eyeBright: PAL.steelPeak },
      { hipX: 26, hipY: 36, hunch: 4, fFootX: 6, bFootX: -5, armDx: 9, armDy: 3, chainSwing: 2 },
    ],
    // r7: attack_recovery (2f)
    [
      { hipX: 25, hipY: 36, hunch: 3, armDx: 7, armDy: 4 },
      { hipX: 23, hipY: 35, hunch: 2, armDx: 5, armDy: 2 },
    ],
    // r8: death (4f)
    [
      { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 },
    ],
  ];

  const sheet = new PixelCanvas(288, 432); // 6x9 of 48x48
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawShackledHuskArtCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('enemy_shackled_husk', sheet, [48, 48], [24, 46], {
    idle:            { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:            { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    attack:          { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    hurt:            { row: 3, col_start: 0, frames: 2, fps: 8,  loop: false },
    run:             { row: 4, col_start: 0, frames: 6, fps: 10, loop: true },
    attack_windup:   { row: 5, col_start: 0, frames: 2, fps: 12, loop: false },
    attack_strike:   { row: 6, col_start: 0, frames: 2, fps: 16, loop: false },
    attack_recovery: { row: 7, col_start: 0, frames: 2, fps: 10, loop: false },
    death:           { row: 8, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawNightbloodBatArtCell(pose) {
  const c = new PixelCanvas(32, 32);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    const cy = 14 + d * 4;
    c.fillEllipse(16, cy, 4 - d * 0.5, 4 - d * 0.5, PAL.cloakDark);
    c.drawLine(10, cy - 2, 14, cy, PAL.bloodDeep, 1);
    c.drawLine(22, cy - 2, 18, cy, PAL.bloodDeep, 1);
    c.applyOutline(PAL.b1Outline);
    for (let k = 0; k < 4; k++) {
      c.setPx(12 + k * 3, cy - d * 2, k % 2 === 0 ? PAL.bloodBright : PAL.ashLit);
    }
    return c;
  }

  const cx = pose.cx ?? 16;
  const cy = pose.cy ?? 16;
  const wingY = pose.wingY ?? 0;
  const wingSpread = pose.wingSpread ?? 12;

  if (pose.tucked) {
    c.drawLine(cx - 2, cy - 2, cx - 9, cy - 6, PAL.ironLit, 2);
    c.drawLine(cx - 3, cy, cx - 7, cy - 3, PAL.bloodMid, 2);
    c.drawLine(cx + 2, cy - 2, cx + 9, cy - 6, PAL.ironLit, 2);
    c.drawLine(cx + 3, cy, cx + 7, cy - 3, PAL.bloodMid, 2);
  } else {
    // Wing bone rim + blood membrane gradient
    c.drawLine(cx - 2, cy - 1, cx - wingSpread, cy + wingY - 4, PAL.cloakRim, 2);
    c.drawLine(cx - 3, cy + 1, cx - wingSpread + 2, cy + wingY + 2, PAL.bloodDeep, 3);
    c.drawLine(cx - 3, cy, cx - wingSpread + 1, cy + wingY - 1, PAL.bloodMid, 2);
    c.drawLine(cx + 2, cy - 1, cx + wingSpread, cy + wingY - 4, PAL.cloakRim, 2);
    c.drawLine(cx + 3, cy + 1, cx + wingSpread - 2, cy + wingY + 2, PAL.bloodDeep, 3);
    c.drawLine(cx + 3, cy, cx + wingSpread - 1, cy + wingY - 1, PAL.bloodMid, 2);
  }

  c.fillEllipse(cx, cy, 4.2, 5, PAL.cloakDark);
  c.fillEllipse(cx + 1, cy - 1, 2.8, 3.2, PAL.cloakMid);
  c.drawLine(cx - 2, cy - 4, cx - 3, cy - 8, PAL.cloakLit, 1);
  c.drawLine(cx + 2, cy - 4, cx + 3, cy - 8, PAL.cloakLit, 1);
  c.setPx(cx - 1, cy + 3, PAL.boneLit);
  c.setPx(cx + 2, cy + 3, PAL.boneLit);

  c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

  const eye = pose.telegraph ? PAL.torchCore : PAL.bloodBright;
  c.setPx(cx - 1, cy - 1, eye);
  c.setPx(cx + 2, cy - 1, eye);
  if (pose.telegraph) {
    c.setPx(cx - 8, cy - 6, PAL.bloodBright);
    c.setPx(cx + 8, cy - 6, PAL.bloodBright);
    c.setPx(cx, cy - 7, PAL.torchCore);
  }
  if (pose.diveStreak) {
    c.drawLine(cx - 11, cy - 6, cx - 4, cy - 2, PAL.bloodBright, 1);
    c.drawLine(cx - 10, cy + 5, cx - 3, cy + 2, PAL.torchMid, 1);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateNightbloodBatArtPass() {
  const rows = [
    [ { cy: 16, wingY: -4, wingSpread: 11 }, { cy: 15, wingY: 0, wingSpread: 12 }, { cy: 16, wingY: 5, wingSpread: 10 }, { cy: 17, wingY: 0, wingSpread: 12 } ],
    [ { cx: 17, cy: 15, wingY: -5, wingSpread: 11 }, { cx: 18, cy: 16, wingY: 2, wingSpread: 12 }, { cx: 17, cy: 17, wingY: 6, wingSpread: 9 }, { cx: 16, cy: 16, wingY: -1, wingSpread: 12 } ],
    [ { cx: 14, cy: 15, tucked: true, telegraph: true }, { cx: 19, cy: 17, tucked: true, diveStreak: true }, { cx: 20, cy: 18, tucked: true, diveStreak: true }, { cx: 16, cy: 15, wingY: -3, wingSpread: 12 } ],
    [ { cx: 14, cy: 16, wingY: 3, wingSpread: 10, hurt: true }, { cx: 15, cy: 17, wingY: 5, wingSpread: 9 } ],
    // r4..r7 Art Pass split
    [ { cx: 15, cy: 16, wingY: -2, wingSpread: 11, telegraph: true }, { cx: 14, cy: 15, tucked: true, telegraph: true } ],
    [ { cx: 19, cy: 17, tucked: true, diveStreak: true }, { cx: 20, cy: 18, tucked: true, diveStreak: true } ],
    [ { cx: 18, cy: 16, wingY: 4, wingSpread: 10 }, { cx: 16, cy: 15, wingY: -3, wingSpread: 12 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(128, 256); // 4x8 of 32x32
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawNightbloodBatArtCell(rows[r][col]), col * 32, r * 32);
    }
  }
  writeSheetWithJson('enemy_nightblood_bat', sheet, [32, 32], [16, 16], {
    idle:            { row: 0, col_start: 0, frames: 4, fps: 8,  loop: true },
    move:            { row: 1, col_start: 0, frames: 4, fps: 12, loop: true },
    attack:          { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    hurt:            { row: 3, col_start: 0, frames: 2, fps: 8,  loop: false },
    attack_windup:   { row: 4, col_start: 0, frames: 2, fps: 12, loop: false },
    attack_strike:   { row: 5, col_start: 0, frames: 2, fps: 14, loop: false },
    attack_recovery: { row: 6, col_start: 0, frames: 2, fps: 10, loop: false },
    death:           { row: 7, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawAshenCultistArtCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(22, 41 + d, 7 - d, 4, PAL.ashDark);
    c.drawLine(14, 44, 33, 42 + d, PAL.woodMid, 1);
    c.applyOutline(PAL.b1Outline);
    for (let k = 0; k < 7; k++) {
      c.setPx(17 + ((k * 3) % 12), 40 - d * 4 - (k % 3) * 3, k % 2 === 0 ? PAL.torchEmber : PAL.ashLit);
    }
    return c;
  }

  const cx = pose.cx ?? 22;
  const baseY = 45;
  const sway = pose.sway ?? 0;

  // Flowing charred robe (3 value clusters)
  for (let row = 0; row <= 19; row++) {
    const t = row / 19;
    const y = baseY - row;
    const hw = Math.round(6 - t * 3);
    const rx = cx + Math.round(sway * (1 - t));
    c.fillRect(rx - hw, y, hw * 2 + 1, 1, PAL.ashDark);
    c.fillRect(rx - hw + 2, y, hw + 1, 1, PAL.ashMid);
    c.setPx(rx + hw, y, PAL.ashLit);
  }
  c.fillRect(cx + 1, 29, 2, 14, PAL.bloodDeep);
  c.fillRect(cx + 2, 30, 1, 11, PAL.bloodMid);

  // Pointed cowl + carved bone mask
  const headX = cx + (pose.headDx ?? 1);
  const headY = 20 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 4.5, 5.5, PAL.ashMid);
  c.drawLine(headX - 1, headY - 4, headX - 6, headY - 9, PAL.ashDark, 2);
  c.setPx(headX - 5, headY - 9, PAL.ashLit);
  c.fillRect(headX + 1, headY - 2, 3, 5, PAL.boneMid);
  c.fillRect(headX + 2, headY - 2, 2, 3, PAL.boneLit);

  // Ember Censer Staff
  const staffX = cx + (pose.staffDx ?? 8);
  const staffTopY = 14 + (pose.staffTopDy ?? 0);
  c.drawLine(staffX, staffTopY, staffX - 2, 44, PAL.woodMid, 1);
  c.fillRect(staffX - 1, staffTopY - 2, 3, 3, PAL.ironLit);

  const handX = cx + (pose.handDx ?? 5);
  const handY = 26 + (pose.handDy ?? 0);
  c.drawLine(cx + 2, 26, handX, handY, PAL.ashLit, 2);

  c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

  c.setPx(headX + 2, headY - 1, PAL.torchMid);
  c.setPx(headX + 3, headY - 1, PAL.torchCore);
  c.setPx(staffX, staffTopY - 3, PAL.torchEmber);
  c.setPx(staffX, staffTopY - 4, PAL.torchCore);

  if (pose.orbSize && pose.orbSize > 0) {
    const ox = pose.orbDx ?? handX + 3;
    const oy = pose.orbDy ?? handY - 2;
    c.fillEllipse(ox, oy, pose.orbSize, pose.orbSize, PAL.torchEmber);
    c.fillEllipse(ox, oy, Math.max(1, pose.orbSize - 1.2), Math.max(1, pose.orbSize - 1.2), PAL.torchCore);
    c.setPx(ox, oy, PAL.steelPeak);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateAshenCultistArtPass() {
  const rows = [
    [ { sway: 0 }, { sway: -1, staffTopDy: -1 }, { sway: 0, headDy: 1 }, { sway: 1, staffTopDy: 1 } ],
    [ { cx: 23, sway: -2, staffDx: 7 }, { cx: 23, sway: -1, headDy: -1, staffDx: 8 }, { cx: 23, sway: -2, staffDx: 9 }, { cx: 23, sway: -1, staffDx: 8 } ],
    [
      { cx: 21, headDx: 0, staffDx: 6, staffTopDy: -3, handDx: 4, handDy: -5, orbSize: 2.0 },
      { cx: 21, headDx: 1, staffDx: 7, staffTopDy: -4, handDx: 6, handDy: -6, orbSize: 3.5 },
      { cx: 24, sway: 2, headDx: 2, staffDx: 9, handDx: 10, handDy: -2, orbSize: 2.6, orbDx: 38, orbDy: 24 },
      { cx: 22, headDx: 1, staffDx: 8, handDx: 5, handDy: 0 },
    ],
    [ { cx: 19, sway: -2, headDx: -1, staffDx: 5, staffTopDy: 2, hurt: true }, { cx: 20, sway: -1, staffDx: 6 } ],
    // r4..r7 Art Pass split
    [ { cx: 21, headDx: 0, staffDx: 6, staffTopDy: -2, handDx: 4, handDy: -4, orbSize: 1.8 }, { cx: 20, headDx: 1, staffDx: 7, staffTopDy: -4, handDx: 6, handDy: -6, orbSize: 3.6 } ],
    [ { cx: 24, sway: 2, headDx: 2, staffDx: 9, handDx: 10, handDy: -2, orbSize: 2.8, orbDx: 38, orbDy: 24 }, { cx: 24, sway: 2, headDx: 2, staffDx: 9, handDx: 9, handDy: -1 } ],
    [ { cx: 23, sway: 1, staffDx: 8, handDx: 7, handDy: 0 }, { cx: 22, headDx: 1, staffDx: 8, handDx: 5, handDy: 0 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(192, 384); // 4x8 of 48x48
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawAshenCultistArtCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('enemy_ashen_cultist', sheet, [48, 48], [24, 46], {
    idle:            { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:            { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    attack:          { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    hurt:            { row: 3, col_start: 0, frames: 2, fps: 8,  loop: false },
    attack_windup:   { row: 4, col_start: 0, frames: 2, fps: 10, loop: false },
    attack_strike:   { row: 5, col_start: 0, frames: 2, fps: 12, loop: false },
    attack_recovery: { row: 6, col_start: 0, frames: 2, fps: 10, loop: false },
    death:           { row: 7, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawGreatCleaverArt(c, hx, hy, angle, len = 24, hotEdge = false) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 4, hy - sin * 4, tx, ty, PAL.woodDark, 2);
  c.drawLine(hx, hy, tx, ty, PAL.ironMid, 2);
  const bx = hx + cos * (len - 7);
  const by = hy + sin * (len - 7);
  for (let s = 0; s <= 8; s++) {
    const sx = bx + cos * s;
    const sy = by + sin * s;
    c.drawLine(sx, sy, sx + px * 7.5, sy + py * 7.5, PAL.ironMid, 2);
    c.setPx(sx + px * 8.5, sy + py * 8.5, hotEdge ? PAL.torchCore : PAL.steelEdge);
    if (s >= 2 && s <= 5) {
      c.setPx(sx + px * 7, sy + py * 7, PAL.bloodMid);
    }
  }
}

function drawFacelessWardenArtCell(pose) {
  const c = new PixelCanvas(64, 64);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    if (d < 3) {
      c.fillEllipse(30, 48 + d * 4, 10 - d, 6, PAL.ironMid);
      c.fillRect(25, 40 + d * 4, 10, 8, PAL.ironDark);
      c.drawLine(34, 56, 48, 59, PAL.steelEdge, 2);
      c.applyOutline(PAL.b1Outline);
    } else {
      c.fillEllipse(32, 58, 14, 4, PAL.ashDark);
      c.fillRect(26, 54, 10, 5, PAL.ironMid);
      c.drawLine(38, 59, 52, 59, PAL.ironDark, 2);
      c.applyOutline(PAL.b1Outline);
      for (let k = 0; k < 6; k++) {
        c.setPx(24 + k * 3, 55 - (d - 2) * 4, k % 2 === 0 ? PAL.bloodBright : PAL.torchEmber);
      }
    }
    return c;
  }

  const hipX = pose.hipX ?? 30;
  const hipY = pose.hipY ?? 45;
  const lean = pose.lean ?? 0;
  const groundY = 61;

  // Crimson executioner cape
  const capeTailX = hipX - 12 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 2, hipY - 14, capeTailX, groundY - 3, PAL.bloodDeep, 5);
  c.drawLine(hipX + lean - 1, hipY - 14, capeTailX + 3, groundY - 4, PAL.bloodMid, 3);

  // Armored legs
  const bFootX = hipX + (pose.bFootX ?? -5);
  const fFootX = hipX + (pose.fFootX ?? 5);
  c.drawLine(hipX - 2, hipY, bFootX, groundY, PAL.ironDark, 4);
  c.drawLine(hipX + 2, hipY, fFootX, groundY, PAL.ironMid, 4);
  c.fillRect(fFootX - 2, groundY - 2, 5, 3, PAL.steelEdge);

  // Hulking chestplate (3-4 value clusters)
  const neckX = hipX + lean;
  const neckY = hipY - 16 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 16; row++) {
    const t = row / 16;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 5 ? 6 : (row < 13 ? 8 : 6);
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ironDark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.ironMid);
    c.setPx(tx + hw, ty, PAL.ironLit);
  }
  c.drawLine(neckX - 5, neckY + 2, hipX + 5, hipY - 3, PAL.steelEdge, 1);

  // Spiked pauldrons
  c.fillEllipse(neckX - 5, neckY + 3, 5, 4, PAL.ironLit);
  c.drawLine(neckX - 7, neckY + 1, neckX - 11, neckY - 3, PAL.steelEdge, 1);
  c.fillEllipse(neckX + 5, neckY + 3, 4.5, 4, PAL.ironLit);

  // Faceless Iron Barred Helm
  const headX = neckX + 1;
  const headY = neckY - 6 + (pose.headDy ?? 0);
  c.fillRect(headX - 5, headY - 7, 10, 12, PAL.ironMid);
  c.fillRect(headX - 4, headY - 9, 8, 3, PAL.ironLit);
  c.fillRect(headX - 3, headY - 8, 6, 2, PAL.steelEdge);
  c.fillRect(headX, headY - 4, 5, 8, PAL.ironDark);

  const handX = neckX + (pose.handDx ?? 5);
  const handY = neckY + 5 + (pose.handDy ?? 0);
  drawGreatCleaverArt(c, handX, handY, pose.axeAngle ?? 0.55, 23, !!pose.frenzy);
  c.fillRect(handX - 2, handY - 2, 4, 4, PAL.steelEdge);

  c.applyOutline(PAL.b1Outline, PAL.b1SelRim);

  const slitCol = pose.frenzy ? PAL.torchCore : PAL.bloodBright;
  c.fillRect(headX + 1, headY - 3, 1, 5, slitCol);
  c.fillRect(headX + 3, headY - 3, 1, 5, slitCol);

  if (pose.cleaveArc) {
    const ox = handX + 2;
    const oy = handY - 4;
    for (let a = -1.3; a <= 0.6; a += 0.05) {
      const r1 = 25;
      const r2 = 17;
      const col = a > -0.2 ? PAL.steelPeak : PAL.bloodBright;
      c.drawLine(ox + Math.cos(a) * r2, oy + Math.sin(a) * r2, ox + Math.cos(a) * r1, oy + Math.sin(a) * r1, col, 2);
      c.setPx(ox + Math.cos(a) * (r1 + 1), oy + Math.sin(a) * (r1 + 1), PAL.torchMid);
    }
  }
  if (pose.frenzyAura) {
    for (let k = 0; k < 12; k++) {
      const fx = hipX - 14 + Math.round(hash2(k, 1, 91) * 28);
      const fy = groundY - 4 - Math.round(hash2(k, 2, 91) * 44);
      c.fillRect(fx, fy, 2, 3, PAL.torchMid);
      c.setPx(fx, fy - 1, PAL.torchCore);
    }
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateFacelessWardenArtPass() {
  const rows = [
    [ { hipX: 30, hipY: 45, axeAngle: 0.55 }, { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, handDy: 1, axeAngle: 0.58 }, { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, handDy: 1, axeAngle: 0.58 }, { hipX: 30, hipY: 45, axeAngle: 0.55 } ],
    [ { hipX: 31, hipY: 44, lean: 2, fFootX: 7, bFootX: -6, capeDx: -3, axeAngle: 0.72 }, { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -2, capeDx: -4, axeAngle: 0.78 }, { hipX: 31, hipY: 44, lean: 2, fFootX: -5, bFootX: 6, capeDx: -3, axeAngle: 0.70 }, { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -3, capeDx: -2, axeAngle: 0.75 } ],
    [
      { hipX: 27, hipY: 45, lean: -2, handDx: -2, handDy: -8, axeAngle: -2.2, frenzy: true },
      { hipX: 26, hipY: 46, lean: -4, handDx: -4, handDy: -10, axeAngle: -2.6, frenzy: true },
      { hipX: 34, hipY: 45, lean: 5, fFootX: 8, bFootX: -7, handDx: 8, handDy: 2, axeAngle: 0.35, cleaveArc: true, frenzy: true },
      { hipX: 34, hipY: 47, lean: 4, fFootX: 8, bFootX: -6, handDx: 9, handDy: 6, axeAngle: 0.95 },
      { hipX: 32, hipY: 46, lean: 2, handDx: 7, handDy: 4, axeAngle: 0.85 },
      { hipX: 30, hipY: 45, lean: 1, handDx: 5, handDy: 1, axeAngle: 0.62 },
    ],
    [
      { hipX: 26, hipY: 48, lean: 4, handDx: 2, handDy: 3, axeAngle: 2.5, frenzy: true },
      { hipX: 35, hipY: 46, lean: 7, fFootX: 8, bFootX: -8, capeDx: -8, handDx: 7, handDy: 1, axeAngle: 2.8, frenzy: true },
      { hipX: 36, hipY: 45, lean: 7, fFootX: -6, bFootX: 7, capeDx: -9, handDx: 8, handDy: 0, axeAngle: 2.75, frenzy: true },
      { hipX: 31, hipY: 46, lean: 2, handDx: 5, handDy: 2, axeAngle: 0.9 },
    ],
    [
      { hipX: 27, hipY: 45, lean: -2, hurt: true },
      { hipX: 28, hipY: 46, lean: -1 },
      { hipX: 30, hipY: 45, lean: -2, headDy: -2, handDx: -3, handDy: -6, axeAngle: -2.1, frenzy: true, frenzyAura: true },
      { hipX: 30, hipY: 44, lean: -1, headDy: -2, handDx: 7, handDy: -4, axeAngle: -1.4, frenzy: true, frenzyAura: true },
    ],
    // r5: frenzy_roar_full (4f), r6: death (6f)
    [
      { hipX: 30, hipY: 46, lean: 1, handDx: 6, handDy: 3, axeAngle: 0.8, frenzy: true },
      { hipX: 30, hipY: 45, lean: -2, headDy: -2, handDx: -3, handDy: -6, axeAngle: -2.1, frenzy: true, frenzyAura: true },
      { hipX: 30, hipY: 44, lean: -1, headDy: -2, handDx: 7, handDy: -4, axeAngle: -1.4, frenzy: true, frenzyAura: true },
      { hipX: 30, hipY: 45, lean: 0, handDx: 5, handDy: 1, axeAngle: 0.6, frenzy: true },
    ],
    [
      { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 }, { deathStage: 4 }, { deathStage: 5 },
    ],
  ];

  const sheet = new PixelCanvas(384, 448); // 6x7 of 64x64
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawFacelessWardenArtCell(rows[r][col]), col * 64, r * 64);
    }
  }
  writeSheetWithJson('enemy_faceless_warden', sheet, [64, 64], [32, 62], {
    idle:        { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:        { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    cleave:      { row: 2, col_start: 0, frames: 6, fps: 12, loop: false },
    charge:      { row: 3, col_start: 0, frames: 4, fps: 12, loop: false },
    hurt:        { row: 4, col_start: 0, frames: 2, fps: 6,  loop: false },
    frenzy_roar: { row: 5, col_start: 0, frames: 4, fps: 8,  loop: true },
    death:       { row: 6, col_start: 0, frames: 6, fps: 10, loop: false },
  });
}

// ---------------------------------------------------------------------------
// 6. Art Pass — GĐ2 Enemies (Biome 2 Palette Outline #120b1a + Crisp Clusters)
// ---------------------------------------------------------------------------
function drawBoneSpearmanArtCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    if (d < 2) {
      c.fillEllipse(22, 34 + d * 4, 5, 4, PAL.boneMid);
      c.drawLine(14, 42, 34, 38 + d * 3, PAL.woodMid, 1);
      c.fillRect(28, 37 + d * 3, 5, 2, PAL.steelEdge);
    } else {
      c.fillEllipse(20, 42, 4, 3.5, PAL.boneLit);
      c.setPx(22, 42, PAL.b2Abyss);
      c.drawLine(12, 44, 35, 43, PAL.woodDark, 1);
      c.fillRect(32, 42, 4, 2, PAL.ironMid);
      c.fillRect(24, 43, 6, 2, PAL.boneDark);
    }
    c.applyOutline(PAL.b2Outline, PAL.b2SelRim);
    return c;
  }

  const hipX = pose.hipX ?? 20;
  const hipY = pose.hipY ?? 34;
  const lean = pose.lean ?? 0;
  const groundY = 45;

  c.drawLine(hipX - 1, hipY, hipX + (pose.bFootX ?? -3), Math.min(groundY, hipY + 11), PAL.boneDark, 1);
  const fFootX = hipX + (pose.fFootX ?? 3);
  c.drawLine(hipX + 1, hipY, fFootX, Math.min(groundY, hipY + 11), PAL.boneMid, 1);
  c.fillRect(fFootX - 1, groundY - 1, 3, 1, PAL.boneLit);

  c.fillRect(hipX - 3, hipY - 2, 7, 4, PAL.b2Mid);
  c.fillRect(hipX - 2, hipY, 4, 4, PAL.b2Rim);

  const neckX = hipX + lean;
  const neckY = hipY - 10 + (pose.torsoDy ?? 0);
  c.drawLine(hipX, hipY - 1, neckX, neckY, PAL.boneMid, 2);
  for (let ry = neckY + 2; ry <= hipY - 4; ry += 2) {
    c.fillRect(neckX - 3, ry, 7, 1, PAL.boneLit);
  }
  c.fillRect(neckX - 4, neckY, 5, 4, PAL.ironLit);
  c.setPx(neckX - 3, neckY, PAL.rust);

  const headX = neckX + 1;
  const headY = neckY - 4 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 3.6, 4.0, PAL.boneLit);
  c.fillRect(headX, headY + 1, 3, 2, PAL.boneMid);

  const handX = neckX + (pose.handDx ?? 3);
  const handY = neckY + 4 + (pose.handDy ?? 0);
  const ang = pose.spearAngle ?? 0.08;
  const sx0 = handX - Math.cos(ang) * 10;
  const sy0 = handY - Math.sin(ang) * 10;
  const sx1 = handX + Math.cos(ang) * 17;
  const sy1 = handY + Math.sin(ang) * 17;
  c.drawLine(sx0, sy0, sx1, sy1, PAL.woodMid, 1);
  const tipX = sx1 + Math.cos(ang) * 5;
  const tipY = sy1 + Math.sin(ang) * 5;
  c.drawLine(sx1, sy1, tipX, tipY, PAL.steelEdge, 2);
  c.setPx(tipX, tipY, PAL.steelPeak);

  c.applyOutline(PAL.b2Outline, PAL.b2SelRim);

  c.setPx(headX + 2, headY - 1, pose.telegraph ? PAL.bloodBright : PAL.jadeBright);
  if (pose.telegraph) {
    c.setPx(tipX, tipY, PAL.bloodBright);
    c.setPx(tipX + 1, tipY, PAL.torchCore);
  }
  if (pose.thrustTrail) {
    c.drawLine(sx1 - 2, sy1, tipX + 4, tipY, PAL.steelPeak, 1);
    c.drawLine(sx1, sy1 - 1, tipX + 2, tipY - 1, PAL.bloodBright, 1);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateBoneSpearmanArtPass() {
  const rows = [
    [ { hipX: 20, hipY: 34, spearAngle: 0.08 }, { hipX: 20, hipY: 34, torsoDy: 1, headDy: 1, handDy: 1, spearAngle: 0.12 }, { hipX: 20, hipY: 34, torsoDy: 1, headDy: 1, handDy: 1, spearAngle: 0.12 }, { hipX: 20, hipY: 34, spearAngle: 0.08 } ],
    [ { hipX: 21, hipY: 33, lean: 2, fFootX: 5, bFootX: -5, spearAngle: 0.16 }, { hipX: 21, hipY: 34, lean: 2, fFootX: 1, bFootX: -2, spearAngle: 0.18 }, { hipX: 21, hipY: 33, lean: 2, fFootX: -4, bFootX: 5, spearAngle: 0.14 }, { hipX: 21, hipY: 34, lean: 2, fFootX: 2, bFootX: -3, spearAngle: 0.17 } ],
    [
      { hipX: 17, hipY: 35, lean: -2, handDx: -3, handDy: 1, spearAngle: -0.08, telegraph: true },
      { hipX: 25, hipY: 34, lean: 5, fFootX: 6, bFootX: -6, handDx: 8, handDy: 0, spearAngle: 0.0, thrustTrail: true },
      { hipX: 25, hipY: 35, lean: 4, fFootX: 5, bFootX: -5, handDx: 7, handDy: 1, spearAngle: 0.04 },
      { hipX: 20, hipY: 34, lean: 0, handDx: 3, handDy: 0, spearAngle: 0.10 },
    ],
    [ { hipX: 18, hipY: 34, lean: -3, handDx: 1, spearAngle: -0.25, hurt: true }, { hipX: 19, hipY: 35, lean: -1, handDx: 2 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(192, 240);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBoneSpearmanArtCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('bone_spearman_sheet', sheet, [48, 48], [24, 46], {
    idle:   { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:   { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    attack: { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    hurt:   { row: 3, col_start: 0, frames: 2, fps: 8,  loop: false },
    death:  { row: 4, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawLanternWraithArtCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    for (let k = 0; k < 10 - d * 2; k++) {
      const wx = 18 + Math.round(hash2(k, d, 612) * 14);
      const wy = 16 + d * 4 + Math.round(hash2(k, d + 5, 612) * 16);
      c.fillRect(wx, wy, 2, 2, k % 2 === 0 ? PAL.jadeDeep : PAL.b2Rim);
    }
    c.fillRect(28, 28 + d * 4, 4, 5, PAL.ironMid);
    c.setPx(29, 30 + d * 4, d < 2 ? PAL.jadeBright : PAL.ashDark);
    c.applyOutline(PAL.b2Outline);
    return c;
  }
  const cx = pose.cx ?? 22;
  const cy = pose.cy ?? 22;
  const sway = pose.sway ?? 0;

  for (let row = 0; row <= 18; row++) {
    const t = row / 18;
    const y = cy - 4 + row;
    const hw = Math.round(4 + Math.sin(t * Math.PI * 0.85) * 3 - (row > 14 ? (row - 14) : 0));
    const rx = cx + Math.round(sway * t);
    c.fillRect(rx - hw, y, hw * 2 + 1, 1, PAL.b2Dark);
    c.fillRect(rx - hw + 1, y, hw + 1, 1, PAL.b2Mid);
    if (row > 11) c.setPx(rx - hw, y, PAL.jadeDeep);
    c.setPx(rx + hw, y, PAL.b2Rim);
  }

  c.fillEllipse(cx + 1, cy - 7, 4.5, 5, PAL.b2Lit);
  c.fillRect(cx, cy - 9, 4, 5, PAL.b2Abyss);

  const staffX = cx + (pose.staffDx ?? 10);
  const staffY = cy - 6 + (pose.staffDy ?? 0);
  c.drawLine(cx + 3, cy, staffX - 2, staffY, PAL.ironLit, 1);
  c.drawLine(staffX - 2, staffY, staffX + 2, staffY - 2, PAL.ironLit, 1);
  const lx = staffX + 2;
  const ly = staffY + 3 + (pose.lanternDy ?? 0);
  c.drawLine(staffX + 2, staffY - 2, lx, ly - 3, PAL.ironDark, 1);
  c.fillRect(lx - 3, ly - 3, 6, 7, PAL.ironDark);
  c.fillRect(lx - 2, ly - 2, 4, 5, pose.castBright ? PAL.torchCore : PAL.jadeDeep);
  c.fillRect(lx - 1, ly - 1, 2, 3, pose.castBright ? PAL.steelPeak : PAL.jadeCore);

  c.applyOutline(PAL.b2Outline, PAL.b2SelRim);

  c.setPx(cx + 2, cy - 7, pose.castBright ? PAL.bloodBright : PAL.jadeBright);
  c.setPx(cx + 3, cy - 7, PAL.steelPeak);
  if (pose.castArc) {
    c.setPx(lx + 4, ly - 2, PAL.jadeCore);
    c.setPx(lx + 5, ly + 1, PAL.bloodBright);
  }
  if (pose.phaseAlpha) c.applyAlphaScale(0.45);
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateLanternWraithArtPass() {
  const rows = [
    [ { cy: 22, sway: -1 }, { cy: 21, sway: 0, lanternDy: -1 }, { cy: 22, sway: 1 }, { cy: 23, sway: 0, lanternDy: 1 } ],
    [ { cx: 21, cy: 22, staffDx: 9, staffDy: -2, castBright: true }, { cx: 24, cy: 21, staffDx: 12, staffDy: -3, castBright: true, castArc: true }, { cx: 23, cy: 22, staffDx: 11, staffDy: -1, castBright: true }, { cx: 22, cy: 22, staffDx: 10 } ],
    [ { cx: 20, cy: 22, sway: -3, phaseAlpha: true }, { cx: 25, cy: 22, sway: 3, phaseAlpha: true }, { cx: 19, cy: 22, sway: -2, hurt: true }, { cx: 20, cy: 23, sway: -1 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(192, 192);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawLanternWraithArtCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('lantern_wraith_sheet', sheet, [48, 48], [24, 24], {
    idle:        { row: 0, col_start: 0, frames: 4, fps: 8,  loop: true },
    move:        { row: 0, col_start: 0, frames: 4, fps: 8,  loop: true },
    attack:      { row: 1, col_start: 0, frames: 4, fps: 10, loop: false },
    phase_drift: { row: 2, col_start: 0, frames: 2, fps: 8,  loop: true },
    hurt:        { row: 2, col_start: 2, frames: 2, fps: 8,  loop: false },
    death:       { row: 3, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawBellCursedArtCell(pose) {
  const c = new PixelCanvas(64, 64);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    const y0 = 46 + d * 4;
    c.fillEllipse(28, Math.min(59, y0), 10, 6, PAL.ashDark);
    c.fillEllipse(42, 57, 7, 5, PAL.bronzeMid);
    c.fillRect(38, 56, 8, 5, PAL.bronzeDark);
    c.setPx(42, 55, d < 2 ? PAL.bloodBright : PAL.ashLit);
    c.applyOutline(PAL.b2Outline);
    return c;
  }

  const hipX = pose.hipX ?? 28;
  const hipY = pose.hipY ?? 46;
  const lean = pose.lean ?? 2;
  const groundY = 61;

  c.drawLine(hipX - 2, hipY, hipX + (pose.bFootX ?? -5), groundY, PAL.b2Dark, 4);
  c.drawLine(hipX + 2, hipY, hipX + (pose.fFootX ?? 5), groundY, PAL.ashMid, 4);

  const neckX = hipX + lean;
  const neckY = hipY - 16 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 16; row++) {
    const t = row / 16;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 6 ? 7 : 9;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ashDark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.ashMid);
    c.setPx(tx + hw, ty, PAL.ashLit);
  }
  c.drawLine(neckX - 6, neckY + 3, hipX + 6, hipY - 3, PAL.ironLit, 2);

  const headX = neckX + 3;
  const headY = neckY - 3 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 5, 5, PAL.ashMid);
  c.fillRect(headX + 1, headY - 2, 3, 4, PAL.b2Abyss);

  const bx = neckX + (pose.bellDx ?? 11);
  const by = neckY + 5 + (pose.bellDy ?? 0);
  c.fillEllipse(bx, by - 2, 7, 7, PAL.bronzeMid);
  c.fillRect(bx - 8, by + 1, 16, 5, PAL.bronzeLit);
  c.fillRect(bx - 7, by + 2, 14, 3, PAL.bronzeDark);
  c.drawLine(bx - 1, by - 4, bx + 1, by + 3, pose.slamWave ? PAL.torchCore : PAL.bloodBright, 1);
  c.drawLine(neckX + 2, neckY + 3, bx, by - 6, PAL.ashLit, 2);

  c.applyOutline(PAL.b2Outline, PAL.b2SelRim);
  c.setPx(headX + 2, headY - 1, pose.slamWave ? PAL.torchCore : PAL.bloodBright);
  if (pose.slamWave) {
    for (const r of [12, 18]) {
      c.drawLine(bx - r, groundY - 2, bx - r + 4, groundY - 6, PAL.bloodBright, 1);
      c.drawLine(bx + r, groundY - 2, bx + r - 4, groundY - 6, PAL.torchCore, 1);
    }
    c.fillRect(bx - 10, groundY - 2, 20, 2, PAL.torchMid);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateBellCursedArtPass() {
  const rows = [
    [ { hipX: 28, hipY: 46, bellDx: 11, bellDy: 1 }, { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1, bellDx: 11, bellDy: 2 }, { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1, bellDx: 11, bellDy: 2 }, { hipX: 28, hipY: 46, bellDx: 11, bellDy: 1 } ],
    [ { hipX: 29, hipY: 45, lean: 3, fFootX: 7, bFootX: -6, bellDx: 12, bellDy: 0 }, { hipX: 29, hipY: 46, lean: 3, fFootX: 2, bFootX: -2, bellDx: 12, bellDy: 2 }, { hipX: 29, hipY: 45, lean: 3, fFootX: -5, bFootX: 6, bellDx: 11, bellDy: 0 }, { hipX: 29, hipY: 46, lean: 3, fFootX: 2, bFootX: -3, bellDx: 12, bellDy: 2 } ],
    [
      { hipX: 25, hipY: 45, lean: -2, bellDx: 3, bellDy: -16 },
      { hipX: 32, hipY: 47, lean: 5, fFootX: 7, bFootX: -6, bellDx: 14, bellDy: 10, slamWave: true },
      { hipX: 32, hipY: 48, lean: 4, fFootX: 6, bFootX: -5, bellDx: 14, bellDy: 11, slamWave: true },
      { hipX: 29, hipY: 46, lean: 2, bellDx: 11, bellDy: 3 },
    ],
    [ { hipX: 25, hipY: 46, lean: -2, bellDx: 8, hurt: true }, { hipX: 26, hipY: 47, lean: 0, bellDx: 9 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(256, 320);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBellCursedArtCell(rows[r][col]), col * 64, r * 64);
    }
  }
  writeSheetWithJson('bell_cursed_sheet', sheet, [64, 64], [32, 62], {
    idle:   { row: 0, col_start: 0, frames: 4, fps: 5,  loop: true },
    move:   { row: 1, col_start: 0, frames: 4, fps: 6,  loop: true },
    attack: { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    hurt:   { row: 3, col_start: 0, frames: 2, fps: 6,  loop: false },
    death:  { row: 4, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawInquisitorScytheArt(c, hx, hy, angle, len = 26) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 8, hy - sin * 8, tx, ty, PAL.ironDark, 2);
  c.drawLine(hx, hy, tx, ty, PAL.ironMid, 1);
  for (let s = 0; s <= 12; s++) {
    const u = s / 12;
    const bx = tx + px * s * 1.1 - cos * (u * u * 6);
    const by = ty + py * s * 1.1 - sin * (u * u * 6);
    c.fillRect(bx, by, 2, 2, PAL.ironLit);
    c.setPx(bx + cos * 1.5, by + sin * 1.5, u > 0.4 ? PAL.torchCore : PAL.steelEdge);
  }
}

function drawAshenJudgeArtCell(pose) {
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
    c.applyOutline(PAL.b2Outline);
    return c;
  }

  const hipX = pose.hipX ?? 30;
  const hipY = pose.hipY ?? 45;
  const lean = pose.lean ?? 0;
  const groundY = 61;

  const capeX = hipX - 13 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 2, hipY - 14, capeX, groundY - 2, PAL.b2Mid, 5);
  c.drawLine(hipX + lean, hipY - 14, capeX + 3, groundY - 3, PAL.bloodDeep, 3);

  c.drawLine(hipX - 1, hipY, hipX + (pose.bFootX ?? -4), groundY, PAL.ironDark, 3);
  c.drawLine(hipX + 1, hipY, hipX + (pose.fFootX ?? 4), groundY, PAL.ironLit, 3);

  const neckX = hipX + lean;
  const neckY = hipY - 17 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 17; row++) {
    const t = row / 17;
    const tx = Math.round(hipX + lean * t);
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 5 ? 4 : 6;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.b2Dark);
    c.fillRect(tx - hw + 1, ty, hw + 1, 1, PAL.b2Lit);
    c.setPx(tx + hw, ty, PAL.b2Rim);
  }
  c.fillRect(neckX - 1, neckY + 2, 2, 13, PAL.bloodMid);

  const headX = neckX + 1;
  const headY = neckY - 6 + (pose.headDy ?? 0);
  c.fillRect(headX - 4, headY - 6, 8, 10, PAL.ironLit);
  c.drawLine(headX - 3, headY - 6, headX, headY - 13, PAL.steelEdge, 2);
  c.drawLine(headX + 3, headY - 6, headX, headY - 13, PAL.ironMid, 2);
  c.fillRect(headX, headY - 4, 4, 6, PAL.b2Abyss);

  const handX = neckX + (pose.handDx ?? 6);
  const handY = neckY + 5 + (pose.handDy ?? 0);
  drawInquisitorScytheArt(c, handX, handY, pose.scytheAngle ?? -0.45, 25);

  c.applyOutline(PAL.b2Outline, PAL.b2SelRim);

  c.setPx(headX + 2, headY - 2, PAL.torchCore);
  c.setPx(headX + 3, headY - 2, PAL.bloodBright);

  if (pose.slashArc) {
    const ox = handX + 2;
    const oy = handY - 3;
    for (let a = -1.2; a <= 0.7; a += 0.06) {
      const r1 = 26;
      const r2 = 18;
      const col = a > -0.1 ? PAL.steelPeak : PAL.torchMid;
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
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateAshenJudgeArtPass() {
  const rows = [
    [ { hipX: 30, hipY: 45, scytheAngle: -0.45 }, { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, scytheAngle: -0.42 }, { hipX: 30, hipY: 45, torsoDy: 1, headDy: 1, scytheAngle: -0.42 }, { hipX: 30, hipY: 45, scytheAngle: -0.45 } ],
    [ { hipX: 31, hipY: 44, lean: 3, fFootX: 6, bFootX: -5, capeDx: -3, scytheAngle: -0.25 }, { hipX: 31, hipY: 45, lean: 3, fFootX: 2, bFootX: -2, capeDx: -4, scytheAngle: -0.20 }, { hipX: 31, hipY: 44, lean: 3, fFootX: -4, bFootX: 5, capeDx: -3, scytheAngle: -0.28 }, { hipX: 31, hipY: 45, lean: 3, fFootX: 2, bFootX: -3, capeDx: -2, scytheAngle: -0.22 } ],
    [
      { hipX: 27, hipY: 45, lean: -3, handDx: -2, handDy: -6, scytheAngle: -2.2 },
      { hipX: 34, hipY: 45, lean: 5, fFootX: 7, bFootX: -6, handDx: 8, handDy: 1, scytheAngle: 0.35, slashArc: true },
      { hipX: 32, hipY: 46, lean: -2, handDx: 2, handDy: 5, scytheAngle: 2.3 },
      { hipX: 36, hipY: 44, lean: 6, fFootX: 8, bFootX: -7, handDx: 10, handDy: -2, scytheAngle: -0.45, slashArc: true },
      { hipX: 32, hipY: 45, lean: 2, handDx: 7, handDy: 2, scytheAngle: -0.2 },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: 0, scytheAngle: -0.45 },
    ],
    [
      { hipX: 30, hipY: 45, lean: 2, ashBurst: true, fadeAlpha: 0.75 },
      { hipX: 30, hipY: 45, lean: 3, ashBurst: true, fadeAlpha: 0.25 },
      { hipX: 30, hipY: 44, lean: -2, handDx: 0, handDy: -7, scytheAngle: -2.1, ashBurst: true },
      { hipX: 34, hipY: 45, lean: 6, fFootX: 7, bFootX: -6, handDx: 9, handDy: 1, scytheAngle: 0.4, slashArc: true },
    ],
    [
      { hipX: 30, hipY: 45, lean: -1, handDx: 4, handDy: -10, scytheAngle: -1.57 },
      { hipX: 30, hipY: 44, lean: -2, handDx: 4, handDy: -13, scytheAngle: -1.57, ashBurst: true },
      { hipX: 30, hipY: 44, lean: -1, handDx: 4, handDy: -12, scytheAngle: -1.57, ashBurst: true },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: -2, scytheAngle: -0.6 },
    ],
    [ { hipX: 27, hipY: 45, lean: -3, hurt: true }, { hipX: 28, hipY: 46, lean: -1 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(384, 448);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawAshenJudgeArtCell(rows[r][col]), col * 64, r * 64);
    }
  }
  writeSheetWithJson('ashen_judge_sheet', sheet, [64, 64], [32, 62], {
    idle:         { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:         { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    cleave_combo: { row: 2, col_start: 0, frames: 6, fps: 12, loop: false },
    shadow_step:  { row: 3, col_start: 0, frames: 4, fps: 10, loop: false },
    ash_rain:     { row: 4, col_start: 0, frames: 4, fps: 8,  loop: false },
    hurt:         { row: 5, col_start: 0, frames: 2, fps: 6,  loop: false },
    death:        { row: 6, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function generateMalakorMeta() {
  const meta = {
    image: 'boss_malakor_sheet.png',
    sheet_size: [576, 864],
    frame_size: [96, 96],
    pivot: [48, 92],
    offset: [0, -46],
    animations: {
      idle:   { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
      walk:   { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
      windup: { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
      cleave: { row: 3, col_start: 0, frames: 5, fps: 12, loop: false },
      slam:   { row: 4, col_start: 0, frames: 5, fps: 12, loop: false },
      chain:  { row: 5, col_start: 0, frames: 5, fps: 12, loop: false },
      phase:  { row: 6, col_start: 0, frames: 4, fps: 8,  loop: false },
      hurt:   { row: 7, col_start: 0, frames: 2, fps: 6,  loop: false },
      death:  { row: 8, col_start: 0, frames: 6, fps: 10, loop: false },
    },
  };
  fs.writeFileSync(path.join(OUT_DIR, 'boss_malakor_sheet.json'), JSON.stringify(meta, null, 2) + '\n', 'utf8');
}

// ---------------------------------------------------------------------------
// 7. Biome 3 Tileset & Parallax ("Thánh Điện Lò Ngục" — Obsidian Red-Black)
// ---------------------------------------------------------------------------
function drawInfernalStoneTile(c, ox, oy, opts = {}) {
  const dark = PAL.b3Void;
  const base = opts.bg ? PAL.b3Dark : PAL.b3Mid;
  const lit = opts.bg ? PAL.b3Mid : PAL.b3Lit;
  const rim = opts.bg ? PAL.b3Lit : PAL.b3Rim;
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
        else if (n > 0.87) col = mix(base, lit, 0.40);
        c.setPx(px, py, col);
      }
    }
  }

  if (opts.rune) {
    c.drawLine(ox + 4, oy + 3, ox + 4, oy + 11, PAL.rust, 1);
    c.drawLine(ox + 4, oy + 6, ox + 11, oy + 3, PAL.torchEmber, 1);
    c.setPx(ox + 11, oy + 10, PAL.torchMid);
  }
  if (opts.crack) {
    c.drawLine(ox + 3, oy + 2, ox + 7, oy + 7, PAL.b3Abyss, 1);
    c.drawLine(ox + 7, oy + 7, ox + 6, oy + 13, PAL.b3Abyss, 1);
    c.setPx(ox + 4, oy + 2, rim);
    if (opts.lavaCrack) {
      c.setPx(ox + 7, oy + 7, PAL.torchMid);
      c.setPx(ox + 6, oy + 10, PAL.torchCore);
    }
  }
  if (opts.soot) {
    for (let x = 2; x < 14; x++) {
      if (hash2(ox + x, oy, 703) > 0.45) {
        c.setPx(ox + x, oy + 1, PAL.b3Rim);
        if (hash2(ox + x, oy + 2, 709) > 0.62) c.setPx(ox + x, oy + 2, PAL.torchEmber);
      }
    }
  }
}

function generateInfernalTileset() {
  const ts = new PixelCanvas(128, 64);

  const addFloorCap = (tx, ty, leftCorner, rightCorner, emberAccent) => {
    const ox = tx * 16;
    const oy = ty * 16;
    ts.fillRect(ox, oy, 16, 1, PAL.b3Rim);
    ts.fillRect(ox, oy + 1, 16, 2, PAL.b3Lit);
    ts.fillRect(ox, oy + 3, 16, 1, PAL.b3Void);
    if (!leftCorner && !rightCorner) {
      ts.fillRect(ox + 7, oy, 1, 3, PAL.b3Void);
      ts.setPx(ox + 8, oy, PAL.b3Mist);
    }
    if (leftCorner) {
      ts.fillRect(ox, oy, 1, 16, PAL.b3Rim);
      ts.fillRect(ox + 1, oy + 1, 1, 15, PAL.b3Lit);
    }
    if (rightCorner) {
      ts.fillRect(ox + 15, oy, 1, 16, PAL.b3Void);
      ts.fillRect(ox + 14, oy + 1, 1, 15, PAL.b3Mid);
    }
    if (emberAccent) {
      ts.fillRect(ox + 3, oy, 4, 1, PAL.rust);
      ts.setPx(ox + 5, oy + 1, PAL.torchMid);
      ts.setPx(ox + 11, oy, PAL.torchEmber);
    }
  };

  // Row 0: Col 0..4 Walkable obsidian slabs
  drawInfernalStoneTile(ts, 0, 0, { seed: 601 }); addFloorCap(0, 0, true, false, false);
  drawInfernalStoneTile(ts, 16, 0, { seed: 602 }); addFloorCap(1, 0, false, false, false);
  drawInfernalStoneTile(ts, 32, 0, { alt: true, crack: true, seed: 603 }); addFloorCap(2, 0, false, false, false);
  drawInfernalStoneTile(ts, 48, 0, { seed: 604 }); addFloorCap(3, 0, false, true, false);
  drawInfernalStoneTile(ts, 64, 0, { crack: true, lavaCrack: true, seed: 605 }); addFloorCap(4, 0, false, false, true);

  // Row 0: Col 5..7 One-way forged-iron & ember platforms (y = 0..6)
  for (let i = 0; i < 3; i++) {
    const ox = (5 + i) * 16;
    ts.fillRect(ox, 0, 16, 1, PAL.goldMid);
    ts.fillRect(ox, 1, 16, 2, PAL.rust);
    ts.fillRect(ox, 3, 16, 3, PAL.b3Lit);
    ts.fillRect(ox, 6, 16, 1, PAL.b3Abyss);
    ts.setPx(ox + 4, 2, PAL.torchMid);
    ts.setPx(ox + 11, 2, PAL.torchMid);
    if (i === 0) {
      ts.fillRect(ox, 0, 2, 7, PAL.b3Rim);
      ts.fillRect(ox + 1, 6, 2, 4, PAL.b3Dark);
    }
    if (i === 2) {
      ts.fillRect(ox + 14, 0, 2, 7, PAL.b3Rim);
      ts.fillRect(ox + 13, 6, 2, 4, PAL.b3Dark);
    }
  }

  // Row 1: Solid walls & fills
  drawInfernalStoneTile(ts, 0, 16, { seed: 610 });
  ts.fillRect(0, 16, 1, 16, PAL.b3Rim);
  ts.fillRect(1, 16, 1, 16, PAL.b3Lit);

  drawInfernalStoneTile(ts, 16, 16, { seed: 611 });
  drawInfernalStoneTile(ts, 32, 16, { alt: true, rune: true, seed: 612 });

  drawInfernalStoneTile(ts, 48, 16, { seed: 613 });
  ts.fillRect(63, 16, 1, 16, PAL.b3Void);
  ts.fillRect(62, 16, 1, 16, PAL.b3Dark);

  drawInfernalStoneTile(ts, 64, 16, { crack: true, lavaCrack: true, seed: 614 });

  // (5,1) Ceiling trim
  drawInfernalStoneTile(ts, 80, 16, { seed: 615 });
  ts.fillRect(80, 29, 16, 2, PAL.b3Lit);
  ts.fillRect(80, 31, 16, 1, PAL.b3Abyss);

  // (6,1) Infernal Furnace Grate
  ts.fillRect(96, 16, 16, 16, PAL.b3Abyss);
  ts.fillRect(96, 16, 16, 2, PAL.b3Lit);
  ts.fillRect(96, 30, 16, 2, PAL.b3Mid);
  for (let bx = 2; bx < 16; bx += 4) {
    ts.fillRect(96 + bx, 18, 2, 12, PAL.rust);
    ts.fillRect(96 + bx, 18, 1, 12, PAL.torchMid);
  }

  // (7,1) Deep Obsidian Void
  ts.fillRect(112, 16, 16, 16, PAL.b3Void);
  for (let y = 0; y < 16; y++) {
    for (let x = 0; x < 16; x++) {
      if (hash2(x, y, 620) > 0.85) ts.setPx(112 + x, 16 + y, PAL.b3Dark);
    }
  }

  // Row 2: Background Bricks & Molten Chains
  drawInfernalStoneTile(ts, 0, 32, { bg: true, seed: 630 });
  drawInfernalStoneTile(ts, 16, 32, { bg: true, alt: true, seed: 631 });
  drawInfernalStoneTile(ts, 32, 32, { bg: true, crack: true, seed: 632 });
  drawInfernalStoneTile(ts, 48, 32, { bg: true, rune: true, soot: true, seed: 633 });

  // (4,2) & (5,2) Arch Base L & R
  drawInfernalStoneTile(ts, 64, 32, { bg: true, seed: 634 });
  ts.fillRect(64, 32, 5, 16, PAL.b3Mid);
  ts.fillRect(69, 32, 1, 16, PAL.b3Rim);
  drawInfernalStoneTile(ts, 80, 32, { bg: true, seed: 635 });
  ts.fillRect(91, 32, 5, 16, PAL.b3Mid);
  ts.fillRect(90, 32, 1, 16, PAL.b3Void);

  // (6,2) & (7,2) Heated Chains
  ts.fillRect(96 + 5, 32, 6, 3, PAL.rust);
  ts.fillRect(96 + 6, 33, 4, 2, PAL.torchMid);
  for (let y = 35; y < 48; y += 3) {
    ts.fillRect(96 + 7, y, 2, 2, PAL.rust);
    ts.setPx(96 + 7, y, PAL.torchCore);
  }
  for (let y = 32; y < 48; y += 3) {
    ts.fillRect(112 + 7, y, 2, 2, PAL.rust);
    ts.setPx(112 + 7, y, PAL.torchMid);
  }

  // Row 3: Pillars & Props
  ts.fillRect(1, 48, 14, 4, PAL.b3Lit);
  ts.fillRect(1, 48, 14, 1, PAL.b3Rim);
  ts.fillRect(2, 52, 12, 3, PAL.b3Mid);
  ts.fillRect(3, 55, 10, 9, PAL.b3Mid);
  ts.fillRect(4, 55, 2, 9, PAL.b3Lit);
  ts.fillRect(11, 55, 2, 9, PAL.b3Dark);

  ts.fillRect(16 + 3, 48, 10, 16, PAL.b3Mid);
  ts.fillRect(16 + 4, 48, 2, 16, PAL.b3Lit);
  ts.fillRect(16 + 11, 48, 2, 16, PAL.b3Dark);
  ts.fillRect(16 + 3, 55, 10, 2, PAL.rust);
  ts.setPx(16 + 7, 55, PAL.torchMid);

  ts.fillRect(32 + 3, 48, 10, 9, PAL.b3Mid);
  ts.fillRect(32 + 4, 48, 2, 9, PAL.b3Lit);
  ts.fillRect(32 + 2, 57, 12, 3, PAL.b3Lit);
  ts.fillRect(32 + 1, 60, 14, 4, PAL.b3Mid);
  ts.fillRect(32 + 1, 60, 14, 1, PAL.b3Rim);

  // (3,3) Infernal Wall Sconce
  ts.fillRect(48 + 6, 52, 4, 8, PAL.b3Dark);
  ts.fillRect(48 + 5, 51, 6, 2, PAL.rust);
  ts.setPx(48 + 7, 50, PAL.torchCore);

  // (4,3) Hanging Chain End (molten hook)
  for (let y = 48; y < 56; y += 3) {
    ts.fillRect(64 + 7, y, 2, 2, PAL.rust);
  }
  ts.fillRect(64 + 6, 56, 4, 4, PAL.b3Rim);
  ts.setPx(64 + 7, 58, PAL.torchCore);

  // (5,3) Slag & Ember Rubble
  ts.fillRect(80 + 2, 61, 6, 3, PAL.b3Lit);
  ts.fillRect(80 + 3, 60, 4, 1, PAL.b3Rim);
  ts.setPx(80 + 9, 62, PAL.torchEmber);
  ts.setPx(80 + 10, 62, PAL.torchMid);

  // (6,3) Iron Spike Post
  ts.fillRect(96 + 7, 48, 2, 16, PAL.b3Dark);
  ts.fillRect(96 + 7, 48, 1, 16, PAL.rust);
  ts.fillRect(96 + 4, 54, 8, 2, PAL.b3Rim);

  ts.writePNG(path.join(OUT_DIR, 'infernal_tileset.png'));
}

function generateBiome3ParallaxFar() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  const skyTop = PAL.b3Abyss;      // #0c0608
  const skyBot = hex('#240e14');
  const sunX = 240;
  const sunY = 64;

  for (let y = 0; y < h; y++) {
    const ty = y / h;
    for (let x = 0; x < w; x++) {
      const d = (bayerThreshold(x, y) - 0.5) * 0.08;
      let col = mix(skyTop, skyBot, ty + d);

      // Crimson Solar Eclipse above the Infernal Sanctum
      const dx = x - sunX;
      const dy = y - sunY;
      const dist = Math.sqrt(dx * dx + dy * dy);
      if (dist < 18) {
        col = PAL.b3Abyss; // dark eclipse core
      } else if (dist < 22) {
        col = mix(PAL.torchEmber, PAL.torchCore, (22 - dist) / 4);
      } else if (dist < 96) {
        const glow = Math.pow(1 - (dist - 22) / 74, 2) * 0.42;
        if (glow > bayerThreshold(x, y) * 0.48) {
          col = mix(col, PAL.b3Rim, 0.45);
        }
      }
      c.setRaw(x, y, col);
    }
  }

  // Distant Hell Gate Obsidian Monolith Arches (period 80px = 6 bays)
  const archDark = hex('#12070a');
  const archMid = hex('#220e14');
  const archEdge = PAL.b3Rim;

  for (let x = 0; x < w; x++) {
    const mx = x % 80;
    const isPillar = mx < 16 || mx >= 72;
    for (let y = 24; y < h; y++) {
      if (isPillar) {
        c.setPx(x, y, mx === 15 ? archEdge : (mx < 6 ? archDark : archMid));
      } else {
        const localX = mx - 44;
        const archY = 40 + (localX * localX) * 0.072;
        if (y < archY) {
          c.setPx(x, y, Math.abs(y - archY) < 2 ? archEdge : archDark);
        } else if (y > 202) {
          const sill = 202 + Math.round(Math.sin((x / 480) * Math.PI * 10) * 5);
          if (y >= sill) c.setPx(x, y, archDark);
        }
      }
    }
  }

  // Rising sulfur-lava glow haze from abyss below
  for (let y = 175; y < h; y++) {
    const fog = Math.pow((y - 175) / (h - 175), 1.45) * 0.55;
    for (let x = 0; x < w; x++) {
      if (fog > bayerThreshold(x, y) * 0.65) {
        const cur = c.getPx(x, y);
        c.setRaw(x, y, mix(cur, PAL.b3Mist, 0.36));
      }
    }
  }

  // Floating glowing embers
  for (let i = 0; i < 48; i++) {
    const ex = Math.floor(hash2(i, 3, 931) * w);
    const ey = 28 + Math.floor(hash2(i, 9, 931) * 210);
    c.setPx(ex, ey, i % 5 === 0 ? PAL.torchCore : PAL.torchEmber);
  }

  c.writePNG(path.join(OUT_DIR, 'bg_biome3_far.png'));
}

function generateBiome3ParallaxMid() {
  const w = 480;
  const h = 270;
  const c = new PixelCanvas(w, h);

  // 4 bays of 120px (seamless horizontal, transparent alpha)
  for (let bay = 0; bay < 4; bay++) {
    const px = bay * 120 + 14;
    c.fillRect(px, 0, 22, h, PAL.b3Dark);
    c.fillRect(px + 2, 0, 16, h, PAL.b3Mid);
    c.fillRect(px + 16, 0, 2, h, PAL.b3Lit);
    c.fillRect(px + 18, 0, 1, h, PAL.b3Rim);

    // Molten bronze bands
    for (let y = 32; y < h; y += 38) {
      c.fillRect(px, y, 22, 2, PAL.b3Abyss);
      c.fillRect(px + 2, y + 2, 16, 2, PAL.rust);
      c.setPx(px + 10, y + 2, PAL.torchMid);
    }

    // Pointed obsidian vault arch
    for (let ax = 0; ax <= 98; ax++) {
      const gx = (px + 22 + ax) % w;
      const t = (ax - 49) / 49;
      const archBottom = Math.round(14 + t * t * 50);
      c.fillRect(gx, 0, 1, archBottom, PAL.b3Dark);
      c.fillRect(gx, Math.max(0, archBottom - 4), 1, 3, PAL.b3Mid);
      c.setPx(gx, archBottom, PAL.b3Rim);
    }

    // Hanging molten chains & infernal brazier cage
    const cx = (px + 70) % w;
    const len = bay % 2 === 0 ? 110 : 88;
    for (let y = 14; y < len; y += 4) {
      c.fillRect(cx, y, 2, 3, PAL.rust);
      c.setPx(cx, y, PAL.torchMid);
    }
    c.fillRect(cx - 4, len, 10, 8, PAL.b3Void);
    c.fillRect(cx - 3, len + 2, 8, 5, PAL.b3Lit);
    c.fillRect(cx - 1, len + 3, 4, 3, PAL.torchEmber);
    c.fillRect(cx, len + 3, 2, 2, PAL.torchCore);
  }

  c.writePNG(path.join(OUT_DIR, 'bg_biome3_mid.png'));
}

// ---------------------------------------------------------------------------
// 8. Biome 3 Props: Ember Grates (96x40), Final Hell Gate (256x80), Lore Tablet
// ---------------------------------------------------------------------------
function generateEmberGrate() {
  // 96x40 (6 cols x 1 row of 16x40): y=24..40 floor grate, y=0..24 rising 24px flame jet
  // f0..1 idle/cooling, f2..3 warning (#ffc23d), f4..5 erupting 24px flame
  const sheet = new PixelCanvas(96, 40);
  for (let f = 0; f < 6; f++) {
    const c = new PixelCanvas(16, 40);
    // Floor grate base (y=24..40)
    c.fillRect(0, 24, 16, 16, PAL.b3Abyss);
    c.fillRect(0, 24, 16, 2, f >= 2 && f <= 3 ? PAL.torchCore : (f >= 4 ? PAL.torchMid : PAL.b3Rim));
    c.fillRect(0, 38, 16, 2, PAL.b3Mid);
    for (let bx = 2; bx < 16; bx += 4) {
      c.fillRect(bx, 26, 2, 12, f >= 2 ? PAL.rust : PAL.b3Lit);
      c.setPx(bx, 26, f >= 2 ? PAL.torchCore : PAL.b3Rim);
    }
    // Glowing coals underneath
    const coalCol = f <= 1 ? PAL.torchEmber : (f <= 3 ? PAL.torchMid : PAL.torchCore);
    c.fillRect(3, 29, 10, 4, coalCol);

    if (f === 2 || f === 3) {
      // Warning flickering sparks rising 4-8px above grate
      const h = f === 2 ? 5 : 9;
      for (let x = 2; x <= 13; x += 3) {
        c.drawLine(x, 24, x + (f === 2 ? -1 : 1), 24 - h, PAL.torchCore, 1);
        c.setPx(x, 23 - h, PAL.emberGlow);
      }
    } else if (f >= 4) {
      // Full 24px erupting flame column (y=0..24)
      const sway = f === 4 ? -1 : 1;
      for (let y = 1; y < 24; y++) {
        const t = y / 24; // 0=top, 1=base
        const hw = Math.max(1, Math.round(2 + t * 5 + Math.sin(y * 0.6 + f) * 1.2));
        const cx = 8 + Math.round(sway * (1 - t));
        c.fillRect(cx - hw, y, hw * 2, 1, PAL.torchEmber);
        if (hw >= 3) c.fillRect(cx - hw + 1, y, hw * 2 - 2, 1, PAL.torchMid);
        if (hw >= 4 && y > 6) c.fillRect(cx - hw + 3, y, hw * 2 - 6, 1, PAL.torchCore);
        if (y > 14) c.fillRect(7, y, 2, 1, PAL.emberGlow);
      }
    }
    sheet.blit(c, f * 16, 0);
  }
  writeSheetWithJson('ember_grate_sheet', sheet, [16, 40], [8, 24], {
    idle:    { row: 0, col_start: 0, frames: 2, fps: 4,  loop: true },
    warning: { row: 0, col_start: 2, frames: 2, fps: 10, loop: true },
    erupt:   { row: 0, col_start: 4, frames: 2, fps: 14, loop: true },
  });
}

function generateHellGateFinal() {
  // 256x80 (4 cols x 1 row of 64x80, pivot foot (32, 78))
  const sheet = new PixelCanvas(256, 80);
  for (let f = 0; f < 4; f++) {
    const c = new PixelCanvas(64, 80);
    const isInside = (x, y) => {
      if (x < 14 || x > 49 || y > 73) return false;
      if (y >= 30) return true;
      const t = Math.max(0, (30 - y) / 20);
      return Math.abs(x - 31.5) <= 18 * Math.sqrt(Math.max(0, 1 - t * t * 0.88));
    };
    const isFrame = (x, y) => {
      if (x < 4 || x > 59 || y > 77) return false;
      if (y >= 30) return true;
      const t = Math.max(0, (30 - y) / 26);
      return Math.abs(x - 31.5) <= 28 * Math.sqrt(Math.max(0, 1 - t * t * 0.85));
    };

    for (let y = 0; y < 80; y++) {
      for (let x = 0; x < 64; x++) {
        if (isInside(x, y)) {
          if (f === 0) {
            c.setPx(x, y, PAL.b3Abyss);
          } else {
            const dx = (x - 31.5) / 18;
            const dy = (y - 46) / 26;
            const r = Math.sqrt(dx * dx + dy * dy);
            const swirl = Math.sin(r * 7.5 - f * 2.1 + Math.atan2(dy, dx) * 2.0);
            let col = PAL.b3Void;
            if (r < 0.34 + swirl * 0.08) col = PAL.torchCore;
            else if (r < 0.56 + swirl * 0.08) col = PAL.torchMid;
            else if (r < 0.78) col = PAL.jadeBright;
            else col = PAL.jadeDeep;
            c.setPx(x, y, col);
          }
        } else if (isFrame(x, y)) {
          const n = hash2(x, y, 912);
          let col = PAL.b3Mid;
          if (n < 0.2) col = PAL.b3Dark;
          else if (n > 0.84) col = PAL.b3Lit;
          if (isInside(x - 1, y) || isInside(x + 1, y) || isInside(x, y + 1)) {
            col = f > 0 ? PAL.jadeBright : PAL.b3Rim;
          }
          c.setPx(x, y, col);
        }
      }
    }

    // Obsidian horns on arch crown
    c.drawLine(14, 14, 6, 3, PAL.b3Rim, 2);
    c.drawLine(49, 14, 57, 3, PAL.b3Rim, 2);
    c.fillRect(29, 3, 6, 6, f === 0 ? PAL.bloodMid : PAL.torchCore);

    // Pillar runes
    const rCol = f === 0 ? PAL.bloodMid : PAL.jadeCore;
    for (const ry of [34, 44, 54, 64]) {
      c.fillRect(8, ry, 3, 4, rCol);
      c.fillRect(53, ry, 3, 4, rCol);
    }

    if (f === 0) {
      // Locked molten iron chains across portal
      c.drawLine(14, 34, 49, 54, PAL.rust, 2);
      c.drawLine(49, 34, 14, 54, PAL.rust, 2);
      c.fillRect(28, 41, 8, 8, PAL.ironMid);
      c.fillRect(30, 43, 4, 4, PAL.bloodBright);
    }

    // Stepped obsidian dais
    c.fillRect(2, 74, 60, 4, PAL.b3Lit);
    c.fillRect(2, 74, 60, 1, PAL.b3Rim);
    c.fillRect(0, 78, 64, 2, PAL.b3Void);

    c.applyOutline(PAL.b3Outline, PAL.b3SelRim);
    sheet.blit(c, f * 64, 0);
  }
  writeSheetWithJson('hell_gate_final_sheet', sheet, [64, 80], [32, 78], {
    locked: { row: 0, col_start: 0, frames: 1, fps: 1, loop: false },
    open:   { row: 0, col_start: 1, frames: 3, fps: 6, loop: true },
  });
}

function generateLoreTablet() {
  // 48x32 (2x1 of 24x32): f0 unread glowing jade, f1 read dim
  const sheet = new PixelCanvas(48, 32);
  for (let f = 0; f < 2; f++) {
    const c = new PixelCanvas(24, 32);
    c.fillRect(4, 27, 16, 4, PAL.b3Lit);
    c.fillRect(4, 27, 16, 1, PAL.b3Rim);
    c.fillRect(6, 7, 12, 20, PAL.b3Mid);
    c.fillRect(7, 5, 10, 2, PAL.b3Lit);
    c.fillRect(9, 3, 6, 2, PAL.b3Rim);
    const glyphCol = f === 0 ? PAL.jadeBright : PAL.b3Rim;
    const coreCol = f === 0 ? PAL.jadeCore : PAL.b3Lit;
    c.fillRect(9, 10, 6, 1, glyphCol);
    c.fillRect(11, 11, 2, 6, coreCol);
    c.fillRect(8, 14, 8, 1, glyphCol);
    c.fillRect(9, 19, 6, 1, glyphCol);
    c.fillRect(10, 22, 4, 1, coreCol);
    c.applyOutline(PAL.b3Outline, PAL.b3SelRim);
    sheet.blit(c, f * 24, 0);
  }
  writeSheetWithJson('lore_tablet', sheet, [24, 32], [12, 31], {
    unread: { row: 0, col_start: 0, frames: 1, fps: 1, loop: false },
    read:   { row: 0, col_start: 1, frames: 1, fps: 1, loop: false },
  });
}

// ---------------------------------------------------------------------------
// 9. Biome 3 Enemies (4 Normal + 1 Elite) & Projectiles
// ---------------------------------------------------------------------------
function drawCinderKnightCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(24, 41 + d, 10 - d, 4, PAL.b3Dark);
    c.fillRect(16, 38 + d, 7, 6, PAL.ironMid); // dropped shield
    c.drawLine(25, 43, 38, 44, PAL.steelEdge, 1);
    c.applyOutline(PAL.b3Outline);
    if (d < 2) c.setPx(22, 40, PAL.torchMid);
    return c;
  }

  const hipX = pose.hipX ?? 21;
  const hipY = pose.hipY ?? 34;
  const lean = pose.lean ?? 1;
  const groundY = 45;

  // Legs
  c.drawLine(hipX - 1, hipY, hipX + (pose.bFootX ?? -3), groundY, PAL.b3Dark, 2);
  const fFootX = hipX + (pose.fFootX ?? 3);
  c.drawLine(hipX + 1, hipY, fFootX, groundY, PAL.ironMid, 2);
  c.fillRect(fFootX - 1, groundY - 2, 4, 2, PAL.ironLit);

  // Armored chestplate + fiery chain belt
  const neckX = hipX + lean;
  const neckY = hipY - 10 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 10; row++) {
    const tx = Math.round(hipX + lean * (row / 10));
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 4 ? 4 : 5;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.ironDark);
    c.fillRect(tx - hw + 1, ty, hw + 1, 1, PAL.ironMid);
    c.setPx(tx + hw, ty, PAL.rust);
  }
  c.fillRect(hipX - 4, hipY - 2, 8, 2, PAL.torchEmber);

  // Barbute horned knight helm
  const headX = neckX + 1;
  const headY = neckY - 4 + (pose.headDy ?? 0);
  c.fillRect(headX - 4, headY - 4, 8, 8, PAL.ironMid);
  c.drawLine(headX - 3, headY - 4, headX - 5, headY - 8, PAL.steelEdge, 1);
  c.drawLine(headX + 3, headY - 4, headX + 5, headY - 8, PAL.steelEdge, 1);
  c.fillRect(headX, headY - 2, 4, 4, PAL.b3Abyss);

  // Cinder Sword
  const swX = neckX + (pose.swDx ?? 5);
  const swY = neckY + 3 + (pose.swDy ?? 0);
  const ang = pose.swordAngle ?? 0.3;
  const sx1 = swX + Math.cos(ang) * 15;
  const sy1 = swY + Math.sin(ang) * 15;
  c.drawLine(swX, swY, sx1, sy1, PAL.ironLit, 2);
  c.drawLine(swX + 1, swY, sx1, sy1, pose.hotBlade ? PAL.torchCore : PAL.torchMid, 1);

  // Tower Shield on front (unless broken)
  if (!pose.shieldBroken) {
    const shX = neckX + (pose.shDx ?? 6);
    const shY = neckY + 1 + (pose.shDy ?? 0);
    c.fillRect(shX - 2, shY - 5, 5, 13, PAL.ironMid);
    c.fillRect(shX - 1, shY - 4, 3, 11, PAL.b3Lit);
    c.fillRect(shX + 2, shY - 4, 1, 11, pose.shieldGlow ? PAL.torchCore : PAL.rust);
    c.setPx(shX, shY, PAL.torchMid);
  }

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  c.setPx(headX + 2, headY - 1, pose.hotBlade ? PAL.torchCore : PAL.bloodBright);
  if (pose.slashArc) {
    for (let a = -1.1; a <= 0.6; a += 0.08) {
      c.drawLine(swX + Math.cos(a) * 10, swY + Math.sin(a) * 10, swX + Math.cos(a) * 16, swY + Math.sin(a) * 16, a > -0.2 ? PAL.steelPeak : PAL.torchMid, 2);
    }
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateCinderKnight() {
  const rows = [
    // r0: idle (4f)
    [ { hipX: 21, hipY: 34 }, { hipX: 21, hipY: 35, torsoDy: 1, headDy: 1 }, { hipX: 21, hipY: 35, torsoDy: 1, headDy: 1 }, { hipX: 21, hipY: 34 } ],
    // r1: move (6f)
    [
      { hipX: 22, hipY: 33, lean: 2, fFootX: 5, bFootX: -5 },
      { hipX: 22, hipY: 34, lean: 2, fFootX: 2, bFootX: -2 },
      { hipX: 22, hipY: 33, lean: 2, fFootX: -4, bFootX: 4 },
      { hipX: 22, hipY: 34, lean: 2, fFootX: -5, bFootX: 5 },
      { hipX: 22, hipY: 33, lean: 2, fFootX: -1, bFootX: 2 },
      { hipX: 22, hipY: 34, lean: 2, fFootX: 4, bFootX: -4 },
    ],
    // r2: shield_stance (2f)
    [ { hipX: 20, hipY: 35, lean: 0, shDx: 7, shieldGlow: true }, { hipX: 20, hipY: 35, lean: 0, shDx: 8, shieldGlow: true } ],
    // r3: shield_break (2f)
    [ { hipX: 18, hipY: 35, lean: -3, shieldBroken: true, swordAngle: 1.1, hurt: true }, { hipX: 19, hipY: 36, lean: -2, shieldBroken: true, swordAngle: 0.9 } ],
    // r4: attack_bash (4f)
    [
      { hipX: 18, hipY: 35, lean: -2, shDx: 3, shieldGlow: true },
      { hipX: 26, hipY: 34, lean: 4, fFootX: 6, bFootX: -5, shDx: 10, shieldGlow: true, hotBlade: true },
      { hipX: 25, hipY: 35, lean: 3, shDx: 9, shieldGlow: true },
      { hipX: 21, hipY: 34, lean: 1, shDx: 6 },
    ],
    // r5: attack_slash (6f)
    [
      { hipX: 19, hipY: 35, lean: -2, swDx: 0, swDy: -4, swordAngle: -2.1, hotBlade: true },
      { hipX: 18, hipY: 36, lean: -3, swDx: -2, swDy: -6, swordAngle: -2.5, hotBlade: true },
      { hipX: 26, hipY: 34, lean: 5, fFootX: 6, bFootX: -5, swDx: 7, swDy: 0, swordAngle: 0.1, slashArc: true, hotBlade: true },
      { hipX: 26, hipY: 35, lean: 4, swDx: 7, swDy: 2, swordAngle: 0.7, hotBlade: true },
      { hipX: 24, hipY: 35, lean: 2, swDx: 6, swDy: 3, swordAngle: 0.9 },
      { hipX: 21, hipY: 34, lean: 1, swDx: 5, swDy: 1, swordAngle: 0.3 },
    ],
    // r6: hurt (2f)
    [ { hipX: 18, hipY: 35, lean: -3, hurt: true }, { hipX: 19, hipY: 35, lean: -1 } ],
    // r7: death (4f)
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(288, 384);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawCinderKnightCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('cinder_knight_sheet', sheet, [48, 48], [24, 46], {
    idle:         { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:         { row: 1, col_start: 0, frames: 6, fps: 10, loop: true },
    shield_stance:{ row: 2, col_start: 0, frames: 2, fps: 6,  loop: true },
    shield_break: { row: 3, col_start: 0, frames: 2, fps: 10, loop: false },
    attack_bash:  { row: 4, col_start: 0, frames: 4, fps: 12, loop: false },
    attack_slash: { row: 5, col_start: 0, frames: 6, fps: 12, loop: false },
    hurt:         { row: 6, col_start: 0, frames: 2, fps: 8,  loop: false },
    death:        { row: 7, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawWickLeechCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    for (let k = 0; k < 10 - d * 2; k++) {
      const px = 16 + Math.round(hash2(k, d, 845) * 16);
      const py = 16 + Math.round(hash2(k, d + 4, 845) * 16) - d * 2;
      c.fillRect(px, py, 2, 2, k % 2 === 0 ? PAL.torchCore : PAL.torchMid);
    }
    return c;
  }

  const cx = pose.cx ?? 24;
  const cy = pose.cy ?? 24;
  const wy = pose.wingY ?? 0;

  // Bat-like jagged obsidian wings with glowing crimson ribs
  c.drawLine(cx - 3, cy - 1, cx - 15, cy + wy - 6, PAL.b3Rim, 2);
  c.drawLine(cx - 4, cy + 1, cx - 13, cy + wy + 3, PAL.bloodDeep, 3);
  c.drawLine(cx + 3, cy - 1, cx + 15, cy + wy - 6, PAL.b3Rim, 2);
  c.drawLine(cx + 4, cy + 1, cx + 13, cy + wy + 3, PAL.bloodDeep, 3);

  // Siphoning imp body & horned crest
  c.fillEllipse(cx, cy, 5, 6, PAL.b3Mid);
  c.fillEllipse(cx + 1, cy - 1, 3.5, 4, PAL.b3Lit);
  c.drawLine(cx - 2, cy - 5, cx - 5, cy - 10, PAL.bloodMid, 2);
  c.drawLine(cx + 2, cy - 5, cx + 5, cy - 10, PAL.bloodMid, 2);

  // Stolen torch-flame belly core
  c.fillEllipse(cx, cy + 2, 2.5, 2.5, pose.telegraph ? PAL.bloodBright : PAL.torchMid);
  c.setPx(cx, cy + 2, PAL.torchCore);

  // Claws reaching forward
  c.drawLine(cx + 3, cy + 2, cx + 8, cy + 5, PAL.steelEdge, 1);

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  c.setPx(cx - 2, cy - 2, pose.telegraph ? PAL.torchCore : PAL.jadeBright);
  c.setPx(cx + 2, cy - 2, pose.telegraph ? PAL.torchCore : PAL.jadeBright);

  if (pose.swoopTrail) {
    c.drawLine(cx - 14, cy - 4, cx - 6, cy - 1, PAL.bloodBright, 1);
    c.drawLine(cx - 12, cy + 4, cx - 5, cy + 2, PAL.torchMid, 1);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateWickLeech() {
  const rows = [
    [ { cy: 24, wingY: -4 }, { cy: 23, wingY: 1 }, { cy: 24, wingY: 5 }, { cy: 25, wingY: 0 } ],
    [ { cx: 25, cy: 23, wingY: -5 }, { cx: 26, cy: 24, wingY: 2 }, { cx: 25, cy: 25, wingY: 5 }, { cx: 24, cy: 24, wingY: -1 } ],
    [ { cx: 22, cy: 23, wingY: -3, telegraph: true }, { cx: 21, cy: 23, wingY: -6, telegraph: true } ],
    [ { cx: 27, cy: 25, wingY: -2, swoopTrail: true }, { cx: 28, cy: 25, wingY: 0, swoopTrail: true }, { cx: 25, cy: 24, wingY: 4 }, { cx: 24, cy: 24, wingY: -2 } ],
    [ { cx: 21, cy: 24, wingY: 3, hurt: true }, { cx: 22, cy: 25, wingY: 4 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(192, 288);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawWickLeechCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('wick_leech_sheet', sheet, [48, 48], [24, 24], {
    idle:          { row: 0, col_start: 0, frames: 4, fps: 8,  loop: true },
    move:          { row: 1, col_start: 0, frames: 4, fps: 12, loop: true },
    attack_windup: { row: 2, col_start: 0, frames: 2, fps: 12, loop: false },
    attack_strike: { row: 3, col_start: 0, frames: 4, fps: 14, loop: false },
    hurt:          { row: 4, col_start: 0, frames: 2, fps: 8,  loop: false },
    death:         { row: 5, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawBloodAcolyteCell(pose) {
  const c = new PixelCanvas(48, 48);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(23, 41 + d, 7 - d, 4, PAL.bloodDeep);
    c.drawLine(14, 44, 34, 42 + d, PAL.b3Rim, 1);
    c.applyOutline(PAL.b3Outline);
    for (let k = 0; k < 6; k++) {
      c.setPx(18 + k * 2, 40 - d * 4, PAL.bloodBright);
    }
    return c;
  }

  const cx = pose.cx ?? 22;
  const baseY = 45;
  const sway = pose.sway ?? 0;

  // Crimson-obsidian ritual vestments
  for (let row = 0; row <= 19; row++) {
    const t = row / 19;
    const y = baseY - row;
    const hw = Math.round(6 - t * 3);
    const rx = cx + Math.round(sway * (1 - t));
    c.fillRect(rx - hw, y, hw * 2 + 1, 1, PAL.b3Dark);
    c.fillRect(rx - hw + 2, y, hw + 1, 1, PAL.b3Lit);
    c.setPx(rx + hw, y, PAL.bloodMid);
  }
  c.fillRect(cx + 1, 28, 2, 15, PAL.bloodMid);

  // Horned ritual mask + hood
  const headX = cx + (pose.headDx ?? 1);
  const headY = 20 + (pose.headDy ?? 0);
  c.fillEllipse(headX, headY, 4.5, 5, PAL.b3Lit);
  c.drawLine(headX - 2, headY - 4, headX - 5, headY - 10, PAL.bloodMid, 2);
  c.drawLine(headX + 2, headY - 4, headX + 4, headY - 10, PAL.bloodMid, 2);
  c.fillRect(headX + 1, headY - 2, 3, 4, PAL.goldLit);

  // Blood-sigil staff
  const staffX = cx + (pose.staffDx ?? 8);
  const staffTopY = 12 + (pose.staffTopDy ?? 0);
  c.drawLine(staffX, staffTopY, staffX - 2, 44, PAL.b3Rim, 1);
  c.fillEllipse(staffX, staffTopY, 2.5, 2.5, PAL.bloodMid);
  c.setPx(staffX, staffTopY, pose.castSigil ? PAL.torchCore : PAL.bloodBright);

  const handX = cx + (pose.handDx ?? 5);
  const handY = 26 + (pose.handDy ?? 0);
  c.drawLine(cx + 2, 26, handX, handY, PAL.b3Rim, 2);

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  c.setPx(headX + 2, headY - 1, PAL.jadeBright);
  if (pose.orbSize && pose.orbSize > 0) {
    const ox = pose.orbDx ?? handX + 3;
    const oy = pose.orbDy ?? handY - 2;
    c.fillEllipse(ox, oy, pose.orbSize, pose.orbSize, PAL.bloodMid);
    c.fillEllipse(ox, oy, Math.max(1, pose.orbSize - 1.2), Math.max(1, pose.orbSize - 1.2), PAL.bloodBright);
    c.setPx(ox, oy, PAL.steelPeak);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateBloodAcolyte() {
  const rows = [
    [ { sway: 0 }, { sway: -1, staffTopDy: -1 }, { sway: 0, headDy: 1 }, { sway: 1, staffTopDy: 1 } ],
    [ { cx: 23, sway: -2 }, { cx: 23, sway: -1, headDy: -1 }, { cx: 23, sway: -2 }, { cx: 23, sway: -1 } ],
    [
      { cx: 21, staffTopDy: -3, handDx: 4, handDy: -5, orbSize: 2.0 },
      { cx: 21, staffTopDy: -4, handDx: 6, handDy: -6, orbSize: 3.4 },
      { cx: 24, sway: 2, staffDx: 9, handDx: 10, handDy: -2, orbSize: 2.6, orbDx: 38, orbDy: 24 },
      { cx: 22, staffDx: 8, handDx: 5, handDy: 0 },
    ],
    [
      { cx: 21, staffTopDy: -5, handDx: 5, handDy: -7, castSigil: true },
      { cx: 21, staffTopDy: -7, handDx: 6, handDy: -9, castSigil: true, orbSize: 2.5 },
      { cx: 22, staffTopDy: -2, handDx: 6, handDy: -2, castSigil: true },
      { cx: 22, staffTopDy: 0, handDx: 5, handDy: 0 },
    ],
    [ { cx: 18, sway: 2, headDx: -1, staffDx: 5 }, { cx: 17, sway: 3, headDx: -1, staffDx: 4 } ],
    [ { cx: 19, sway: -2, hurt: true }, { cx: 20, sway: -1 } ],
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(192, 336);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBloodAcolyteCell(rows[r][col]), col * 48, r * 48);
    }
  }
  writeSheetWithJson('blood_acolyte_sheet', sheet, [48, 48], [24, 46], {
    idle:       { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:       { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    cast_bolt:  { row: 2, col_start: 0, frames: 4, fps: 10, loop: false },
    cast_sigil: { row: 3, col_start: 0, frames: 4, fps: 10, loop: false },
    retreat:    { row: 4, col_start: 0, frames: 2, fps: 12, loop: false },
    hurt:       { row: 5, col_start: 0, frames: 2, fps: 8,  loop: false },
    death:      { row: 6, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawObsidianGoliathCell(pose) {
  const c = new PixelCanvas(64, 64);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(30, 50 + d * 3, 14 - d, 7 - d, PAL.b3Mid);
    c.fillRect(24, 54, 12, 6, PAL.b3Dark);
    c.fillEllipse(44, 57, 6, 4, PAL.ironMid);
    c.applyOutline(PAL.b3Outline);
    if (d < 2) c.setPx(30, 52 + d * 2, PAL.torchMid);
    return c;
  }

  const hipX = pose.hipX ?? 28;
  const hipY = pose.hipY ?? 45;
  const lean = pose.lean ?? 1;
  const groundY = 61;

  // Massive obsidian pillar legs
  c.drawLine(hipX - 3, hipY, hipX + (pose.bFootX ?? -6), groundY, PAL.b3Dark, 5);
  c.drawLine(hipX + 3, hipY, hipX + (pose.fFootX ?? 6), groundY, PAL.b3Lit, 5);

  // Hulking obsidian & molten-rib torso
  const neckX = hipX + lean;
  const neckY = hipY - 18 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 18; row++) {
    const tx = Math.round(hipX + lean * (row / 18));
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 6 ? 8 : 11;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.b3Dark);
    c.fillRect(tx - hw + 2, ty, hw + 3, 1, PAL.b3Lit);
    c.setPx(tx + hw, ty, PAL.b3Rim);
  }
  // Glowing furnace core ribs
  for (const gy of [neckY + 5, neckY + 9, neckY + 13]) {
    c.fillRect(neckX - 3, gy, 7, 1, PAL.torchMid);
    c.setPx(neckX, gy, PAL.torchCore);
  }

  // Faceless horned obsidian monolith head
  const headX = neckX + 2;
  const headY = neckY - 4 + (pose.headDy ?? 0);
  c.fillRect(headX - 5, headY - 5, 10, 9, PAL.b3Mid);
  c.fillRect(headX - 4, headY - 4, 8, 2, PAL.b3Rim);
  c.fillRect(headX + 1, headY - 2, 4, 4, PAL.b3Abyss);

  // Chained Iron Wrecking Mace
  const handX = neckX + (pose.handDx ?? 10);
  const handY = neckY + 6 + (pose.handDy ?? 0);
  const ang = pose.maceAngle ?? 0.65;
  const mx = handX + Math.cos(ang) * 18;
  const my = handY + Math.sin(ang) * 18;
  c.drawLine(handX, handY, mx, my, PAL.ironMid, 2);
  c.fillEllipse(mx, my, 6, 6, PAL.ironDark);
  c.fillEllipse(mx, my, 4.2, 4.2, PAL.ironLit);
  c.setPx(mx, my, pose.glowMace ? PAL.torchCore : PAL.torchEmber);

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  c.setPx(headX + 2, headY - 1, PAL.torchCore);
  if (pose.chainLaunch) {
    for (let cx = handX + 4; cx <= 58; cx += 4) {
      c.fillRect(cx, handY - 1, 3, 2, PAL.rust);
      c.setPx(cx + 1, handY - 1, PAL.torchCore);
    }
    c.fillRect(55, handY - 3, 5, 6, PAL.steelEdge);
  }
  if (pose.slamShock) {
    c.fillRect(mx - 10, groundY - 3, 20, 3, PAL.torchMid);
    c.fillRect(mx - 6, groundY - 5, 12, 2, PAL.torchCore);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateObsidianGoliath() {
  const rows = [
    [ { hipX: 28, hipY: 45 }, { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1 }, { hipX: 28, hipY: 46, torsoDy: 1, headDy: 1 }, { hipX: 28, hipY: 45 } ],
    [
      { hipX: 29, hipY: 44, lean: 2, fFootX: 8, bFootX: -7 },
      { hipX: 29, hipY: 45, lean: 2, fFootX: 2, bFootX: -2 },
      { hipX: 29, hipY: 44, lean: 2, fFootX: -6, bFootX: 7 },
      { hipX: 29, hipY: 45, lean: 2, fFootX: 2, bFootX: -3 },
    ],
    // r2: mace_slam (6f)
    [
      { hipX: 25, hipY: 45, lean: -2, handDx: 2, handDy: -10, maceAngle: -1.8, glowMace: true },
      { hipX: 24, hipY: 45, lean: -3, handDx: -2, handDy: -13, maceAngle: -2.3, glowMace: true },
      { hipX: 33, hipY: 47, lean: 5, fFootX: 8, bFootX: -7, handDx: 12, handDy: 7, maceAngle: 0.55, slamShock: true, glowMace: true },
      { hipX: 33, hipY: 48, lean: 4, handDx: 12, handDy: 9, maceAngle: 0.65, slamShock: true },
      { hipX: 30, hipY: 46, lean: 2, handDx: 10, handDy: 5, maceAngle: 0.72 },
      { hipX: 28, hipY: 45, lean: 1, handDx: 10, handDy: 2, maceAngle: 0.65 },
    ],
    // r3: chain_pull (4f)
    [
      { hipX: 25, hipY: 46, lean: -2, handDx: 3, handDy: 0, maceAngle: 2.5, glowMace: true },
      { hipX: 31, hipY: 45, lean: 4, handDx: 12, handDy: -2, maceAngle: 0.0, chainLaunch: true, glowMace: true },
      { hipX: 29, hipY: 46, lean: -1, handDx: 8, handDy: 0, maceAngle: 0.1, chainLaunch: true },
      { hipX: 28, hipY: 45, lean: 1, handDx: 10, handDy: 1, maceAngle: 0.6 },
    ],
    // r4: poise_stun (2f)
    [ { hipX: 26, hipY: 47, lean: -3, headDy: 2, handDx: 6, handDy: 6, maceAngle: 1.1 }, { hipX: 27, hipY: 47, lean: -2, headDy: 2, handDx: 7, handDy: 5, maceAngle: 1.0 } ],
    // r5: hurt (2f)
    [ { hipX: 25, hipY: 45, lean: -3, hurt: true }, { hipX: 26, hipY: 46, lean: -1 } ],
    // r6: death (4f)
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(384, 448);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawObsidianGoliathCell(rows[r][col]), col * 64, r * 64);
    }
  }
  writeSheetWithJson('obsidian_goliath_sheet', sheet, [64, 64], [32, 62], {
    idle:       { row: 0, col_start: 0, frames: 4, fps: 5,  loop: true },
    move:       { row: 1, col_start: 0, frames: 4, fps: 6,  loop: true },
    mace_slam:  { row: 2, col_start: 0, frames: 6, fps: 10, loop: false },
    chain_pull: { row: 3, col_start: 0, frames: 4, fps: 10, loop: false },
    poise_stun: { row: 4, col_start: 0, frames: 2, fps: 6,  loop: false },
    hurt:       { row: 5, col_start: 0, frames: 2, fps: 6,  loop: false },
    death:      { row: 6, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

function drawObsidianGatekeeperCell(pose) {
  const c = new PixelCanvas(64, 64);
  if (pose.deathStage !== undefined) {
    const d = pose.deathStage;
    c.fillEllipse(30, 52 + d * 2, 12 - d, 5, PAL.b3Dark);
    c.drawLine(18, 56, 48, 58, PAL.ironMid, 2);
    c.applyOutline(PAL.b3Outline);
    for (let k = 0; k < 8; k++) {
      c.setPx(22 + k * 3, 52 - d * 4, k % 2 === 0 ? PAL.jadeBright : PAL.torchEmber);
    }
    return c;
  }

  const hipX = pose.hipX ?? 30;
  const hipY = pose.hipY ?? 45 + (pose.airDy ?? 0);
  const lean = pose.lean ?? 0;
  const groundY = Math.min(61, hipY + 16);

  // Flowing obsidian-crimson mantle
  c.drawLine(hipX + lean - 3, hipY - 14, hipX - 13 + (pose.capeDx ?? 0), groundY - 2, PAL.bloodDeep, 5);
  c.drawLine(hipX + lean - 1, hipY - 14, hipX - 10 + (pose.capeDx ?? 0), groundY - 3, PAL.b3Rim, 3);

  c.drawLine(hipX - 2, hipY, hipX + (pose.bFootX ?? -5), groundY, PAL.b3Dark, 4);
  c.drawLine(hipX + 2, hipY, hipX + (pose.fFootX ?? 5), groundY, PAL.ironMid, 4);

  const neckX = hipX + lean;
  const neckY = hipY - 17 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 17; row++) {
    const tx = Math.round(hipX + lean * (row / 17));
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 5 ? 5 : 8;
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.b3Dark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.b3Lit);
    c.setPx(tx + hw, ty, PAL.b3Rim);
  }
  // Flaming shoulder pauldrons
  c.fillEllipse(neckX - 6, neckY + 3, 5, 4, PAL.ironMid);
  c.fillEllipse(neckX + 6, neckY + 3, 5, 4, PAL.ironLit);
  c.setPx(neckX - 7, neckY, PAL.torchMid);
  c.setPx(neckX + 7, neckY, PAL.torchMid);

  // Crowned obsidian sentinel helm
  const headX = neckX + 1;
  const headY = neckY - 6 + (pose.headDy ?? 0);
  c.fillRect(headX - 5, headY - 7, 10, 11, PAL.b3Lit);
  c.drawLine(headX - 4, headY - 7, headX - 7, headY - 12, PAL.goldLit, 1);
  c.drawLine(headX + 4, headY - 7, headX + 7, headY - 12, PAL.goldLit, 1);
  c.fillRect(headX, headY - 4, 5, 6, PAL.b3Abyss);

  // Curved Dark-Steel Greatblade
  const handX = neckX + (pose.handDx ?? 6);
  const handY = neckY + 4 + (pose.handDy ?? 0);
  const ang = pose.bladeAngle ?? 0.35;
  const bx1 = handX + Math.cos(ang) * 26;
  const by1 = handY + Math.sin(ang) * 26;
  c.drawLine(handX, handY, bx1, by1, PAL.ironDark, 3);
  c.drawLine(handX + 1, handY, bx1, by1, pose.frenzy ? PAL.torchCore : PAL.steelEdge, 1);

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  c.setPx(headX + 2, headY - 2, pose.frenzy ? PAL.torchCore : PAL.jadeBright);
  c.setPx(headX + 3, headY - 2, pose.frenzy ? PAL.bloodBright : PAL.jadeCore);

  if (pose.slashArc) {
    const ox = handX + 2;
    const oy = handY - 3;
    for (let a = -1.2; a <= 0.7; a += 0.05) {
      c.drawLine(ox + Math.cos(a) * 16, oy + Math.sin(a) * 16, ox + Math.cos(a) * 26, oy + Math.sin(a) * 26, a > -0.2 ? PAL.steelPeak : PAL.torchMid, 2);
    }
  }
  if (pose.drainSweep) {
    c.drawLine(hipX - 24, hipY - 4, hipX + 28, hipY - 4, PAL.jadeBright, 2);
    c.drawLine(hipX - 20, hipY - 2, hipX + 24, hipY - 2, PAL.torchCore, 1);
  }
  if (pose.firePlumes) {
    c.fillRect(hipX - 22, 46, 6, 15, PAL.torchMid);
    c.fillRect(hipX - 20, 40, 2, 21, PAL.torchCore);
    c.fillRect(hipX + 16, 46, 6, 15, PAL.torchMid);
    c.fillRect(hipX + 18, 40, 2, 21, PAL.torchCore);
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateObsidianGatekeeper() {
  const rows = [
    [ { hipX: 30, hipY: 45 }, { hipX: 30, hipY: 46, torsoDy: 1, headDy: 1 }, { hipX: 30, hipY: 46, torsoDy: 1, headDy: 1 }, { hipX: 30, hipY: 45 } ],
    [ { hipX: 31, hipY: 44, lean: 2, fFootX: 7, bFootX: -6 }, { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -2 }, { hipX: 31, hipY: 44, lean: 2, fFootX: -5, bFootX: 6 }, { hipX: 31, hipY: 45, lean: 2, fFootX: 2, bFootX: -3 } ],
    // r2: triple_cleave (6f)
    [
      { hipX: 27, hipY: 45, lean: -2, handDx: -2, handDy: -6, bladeAngle: -2.2, frenzy: true },
      { hipX: 34, hipY: 45, lean: 5, handDx: 8, handDy: 1, bladeAngle: 0.3, slashArc: true, frenzy: true },
      { hipX: 33, hipY: 45, lean: -1, handDx: 3, handDy: 5, bladeAngle: 2.2, frenzy: true },
      { hipX: 36, hipY: 44, lean: 6, handDx: 9, handDy: -2, bladeAngle: -0.4, slashArc: true, frenzy: true },
      { hipX: 38, hipY: 46, lean: 7, handDx: 10, handDy: 2, bladeAngle: 0.5, slashArc: true, frenzy: true },
      { hipX: 31, hipY: 45, lean: 1, handDx: 6, handDy: 0, bladeAngle: 0.35 },
    ],
    // r3: leap_slam (6f)
    [
      { hipX: 28, hipY: 48, lean: 3, handDx: 2, handDy: 4, bladeAngle: 1.2 },
      { hipX: 30, hipY: 45, airDy: -12, lean: 2, handDx: 0, handDy: -10, bladeAngle: -1.8, frenzy: true },
      { hipX: 32, hipY: 45, airDy: -6, lean: 4, handDx: 2, handDy: -8, bladeAngle: -1.4, frenzy: true },
      { hipX: 34, hipY: 47, lean: 5, handDx: 10, handDy: 8, bladeAngle: 0.7, firePlumes: true, frenzy: true },
      { hipX: 34, hipY: 48, lean: 4, handDx: 10, handDy: 9, bladeAngle: 0.8, firePlumes: true },
      { hipX: 31, hipY: 45, lean: 1, handDx: 6, handDy: 2, bladeAngle: 0.4 },
    ],
    // r4: drain_sweep (4f)
    [
      { hipX: 27, hipY: 46, lean: -3, handDx: -4, handDy: 2, bladeAngle: 2.6, frenzy: true },
      { hipX: 32, hipY: 45, lean: 4, handDx: 9, handDy: 0, bladeAngle: 0.0, drainSweep: true, frenzy: true },
      { hipX: 33, hipY: 46, lean: 3, handDx: 8, handDy: 1, bladeAngle: 0.2, drainSweep: true, frenzy: true },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: 0, bladeAngle: 0.35 },
    ],
    // r5: frenzy_roar (4f)
    [
      { hipX: 30, hipY: 46, lean: 1, handDx: 6, handDy: 3, frenzy: true },
      { hipX: 30, hipY: 44, lean: -3, headDy: -2, handDx: -3, handDy: -8, bladeAngle: -2.0, frenzy: true },
      { hipX: 30, hipY: 43, lean: -2, headDy: -2, handDx: 7, handDy: -8, bladeAngle: -1.2, frenzy: true },
      { hipX: 30, hipY: 45, lean: 0, handDx: 6, handDy: 0, frenzy: true },
    ],
    // r6: hurt (2f)
    [ { hipX: 27, hipY: 45, lean: -3, hurt: true }, { hipX: 28, hipY: 46, lean: -1 } ],
    // r7: death (4f)
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 } ],
  ];
  const sheet = new PixelCanvas(384, 512);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawObsidianGatekeeperCell(rows[r][col]), col * 64, r * 64);
    }
  }
  writeSheetWithJson('obsidian_gatekeeper_sheet', sheet, [64, 64], [32, 62], {
    idle:          { row: 0, col_start: 0, frames: 4, fps: 6,  loop: true },
    move:          { row: 1, col_start: 0, frames: 4, fps: 8,  loop: true },
    triple_cleave: { row: 2, col_start: 0, frames: 6, fps: 12, loop: false },
    leap_slam:     { row: 3, col_start: 0, frames: 6, fps: 12, loop: false },
    drain_sweep:   { row: 4, col_start: 0, frames: 4, fps: 10, loop: false },
    frenzy_roar:   { row: 5, col_start: 0, frames: 4, fps: 8,  loop: false },
    hurt:          { row: 6, col_start: 0, frames: 2, fps: 6,  loop: false },
    death:         { row: 7, col_start: 0, frames: 4, fps: 10, loop: false },
  });
}

// ---------------------------------------------------------------------------
// 10. Final Boss: Vua Nguyền Azrael (96x96 / frame, 6 cols x 11 rows = 576x1056)
//     Pivot foot: (48, 92)
// ---------------------------------------------------------------------------
function drawAzraelEclipseBlade(c, hx, hy, angle, len = 32, lit = true) {
  const cos = Math.cos(angle);
  const sin = Math.sin(angle);
  const px = -sin;
  const py = cos;
  const tx = hx + cos * len;
  const ty = hy + sin * len;
  c.drawLine(hx - cos * 4, hy - sin * 4, hx, hy, PAL.goldMid, 2);
  c.drawLine(hx - px * 4, hy - py * 4, hx + px * 4, hy + py * 4, PAL.goldLit, 1);
  c.drawLine(hx, hy, tx, ty, PAL.b3Mid, 3);
  c.drawLine(hx + px * 0.8, hy + py * 0.8, tx, ty, lit ? PAL.torchCore : PAL.bloodBright, 1);
  c.setPx(tx, ty, PAL.steelPeak);
}

function drawBossAzraelCell(pose) {
  const c = new PixelCanvas(96, 96);

  if (pose.deathStage !== undefined) {
    const d = pose.deathStage; // 0..5
    if (d < 4) {
      c.fillEllipse(48, 66 + d * 5, 13 - d, 9 - d, PAL.b3Mid);
      c.fillRect(42, 52 + d * 5, 12, 12, PAL.b3Lit);
      c.fillRect(43, 44 + d * 6, 10, 3, PAL.goldMid); // cracking crown
      c.applyOutline(PAL.b3Outline);
      for (let k = 0; k < 10; k++) {
        const ax = 32 + Math.round(hash2(k, d, 940) * 32);
        const ay = 78 - d * 6 - Math.round(hash2(k, d + 4, 940) * 20);
        c.setPx(ax, ay, k % 2 === 0 ? PAL.jadeBright : PAL.torchCore);
      }
    } else {
      c.fillEllipse(48, 88, 18, 4, PAL.b3Dark);
      c.fillRect(43, 84, 8, 4, PAL.goldMid);
      c.drawLine(34, 88, 62, 87, PAL.bloodDeep, 2);
      c.applyOutline(PAL.b3Outline);
      for (let k = 0; k < 12; k++) {
        const ax = 30 + Math.round(hash2(k, d, 940) * 36);
        const ay = 82 - (d - 3) * 8 - Math.round(hash2(k, d + 7, 940) * 24);
        c.setPx(ax, ay, k % 3 === 0 ? PAL.jadeCore : PAL.torchEmber);
      }
    }
    return c;
  }

  const hipX = pose.hipX ?? 46;
  const hipY = (pose.hipY ?? 67) + (pose.airDy ?? 0);
  const lean = pose.lean ?? 0;
  const groundY = Math.min(91, hipY + 24);

  // Floating Eclipse Halo behind Sovereign Azrael
  const haloX = hipX + lean - 1;
  const haloY = hipY - 28 + (pose.torsoDy ?? 0);
  const haloCol = pose.eclipseGlow ? PAL.torchCore : PAL.bloodMid;
  for (let a = 0; a < Math.PI * 2; a += 0.16) {
    const rx = Math.round(haloX + Math.cos(a) * 18);
    const ry = Math.round(haloY + Math.sin(a) * 18);
    c.setPx(rx, ry, haloCol);
    if (pose.eclipseGlow) c.setPx(rx + 1, ry, PAL.jadeBright);
  }

  // Regal Torn Crimson-Obsidian Mantle
  const capeX = hipX - 18 + (pose.capeDx ?? 0);
  c.drawLine(hipX + lean - 3, hipY - 21, capeX, groundY - 3, PAL.bloodDeep, 7);
  c.drawLine(hipX + lean - 1, hipY - 21, capeX + 4, groundY - 5, PAL.bloodMid, 4);
  c.drawLine(hipX + lean + 1, hipY - 21, capeX + 6, groundY - 7, PAL.b3Rim, 2);

  // Armored Greaves & Sovereign Stride
  c.drawLine(hipX - 4, hipY, hipX + (pose.bFootX ?? -7), groundY, PAL.b3Dark, 5);
  c.drawLine(hipX + 4, hipY, hipX + (pose.fFootX ?? 7), groundY, PAL.b3Lit, 5);
  c.fillRect(hipX + (pose.fFootX ?? 7) - 3, groundY - 3, 7, 3, PAL.goldMid);

  // Sculpted Obsidian-Gold Sovereign Torso
  const neckX = hipX + lean;
  const neckY = hipY - 23 + (pose.torsoDy ?? 0);
  for (let row = 0; row <= 23; row++) {
    const tx = Math.round(hipX + lean * (row / 23));
    const ty = hipY - row + (pose.torsoDy ?? 0);
    const hw = row < 6 ? 7 : (row < 18 ? 10 : 8);
    c.fillRect(tx - hw, ty, hw * 2 + 1, 1, PAL.b3Dark);
    c.fillRect(tx - hw + 2, ty, hw + 2, 1, PAL.b3Lit);
    c.setPx(tx + hw, ty, PAL.goldMid);
  }
  // Gold breastplate filigree & crimson sigil core
  c.drawLine(neckX - 6, neckY + 4, neckX + 6, neckY + 4, PAL.goldLit, 1);
  c.fillEllipse(neckX + 1, neckY + 9, 3, 4, pose.eclipseGlow ? PAL.jadeCore : PAL.bloodBright);

  // High Horned Shoulder Mantle
  c.fillEllipse(neckX - 9, neckY + 3, 6, 5, PAL.b3Lit);
  c.drawLine(neckX - 12, neckY, neckX - 18, neckY - 8, PAL.goldLit, 2);
  c.fillEllipse(neckX + 9, neckY + 3, 6, 5, PAL.b3Lit);
  c.drawLine(neckX + 12, neckY, neckX + 18, neckY - 8, PAL.goldLit, 2);

  // Sovereign Crown & Shadowed Visor
  const headX = neckX + 1;
  const headY = neckY - 8 + (pose.headDy ?? 0);
  c.fillRect(headX - 6, headY - 7, 12, 12, PAL.b3Mid);
  c.fillRect(headX - 1, headY - 5, 7, 8, PAL.b3Abyss);
  // 3-spired Obsidian-Gold Crown
  c.fillRect(headX - 6, headY - 10, 12, 3, PAL.goldLit);
  c.drawLine(headX - 5, headY - 10, headX - 7, headY - 17, PAL.goldPeak, 2);
  c.drawLine(headX, headY - 10, headX, headY - 18, PAL.goldPeak, 2);
  c.drawLine(headX + 5, headY - 10, headX + 7, headY - 17, PAL.goldPeak, 2);

  // Dual Eclipse Blades (off-hand + main-hand)
  const offX = neckX + (pose.offDx ?? -6);
  const offY = neckY + 7 + (pose.offDy ?? 0);
  drawAzraelEclipseBlade(c, offX, offY, pose.offAngle ?? 2.35, 24, !!pose.eclipseGlow);

  const handX = neckX + (pose.handDx ?? 10);
  const handY = neckY + 7 + (pose.handDy ?? 0);
  drawAzraelEclipseBlade(c, handX, handY, pose.bladeAngle ?? 0.45, 32, true);

  c.applyOutline(PAL.b3Outline, PAL.b3SelRim);

  // Piercing Sovereign Eyes (jade/amber contrast)
  const eyeCol = pose.eclipseGlow ? PAL.torchCore : PAL.jadeCore;
  c.fillRect(headX + 1, headY - 3, 2, 2, eyeCol);
  c.fillRect(headX + 4, headY - 3, 2, 2, PAL.steelPeak);

  if (pose.slashArc) {
    const ox = handX + 4;
    const oy = handY - 4;
    for (let a = -1.3; a <= 0.65; a += 0.04) {
      const col = a > -0.15 ? PAL.steelPeak : (a > -0.6 ? PAL.torchCore : PAL.bloodBright);
      c.drawLine(ox + Math.cos(a) * 26, oy + Math.sin(a) * 26, ox + Math.cos(a) * 38, oy + Math.sin(a) * 38, col, 3);
    }
  }
  if (pose.slamShock) {
    c.fillRect(hipX - 24, 87, 48, 4, PAL.torchMid);
    c.fillRect(hipX - 16, 84, 32, 3, PAL.torchCore);
    c.fillRect(hipX - 8, 82, 16, 2, PAL.steelPeak);
  }
  if (pose.beamStart) {
    c.drawLine(headX + 6, headY - 2, 95, headY + (pose.beamDy ?? 14), PAL.torchCore, 4);
    c.drawLine(headX + 6, headY - 2, 95, headY + (pose.beamDy ?? 14), PAL.steelPeak, 2);
  }
  if (pose.phaseAura) {
    for (let k = 0; k < 20; k++) {
      const ang = (k / 20) * Math.PI * 2;
      const ax = Math.round(hipX + Math.cos(ang) * 28);
      const ay = Math.round(hipY - 16 + Math.sin(ang) * 32);
      c.fillRect(ax, ay, 3, 3, k % 2 === 0 ? PAL.jadeBright : PAL.torchCore);
    }
  }
  if (pose.hurt) c.applyHurtFlash(0.72);
  return c;
}

function generateBossAzrael() {
  const rows = [
    // r0: idle (4f)
    [ { hipX: 46, hipY: 67 }, { hipX: 46, hipY: 68, torsoDy: 1, headDy: 1 }, { hipX: 46, hipY: 68, torsoDy: 1, headDy: 1 }, { hipX: 46, hipY: 67 } ],
    // r1: walk (4f)
    [
      { hipX: 47, hipY: 66, lean: 3, fFootX: 10, bFootX: -9, capeDx: -4 },
      { hipX: 47, hipY: 67, lean: 3, fFootX: 3, bFootX: -3, capeDx: -5 },
      { hipX: 47, hipY: 66, lean: 3, fFootX: -8, bFootX: 9, capeDx: -4 },
      { hipX: 47, hipY: 67, lean: 3, fFootX: 3, bFootX: -4, capeDx: -3 },
    ],
    // r2: dual_blade_combo (6f)
    [
      { hipX: 42, hipY: 67, lean: -3, handDx: -4, handDy: -10, bladeAngle: -2.2, eclipseGlow: true },
      { hipX: 50, hipY: 66, lean: 6, fFootX: 12, bFootX: -10, handDx: 14, handDy: 1, bladeAngle: 0.25, slashArc: true, eclipseGlow: true },
      { hipX: 48, hipY: 68, lean: -2, offDx: 4, offDy: -10, offAngle: -2.0, handDx: 10, handDy: 6, bladeAngle: 0.9, eclipseGlow: true },
      { hipX: 54, hipY: 66, lean: 8, fFootX: 13, bFootX: -11, offDx: 14, offDy: 0, offAngle: -0.2, handDx: 16, handDy: 2, bladeAngle: -0.35, slashArc: true, eclipseGlow: true },
      { hipX: 50, hipY: 68, lean: 4, handDx: 12, handDy: 6, bladeAngle: 0.75 },
      { hipX: 46, hipY: 67, lean: 1, handDx: 10, handDy: 1, bladeAngle: 0.45 },
    ],
    // r3: eclipse_crescent (4f)
    [
      { hipX: 41, hipY: 68, lean: -4, handDx: -6, handDy: -8, bladeAngle: -2.5, eclipseGlow: true },
      { hipX: 51, hipY: 66, lean: 6, handDx: 15, handDy: -2, bladeAngle: -0.1, slashArc: true, eclipseGlow: true },
      { hipX: 50, hipY: 67, lean: 4, handDx: 13, handDy: 3, bladeAngle: 0.55 },
      { hipX: 46, hipY: 67, lean: 1, handDx: 10, handDy: 1, bladeAngle: 0.45 },
    ],
    // r4: abyssal_lunge (4f)
    [
      { hipX: 40, hipY: 70, lean: 5, handDx: -2, handDy: 2, bladeAngle: 2.8, eclipseGlow: true },
      { hipX: 54, hipY: 68, lean: 9, fFootX: 14, bFootX: -12, handDx: 16, handDy: -2, bladeAngle: 0.0, slashArc: true, eclipseGlow: true },
      { hipX: 55, hipY: 68, lean: 8, fFootX: 13, bFootX: -11, handDx: 16, handDy: 0, bladeAngle: 0.05, eclipseGlow: true },
      { hipX: 48, hipY: 67, lean: 2, handDx: 10, handDy: 2, bladeAngle: 0.5 },
    ],
    // r5: infernal_pillars (4f)
    [
      { hipX: 46, hipY: 67, lean: -1, offDx: -8, offDy: -14, offAngle: -1.6, handDx: 10, handDy: -14, bladeAngle: -1.6, eclipseGlow: true },
      { hipX: 46, hipY: 65, lean: -2, offDx: -8, offDy: -18, offAngle: -1.57, handDx: 10, handDy: -18, bladeAngle: -1.57, eclipseGlow: true, phaseAura: true },
      { hipX: 46, hipY: 66, lean: 0, offDx: -6, offDy: -12, offAngle: -1.57, handDx: 10, handDy: -12, bladeAngle: -1.57, eclipseGlow: true },
      { hipX: 46, hipY: 67, lean: 0, handDx: 10, handDy: 1, bladeAngle: 0.45 },
    ],
    // r6: apocalypse_slam (6f)
    [
      { hipX: 46, hipY: 67, airDy: -12, lean: -1, handDx: 4, handDy: -16, bladeAngle: -1.7, eclipseGlow: true },
      { hipX: 46, hipY: 67, airDy: -22, lean: -2, handDx: 0, handDy: -18, bladeAngle: -2.0, eclipseGlow: true, phaseAura: true },
      { hipX: 46, hipY: 67, airDy: -10, lean: 4, handDx: 10, handDy: -6, bladeAngle: 0.4, eclipseGlow: true },
      { hipX: 48, hipY: 71, lean: 6, handDx: 14, handDy: 12, bladeAngle: 0.7, slamShock: true, eclipseGlow: true },
      { hipX: 48, hipY: 72, lean: 5, handDx: 14, handDy: 13, bladeAngle: 0.8, slamShock: true },
      { hipX: 46, hipY: 67, lean: 1, handDx: 10, handDy: 2, bladeAngle: 0.5 },
    ],
    // r7: eclipse_beam (4f)
    [
      { hipX: 44, hipY: 67, lean: -2, handDx: 10, handDy: -8, bladeAngle: -0.4, eclipseGlow: true },
      { hipX: 46, hipY: 67, lean: 2, handDx: 13, handDy: -4, bladeAngle: 0.0, eclipseGlow: true, beamStart: true, beamDy: -8 },
      { hipX: 46, hipY: 67, lean: 3, handDx: 13, handDy: 0, bladeAngle: 0.2, eclipseGlow: true, beamStart: true, beamDy: 16 },
      { hipX: 46, hipY: 67, lean: 1, handDx: 10, handDy: 1, bladeAngle: 0.45 },
    ],
    // r8: phase_roar (4f)
    [
      { hipX: 46, hipY: 71, lean: 2, torsoDy: 3, handDx: 8, handDy: 6, bladeAngle: 0.9, eclipseGlow: true },
      { hipX: 46, hipY: 65, lean: -4, headDy: -3, offDx: -10, offDy: -14, offAngle: -2.2, handDx: 12, handDy: -14, bladeAngle: -0.9, eclipseGlow: true, phaseAura: true },
      { hipX: 46, hipY: 64, lean: -3, headDy: -4, offDx: -12, offDy: -16, offAngle: -2.4, handDx: 14, handDy: -16, bladeAngle: -0.7, eclipseGlow: true, phaseAura: true },
      { hipX: 46, hipY: 67, lean: 1, handDx: 10, handDy: 0, bladeAngle: 0.45, eclipseGlow: true },
    ],
    // r9: hurt (2f)
    [ { hipX: 42, hipY: 67, lean: -4, hurt: true }, { hipX: 43, hipY: 68, lean: -2 } ],
    // r10: death (6f)
    [ { deathStage: 0 }, { deathStage: 1 }, { deathStage: 2 }, { deathStage: 3 }, { deathStage: 4 }, { deathStage: 5 } ],
  ];

  const sheet = new PixelCanvas(576, 1056);
  for (let r = 0; r < rows.length; r++) {
    for (let col = 0; col < rows[r].length; col++) {
      sheet.blit(drawBossAzraelCell(rows[r][col]), col * 96, r * 96);
    }
  }
  writeSheetWithJson('boss_azrael_sheet', sheet, [96, 96], [48, 92], {
    idle:             { row: 0,  col_start: 0, frames: 4, fps: 6,  loop: true },
    walk:             { row: 1,  col_start: 0, frames: 4, fps: 8,  loop: true },
    dual_blade_combo: { row: 2,  col_start: 0, frames: 6, fps: 12, loop: false },
    eclipse_crescent: { row: 3,  col_start: 0, frames: 4, fps: 12, loop: false },
    abyssal_lunge:    { row: 4,  col_start: 0, frames: 4, fps: 12, loop: false },
    infernal_pillars: { row: 5,  col_start: 0, frames: 4, fps: 10, loop: false },
    apocalypse_slam:  { row: 6,  col_start: 0, frames: 6, fps: 12, loop: false },
    eclipse_beam:     { row: 7,  col_start: 0, frames: 4, fps: 10, loop: false },
    phase_roar:       { row: 8,  col_start: 0, frames: 4, fps: 8,  loop: false },
    hurt:             { row: 9,  col_start: 0, frames: 2, fps: 6,  loop: false },
    death:            { row: 10, col_start: 0, frames: 6, fps: 10, loop: false },
  });
}

function generateBiome3Projectiles() {
  // 1. projectile_blood_bolt.png (64x16, 4x1 of 16x16)
  const bolt = new PixelCanvas(64, 16);
  for (let f = 0; f < 4; f++) {
    const ox = f * 16;
    bolt.fillRect(ox + 1, 7, 5, 2, PAL.bloodDeep);
    bolt.fillEllipse(ox + 10, 8, 4.2 + (f % 2) * 0.4, 3.6, PAL.bloodMid);
    bolt.fillEllipse(ox + 10, 8, 2.5, 2.2, PAL.bloodBright);
    bolt.setPx(ox + 11, 8, PAL.steelPeak);
  }
  writeSheetWithJson('projectile_blood_bolt', bolt, [16, 16], [10, 8], {
    fly: { row: 0, col_start: 0, frames: 4, fps: 12, loop: true },
  });

  // 2. fx_blood_sigil.png (192x24, 4x1 of 48x24: warning glyph -> burst)
  const sigil = new PixelCanvas(192, 24);
  for (let f = 0; f < 4; f++) {
    const c = new PixelCanvas(48, 24);
    if (f < 2) {
      const col = f === 0 ? PAL.bloodMid : PAL.torchCore;
      c.fillRect(6, 20, 36, 2, PAL.bloodDeep);
      c.fillRect(10, 19, 28, 2, col);
      c.drawLine(18, 17, 30, 17, PAL.bloodBright, 1);
    } else {
      c.fillRect(8, 18, 32, 4, PAL.bloodMid);
      c.fillRect(14, 6, 20, 14, f === 2 ? PAL.bloodBright : PAL.torchCore);
      c.fillRect(20, 2, 8, 18, PAL.steelPeak);
    }
    sigil.blit(c, f * 48, 0);
  }
  writeSheetWithJson('fx_blood_sigil', sigil, [48, 24], [24, 22], {
    warning: { row: 0, col_start: 0, frames: 2, fps: 8,  loop: true },
    burst:   { row: 0, col_start: 2, frames: 2, fps: 14, loop: false },
  });

  // 3. projectile_eclipse_crescent.png (128x48, 4x1 of 32x48, tall 44px arc wave)
  const crescent = new PixelCanvas(128, 48);
  for (let f = 0; f < 4; f++) {
    const ox = f * 32;
    for (let a = -1.15; a <= 1.15; a += 0.05) {
      const rOut = 21;
      const rIn = 15;
      const x1 = ox + 10 + Math.cos(a) * rIn;
      const y1 = 24 + Math.sin(a) * rIn;
      const x2 = ox + 12 + Math.cos(a) * rOut;
      const y2 = 24 + Math.sin(a) * rOut;
      const col = Math.abs(a) < 0.35 ? PAL.steelPeak : (Math.abs(a) < 0.7 ? PAL.torchCore : PAL.bloodBright);
      crescent.drawLine(x1, y1, x2, y2, col, 2);
      crescent.setPx(x1 - 2, y1, PAL.b3Rim);
    }
  }
  writeSheetWithJson('projectile_eclipse_crescent', crescent, [32, 48], [16, 24], {
    fly: { row: 0, col_start: 0, frames: 4, fps: 14, loop: true },
  });

  // 4. projectile_shadow_orb.png (64x16, 4x1 of 16x16, Azrael seeking dark orb)
  const orb = new PixelCanvas(64, 16);
  for (let f = 0; f < 4; f++) {
    const ox = f * 16;
    const r = 4.6 + (f % 2) * 0.5;
    orb.fillEllipse(ox + 8, 8, r + 1.2, r + 1.2, PAL.bloodDeep);
    orb.fillEllipse(ox + 8, 8, r, r, PAL.b3Abyss);
    orb.fillEllipse(ox + 8, 8, 2.2, 2.2, PAL.bloodBright);
    orb.setPx(ox + 8 + (f % 2), 7, PAL.jadeCore);
  }
  writeSheetWithJson('projectile_shadow_orb', orb, [16, 16], [8, 8], {
    fly: { row: 0, col_start: 0, frames: 4, fps: 12, loop: true },
  });
}

// ---------------------------------------------------------------------------
// Main Execution
// ---------------------------------------------------------------------------
function main() {
  fs.mkdirSync(OUT_DIR, { recursive: true });

  // 1. Art Pass: Player
  generatePlayerArtPass();

  // 2. Art Pass: GĐ1 & GĐ2 Enemies
  generateShackledHuskArtPass();
  generateNightbloodBatArtPass();
  generateAshenCultistArtPass();
  generateFacelessWardenArtPass();
  generateBoneSpearmanArtPass();
  generateLanternWraithArtPass();
  generateBellCursedArtPass();
  generateAshenJudgeArtPass();
  generateMalakorMeta();

  // 3. Biome 3 ("Thánh Điện Lò Ngục") Environment, Props, Enemies, Elite & Boss Azrael
  generateInfernalTileset();
  generateBiome3ParallaxFar();
  generateBiome3ParallaxMid();
  generateEmberGrate();
  generateHellGateFinal();
  generateLoreTablet();
  generateCinderKnight();
  generateWickLeech();
  generateBloodAcolyte();
  generateObsidianGoliath();
  generateObsidianGatekeeper();
  generateBossAzrael();
  generateBiome3Projectiles();

  console.log(`[Hell Gate GĐ3] Generated Art Pass + Biome 3 assets & JSON metadata in: ${OUT_DIR}`);
}

main();
