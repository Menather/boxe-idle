// Compteur d'étapes de One Round at a Time, à coller dans un Worker Cloudflare (counter/README.md).
// Le jeu envoie POST /version/étape, sans rien d'autre. Un total par jour, version et étape grimpe de 1.
// Ni adresse IP, ni appareil, ni identifiant : rien de tout cela n'est lu ici.
const STEPS = ['start', 'fight', 'min5', 'min15', 'min30', 'gala', 'dare', 'title'];
const ADD = `INSERT INTO totals (day, version, step, count) VALUES (date('now'), ?1, ?2, 1)
  ON CONFLICT (day, version, step) DO UPDATE SET count = count + 1`;

function answer(status) {
  return new Response(null, { status, headers: { 'Access-Control-Allow-Origin': '*', 'Access-Control-Allow-Methods': 'POST',
    'Access-Control-Allow-Headers': '*', 'Access-Control-Max-Age': '86400', 'Cache-Control': 'no-store' } });
}

export default {
  async fetch(request, env) {
    if (request.method === 'OPTIONS') return answer(204);
    if (request.method === 'GET') return new Response('Le compteur est en ligne.\n');
    const found = /^\/([1-9]\.\d{1,2}\.\d{1,2})\/([a-z0-9]+)$/.exec(new URL(request.url).pathname);
    if (request.method !== 'POST' || !found || !STEPS.includes(found[2])) return answer(400);
    try {
      await env.DB.prepare(ADD).bind(found[1], found[2]).run();
      return answer(204);
    } catch {
      // Base absente, ou limite du jour atteinte : le jeu réessaiera plus tard.
      return answer(503);
    }
  },
};
