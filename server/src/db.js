// Өгөгдлийг data/db.json файлд хадгална. Мэдээллийн сан суулгах шаардлагагүй.
import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

// Тестэд тусдаа хавтас ашиглахын тулд KINOGO_DATA_DIR-ээр сольж болно.
const DATA_DIR =
  process.env.KINOGO_DATA_DIR ?? join(dirname(fileURLToPath(import.meta.url)), '..', 'data');
const DB_FILE = join(DATA_DIR, 'db.json');

const SEED_GENRES = [
  'Action', 'Adventure', 'Animation', 'Comedy', 'Crime', 'Documentary',
  'Drama', 'Family', 'Fantasy', 'History', 'Horror', 'Music', 'Mystery',
  'Romance', 'Science Fiction', 'TV Movie', 'Thriller', 'War', 'Western', 'Other',
];

function createSeed() {
  const now = new Date().toISOString();
  return {
    nextId: { genre: SEED_GENRES.length + 1, movie: 1, review: 1 },
    genres: SEED_GENRES.map((name, i) => ({ id: i + 1, createdAt: now, name })),
    movies: [],
    reviews: [],
  };
}

function load() {
  if (!existsSync(DB_FILE)) {
    mkdirSync(DATA_DIR, { recursive: true });
    const seed = createSeed();
    writeFileSync(DB_FILE, JSON.stringify(seed, null, 2));
    console.log(`Шинэ мэдээллийн сан үүсгэлээ: ${DB_FILE}`);
    return seed;
  }
  return JSON.parse(readFileSync(DB_FILE, 'utf8'));
}

export const db = load();

/** Өөрчлөлтийг файлд бичнэ. Түр файлд бичээд солих тул тасарсан ч эвдрэхгүй. */
export function save() {
  const tmp = `${DB_FILE}.tmp`;
  writeFileSync(tmp, JSON.stringify(db, null, 2));
  renameSync(tmp, DB_FILE);
}

/** Тухайн төрлийн дараагийн ID. */
export function nextId(kind) {
  const id = db.nextId[kind];
  db.nextId[kind] = id + 1;
  return id;
}
