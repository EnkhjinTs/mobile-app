// Movie API-ийн тест. Ажиллуулах: npm test
import assert from 'node:assert/strict';
import { mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { after, before, describe, test } from 'node:test';

// Жинхэнэ data/db.json-д хүрэхгүйн тулд түр хавтас ашиглана.
const dataDir = mkdtempSync(join(tmpdir(), 'kinogo-test-'));
process.env.KINOGO_DATA_DIR = dataDir;
const { default: app } = await import('../src/app.js');

let server;
let base;

before(async () => {
  await new Promise((resolve) => {
    server = app.listen(0, resolve);
  });
  base = `http://localhost:${server.address().port}`;
});

after(() => {
  server.close();
  rmSync(dataDir, { recursive: true, force: true });
});

async function call(method, path, body) {
  const res = await fetch(base + path, {
    method,
    headers: { 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await res.text();
  return { status: res.status, body: text ? JSON.parse(text) : null };
}

describe('Movie API', () => {
  let movieId;
  let reviewId;

  test('/health ажиллаж байна', async () => {
    const res = await call('GET', '/health');
    assert.equal(res.status, 200);
    assert.equal(res.body.status, 'ok');
  });

  test('эхний төрлүүд бэлэн байна', async () => {
    const res = await call('GET', '/genres?limit=50');
    assert.equal(res.status, 200);
    assert.ok(res.body.data.some((g) => g.name === 'Drama'));
  });

  test('кино нэмж, нэрээр нь хайж олно', async () => {
    const created = await call('POST', '/movies', {
      title: 'Interstellar',
      year: 2014,
      durationMin: 169,
      genreId: 15,
    });
    assert.equal(created.status, 201);
    movieId = created.body.id;

    const found = await call('GET', '/movies?q=interstellar&minYear=2014&maxYear=2014');
    assert.equal(found.body.meta.total, 1);
    assert.equal(found.body.data[0].id, movieId);
  });

  test('сэтгэгдэл бичих, засах, устгах (CRUD)', async () => {
    const created = await call('POST', `/movies/${movieId}/reviews`, {
      rating: 4,
      authorName: 'khaliun',
      comment: 'Гоё кино',
    });
    assert.equal(created.status, 201);
    reviewId = created.body.id;

    const updated = await call('PATCH', `/reviews/${reviewId}`, { rating: 5, comment: null });
    assert.equal(updated.status, 200);
    assert.equal(updated.body.rating, 5);
    assert.equal(updated.body.comment, null);

    const detail = await call('GET', `/movies/${movieId}`);
    assert.equal(detail.body.reviewCount, 1);

    const removed = await call('DELETE', `/reviews/${reviewId}`);
    assert.equal(removed.status, 204);

    const list = await call('GET', `/movies/${movieId}/reviews`);
    assert.equal(list.body.meta.total, 0);
  });

  test('буруу өгөгдөлд 400 буцаана', async () => {
    const res = await call('POST', `/movies/${movieId}/reviews`, { rating: 9, authorName: 'x' });
    assert.equal(res.status, 400);
    assert.equal(res.body.field, 'rating');
  });

  test('байхгүй кинонд 404 буцаана', async () => {
    const res = await call('GET', '/movies/9999');
    assert.equal(res.status, 404);
  });
});
