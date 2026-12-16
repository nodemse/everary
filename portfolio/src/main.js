import * as THREE from 'three';
import {RoomEnvironment} from 'three/examples/jsm/environments/RoomEnvironment.js';
import {RoundedBoxGeometry} from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';

const $=(s,r=document)=>r.querySelector(s),$$=(s,r=document)=>[...r.querySelectorAll(s)];
const reduce=matchMedia('(prefers-reduced-motion: reduce)').matches;
const BG=0xf1eadc, TIER=6.6;
const COL={terra:0xb85a38,sage:0x8da584,mustard:0xd9a93f,ink:0x2e4a62,cream:0xf6ecd6,wood:0x9c7650,brass:0xb98a2f};

let renderer;
addEventListener('error',()=>{document.body.classList.add('no-gl');if(!window.__ui){ui()}});
try{
  renderer=new THREE.WebGLRenderer({canvas:$('#gl'),antialias:true});
}catch(e){document.body.classList.add('no-gl');ui();throw e}
const MOBILE=innerWidth<860;
renderer.setPixelRatio(Math.min(devicePixelRatio,MOBILE?1.5:2));
let W=innerWidth,H=innerHeight;
const cvs=$('#gl');
renderer.toneMapping=THREE.NeutralToneMapping;
renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;

const scene=new THREE.Scene();
scene.background=new THREE.Color(BG);
const pm=new THREE.PMREMGenerator(renderer);
scene.environment=pm.fromScene(new RoomEnvironment(),.04).texture;
scene.environmentIntensity=.45;
const camera=new THREE.PerspectiveCamera(38,innerWidth/innerHeight,.1,120);

/* lumières */
scene.add(new THREE.HemisphereLight(0xfff3dc,0xcdb48c,.7));
const sun=new THREE.DirectionalLight(0xffe6c0,1.5);
sun.castShadow=true;sun.shadow.mapSize.set(MOBILE?1024:2048,MOBILE?1024:2048);
Object.assign(sun.shadow.camera,{left:-10,right:10,top:9,bottom:-9,near:1,far:45});
sun.shadow.bias=-.0004;sun.shadow.normalBias=.03;
scene.add(sun,sun.target);

/* mur de papier : ne montre que les ombres */
const wall=new THREE.Mesh(new THREE.PlaneGeometry(80,90),new THREE.ShadowMaterial({color:0x5b4222,opacity:.15}));
wall.position.set(0,-14,-3);wall.receiveShadow=true;scene.add(wall);

/* utilitaires */
function tex(w,h,draw){const c=document.createElement('canvas');c.width=w;c.height=h;draw(c.getContext('2d'),w,h);
  const t=new THREE.CanvasTexture(c);t.colorSpace=THREE.SRGBColorSpace;t.anisotropy=8;return t}
const hex=n=>'#'+n.toString(16).padStart(6,'0');
const std=(color,o={})=>new THREE.MeshStandardMaterial({color,roughness:.8,metalness:0,...o});
const woodM=std(COL.wood,{roughness:.75}),brassM=std(COL.brass,{metalness:.85,roughness:.32}),
      threadM=new THREE.MeshBasicMaterial({color:0x5a4a38});
function cyl(r,len,mat,seg=10){const m=new THREE.Mesh(new THREE.CylinderGeometry(r,r,len,seg),mat);m.castShadow=true;return m}
function wire(len){const m=cyl(.009,len,threadM,4);m.position.y=-len/2;m.castShadow=false;return m}
const glowTex=tex(128,128,(g,w)=>{const r=g.createRadialGradient(w/2,w/2,0,w/2,w/2,w/2);r.addColorStop(0,'rgba(255,255,255,1)');r.addColorStop(1,'rgba(255,255,255,0)');g.fillStyle=r;g.fillRect(0,0,w,w)});
function halo(color,size,op){const s=new THREE.Sprite(new THREE.SpriteMaterial({map:glowTex,color,transparent:true,opacity:op,depthWrite:false}));s.scale.set(size,size,1);return s}

/* ---------- objets suspendus ---------- */
// NO : plaque de bois peinte
function plaque(){
  const g=new THREE.Group();
  const face=tex(512,512,(c,w)=>{c.fillStyle=hex(COL.terra);c.fillRect(0,0,w,w);
    c.strokeStyle='rgba(246,236,214,.55)';c.lineWidth=5;c.beginPath();c.arc(w/2,w/2,w*.42,0,7);c.stroke();
    c.fillStyle=hex(COL.cream);c.textAlign='center';c.font='italic 400 330px Georgia,serif';c.fillText('N',w/2,w*.64);
    c.font='500 44px Georgia,serif';c.fillText('N O A M',w/2,w*.82)});
  face.center.set(.5,.5);face.rotation=Math.PI/2;
  const back=tex(256,256,(c,w)=>{c.fillStyle=hex(COL.cream);c.fillRect(0,0,w,w);c.fillStyle=hex(COL.terra);c.textAlign='center';c.font='italic 120px Georgia,serif';c.fillText('nodemse',w/2,w*.55)});
  const m=new THREE.Mesh(new THREE.CylinderGeometry(1.2,1.2,.2,72),[woodM,std(0xffffff,{map:face,roughness:.6}),std(0xffffff,{map:back})]);
  m.rotation.x=Math.PI/2;m.position.y=-1.3;m.castShadow=true;
  const ring=new THREE.Mesh(new THREE.TorusGeometry(.09,.025,10,24),brassM);ring.position.y=-.08;ring.castShadow=true;
  g.add(m,ring);
  g.userData.update=t=>{g.rotation.y=Math.sin(t*.55)*.45;g.rotation.z=Math.sin(t*.8)*.03};
  return g;
}
// DE : cubes de bois enfilés sur une ficelle
function blocks(){
  const g=new THREE.Group(),items=[['{ }',COL.mustard],['</>',COL.sage],['01',COL.ink]],bl=[];
  const s=cyl(.012,3.5,threadM,4);s.position.y=-1.75;s.castShadow=false;g.add(s);
  items.forEach(([txt,col],k)=>{
    const t=tex(256,256,(c,w)=>{c.fillStyle=hex(col);c.fillRect(0,0,w,w);c.strokeStyle='rgba(255,255,255,.35)';c.lineWidth=6;c.strokeRect(18,18,w-36,w-36);
      c.fillStyle=k===2?hex(COL.cream):'#2a241c';c.textAlign='center';c.font='600 100px Georgia,serif';c.fillText(txt,w/2,w*.64)});
    const b=new THREE.Mesh(new RoundedBoxGeometry(.95,.95,.95,4,.09),std(0xffffff,{map:t,roughness:.65}));
    b.position.y=-.6-k*1.2;b.castShadow=true;g.add(b);bl.push(b);
  });
  g.userData.update=t=>bl.forEach((b,k)=>{b.rotation.y=Math.sin(t*.7+k*1.3)*.6+k*.5;b.rotation.x=Math.sin(t*.5+k)*.06});
  return g;
}
// M : carillon
function chime(){
  const g=new THREE.Group(),ring=new THREE.Mesh(new THREE.TorusGeometry(1,.035,10,64),brassM);
  ring.rotation.x=Math.PI/2;ring.position.y=-.9;ring.castShadow=true;g.add(ring);
  const pts=[],N=5,tubes=[];
  for(let k=0;k<3;k++){const a=k/3*Math.PI*2;pts.push(0,0,0,Math.cos(a),-.9,Math.sin(a))}
  const lg=new THREE.BufferGeometry();lg.setAttribute('position',new THREE.Float32BufferAttribute(pts,3));
  g.add(new THREE.LineSegments(lg,new THREE.LineBasicMaterial({color:0x3a3128})));
  const L=[1.5,1.15,1.9,1.3,1.7];
  for(let k=0;k<N;k++){
    const a=k/N*Math.PI*2+.3,p=new THREE.Group();p.position.set(Math.cos(a),-.9,Math.sin(a));
    p.add(Object.assign(wire(.35),{}));
    const tb=new THREE.Mesh(new THREE.CylinderGeometry(.085,.085,L[k],20,1,true),std(COL.brass,{metalness:.9,roughness:.28,side:THREE.DoubleSide}));
    tb.position.y=-.35-L[k]/2;tb.castShadow=true;p.add(tb);g.add(p);tubes.push(p);
  }
  const c=new THREE.Group();c.position.y=-.9;
  const w1=wire(.55);const disc=new THREE.Mesh(new THREE.CylinderGeometry(.26,.26,.07,32),woodM);disc.position.y=-.6;disc.castShadow=true;
  const w2=wire(.9);w2.position.y=-.65;const sail=new THREE.Mesh(new THREE.CylinderGeometry(.5,.5,.025,40),std(COL.terra));sail.position.y=-1.65;sail.castShadow=true;
  c.add(w1,disc,w2,sail);g.add(c);
  g.userData.update=t=>{
    tubes.forEach((p,k)=>{p.rotation.z=Math.sin(t*1.5+k*1.7)*.06;p.rotation.x=Math.cos(t*1.2+k*2.1)*.06});
    c.rotation.y=t*.5;c.rotation.z=Math.sin(t*.9)*.05;
  };
  return g;
}
// S : lanterne de papier
function lantern(){
  const g=new THREE.Group(),body=new THREE.Group();body.position.y=-1.3;
  const paper=new THREE.Mesh(new THREE.SphereGeometry(1,40,32),std(0xf6e2b4,{emissive:0xffc267,emissiveIntensity:.5,roughness:.9,transparent:true,opacity:.96}));
  paper.scale.y=1.15;body.add(paper);
  for(let k=0;k<8;k++){
    const r=new THREE.Mesh(new THREE.TorusGeometry(1,.014,8,64),std(COL.terra));r.rotation.y=k/8*Math.PI;r.scale.y=1.15;r.castShadow=true;body.add(r);
  }
  const cap=cyl(.32,.14,woodM,24);cap.position.y=1.2;const cap2=cap.clone();cap2.position.y=-1.2;body.add(cap,cap2);
  const light=new THREE.PointLight(0xffc27a,9,8,2);body.add(light);
  body.add(halo(0xffc27a,4.2,.18));
  g.add(body);
  for(let k=0;k<5;k++){const t=cyl(.008,.75,std(COL.terra),4);t.position.set((k-2)*.06,-2.9,0);g.add(t)}
  const bead=new THREE.Mesh(new THREE.SphereGeometry(.09,16,16),std(COL.mustard));bead.position.y=-3.32;bead.castShadow=true;g.add(bead);
  g.userData.update=t=>{body.rotation.y=t*.18;g.rotation.z=Math.sin(t*.6)*.04;light.intensity=9+Math.sin(t*3.1)*.6+Math.sin(t*7.3)*.3};
  return g;
}
// E : ampoule à filament
function bulb(){
  const g=new THREE.Group();
  const sock=cyl(.3,.55,brassM,28);sock.position.y=-.28;g.add(sock);
  [-.12,-.28,-.44].forEach(y=>{const r=new THREE.Mesh(new THREE.TorusGeometry(.3,.028,8,28),brassM);r.rotation.x=Math.PI/2;r.position.y=y;g.add(r)});
  const glassM=new THREE.MeshPhysicalMaterial({color:0xfff2d6,transparent:true,opacity:1,roughness:.04,side:THREE.DoubleSide,depthWrite:false,envMapIntensity:1.6});
  glassM.onBeforeCompile=sh=>{sh.fragmentShader=sh.fragmentShader.replace('#include <dithering_fragment>','#include <dithering_fragment>\n float fr=pow(1.0-abs(dot(normalize(vNormal),normalize(vViewPosition))),2.0);gl_FragColor.a=clamp(.04+fr*.9,0.,1.);gl_FragColor.rgb=mix(gl_FragColor.rgb,vec3(.5,.4,.26),fr*.5);')};
  const neck=new THREE.Mesh(new THREE.CylinderGeometry(.3,.52,.55,32,1,true),glassM);neck.position.y=-.83;
  const globe=new THREE.Mesh(new THREE.SphereGeometry(.85,40,32),glassM);globe.position.y=-1.77;
  g.add(neck,globe);
  const stemM=std(COL.brass,{metalness:.8,roughness:.4});
  [-.13,.13].forEach(x=>{const s=cyl(.01,.6,stemM,4);s.position.set(x,-1.3,0);s.castShadow=false;g.add(s)});
  const pts=[];for(let i=0;i<=40;i++){const u=i/40;pts.push(new THREE.Vector3(-.13+.26*u,-1.58+Math.sin(u*Math.PI*8)*.07,Math.cos(u*Math.PI*8)*.05))}
  const fil=new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts),160,.02,8),new THREE.MeshBasicMaterial({color:0xffa23a,toneMapped:false}));
  g.add(fil);
  const h=halo(0xffa850,3,.2);h.position.set(0,-1.65,.2);g.add(h);
  const light=new THREE.PointLight(0xffb45a,14,8,2);light.position.set(0,-1.65,.3);g.add(light);
  g.userData.update=t=>{g.rotation.y=Math.sin(t*.45)*.5;g.rotation.z=Math.sin(t*.7)*.04;
    const f=1+Math.sin(t*9)*.04+Math.sin(t*23)*.03;light.intensity=14*f;h.material.opacity=.2*f};
  return g;
}

/* ---------- assemblage du mobile ---------- */
const builders=[plaque,blocks,chime,lantern,bulb],side=[1,-1,1,-1,1];
const tiers=builders.map((b,i)=>{
  const T=new THREE.Group();T.position.y=-i*TIER;scene.add(T);
  const arm=new THREE.Group();T.add(arm);
  const stick=cyl(.035,1,woodM);stick.rotation.z=Math.PI/2;arm.add(stick);
  const up=i===0?TIER*5:TIER;const cord=cyl(.014,up,threadM,5);cord.position.y=up/2;cord.castShadow=false;arm.add(cord);
  const knob=new THREE.Mesh(new THREE.SphereGeometry(.09,16,16),brassM);knob.castShadow=true;arm.add(knob);
  const holder=new THREE.Group();arm.add(holder);
  holder.add(wire(1.45));
  const obj=b();obj.position.y=-1.45;holder.add(obj);
  const cw=new THREE.Mesh(new THREE.SphereGeometry(.2,20,20),std(COL.wood));cw.castShadow=true;arm.add(cw);
  return {T,arm,stick,holder,obj,cw,i};
});
let narrow=false;
function layout(){
  narrow=innerWidth<860;
  const HL=narrow?0:3.5,CW=narrow?1.6:3.5;
  tiers.forEach(t=>{
    t.holder.position.x=side[t.i]*HL;
    t.cw.position.set(-side[t.i]*CW,-.22,0);
    const span=narrow?CW+.2:2*3.5+.4;
    t.stick.scale.y=span;t.stick.position.x=narrow?-side[t.i]*CW/2:0;
    const s=narrow?.82:1;t.obj.scale.setScalar(s);t.holder.children[0].scale.y=1;
  });
  renderer.setSize(W,H,false);cvs.style.width=W+'px';cvs.style.height=H+'px';
  camera.aspect=W/H;camera.updateProjectionMatrix();
}
layout();// la barre d'adresse mobile change innerHeight pendant le scroll : on ne redimensionne que si c'est un vrai changement
addEventListener('resize',()=>{if(innerWidth!==W||innerHeight>H||H-innerHeight>240){W=innerWidth;H=innerHeight;layout()}measure()});

/* poussières dans la lumière */
const dust=(()=>{const n=140,p=new Float32Array(n*3);
  for(let i=0;i<n;i++){p[i*3]=(Math.random()-.5)*16;p[i*3+1]=-Math.random()*TIER*5.5+3;p[i*3+2]=Math.random()*8-3}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.BufferAttribute(p,3));
  const m=new THREE.Points(g,new THREE.PointsMaterial({color:0xb89352,size:.045,transparent:true,opacity:.55,depthWrite:false}));scene.add(m);return m})();

/* ---------- scroll ---------- */
const stops=$$('.world');let stopY=[];
function measure(){stopY=stops.map(el=>el.offsetTop+el.offsetHeight/2)}
measure();addEventListener('load',measure);
// défilement 1:1 : le mobile est ancré à la page, il se déplace exactement comme le texte
function stopFloat(y){
  const n=stopY.length;
  if(y<=stopY[0])return 0;
  for(let i=0;i<n-1;i++)if(y<stopY[i+1])return i+(y-stopY[i])/(stopY[i+1]-stopY[i]);
  return (n-1)+(y-stopY[n-1])/(stopY[n-1]-stopY[n-2]);
}
const mouse={x:0,y:0,sx:0,sy:0};
addEventListener('pointermove',e=>{mouse.x=e.clientX/innerWidth*2-1;mouse.y=e.clientY/innerHeight*2-1});
let cur=0;const look=new THREE.Vector3(),clock=new THREE.Clock();

renderer.setAnimationLoop(()=>{
  const dt=Math.min(clock.getDelta(),.05),t=clock.elapsedTime*(reduce?.3:1);
  cur=stopFloat(scrollY+innerHeight/2);
  mouse.sx+=(mouse.x-mouse.sx)*(1-Math.exp(-dt*3));mouse.sy+=(mouse.y-mouse.sy)*(1-Math.exp(-dt*3));
  const y=-TIER*cur-3.1-(narrow?2.3:0);
  camera.position.set(mouse.sx*.7,y-mouse.sy*.3,13);look.set(0,y,0);camera.lookAt(look);
  sun.position.set(3.5,y+5,13);sun.target.position.set(0,y,0);
  if(narrow)stops.forEach((el,i)=>{ // mobile : le texte reste en place et se fond, piloté par la même valeur que la 3D
    const tx=el.firstElementChild,o=Math.max(0,1-Math.abs(cur-i)*2.4);
    tx.style.opacity=o.toFixed(3);tx.style.transform=`translateY(${(-(cur-i)*46).toFixed(1)}px)`;tx.style.pointerEvents=o>.5?'auto':'none';
  });
  tiers.forEach(tr=>{
    const near=Math.abs(cur-tr.i)<1.6;tr.T.visible=near;if(!near)return;
    tr.arm.rotation.y=Math.sin(t*.45+tr.i*1.7)*(narrow?.12:.22)+mouse.sx*.08;
    tr.obj.userData.update(t+tr.i*3);
  });
  const p=dust.geometry.attributes.position;
  for(let i=0;i<p.count;i++){let yy=p.getY(i)+dt*.06;if(yy>3)yy=-TIER*5.5+3;p.setY(i,yy);p.setX(i,p.getX(i)+Math.sin(t*.3+i)*.0012)}
  p.needsUpdate=true;
  renderer.render(scene,camera);
});
requestAnimationFrame(()=>requestAnimationFrame(()=>document.body.classList.add('ready')));
ui();

/* ---------- interface ---------- */
function ui(){
  if(window.__ui)return;window.__ui=1;
  const io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{threshold:.1});
  $$('.reveal').forEach(el=>io.observe(el));
  const dots=$$('.rail a');
  const so=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){const i=+e.target.dataset.i;dots.forEach((d,k)=>d.classList.toggle('on',k===i))}}),{threshold:.5});
  $$('.world').forEach(w=>so.observe(w));
  const c=$('#contenu');if(c)new IntersectionObserver(es=>es.forEach(e=>$('.rail').classList.toggle('hide',e.isIntersecting)),{rootMargin:'0px 0px -60% 0px'}).observe(c);
  $('#y').textContent=new Date().getFullYear();
  repos();
}
function repos(){
  const box=$('#repos');if(!box)return;
  const esc=s=>String(s??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
  fetch('https://api.github.com/users/nodemse/repos?per_page=100&sort=updated').then(r=>{if(!r.ok)throw 0;return r.json()}).then(list=>{
    const rs=list.filter(r=>!r.fork&&r.name!=='everary'&&r.name.toLowerCase()!=='nodemse.github.io').sort((a,b)=>b.stargazers_count-a.stargazers_count||new Date(b.pushed_at)-new Date(a.pushed_at));
    box.innerHTML=rs.length?rs.map(r=>`<a class="repo" href="${esc(r.html_url)}" target="_blank" rel="noopener"><h3>${esc(r.name)}<span>${esc(r.language||'')}</span></h3><p>${esc(r.description||'')}</p></a>`).join(''):'<p class="state">D\'autres projets arrivent bientôt.</p>';
  }).catch(()=>{box.innerHTML='<p class="state">Impossible de charger mes dépôts. <a href="https://github.com/nodemse?tab=repositories">Les voir sur GitHub</a></p>'});
}
