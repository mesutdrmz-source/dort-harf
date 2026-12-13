import fs from 'fs';
import path from 'path';

export const TR_ALPHABET = 'ABCÇDEFGĞHIİJKLMNOÖPRSŞTUÜVYZ'.split('');

export function toUpperTr(input: string): string {
  let out = '';
  for (const ch of input) {
    switch (ch) {
      case 'i':
        out += 'İ';
        break;
      case 'ı':
        out += 'I';
        break;
      case 'ç':
        out += 'Ç';
        break;
      case 'ğ':
        out += 'Ğ';
        break;
      case 'ö':
        out += 'Ö';
        break;
      case 'ş':
        out += 'Ş';
        break;
      case 'ü':
        out += 'Ü';
        break;
      case 'â':
      case 'Â':
        out += 'A';
        break;
      case 'î':
      case 'Î':
        out += 'İ';
        break;
      case 'û':
      case 'Û':
        out += 'U';
        break;
      default:
        out += ch.toUpperCase();
    }
  }
  return out;
}

export function diffCount(a: string, b: string): number {
  const la = [...a];
  const lb = [...b];
  if (la.length !== lb.length) return -1;
  let diff = 0;
  for (let i = 0; i < la.length; i++) {
    if (la[i] !== lb[i]) diff++;
  }
  return diff;
}

interface RawDictJson {
  starters: string[];
  words: Record<string, string[]>;
}

/**
 * In-memory authoritative 4-letter TDK dictionary and 1-letter neighbor graph.
 */
export class ServerDictionary {
  readonly words: Set<string>;
  readonly starters: string[];
  readonly neighbors: Map<string, string[]>;

  constructor(jsonPath?: string) {
    const resolved =
      jsonPath ?? path.resolve(__dirname, '../../assets/data/tdk_4harf.json');
    const raw = JSON.parse(fs.readFileSync(resolved, 'utf8')) as RawDictJson;

    this.words = new Set(Object.keys(raw.words).map(toUpperTr));
    this.starters = raw.starters
      .map(toUpperTr)
      .filter((w) => this.words.has(w));
    this.neighbors = new Map();

    for (const w of this.words) {
      const letters = [...w];
      const list: string[] = [];
      for (let pos = 0; pos < 4; pos++) {
        const orig = letters[pos];
        for (const ch of TR_ALPHABET) {
          if (ch === orig) continue;
          letters[pos] = ch;
          const cand = letters.join('');
          if (this.words.has(cand)) list.push(cand);
        }
        letters[pos] = orig;
      }
      this.neighbors.set(w, list);
    }
  }

  isValidWord(word: string): boolean {
    return this.words.has(toUpperTr(word));
  }

  pickRandomStarter(): string {
    if (this.starters.length === 0) return 'HAVA';
    return this.starters[Math.floor(Math.random() * this.starters.length)];
  }

  unusedOneLetterNeighbors(word: string, usedWords: Set<string>): string[] {
    const upper = toUpperTr(word);
    const all = this.neighbors.get(upper) ?? [];
    return all.filter((w) => !usedWords.has(w));
  }

  unusedTwoLetterNeighbors(word: string, usedWords: Set<string>): string[] {
    const upper = toUpperTr(word);
    const out: string[] = [];
    for (const w of this.words) {
      if (usedWords.has(w)) continue;
      if (diffCount(upper, w) === 2) {
        out.push(w);
        if (out.length >= 25) break; // Plenty for smart bot selection
      }
    }
    return out;
  }

  findHintPosition(word: string, usedWords: Set<string>): number | null {
    const upper = toUpperTr(word);
    const unused = this.unusedOneLetterNeighbors(upper, usedWords);
    if (unused.length === 0) return null;

    const positions = new Set<number>();
    const base = [...upper];
    for (const cand of unused) {
      const cl = [...cand];
      for (let i = 0; i < 4; i++) {
        if (base[i] !== cl[i]) positions.add(i);
      }
    }
    const arr = Array.from(positions);
    return arr[Math.floor(Math.random() * arr.length)];
  }
}
