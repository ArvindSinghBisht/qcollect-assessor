const BACKEND = 'https://qcollect-backend.onrender.com';

const STATIC_EXT = /\.(js|mjs|css|map|png|jpg|jpeg|gif|svg|ico|webp|json|html|txt|frag|otf|ttf|woff2?|bin)$/i;

function isStatic(pathname) {
  if (pathname === '/' || pathname === '/index.html' || pathname === '/404.html') return true;
  if (pathname.startsWith('/assets/') || pathname.startsWith('/icons/') || pathname.startsWith('/canvaskit/')) return true;
  if (STATIC_EXT.test(pathname)) return true;
  if (pathname === '/flutter_service_worker.js' || pathname === '/manifest.json' || pathname === '/version.json' || pathname === '/favicon.png') return true;
  return false;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS' && !isStatic(url.pathname)) {
      return new Response(null, {
        status: 204,
        headers: {
          'Access-Control-Allow-Origin': url.origin,
          'Access-Control-Allow-Methods': 'GET,POST,PUT,PATCH,DELETE,OPTIONS',
          'Access-Control-Allow-Headers': 'Authorization, Content-Type, Accept, Origin, X-Requested-With, X-Project-Id',
          'Access-Control-Allow-Credentials': 'true',
          'Access-Control-Expose-Headers': 'Authorization',
          'Access-Control-Max-Age': '86400',
        },
      });
    }

    if (isStatic(url.pathname)) {
      return env.ASSETS.fetch(request);
    }

    const target = new URL(url.pathname + url.search, BACKEND);
    const headers = new Headers(request.headers);
    headers.set('Host', new URL(BACKEND).host);
    // Same-origin browser calls include Origin; strip so Spring CORS does not reject.
    headers.delete('origin');
    headers.delete('Origin');
    headers.delete('referer');
    headers.delete('Referer');
    headers.delete('cf-connecting-ip');
    headers.delete('cf-ipcountry');
    headers.delete('cf-ray');
    headers.delete('cf-visitor');
    headers.delete('x-forwarded-proto');
    headers.delete('x-real-ip');

    const init = {
      method: request.method,
      headers,
      redirect: 'manual',
    };
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      init.body = request.body;
    }

    const upstream = await fetch(target, init);
    const outHeaders = new Headers(upstream.headers);
    outHeaders.set('Access-Control-Allow-Origin', url.origin);
    outHeaders.set('Access-Control-Allow-Credentials', 'true');
    outHeaders.set('Access-Control-Expose-Headers', 'Authorization');
    return new Response(upstream.body, { status: upstream.status, statusText: upstream.statusText, headers: outHeaders });
  },
};
