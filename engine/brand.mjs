// Định danh thương hiệu ReelsLab và lớp tương thích ngược cho bản cài LumReels cũ (tập trung 1 chỗ để dễ soát).
// Ưu tiên khoá / biến môi trường / thư mục mới (REELSLAB_* / ~/.reelslab); chỉ đọc dự phòng bản cũ (LUMREELS_* / ~/.lumreels)
// khi khoá mới chưa đặt. Khi REELSLAB_HOME hoặc LUMREELS_HOME được đặt tường minh, KHÔNG rơi về ~/.lumreels thật.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const REPO_ROOT = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

export const APP_NAME = 'ReelsLab';
export const APP_SLUG = 'reelslab';
export const LEGACY_APP_SLUG = 'lumreels';

export const ENV_PREFIX = 'REELSLAB_';
export const LEGACY_ENV_PREFIX = 'LUMREELS_';

export const HOME_DIR_NAME = '.reelslab';
export const LEGACY_HOME_DIR_NAME = '.lumreels';

/** Tác giả chính thức dành riêng trong gói .lumpack (giữ cả bản cũ lẫn mới). */
export const OFFICIAL_PACK_AUTHORS = ['reelslab', 'lumreels', 'lumtek'];
export const RESERVED_PACK_AUTHORS = ['local', ...OFFICIAL_PACK_AUTHORS];

const hasVal = (env, key) => env != null && env[key] !== undefined && String(env[key]).trim() !== '';

/**
 * Đọc biến môi trường mới trước, không có mới rơi về biến cũ (hoặc mảng biến cũ).
 * Trả chuỗi nguyên bản trong env, hoặc undefined nếu đều chưa đặt / rỗng.
 */
export function envGet(primary, legacy = [], env = process.env) {
  if (hasVal(env, primary)) return env[primary];
  const alts = Array.isArray(legacy) ? legacy : legacy ? [legacy] : [];
  for (const k of alts) if (hasVal(env, k)) return env[k];
  return undefined;
}

/** Đọc REELSLAB_<suffix>, rơi về LUMREELS_<suffix>. */
export function brandEnv(suffix, env = process.env) {
  return envGet(ENV_PREFIX + suffix, LEGACY_ENV_PREFIX + suffix, env);
}

/** Trả danh sách tên biến anh em (REELSLAB_* ↔ LUMREELS_*) của 1 tên biến k. */
export function envCounterparts(key) {
  if (key.startsWith(ENV_PREFIX)) return [LEGACY_ENV_PREFIX + key.slice(ENV_PREFIX.length)];
  if (key.startsWith(LEGACY_ENV_PREFIX)) return [ENV_PREFIX + key.slice(LEGACY_ENV_PREFIX.length)];
  return [];
}

const isBrandEnvKey = (k) => k.startsWith(ENV_PREFIX) || k.startsWith(LEGACY_ENV_PREFIX);

/**
 * Đọc file .env ở gốc repo vào targetEnv (không ghi đè biến đã có, kể cả khi đặt bằng tên anh em cũ/mới).
 * onlyBrand=true: chỉ nạp các biến thương hiệu (REELSLAB_*, LUMREELS_*), không nạp khoá bí mật.
 */
export function loadDotEnv(root = REPO_ROOT, { targetEnv = process.env, onlyBrand = false } = {}) {
  const f = path.join(root, '.env');
  if (!fs.existsSync(f)) return;
  const preEnv = { ...targetEnv };
  for (const raw of fs.readFileSync(f, 'utf8').split(/\r?\n/)) {
    const line = raw.trim();
    if (!line || line.startsWith('#')) continue;
    const i = line.indexOf('=');
    if (i < 1) continue;
    const k = line.slice(0, i).trim();
    if (onlyBrand && !isBrandEnvKey(k)) continue;
    let v = line.slice(i + 1).trim();
    if ((v.startsWith('"') && v.endsWith('"')) || (v.startsWith("'") && v.endsWith("'"))) v = v.slice(1, -1);
    if (targetEnv[k] !== undefined) continue;
    if (envCounterparts(k).some((alt) => hasVal(preEnv, alt))) continue;
    targetEnv[k] = v;
  }
}

/**
 * Tạo bản sao env cho tiến trình con, nhân bản các biến REELSLAB_* ↔ LUMREELS_*
 * (ưu tiên tên mới nếu cả 2 cùng có) để tiến trình con (Node/Python) đọc tên nào cũng khớp.
 */
export function mirrorEnvForChild(env = process.env) {
  const out = { ...env };
  const suffixes = new Set();
  for (const k of Object.keys(out)) {
    if (k.startsWith(ENV_PREFIX)) suffixes.add(k.slice(ENV_PREFIX.length));
    else if (k.startsWith(LEGACY_ENV_PREFIX)) suffixes.add(k.slice(LEGACY_ENV_PREFIX.length));
  }
  for (const s of suffixes) {
    const cur = ENV_PREFIX + s;
    const leg = LEGACY_ENV_PREFIX + s;
    if (hasVal(out, cur)) {
      out[leg] = out[cur];
    } else if (hasVal(out, leg) && s !== 'HOME') {
      // Không tổng hợp REELSLAB_HOME khi chỉ có LUMREELS_HOME: app mới tự đọc LUMREELS_HOME,
      // và giữ phân biệt này để tiến trình con vẫn thấy giọng cũ ở ~/.lumreels/voices.
      out[cur] = out[leg];
    }
  }
  return out;
}

/**
 * Thư mục dữ liệu chính của người dùng: REELSLAB_HOME → LUMREELS_HOME → ~/.reelslab.
 * Đọc lại env mỗi lần gọi (test đổi env trong tiến trình).
 */
export function userHome(env = process.env) {
  const override = brandEnv('HOME', env);
  return path.resolve(override || path.join(os.homedir(), HOME_DIR_NAME));
}

/**
 * Thư mục dữ liệu bản cũ (~/.lumreels) để đọc tương thích.
 * Trả null khi REELSLAB_HOME hoặc LUMREELS_HOME được đặt tường minh (cô lập cho test / cấu hình riêng).
 */
export function legacyUserHome(env = process.env) {
  if (brandEnv('HOME', env)) return null;
  const legacy = path.resolve(path.join(os.homedir(), LEGACY_HOME_DIR_NAME));
  return legacy === userHome(env) ? null : legacy;
}

/** Thư mục giọng nhân bản chính: REELSLAB_VOICES_DIR → LUMREELS_VOICES_DIR → <userHome>/voices. */
export function voicesDir(env = process.env) {
  const override = brandEnv('VOICES_DIR', env);
  return path.resolve(override || path.join(userHome(env), 'voices'));
}

/**
 * Thư mục giọng nhân bản bản cũ (~/.lumreels/voices) để đọc tương thích.
 * Trả null khi đặt tường minh REELSLAB_VOICES_DIR / LUMREELS_VOICES_DIR hoặc REELSLAB_HOME mới (cô lập hoàn toàn).
 * Giữ đọc tương thích ~/.lumreels/voices khi chỉ đặt LUMREELS_HOME cũ (bản cũ vẫn lưu giọng ở ~/.lumreels/voices).
 */
export function legacyVoicesDir(env = process.env) {
  if (brandEnv('VOICES_DIR', env) || hasVal(env, 'REELSLAB_HOME')) return null;
  const legacy = path.resolve(path.join(os.homedir(), LEGACY_HOME_DIR_NAME, 'voices'));
  return legacy === voicesDir(env) ? null : legacy;
}
