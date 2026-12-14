export class HttpError extends Error {
  constructor(status, message, field) {
    super(message);
    this.status = status;
    this.field = field;
  }
}

export const badRequest = (message, field) => new HttpError(400, message, field);
export const notFound = (message) => new HttpError(404, message);

/** Бүхэл тоо шалгана. required=false бол утга байхгүй үед fallback буцаана. */
export function int(value, field, { min, max, required = false, fallback } = {}) {
  if (value === undefined || value === null || value === '') {
    if (required) throw badRequest(`${field} заавал байх ёстой.`, field);
    return fallback;
  }
  const n = typeof value === 'string' ? Number(value) : value;
  if (!Number.isInteger(n)) throw badRequest(`${field} бүхэл тоо байх ёстой.`, field);
  if (min !== undefined && n < min) throw badRequest(`${field} ${min}-ээс бага байж болохгүй.`, field);
  if (max !== undefined && n > max) throw badRequest(`${field} ${max}-ээс их байж болохгүй.`, field);
  return n;
}

/** Хоосон биш текст шалгана. nullable=true бол null зөвшөөрнө. */
export function text(value, field, { required = false, nullable = false } = {}) {
  if (value === undefined) {
    if (required) throw badRequest(`${field} заавал байх ёстой.`, field);
    return undefined;
  }
  if (value === null) {
    if (nullable) return null;
    throw badRequest(`${field} хоосон байж болохгүй.`, field);
  }
  if (typeof value !== 'string' || value.trim() === '') {
    throw badRequest(`${field} хоосон биш текст байх ёстой.`, field);
  }
  return value.trim();
}

/** Жагсаалтыг хуудаслана: ?page=1&limit=10 (limit ≤ 50). */
export function paginate(items, query) {
  const page = int(query.page, 'page', { min: 1, fallback: 1 });
  const limit = int(query.limit, 'limit', { min: 1, max: 50, fallback: 10 });
  const total = items.length;
  return {
    data: items.slice((page - 1) * limit, page * limit),
    meta: { page, limit, total, pages: Math.ceil(total / limit) },
  };
}
