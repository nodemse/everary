// Relais de la version web d'Everary (Cloudflare Workers, offre gratuite).
// Un navigateur ne peut pas lire certains serveurs de jw.org : ce relais refait la requête
// et ajoute l'autorisation. Il ne sert que ces serveurs, en lecture, et que pour Everary.
//
// Installation : dash.cloudflare.com > Workers & Pages > Create > Worker, coller ce fichier,
// déployer, puis construire le web avec EVERARY_PROXY=https://<nom>.<compte>.workers.dev

const HOSTS = new Set(['app.jw-cdn.org', 'cfp2.jw-cdn.org', 'cms-imgp.jw-cdn.org', 'www.jw.org', 'jw.org', 'wol.jw.org']);
const ORIGINS = new Set(['https://nodemse.github.io']);

export default {
  async fetch(request) {
    const origin = request.headers.get('Origin') ?? '';
    const cors = {
      'Access-Control-Allow-Origin': origin,
      'Access-Control-Allow-Methods': 'GET, HEAD, OPTIONS',
      'Access-Control-Allow-Headers': '*',
      'Access-Control-Expose-Headers': 'Content-Length, Content-Range, ETag, Date',
      Vary: 'Origin',
    };
    if (!ORIGINS.has(origin)) return new Response('Origine refusée', { status: 403 });
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
    if (request.method !== 'GET' && request.method !== 'HEAD') return new Response('Lecture seule', { status: 405, headers: cors });

    const url = new URL(request.url);
    const [, host, ...path] = url.pathname.split('/');
    if (!HOSTS.has(host)) return new Response('Hôte refusé', { status: 403, headers: cors });

    const headers = new Headers();
    for (const name of ['Accept', 'Accept-Language', 'Range', 'If-None-Match']) {
      if (request.headers.has(name)) headers.set(name, request.headers.get(name));
    }
    const response = await fetch(`https://${host}/${path.join('/')}${url.search}`, { method: request.method, headers });
    const out = new Response(response.body, response);
    for (const [name, value] of Object.entries(cors)) out.headers.set(name, value);
    out.headers.delete('Set-Cookie');
    return out;
  },
};
