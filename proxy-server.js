const fs = require('fs');
const path = require('path');
const express = require('express');

// Carrega variáveis do ficheiro .env local caso não estejam definidas no ambiente
function loadDotEnv() {
  const envPath = path.join(__dirname, '.env');
  if (!fs.existsSync(envPath)) return;
  const content = fs.readFileSync(envPath, 'utf8');
  for (const rawLine of content.split(/\r?\n/)) {
    const line = rawLine.trim();
    if (!line || line.startsWith('#')) continue;
    const eqIndex = line.indexOf('=');
    if (eqIndex <= 0) continue;
    const key = line.slice(0, eqIndex).trim();
    const value = line.slice(eqIndex + 1).trim().replace(/^['"]|['"]$/g, '');
    if (!process.env[key]) {
      process.env[key] = value;
    }
  }
}

loadDotEnv();

const app = express();
app.disable('x-powered-by');

const configuredOrigins = (process.env.ALLOWED_ORIGINS || '')
  .split(',')
  .map((o) => o.trim())
  .filter(Boolean);

const defaultAllowedOrigins = new Set([
  'https://dr-amigo.web.app',
  'https://dr-amigo.firebaseapp.com',
  ...configuredOrigins,
]);

function isAllowedOrigin(origin) {
  if (!origin) return false;
  if (defaultAllowedOrigins.has(origin)) return true;
  return /^http:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
}

app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');

  const origin = req.headers.origin;
  if (origin && isAllowedOrigin(origin)) {
    res.setHeader('Access-Control-Allow-Origin', origin);
    res.setHeader('Vary', 'Origin');
    res.setHeader('Access-Control-Allow-Methods', 'GET, OPTIONS');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
  }

  if (req.method === 'OPTIONS') {
    return res.sendStatus(204);
  }
  next();
});

const ALLOWED_KEYWORDS = new Set(['hospital', 'pharmacy', 'clinic', 'doctor']);

app.get('/api/places/nearby', async (req, res) => {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    return res.status(500).json({ error: 'Configuração de servidor incompleta.' });
  }

  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);
  const keyword = String(req.query.keyword || '').toLowerCase();

  if (
    !Number.isFinite(lat) || lat < -90 || lat > 90 ||
    !Number.isFinite(lng) || lng < -180 || lng > 180 ||
    !ALLOWED_KEYWORDS.has(keyword)
  ) {
    return res.status(400).json({ error: 'Parâmetros de pesquisa inválidos.' });
  }

  const upstreamUrl = new URL('https://maps.googleapis.com/maps/api/place/nearbysearch/json');
  upstreamUrl.searchParams.set('location', `${lat},${lng}`);
  upstreamUrl.searchParams.set('radius', '5000');
  upstreamUrl.searchParams.set('keyword', keyword);
  upstreamUrl.searchParams.set('key', apiKey);

  try {
    const response = await fetch(upstreamUrl, {
      method: 'GET',
      signal: AbortSignal.timeout(8000),
    });
    const data = await response.json();
    return res.status(response.status).json(data);
  } catch (err) {
    console.error('Erro ao consultar Google Places Nearby:', err.message);
    return res.status(502).json({ error: 'Falha ao contactar o serviço de mapas.' });
  }
});

app.get('/api/places/details', async (req, res) => {
  const apiKey = process.env.GOOGLE_MAPS_API_KEY;
  if (!apiKey) {
    return res.status(500).json({ error: 'Configuração de servidor incompleta.' });
  }

  const placeId = String(req.query.placeId || '').trim();
  if (!/^[A-Za-z0-9_-]{10,200}$/.test(placeId)) {
    return res.status(400).json({ error: 'Identificador de local inválido.' });
  }

  const upstreamUrl = new URL('https://maps.googleapis.com/maps/api/place/details/json');
  upstreamUrl.searchParams.set('place_id', placeId);
  upstreamUrl.searchParams.set('fields', 'formatted_phone_number');
  upstreamUrl.searchParams.set('key', apiKey);

  try {
    const response = await fetch(upstreamUrl, {
      method: 'GET',
      signal: AbortSignal.timeout(8000),
    });
    const data = await response.json();
    return res.status(response.status).json(data);
  } catch (err) {
    console.error('Erro ao consultar Google Places Details:', err.message);
    return res.status(502).json({ error: 'Falha ao contactar o serviço de mapas.' });
  }
});

const port = Number(process.env.PORT) || 3000;
app.listen(port, '127.0.0.1', () => {
  console.log(`Secure Places proxy server running on http://127.0.0.1:${port}`);
});
