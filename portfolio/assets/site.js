const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
document.getElementById('y').textContent=new Date().getFullYear();
const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{threshold:.08});
document.querySelectorAll('.reveal').forEach(el=>io.observe(el));
const box=document.getElementById('repos');
fetch('https://api.github.com/users/nodemse/repos?per_page=100&sort=updated')
 .then(r=>{if(!r.ok)throw 0;return r.json()})
 .then(list=>{
  const repos=list.filter(r=>!r.fork&&r.name!=='everary'&&r.name.toLowerCase()!=='nodemse.github.io')
   .sort((a,b)=>b.stargazers_count-a.stargazers_count||new Date(b.pushed_at)-new Date(a.pushed_at));
  box.innerHTML=repos.length?repos.map(r=>`<a class="repo" href="${esc(r.html_url)}" target="_blank" rel="noopener"><h3>${esc(r.name)}<span>${esc(r.language||'')}</span></h3><p>${esc(r.description||'')}</p></a>`).join(''):'<p class="state">D\'autres projets arrivent bientôt.</p>';
 })
 .catch(()=>{box.innerHTML='<p class="state">Impossible de charger mes dépôts. <a href="https://github.com/nodemse?tab=repositories">Les voir sur GitHub</a></p>'});
