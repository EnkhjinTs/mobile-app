import express from 'express';

import { db, nextId, save } from './db.js';
import { HttpError, badRequest, int, notFound, paginate, text } from './validate.js';

const app = express();
app.use(express.json());

// Flutter web (Chrome) өөр порт дээрээс дуудах тул CORS зөвшөөрнө.
app.use((req, res, next) => {
  res.set('Access-Control-Allow-Origin', '*');
  res.set('Access-Control-Allow-Methods', 'GET,POST,PATCH,DELETE,OPTIONS');
  res.set('Access-Control-Allow-Headers', 'Content-Type');
  if (req.method === 'OPTIONS') return res.sendStatus(204);
  next();
});

// Ирсэн хүсэлт бүрийг терминалд харуулна.
app.use((req, res, next) => {
  const started = Date.now();
  res.on('finish', () => {
    console.log(`${req.method} ${req.originalUrl} → ${res.statusCode} (${Date.now() - started}ms)`);
  });
  next();
});

// ---------- туслах функцууд ----------

const findGenre = (id) => db.genres.find((g) => g.id === id);
const findMovie = (id) => db.movies.find((m) => m.id === id);
const findReview = (id) => db.reviews.find((r) => r.id === id);
const reviewsOf = (movieId) => db.reviews.filter((r) => r.movieId === movieId);

function movieView(movie) {
  return { ...movie, genre: findGenre(movie.genreId) ?? null };
}

function movieDetailView(movie) {
  return { ...movieView(movie), reviewCount: reviewsOf(movie.id).length };
}

function getMovieOr404(idParam) {
  const id = int(idParam, 'id', { min: 1, required: true });
  const movie = findMovie(id);
  if (!movie) throw notFound('Кино олдсонгүй.');
  return movie;
}

const byNewest = (a, b) => b.createdAt.localeCompare(a.createdAt) || b.id - a.id;

// ---------- шалгалт ----------

app.get('/health', (req, res) => {
  res.json({ status: 'ok', movies: db.movies.length, reviews: db.reviews.length });
});

// ---------- төрөл ----------

app.get('/genres', (req, res) => {
  const genres = [...db.genres].sort((a, b) => a.name.localeCompare(b.name));
  res.json(paginate(genres, req.query));
});

app.post('/genres', (req, res) => {
  const name = text(req.body?.name, 'name', { required: true });
  if (db.genres.some((g) => g.name.toLowerCase() === name.toLowerCase())) {
    throw new HttpError(409, 'Ийм нэртэй төрөл аль хэдийн байна.', 'name');
  }
  const genre = { id: nextId('genre'), createdAt: new Date().toISOString(), name };
  db.genres.push(genre);
  save();
  res.status(201).json(genre);
});

// ---------- кино ----------

app.get('/movies', (req, res) => {
  const q = text(req.query.q, 'q')?.toLowerCase();
  const genreId = int(req.query.genreId, 'genreId', { min: 1 });
  const minYear = int(req.query.minYear, 'minYear', { min: 1 });
  const maxYear = int(req.query.maxYear, 'maxYear', { min: 1 });

  const movies = db.movies
    .filter((m) => !q || m.title.toLowerCase().includes(q))
    .filter((m) => genreId === undefined || m.genreId === genreId)
    .filter((m) => minYear === undefined || m.year >= minYear)
    .filter((m) => maxYear === undefined || m.year <= maxYear)
    .sort(byNewest)
    .map(movieView);

  res.json(paginate(movies, req.query));
});

app.get('/movies/:id', (req, res) => {
  res.json(movieDetailView(getMovieOr404(req.params.id)));
});

app.post('/movies', (req, res) => {
  const body = req.body ?? {};
  const genreId = int(body.genreId, 'genreId', { min: 1, required: true });
  if (!findGenre(genreId)) throw badRequest('Ийм төрөл олдсонгүй.', 'genreId');

  const movie = {
    id: nextId('movie'),
    createdAt: new Date().toISOString(),
    title: text(body.title, 'title', { required: true }),
    year: int(body.year, 'year', { min: 1900, required: true }),
    durationMin: int(body.durationMin, 'durationMin', { min: 1, required: true }),
    description: text(body.description, 'description', { nullable: true }) ?? null,
    genreId,
  };
  db.movies.push(movie);
  save();
  res.status(201).json(movieView(movie));
});

app.delete('/movies/:id', (req, res) => {
  const movie = getMovieOr404(req.params.id);
  db.movies = db.movies.filter((m) => m.id !== movie.id);
  db.reviews = db.reviews.filter((r) => r.movieId !== movie.id); // сэтгэгдлийг хамт устгана
  save();
  res.sendStatus(204);
});

// ---------- сэтгэгдэл ----------

app.get('/movies/:id/reviews', (req, res) => {
  const movie = getMovieOr404(req.params.id);
  res.json(paginate(reviewsOf(movie.id).sort(byNewest), req.query));
});

app.post('/movies/:id/reviews', (req, res) => {
  const movie = getMovieOr404(req.params.id);
  const body = req.body ?? {};
  const review = {
    id: nextId('review'),
    createdAt: new Date().toISOString(),
    rating: int(body.rating, 'rating', { min: 1, max: 5, required: true }),
    comment: text(body.comment, 'comment', { nullable: true }) ?? null,
    authorName: text(body.authorName, 'authorName', { required: true }),
    movieId: movie.id,
  };
  db.reviews.push(review);
  save();
  res.status(201).json(review);
});

app.patch('/reviews/:id', (req, res) => {
  const id = int(req.params.id, 'id', { min: 1, required: true });
  const review = findReview(id);
  if (!review) throw notFound('Сэтгэгдэл олдсонгүй.');

  const body = req.body ?? {};
  if (body.rating !== undefined) {
    review.rating = int(body.rating, 'rating', { min: 1, max: 5, required: true });
  }
  if (body.comment !== undefined) {
    review.comment = text(body.comment, 'comment', { nullable: true });
  }
  if (body.authorName !== undefined) {
    review.authorName = text(body.authorName, 'authorName', { required: true });
  }
  save();
  res.json(review);
});

app.delete('/reviews/:id', (req, res) => {
  const id = int(req.params.id, 'id', { min: 1, required: true });
  if (!findReview(id)) throw notFound('Сэтгэгдэл олдсонгүй.');
  db.reviews = db.reviews.filter((r) => r.id !== id);
  save();
  res.sendStatus(204);
});

// ---------- алдаа ----------

app.use((req, res) => {
  res.status(404).json({ message: `${req.method} ${req.path} гэсэн хаяг алга.` });
});

app.use((err, req, res, next) => {
  if (err instanceof HttpError) {
    return res.status(err.status).json({ message: err.message, ...(err.field && { field: err.field }) });
  }
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ message: 'JSON буруу бичигдсэн байна.' });
  }
  console.error(err);
  res.status(500).json({ message: 'Серверт алдаа гарлаа.' });
});

const PORT = Number(process.env.PORT) || 5000;
app.listen(PORT, '0.0.0.0', () => {
  console.log(`KinoGo Movie API ажиллаж байна:`);
  console.log(`  Энэ компьютер / Chrome:  http://localhost:${PORT}/health`);
  console.log(`  Android эмулятор:        http://10.0.2.2:${PORT}/health`);
});
