// Статический сервер кор-прототипа «Rival Knight: Might and Shield» (ТЗ-1).
// Отдаёт каталог rival-knight/ на 0.0.0.0:3000 без сборщика (ТДД §2):
// Точка входа — /Prototype/; остальное — статика из rival-knight/. Кэш отключён,
// чтобы правка config/*.json Продюсером подхватывалась перезапуском страницы.
'use strict';
const http = require('http');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, '..', 'rival-knight');
const PORT = 3000;

// Точка входа прототипа — /Prototype/ (как в репозитории, ТЗ-1 §2 п.1).
// Корень '/' отдаёт страницу-редирект (HTTP 200), чтобы относительные пути
// ES-модулей и fetch конфигов резолвились от /Prototype/.
const REDIRECT_HTML = `<!DOCTYPE html><html lang="ru"><head><meta charset="utf-8">
<title>Rival Knight — переход к прототипу</title>
<script>location.replace('/Prototype/');</script>
<style>body{background:#05070a;color:#8a919c;font-family:sans-serif;display:flex;height:100vh;align-items:center;justify-content:center}</style>
</head><body>Открываю прототип…</body></html>`;

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.ico': 'image/x-icon',
  '.md': 'text/markdown; charset=utf-8',
};

const server = http.createServer((req, res) => {
  try {
    if (req.url === '/' || req.url.startsWith('/?')) {
      res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' });
      res.end(REDIRECT_HTML);
      return;
    }
    let urlPath = decodeURIComponent(new URL(req.url, 'http://x').pathname);
    if (urlPath.endsWith('/')) urlPath += 'index.html';
    const filePath = path.normalize(path.join(ROOT, urlPath));
    if (!filePath.startsWith(ROOT)) throw Object.assign(new Error('forbidden'), { code: 'EACCES' });
    let data;
    try { data = fs.readFileSync(filePath); } catch (e) { throw Object.assign(new Error('not found'), { code: 'ENOENT' }); }
    const ext = path.extname(filePath).toLowerCase();
    res.writeHead(200, {
      'Content-Type': MIME[ext] || 'application/octet-stream',
      'Cache-Control': 'no-store', // конфиги правятся без программиста — всегда свежие (ТЗ-1, чек №2)
    });
    res.end(data);
  } catch (e) {
    res.writeHead(e.code === 'ENOENT' ? 404 : 403, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('404: ' + e.message);
  }
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`[serve] Rival Knight prototype on http://0.0.0.0:${PORT}/ (canonical: /Prototype/)`);
});
