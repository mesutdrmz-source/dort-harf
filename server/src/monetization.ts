import crypto from 'crypto';
import { ALL_JOKERS, JokerId } from './types';

export interface AkcePackDefinition {
  id: string;
  title: string;
  akceAmount: number;
  badge?: string;
  fallbackPriceTry: string;
}

/**
 * 4 Oyun Akçesi packs (RevenueCat Consumable IAP).
 * Players spend Akçe freely on the exact jokers they want; matches remain
 * strictly Pay-to-Win-free (max 3 selected jokers, max 1 use each per match).
 */
export const AKCE_PACKS: readonly AkcePackDefinition[] = [
  {
    id: 'dort_harf_akce_100',
    title: 'Avuç Akçe',
    akceAmount: 100,
    fallbackPriceTry: '₺19,99',
  },
  {
    id: 'dort_harf_akce_300',
    title: 'Akçe Kesesi',
    akceAmount: 300,
    badge: '+%20 Avantaj',
    fallbackPriceTry: '₺49,99',
  },
  {
    id: 'dort_harf_akce_750',
    title: 'Tüccar Sandığı',
    akceAmount: 750,
    badge: 'En Popüler',
    fallbackPriceTry: '₺99,99',
  },
  {
    id: 'dort_harf_akce_2000',
    title: 'Hazine Sandığı',
    akceAmount: 2000,
    badge: 'En Avantajlı',
    fallbackPriceTry: '₺219,99',
  },
];

export const JOKER_AKCE_PRICES: Record<JokerId, number> = {
  extra_time: 30,
  hint: 35,
  pass: 40,
  pressure: 45,
  double_letter: 50,
};

export function findAkcePack(productId: string): AkcePackDefinition | undefined {
  const normalized = productId.split(':')[0].trim();
  return AKCE_PACKS.find((p) => p.id === normalized);
}

export function pickRandomJoker(seed?: string): JokerId {
  if (seed) {
    const hash = crypto.createHash('sha256').update(seed).digest();
    return ALL_JOKERS[hash[0] % ALL_JOKERS.length];
  }
  const idx = crypto.randomInt(0, ALL_JOKERS.length);
  return ALL_JOKERS[idx];
}

// --- Google AdMob Server-Side Verification (SSV) ---

interface AdMobVerifierKeysResponse {
  keys: Array<{ keyId: number; pem: string; base64: string }>;
}

let cachedAdMobKeys: { fetchedAt: number; map: Map<string, string> } | null = null;
const ADMOB_KEYS_URL = 'https://gstatic.com/admob/reward/verifier-keys.json';
const ADMOB_KEYS_TTL_MS = 24 * 60 * 60 * 1000;

async function getAdMobVerifierKeys(): Promise<Map<string, string>> {
  const now = Date.now();
  if (cachedAdMobKeys && now - cachedAdMobKeys.fetchedAt < ADMOB_KEYS_TTL_MS) {
    return cachedAdMobKeys.map;
  }

  const res = await fetch(ADMOB_KEYS_URL);
  if (!res.ok) {
    throw new Error(`Failed to fetch AdMob verifier keys: HTTP ${res.status}`);
  }
  const body = (await res.json()) as AdMobVerifierKeysResponse;
  const map = new Map<string, string>();
  for (const k of body.keys ?? []) {
    map.set(String(k.keyId), k.pem);
  }
  cachedAdMobKeys = { fetchedAt: now, map };
  return map;
}

/**
 * Verifies Google AdMob SSV ECDSA-SHA256 signature against the raw query string.
 * Per Google's spec, the signed payload is everything before `&signature=`.
 */
export async function verifyAdMobSsvSignature(params: {
  rawQueryString: string;
  signature: string;
  keyId: string;
  publicKeyPemOverride?: string;
}): Promise<boolean> {
  const sigIndex = params.rawQueryString.indexOf('&signature=');
  if (sigIndex <= 0) return false;

  const message = params.rawQueryString.slice(0, sigIndex);
  let pem = params.publicKeyPemOverride;

  if (!pem) {
    const keys = await getAdMobVerifierKeys();
    pem = keys.get(params.keyId);
  }
  if (!pem) return false;

  // AdMob encodes signature in URL-safe base64
  const normalizedBase64 = params.signature
    .replace(/-/g, '+')
    .replace(/_/g, '/');
  const sigBuffer = Buffer.from(normalizedBase64, 'base64');

  const verifier = crypto.createVerify('SHA256');
  verifier.update(message, 'utf8');
  verifier.end();

  try {
    return verifier.verify(pem, sigBuffer);
  } catch {
    return false;
  }
}

// --- RevenueCat Webhook Parsing ---

export interface RevenueCatWebhookPayload {
  api_version?: string;
  event?: {
    id?: string;
    type?: string;
    app_user_id?: string;
    product_id?: string;
    store?: string;
    environment?: string;
  };
}

export function verifyRevenueCatAuthHeader(
  authHeader: string | undefined,
  expectedSecret: string | undefined,
): boolean {
  const secret = (expectedSecret ?? '').trim();
  if (!secret) return true; // No secret configured -> dev/local mode
  if (!authHeader) return false;
  const token = authHeader.startsWith('Bearer ')
    ? authHeader.slice('Bearer '.length).trim()
    : authHeader.trim();
  if (token.length !== secret.length) return false;
  return crypto.timingSafeEqual(Buffer.from(token), Buffer.from(secret));
}
