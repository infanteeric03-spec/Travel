/* Abre la app sin conexión. Guarda de una vez la página y sus archivos, siempre de la misma versión.
   No toca nada de otros sitios (calles, rutas, viajes compartidos) ni guarda fotos: esas ya están en IndexedDB. */
const V='mapa-184561b08d',FILES=["./", "manifest.webmanifest", "icono-192.png", "icono-512.png", "mundo.json?1a1bd88d01", "ciudades.csv?9d7ab796d3", "detalle.csv?1afcb13ca7", "librerias/bricolage.woff2?183c5d98c5", "librerias/exifr.js?2bd0511778", "librerias/instrument-400.woff2?9a91efaa35", "librerias/instrument-600.woff2?efb770916e", "librerias/overpass-400.woff2?f835f9c7e1", "librerias/overpass-600.woff2?34c3c4df94", "librerias/overpass-800.woff2?8f91d294b3", "librerias/zip.js?30ff522003"],MUS=["musica/amanecer.mp3?279222e6c2", "musica/aventura.mp3?3ed365ce04", "musica/cafe.mp3?b8ccce1bcf", "musica/caribe.mp3?e95d584931", "musica/carretera.mp3?ef96976797", "musica/ciudad.mp3?af2398bc56", "musica/costa.mp3?4eaded6613", "musica/montana.mp3?d661846a69", "musica/recuerdos.mp3?5cd73ab84b", "musica/vuelo.mp3?661d7101ff"],HOME=new URL('./',self.location).pathname;
self.addEventListener('install',e=>e.waitUntil((async()=>{const c=await caches.open(V);
  await Promise.all(FILES.map(async f=>{let r;for(const k of(await caches.keys()).filter(k=>k!=V&&k.startsWith('mapa-')))if(f.includes('?')&&(r=await(await caches.open(k)).match(f)))break;
    if(!r){r=await fetch(new Request(f,{cache:'no-cache'}));if(!r.ok)throw Error(f)}
    /* si aún llega la página anterior, no se mezcla con los archivos nuevos: se reintenta en la próxima visita */
    if(f=='./'){const x=await r.clone().text();if(!FILES.every(k=>!k.includes('?')||x.includes(k)))throw Error('versión')}
    await c.put(f,r)}));await self.skipWaiting()})()));
self.addEventListener('activate',e=>e.waitUntil((async()=>{for(const k of await caches.keys())if(k.startsWith('mapa-')&&k!=V)await caches.delete(k);{const c=await caches.open('musica');for(const r of await c.keys())if(!MUS.some(m=>r.url.endsWith(m)))await c.delete(r)}await self.clients.claim()})()));
const copy=async k=>(await caches.open(V)).match(k);
self.addEventListener('fetch',e=>{const q=e.request,u=new URL(q.url);if(q.method!='GET'||u.origin!=self.location.origin||!u.pathname.startsWith(HOME))return;
  const p=u.pathname.slice(HOME.length);
  /* la página: primero la red, para tener la última versión; si no responde en 4 s, la guardada */
  if(q.mode=='navigate'){if(p&&p!='index.html')return;
    e.respondWith((async()=>{const old=await copy('./');if(!old)return fetch(q);let t;const net=fetch(q,{cache:'no-cache'}).then(r=>{if(!r.ok)throw 0;return r});
      try{return await Promise.race([net,new Promise((_,n)=>t=setTimeout(n,4000))])}catch{net.catch(()=>{});return old}finally{clearTimeout(t)}})());return}
  /* melodías: se guardan la primera vez que suenan */
  if(MUS.includes(p+u.search)){e.respondWith(caches.open('musica').then(async c=>{const k=await c.match(p+u.search);if(k)return k;const r=await fetch(q);if(r.status==200)await c.put(p+u.search,r.clone()).catch(()=>{});return r}));return}
  if(FILES.includes(p+u.search))e.respondWith(copy(p+u.search).then(r=>r||fetch(q)));
});
