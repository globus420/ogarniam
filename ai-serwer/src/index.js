// Pośrednik AI dla aplikacji Ogarniam. Trzyma klucz OpenRouter po stronie serwera i pilnuje limitów.
// Nie zapisuje treści rozmów: liczniki znają tylko skrót urządzenia i liczbę wiadomości z danego dnia.
import { DurableObject } from 'cloudflare:workers';

// Jeden model do wszystkiego, także do zdjęć. Zmienisz go polem MODEL w wrangler.jsonc.
const MODEL = 'deepseek/deepseek-v4.1-flash-1214';
// Odpowiada tylko wtedy, gdy głównego modelu nie da się teraz użyć
const SPARE = { text: 'openai/gpt-oss-120b', image: 'google/gemini-2.5-flash-lite' };
// Najwyższa cena za milion tokenów w dolarach. Droższych dostawców tego samego modelu omijamy.
const MAX_PRICE = { prompt: 0.2, completion: 0.8 };
const out = (status, body) => new Response(JSON.stringify(body), { status, headers: { 'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store' } });
const fail = (status, code) => out(status, { error: { code } });
const num = (v, d) => (Number(v) > 0 ? Number(v) : d);

export class Licznik extends DurableObject {
  // Zwraca false, gdy któryś z liczników przekroczył dzisiejszy limit
  async wez(day, list) {
    const now = (await this.ctx.storage.get('dzien')) === day;
    if (!now) { await this.ctx.storage.deleteAll(); await this.ctx.storage.put('dzien', day); }
    const counts = [];
    for (const [key, limit] of list) {
      const n = (await this.ctx.storage.get(key)) || 0;
      if (n >= limit) return false;
      counts.push([key, n + 1]);
    }
    for (const [key, n] of counts) await this.ctx.storage.put(key, n);
    return true;
  }
}

async function short(text) {
  const sum = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return [...new Uint8Array(sum)].slice(0, 9).map(b => b.toString(16).padStart(2, '0')).join('');
}

// Przepuszczamy tylko zwykłą rozmowę: role, tekst i najwyżej jedno małe zdjęcie
export function clean(body) {
  if (!body || !Array.isArray(body.messages) || !body.messages.length || body.messages.length > 40) return null;
  let size = 0, images = 0;
  const messages = [];
  for (const m of body.messages) {
    if (!m || !['system', 'user', 'assistant'].includes(m.role)) return null;
    if (typeof m.content === 'string') { size += m.content.length; messages.push({ role: m.role, content: m.content }); continue; }
    if (!Array.isArray(m.content) || m.role !== 'user') return null;
    const parts = [];
    for (const p of m.content) {
      if (p?.type === 'text' && typeof p.text === 'string') { size += p.text.length; parts.push({ type: 'text', text: p.text }); }
      else if (p?.type === 'image_url' && /^data:image\/jpeg;base64,[A-Za-z0-9+/=]+$/.test(p.image_url?.url || '') && p.image_url.url.length < 700000) { images++; parts.push({ type: 'image_url', image_url: { url: p.image_url.url } }); }
      else return null;
    }
    messages.push({ role: 'user', content: parts });
  }
  if (size > 32000 || images > 1) return null;
  return { image: images > 0, think: !images && !body.fast, messages, max_tokens: Math.min(3000, Math.max(50, Number(body.max_tokens) || 1000)) };
}

async function ask(env, model, q, spare) {
  const answer = await fetch('https://openrouter.ai/api/v1/chat/completions', {
    method: 'POST',
    headers: { authorization: 'Bearer ' + env.OPENROUTER_KEY, 'content-type': 'application/json', 'x-title': 'Ogarniam' },
    body: JSON.stringify({
      // Krótkie zastanowienie się wyraźnie poprawia odpowiedzi. Przy liczeniu kalorii liczy się szybkość, więc go nie ma.
      model, messages: q.messages, max_tokens: q.max_tokens + (q.think || spare ? 1500 : 0),
      // Bez dostawców, którzy uczą się na rozmowach. Z pozostałych bierzemy najtańszego.
      provider: { data_collection: 'deny', sort: 'price', ...(model.startsWith('google/gemini-3') ? {} : { max_price: MAX_PRICE }) },
      reasoning: q.think || (spare && !q.image) ? { effort: 'low' } : { enabled: false }
    })
  });
  const json = await answer.json().catch(() => null);
  const text = json?.choices?.[0]?.message?.content;
  return { ok: answer.ok && typeof text === 'string' && text.trim().length > 0, status: answer.status, text, model: json?.model };
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === 'GET' && url.pathname === '/') return out(200, { ogarniam: 1, gotowe: !!env.OPENROUTER_KEY });
    if (request.method !== 'POST' || url.pathname !== '/czat') return fail(404, 'nie_ma');
    if (!env.OPENROUTER_KEY) return fail(503, 'brak_klucza');
    const text = await request.text();
    if (text.length > 800000) return fail(413, 'za_duze');
    let body = null;
    try { body = clean(JSON.parse(text)); } catch { /* zly JSON */ }
    if (!body) return fail(400, 'zle_zapytanie');
    const device = request.headers.get('x-ogarniam') || '';
    if (!/^[A-Za-z0-9-]{16,64}$/.test(device)) return fail(400, 'brak_urzadzenia');
    const day = new Date().toISOString().slice(0, 10);
    const counter = env.LICZNIK.get(env.LICZNIK.idFromName('dzien'));
    const ok = await counter.wez(day, [
      ['wszyscy', num(env.LIMIT_RAZEM, 400)],
      ['u:' + await short(device), num(env.LIMIT_OSOBA, 60)],
      ['a:' + await short((request.headers.get('cf-connecting-ip') || '') + day), num(env.LIMIT_OSOBA, 60) * 3]
    ]);
    if (!ok) return fail(429, 'limit_dnia');
    const proba = { g35: 'google/gemini-3.5-flash-lite', g31: 'google/gemini-3.1-flash-lite' }[request.headers.get('x-proba')];
    let r = await ask(env, proba || env.MODEL || MODEL, body, false);
    if (!r.ok && ![401, 402, 403].includes(r.status)) r = await ask(env, body.image ? SPARE.image : SPARE.text, body, true);
    // Szczegóły konta właściciela nie wychodzą na zewnątrz
    if (!r.ok) return fail(r.status === 402 ? 402 : r.status === 429 ? 429 : 502, r.status === 402 ? 'brak_srodkow' : 'openrouter');
    return out(200, { model: r.model, choices: [{ message: { content: r.text } }] });
  }
};
