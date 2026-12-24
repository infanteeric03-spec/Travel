// Lógica del servicio, sin dependencias: recibe la base de datos (rpc) y el almacén (store).
const hex = b => [...new Uint8Array(b)].map(x => x.toString(16).padStart(2, '0')).join('');
export const sha = async t => hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(t)));
const ID = /^[A-Za-z0-9_-]{22}$/, KEY = /^[A-Za-z0-9_-]{43}$/;
const names = n => ['m', 't', ...Array.from({ length: n }, (_, i) => 'b' + i)];
export async function handle(req, { rpc, store, origins }) {
  const o = req.headers.get('origin') || '', ok = origins.includes(o);
  const H = { 'content-type': 'application/json', 'cache-control': 'no-store', vary: 'origin', ...(ok ? { 'access-control-allow-origin': o, 'access-control-allow-headers': 'content-type', 'access-control-allow-methods': 'POST' } : {}) };
  const out = (b, s = 200) => new Response(JSON.stringify(b), { status: s, headers: H });
  if (req.method === 'OPTIONS') return new Response(null, { status: 204, headers: H });
  if (req.method !== 'POST' || !ok) return out({ error: 'no' }, 403);
  let q; try { const t = await req.text(); if (t.length > 20000) throw 0; q = JSON.parse(t); } catch { return out({ error: 'peticion' }, 400); }
  try {
    for (const v of await rpc('viajes_caducados', {})) { await store.remove(names(v.fotos).map(n => v.id + '/' + n)); await rpc('viajes_borrar', { p_id: v.id }); }
    if (q.op === 'abrir') {
      if (!ID.test(q.id) || !KEY.test(q.prueba)) return out({ error: 'no' }, 404);
      const [r] = await rpc('viajes_intento', { p_id: q.id, p_huella: await sha(q.prueba) });
      if (r.estado !== 'ok') return out({ error: r.estado, quedan: r.quedan, segundos: r.segundos }, r.estado === 'no' ? 404 : 403);
      return out({ caduca: r.caduca, urls: await store.read(names(r.fotos).map(n => q.id + '/' + n), 3600) });
    }
    if (q.op === 'activar') {
      if (typeof q.codigo !== 'string' || !KEY.test(q.llave)) return out({ error: 'codigo' }, 403);
      const y = await rpc('viajes_activar', { p_codigo: await sha(q.codigo.trim().toUpperCase()), p_llave: await sha(q.llave) });
      return y ? out({ ok: 1 }) : out({ error: 'codigo' }, 403);
    }
    const d = KEY.test(q.llave || '') ? await rpc('viajes_dueno', { p_llave: await sha(q.llave) }) : null;
    if (!d) return out({ error: 'dueno' }, 401);
    if (q.op === 'lista') return out({ viajes: await rpc('viajes_lista', { p_dueno: d }) });
    if (!ID.test(q.id)) return out({ error: 'peticion' }, 400);
    if (q.op === 'crear') {
      const n = q.fotos, b = q.bytes;
      if (!KEY.test(q.prueba) || ![0, 7, 30].includes(q.dias) || !Number.isInteger(n) || n < 0 || n > 600 || !Number.isInteger(b) || b < 1 || b > 262144000) return out({ error: 'peticion' }, 400);
      const r = await rpc('viajes_crear', { p_dueno: d, p_id: q.id, p_huella: await sha(q.prueba), p_dias: q.dias, p_fotos: n, p_bytes: b });
      return r === 'ok' ? out({ ok: 1 }) : out({ error: r }, 409);
    }
    const n = await rpc('viajes_ver', { p_dueno: d, p_id: q.id });
    if (n == null) return out({ error: 'no' }, 404);
    if (q.op === 'subir') {
      const all = new Set(names(n)); if (!Array.isArray(q.archivos) || q.archivos.length > 40 || !q.archivos.every(a => all.has(a))) return out({ error: 'peticion' }, 400);
      return out({ urls: Object.fromEntries(await Promise.all(q.archivos.map(async a => [a, await store.write(q.id + '/' + a)]))) });
    }
    if (q.op === 'listo') return out({ ok: await rpc('viajes_listo', { p_dueno: d, p_id: q.id }) });
    if (q.op === 'desbloquear') return out({ ok: await rpc('viajes_desbloquear', { p_dueno: d, p_id: q.id }) });
    if (q.op === 'borrar') { await store.remove(names(n).map(a => q.id + '/' + a)); await rpc('viajes_borrar', { p_id: q.id }); return out({ ok: 1 }); }
    return out({ error: 'peticion' }, 400);
  } catch (e) { console.error(e?.message || e); return out({ error: 'servidor' }, 500); }
}
