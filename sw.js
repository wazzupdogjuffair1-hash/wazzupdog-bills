// network first, so updates reach everyone; cache is the offline fallback
self.addEventListener('fetch',e=>{if(e.request.method!='GET'||new URL(e.request.url).origin!=location.origin)return;e.respondWith(fetch(e.request.url,{cache:'no-cache'}).then(r=>{const c=r.clone();caches.open('w').then(x=>x.put(e.request,c));return r}).catch(()=>caches.match(e.request)))});
