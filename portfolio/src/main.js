import * as THREE from 'three';
import {EffectComposer} from 'three/examples/jsm/postprocessing/EffectComposer.js';
import {RenderPass} from 'three/examples/jsm/postprocessing/RenderPass.js';
import {UnrealBloomPass} from 'three/examples/jsm/postprocessing/UnrealBloomPass.js';
import {OutputPass} from 'three/examples/jsm/postprocessing/OutputPass.js';
import {RoomEnvironment} from 'three/examples/jsm/environments/RoomEnvironment.js';

const $=(s,r=document)=>r.querySelector(s), $$=(s,r=document)=>[...r.querySelectorAll(s)];
const reduce=matchMedia('(prefers-reduced-motion: reduce)').matches;
const C={amber:0xffc531,teal:0x3df5c8,coral:0xff4d79,gold:0xffe3a1,blue:0x5cc0ff,bg:0x07070a};

/* ---------- Renderer ---------- */
const canvas=$('#gl');
let renderer;
try{
  renderer=new THREE.WebGLRenderer({canvas,antialias:true,powerPreference:'high-performance'});
}catch(e){document.body.classList.add('no-gl');initUI();throw e}
renderer.setPixelRatio(Math.min(devicePixelRatio,1.6));
renderer.setSize(innerWidth,innerHeight);
renderer.toneMapping=THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure=1.05;

const scene=new THREE.Scene();
scene.background=new THREE.Color(C.bg);
scene.fog=new THREE.FogExp2(C.bg,0.036);
const pmrem=new THREE.PMREMGenerator(renderer);
scene.environment=pmrem.fromScene(new RoomEnvironment(),0.04).texture;
scene.environmentIntensity=0.35;

const camera=new THREE.PerspectiveCamera(55,innerWidth/innerHeight,0.1,400);
const composer=new EffectComposer(renderer);
composer.addPass(new RenderPass(scene,camera));
const bloom=new UnrealBloomPass(new THREE.Vector2(innerWidth,innerHeight),0.62,0.55,0.3);
composer.addPass(bloom);
composer.addPass(new OutputPass());

/* ---------- Helpers ---------- */
const rnd=(a,b)=>a+Math.random()*(b-a);
function glowTexture(){
  const c=document.createElement('canvas');c.width=c.height=256;
  const g=c.getContext('2d'),gr=g.createRadialGradient(128,128,0,128,128,128);
  gr.addColorStop(0,'rgba(255,255,255,1)');gr.addColorStop(.25,'rgba(255,255,255,.45)');
  gr.addColorStop(.6,'rgba(255,255,255,.08)');gr.addColorStop(1,'rgba(255,255,255,0)');
  g.fillStyle=gr;g.fillRect(0,0,256,256);
  return new THREE.CanvasTexture(c);
}
const glowTex=glowTexture();
function glow(color,size,opacity=1){
  const s=new THREE.Sprite(new THREE.SpriteMaterial({map:glowTex,color,transparent:true,opacity,blending:THREE.AdditiveBlending,depthWrite:false}));
  s.scale.set(size,size,1);return s;
}
const STEP=30;                 // distance entre deux mondes
const worlds=[0,1,2,3,4].map(i=>{const g=new THREE.Group();g.position.z=-i*STEP;scene.add(g);return g});

/* ---------- Étoiles ---------- */
{
  const n=3200,p=new Float32Array(n*3),col=new Float32Array(n*3),tmp=new THREE.Color();
  for(let i=0;i<n;i++){
    p[i*3]=rnd(-70,70);p[i*3+1]=rnd(-40,40);p[i*3+2]=rnd(30,-210);
    tmp.setHSL(Math.random()<.2?rnd(.05,.12):rnd(.55,.62),.5,rnd(.6,.95));
    col.set([tmp.r,tmp.g,tmp.b],i*3);
  }
  const g=new THREE.BufferGeometry();
  g.setAttribute('position',new THREE.BufferAttribute(p,3));g.setAttribute('color',new THREE.BufferAttribute(col,3));
  scene.add(new THREE.Points(g,new THREE.PointsMaterial({size:.12,vertexColors:true,transparent:true,opacity:.85,sizeAttenuation:true,depthWrite:false})));
}

/* ---------- Monde 0 · NO — Noam : nœud métallique ---------- */
const w0=worlds[0];
const knot=new THREE.Mesh(new THREE.TorusKnotGeometry(1.35,.4,300,36,2,3),
  new THREE.MeshPhysicalMaterial({color:0x1a1a22,metalness:1,roughness:.22,clearcoat:1,clearcoatRoughness:.15}));
const knotWire=new THREE.Mesh(new THREE.TorusKnotGeometry(1.35,.4,120,16,2,3),
  new THREE.MeshBasicMaterial({color:C.amber,wireframe:true,transparent:true,opacity:.16,blending:THREE.AdditiveBlending,depthWrite:false}));
knotWire.scale.setScalar(1.07);
const ringPts=(()=>{
  const n=1400,p=new Float32Array(n*3);
  for(let i=0;i<n;i++){const a=Math.random()*Math.PI*2,r=rnd(2.7,3.6);p[i*3]=Math.cos(a)*r;p[i*3+1]=rnd(-.35,.35);p[i*3+2]=Math.sin(a)*r}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(p,3));
  return new THREE.Points(g,new THREE.PointsMaterial({color:C.amber,size:.035,transparent:true,opacity:.9,blending:THREE.AdditiveBlending,depthWrite:false}));
})();
ringPts.rotation.x=.5;
const l0a=new THREE.PointLight(C.amber,90,0,2);l0a.position.set(3,2.5,3);
const l0b=new THREE.PointLight(C.teal,50,0,2);l0b.position.set(-3.5,-2,2);
const glow0=glow(C.amber,10,.35);
const obj0=new THREE.Group();obj0.add(knot,knotWire,ringPts,glow0);
w0.add(obj0,l0a,l0b);

/* ---------- Monde 1 · DE — Développement : réseau de cubes ---------- */
const w1=worlds[1],obj1=new THREE.Group();w1.add(obj1);
const N1=6,cubes=new THREE.InstancedMesh(new THREE.BoxGeometry(.3,.3,.3),new THREE.MeshBasicMaterial({color:0xffffff}),N1**3);
const cpos=[];{
  const c=new THREE.Color(),sp=.62,off=(N1-1)*sp/2;let k=0;
  for(let x=0;x<N1;x++)for(let y=0;y<N1;y++)for(let z=0;z<N1;z++){
    cpos.push([x*sp-off,y*sp-off,z*sp-off]);
    c.setHSL(.46+(x+y+z)/(N1*3)*.12,.85,.38);cubes.setColorAt(k++,c);
  }
}
obj1.add(cubes);
const frame=new THREE.LineSegments(new THREE.EdgesGeometry(new THREE.BoxGeometry(4.3,4.3,4.3)),
  new THREE.LineBasicMaterial({color:C.teal,transparent:true,opacity:.45,blending:THREE.AdditiveBlending}));
obj1.add(frame,glow(C.teal,9,.1));
const dummy=new THREE.Object3D();

/* ---------- Monde 2 · M — Musique : égaliseur circulaire ---------- */
const w2=worlds[2],obj2=new THREE.Group();w2.add(obj2);
const B=84,bars=new THREE.InstancedMesh(new THREE.BoxGeometry(.1,1,.1),new THREE.MeshBasicMaterial({color:0xffffff}),B);
{const c=new THREE.Color();for(let i=0;i<B;i++){c.setHSL(.97-.1*Math.abs(Math.sin(i/B*Math.PI)),.95,.6);bars.setColorAt(i,c)}}
obj2.add(bars);
const ring2=new THREE.Mesh(new THREE.RingGeometry(2.38,2.42,128),new THREE.MeshBasicMaterial({color:C.coral,transparent:true,opacity:.6,side:THREE.DoubleSide,blending:THREE.AdditiveBlending}));
const core2=new THREE.Mesh(new THREE.IcosahedronGeometry(.8,3),new THREE.MeshStandardMaterial({color:0x180a10,emissive:C.coral,emissiveIntensity:1.2,roughness:.4,metalness:.5,flatShading:true}));
const glow2=glow(C.coral,7,.22);
obj2.add(ring2,core2,glow2);obj2.rotation.set(-.35,.45,0);

/* ---------- Monde 3 · S — Spirituel : orbe de lumière ---------- */
const w3=worlds[3],obj3=new THREE.Group();w3.add(obj3);
const orb=new THREE.Mesh(new THREE.SphereGeometry(.8,64,64),new THREE.MeshBasicMaterial({color:C.gold}));
const halo=glow(C.gold,5.5,.8),halo2=glow(0xff9d3a,11,.12);
const rings=[1.7,2.3,3.0].map((r,i)=>{
  const m=new THREE.Mesh(new THREE.RingGeometry(r,r+.012,160),new THREE.MeshBasicMaterial({color:C.gold,transparent:true,opacity:.55-i*.12,side:THREE.DoubleSide,blending:THREE.AdditiveBlending,depthWrite:false}));
  m.rotation.set(rnd(.4,1.2),rnd(0,1),0);return m;
});
const rays=new THREE.Group();
for(let i=0;i<36;i++){
  const len=rnd(2,4.5),m=new THREE.Mesh(new THREE.PlaneGeometry(.025+Math.random()*.03,len),
    new THREE.MeshBasicMaterial({color:C.gold,transparent:true,opacity:rnd(.05,.2),blending:THREE.AdditiveBlending,depthWrite:false,side:THREE.DoubleSide}));
  const a=i/36*Math.PI*2;m.position.set(Math.cos(a)*(len/2+1),Math.sin(a)*(len/2+1),0);m.rotation.z=a-Math.PI/2;rays.add(m);
}
const rise=(()=>{
  const n=420,p=new Float32Array(n*3);
  for(let i=0;i<n;i++){p[i*3]=rnd(-5,5);p[i*3+1]=rnd(-5,5);p[i*3+2]=rnd(-3,3)}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(p,3));
  return new THREE.Points(g,new THREE.PointsMaterial({color:C.gold,size:.05,transparent:true,opacity:.9,blending:THREE.AdditiveBlending,depthWrite:false}));
})();
obj3.add(orb,halo,halo2,rays,rise,...rings);

/* ---------- Monde 4 · E — Électricité : arcs entre deux pylônes ---------- */
const w4=worlds[4],obj4=new THREE.Group();w4.add(obj4);
const metal=new THREE.MeshStandardMaterial({color:0x14161d,metalness:.95,roughness:.3});
const tops=[new THREE.Vector3(-2.3,1.9,0),new THREE.Vector3(2.3,1.9,0)];
tops.forEach(t=>{
  const p=new THREE.Mesh(new THREE.CylinderGeometry(.08,.34,4.4,6),metal);p.position.set(t.x,t.y-2.2,0);
  const e=new THREE.LineSegments(new THREE.EdgesGeometry(p.geometry),new THREE.LineBasicMaterial({color:C.blue,transparent:true,opacity:.5,blending:THREE.AdditiveBlending}));
  e.position.copy(p.position);
  const tip=new THREE.Mesh(new THREE.SphereGeometry(.17,24,24),new THREE.MeshBasicMaterial({color:0xdff3ff}));tip.position.copy(t);
  const g=glow(C.blue,2.6,.9);g.position.copy(t);
  obj4.add(p,e,tip,g);
});
const coil=new THREE.Mesh(new THREE.TorusGeometry(.9,.12,24,96),new THREE.MeshStandardMaterial({color:0x0a1018,emissive:C.blue,emissiveIntensity:1.4,metalness:.6,roughness:.3}));
coil.position.y=-.2;
const coil2=coil.clone();coil2.scale.setScalar(.55);
const grid=new THREE.GridHelper(14,28,C.blue,C.blue);grid.position.y=-2.4;
grid.material.transparent=true;grid.material.opacity=.18;grid.material.blending=THREE.AdditiveBlending;
const light4=new THREE.PointLight(C.blue,60,0,2);light4.position.set(0,1.5,2);
const glow4=glow(C.blue,9,.22);glow4.position.y=.8;
obj4.add(coil,coil2,grid,light4,glow4);
const arcs=[],AN=28;
for(let k=0;k<7;k++){
  const g=new THREE.BufferGeometry(),pos=new Float32Array(AN*3);
  g.setAttribute('position',new THREE.BufferAttribute(pos,3));
  const l=new THREE.Line(g,new THREE.LineBasicMaterial({color:k<3?0xffffff:C.blue,transparent:true,opacity:1,blending:THREE.AdditiveBlending,depthWrite:false}));
  l.frustumCulled=false;obj4.add(l);arcs.push({l,pos,amp:rnd(.35,.7)});
}
let arcClock=0;
function zap(){
  const [A,Bp]=tops;
  arcs.forEach(a=>{
    a.l.visible=Math.random()>.18;a.l.material.opacity=rnd(.35,1);
    for(let i=0;i<AN;i++){
      const t=i/(AN-1),e=Math.sin(t*Math.PI)*a.amp;
      a.pos[i*3]=A.x+(Bp.x-A.x)*t+(Math.random()-.5)*e;
      a.pos[i*3+1]=A.y+(Bp.y-A.y)*t+Math.sin(t*Math.PI)*(.3+Math.random()*.5)+(Math.random()-.5)*e;
      a.pos[i*3+2]=(Math.random()-.5)*e;
    }
    a.l.geometry.attributes.position.needsUpdate=true;
  });
  light4.intensity=rnd(25,110);
}

/* ---------- Disposition (desktop / mobile) ---------- */
const side=[1,-1,1,-1,1];        // côté de l'objet ; le texte est de l'autre côté
let narrow=false;
function layout(){
  narrow=innerWidth<860;
  const s=narrow?.62:1;
  [obj0,obj1,obj2,obj3,obj4].forEach((o,i)=>{
    o.position.x=narrow?0:side[i]*3.5;
    o.position.y=narrow?2.1:0;
    o.scale.setScalar(s*(i===2?.85:i===3?.8:1));
  });
  camera.aspect=innerWidth/innerHeight;camera.updateProjectionMatrix();
  renderer.setSize(innerWidth,innerHeight);composer.setSize(innerWidth,innerHeight);
}
layout();addEventListener('resize',layout);

/* ---------- Scroll → position de caméra ---------- */
const stops=$$('.world');
let stopY=[],pageEnd=0;
function measure(){
  stopY=stops.map(el=>el.offsetTop+el.offsetHeight/2-innerHeight/2);
  pageEnd=document.documentElement.scrollHeight-innerHeight;
}
addEventListener('resize',measure);addEventListener('load',measure);
measure();
const ease=t=>t*t*(3-2*t);
function stopFloat(y){
  if(y<=stopY[0])return 0;
  for(let i=0;i<stopY.length-1;i++){
    if(y<stopY[i+1])return i+ease((y-stopY[i])/(stopY[i+1]-stopY[i]));
  }
  return stopY.length-1;
}
const mouse={x:0,y:0,sx:0,sy:0};
addEventListener('pointermove',e=>{mouse.x=e.clientX/innerWidth*2-1;mouse.y=e.clientY/innerHeight*2-1});

let cur=0,roll=0,lastS=0;
const camTarget=new THREE.Vector3(),look=new THREE.Vector3();

/* ---------- Boucle ---------- */
const clock=new THREE.Clock();
function frame_(){
  const dt=Math.min(clock.getDelta(),.05),t=clock.elapsedTime*(reduce?.25:1);
  const y=scrollY;
  const s=stopFloat(y);
  const past=Math.max(0,y-(stopY[stopY.length-1]||0))/innerHeight;     // au-delà du dernier monde
  cur+=(s-cur)*(1-Math.exp(-dt*4.2));
  mouse.sx+=(mouse.x-mouse.sx)*(1-Math.exp(-dt*3));mouse.sy+=(mouse.y-mouse.sy)*(1-Math.exp(-dt*3));

  const zBase=-cur*STEP+9.2-past*3.2;
  camera.position.set(Math.sin(cur*1.3)*.9+mouse.sx*.55,.25+Math.cos(cur*.9)*.35-mouse.sy*.35,zBase);
  look.set(Math.sin(cur*1.3)*.2,0,zBase-9);camera.lookAt(look);
  if(!reduce){roll+=((s-lastS)*-.9-roll)*(1-Math.exp(-dt*6));camera.rotation.z+=roll*.08+Math.sin(cur*1.3)*.015}
  lastS=cur;

  worlds.forEach((g,i)=>{g.visible=Math.abs(cur-i)<1.25});
  // Monde 0
  knot.rotation.set(t*.18+mouse.sy*.3,t*.24+mouse.sx*.4,0);knotWire.rotation.copy(knot.rotation);
  ringPts.rotation.y=t*.12;glow0.material.opacity=.3+Math.sin(t*1.5)*.05;
  l0a.position.x=3+Math.sin(t*.7)*2;l0b.position.y=-2+Math.cos(t*.6)*1.5;

  // Monde 1
  obj1.rotation.set(t*.12,t*.18,0);
  for(let i=0;i<cpos.length;i++){
    const p=cpos[i],w=.55+.45*Math.sin(t*1.8+p[0]*1.1+p[1]*.8+p[2]*.9);
    dummy.position.set(p[0],p[1],p[2]);dummy.scale.setScalar(Math.max(.08,w));dummy.updateMatrix();cubes.setMatrixAt(i,dummy.matrix);
  }
  cubes.instanceMatrix.needsUpdate=true;

  // Monde 2
  const beat=Math.pow(Math.max(0,Math.sin(t*4.4)),6),beat2=Math.pow(Math.max(0,Math.sin(t*2.2+1)),3);
  for(let i=0;i<B;i++){
    const a=i/B*Math.PI*2,
      h=.25+.55*Math.abs(Math.sin(i*.42+t*2.1))*(.4+beat2)+.9*beat*Math.max(0,Math.sin(i*.18+t))+.25*Math.abs(Math.sin(i*1.7+t*5.3));
    dummy.position.set(Math.cos(a)*(2.55+h/2),Math.sin(a)*(2.55+h/2),0);
    dummy.rotation.set(0,0,a-Math.PI/2);dummy.scale.set(1,h,1);dummy.updateMatrix();bars.setMatrixAt(i,dummy.matrix);
  }
  dummy.rotation.set(0,0,0);
  bars.instanceMatrix.needsUpdate=true;
  core2.scale.setScalar(1+beat*.22);core2.rotation.set(t*.4,t*.55,0);glow2.material.opacity=.16+beat*.25;
  obj2.rotation.z=t*.05;

  // Monde 3
  orb.scale.setScalar(1+Math.sin(t*1.2)*.03);halo.material.opacity=.65+Math.sin(t*1.2)*.12;
  rays.rotation.z=t*.04;rings.forEach((r,i)=>{r.rotation.z=t*(.1+i*.07);r.rotation.x+=dt*.03*(i+1)});
  {const p=rise.geometry.attributes.position;for(let i=0;i<p.count;i++){let yy=p.getY(i)+dt*(.25+(i%5)*.06);if(yy>5)yy=-5;p.setY(i,yy)}p.needsUpdate=true}

  // Monde 4
  arcClock+=dt;if(arcClock>.055){arcClock=0;zap()}
  coil.rotation.set(t*.8,t*.5,0);coil2.rotation.set(-t*.9,t*.7,0);

  composer.render();
}
renderer.setAnimationLoop(frame_);
zap();
requestAnimationFrame(()=>requestAnimationFrame(()=>document.body.classList.add('ready')));

initUI();

/* ---------- Interface ---------- */
function initUI(){
  // apparition au scroll
  const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{threshold:.15});
  $$('.reveal').forEach(el=>io.observe(el));

  // rail de navigation des mondes
  const dots=$$('.rail a');
  const so=new IntersectionObserver(es=>es.forEach(e=>{
    if(e.isIntersecting){const i=+e.target.dataset.i;dots.forEach((d,k)=>d.classList.toggle('on',k===i))}
  }),{threshold:.5});
  $$('.world').forEach(w=>so.observe(w));
  const content=$('#contenu');
  if(content)new IntersectionObserver(es=>es.forEach(e=>$('.rail').classList.toggle('hide',e.isIntersecting)),{rootMargin:'0px 0px -60% 0px'}).observe(content);

  // inclinaison 3D des cartes
  $$('.tilt').forEach(el=>{
    el.addEventListener('pointermove',e=>{
      const r=el.getBoundingClientRect(),x=(e.clientX-r.left)/r.width-.5,y=(e.clientY-r.top)/r.height-.5;
      el.style.setProperty('--ry',(x*14).toFixed(2)+'deg');el.style.setProperty('--rx',(-y*14).toFixed(2)+'deg');
      el.style.setProperty('--gx',(x+.5)*100+'%');el.style.setProperty('--gy',(y+.5)*100+'%');
    });
    el.addEventListener('pointerleave',()=>{el.style.setProperty('--rx','0deg');el.style.setProperty('--ry','0deg')});
  });
  $('#y').textContent=new Date().getFullYear();
  loadRepos();
}

/* ---------- Dépôts GitHub ---------- */
function loadRepos(){
  const box=$('#repos');if(!box)return;
  const colors={Dart:'#00B4AB',JavaScript:'#f1e05a',TypeScript:'#3178c6',HTML:'#e34c26',CSS:'#563d7c',Python:'#3572A5',Kotlin:'#A97BFF',Java:'#b07219','C++':'#f34b7d',C:'#555',Shell:'#89e051','C#':'#178600',Swift:'#F05138'};
  const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  fetch('https://api.github.com/users/nodemse/repos?per_page=100&sort=updated')
    .then(r=>{if(!r.ok)throw 0;return r.json()})
    .then(list=>{
      const repos=list.filter(r=>!r.fork&&r.name!=='everary'&&r.name.toLowerCase()!=='nodemse.github.io')
        .sort((a,b)=>b.stargazers_count-a.stargazers_count||new Date(b.pushed_at)-new Date(a.pushed_at));
      if(!repos.length){box.innerHTML='<p class="state">D\'autres projets arrivent bientôt.</p>';return}
      box.innerHTML=repos.map((r,i)=>`
        <a class="repo tilt" href="${esc(r.html_url)}" target="_blank" rel="noopener">
          <span class="repo-n">${String(i+1).padStart(2,'0')}</span>
          <h3>${esc(r.name)}</h3>
          <p>${esc(r.description||'Pas de description pour le moment.')}</p>
          <div class="meta">
            ${r.language?`<span><i style="background:${colors[r.language]||'#888'}"></i>${esc(r.language)}</span>`:''}
            <span>★ ${r.stargazers_count}</span><span>⑂ ${r.forks_count}</span>
          </div>
        </a>`).join('');
      $$('.repo.tilt',box).forEach(el=>{
        el.addEventListener('pointermove',e=>{const r=el.getBoundingClientRect(),x=(e.clientX-r.left)/r.width-.5,y=(e.clientY-r.top)/r.height-.5;el.style.setProperty('--ry',(x*12)+'deg');el.style.setProperty('--rx',(-y*12)+'deg')});
        el.addEventListener('pointerleave',()=>{el.style.setProperty('--rx','0deg');el.style.setProperty('--ry','0deg')});
      });
    })
    .catch(()=>{box.innerHTML='<p class="state">Impossible de charger les dépôts. <a href="https://github.com/nodemse?tab=repositories">Voir sur GitHub →</a></p>'});
}
