/* Silnik 3D „Ogarniam dorosłość”: WebGL2 bez bibliotek.
   Geo = budowanie siatek, Eng = światło, cienie, woda, niebo, cząsteczki, poświata. */
'use strict';
const TAU=Math.PI*2,clamp=(x,a=0,b=1)=>x<a?a:x>b?b:x,mix=(a,b,t)=>a+(b-a)*t,smooth=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
const hash=n=>{const v=Math.sin(n*127.1+311.7)*43758.5453;return v-Math.floor(v)};
const rnd=s=>()=>{s=(s*16807+11)%2147483647;return s/2147483647};
const h3=(x,y,z)=>hash(x*1.37+y*57.31+z*113.7);
function noise(x,y,z=0){const i=Math.floor(x),j=Math.floor(y),k=Math.floor(z),f=t=>t*t*(3-2*t),u=f(x-i),v=f(y-j),w=f(z-k);
 const l=(a,b,t)=>a+(b-a)*t,q=c=>l(l(h3(i,j,c),h3(i+1,j,c),u),l(h3(i,j+1,c),h3(i+1,j+1,c),u),v);return l(q(k),q(k+1),w)}
const rgb=h=>{const n=parseInt(h.slice(1),16);return[n>>16,n>>8&255,n&255]};
const lin=h=>rgb(h).map(v=>Math.pow(v/255,2.2));
const mixc=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*t);
const hexmix=(a,b,t)=>'#'+mixc(rgb(a),rgb(b),t).map(v=>Math.round(v).toString(16).padStart(2,'0')).join('');

const M4={
 id:()=>[1,0,0,0,0,1,0,0,0,0,1,0,0,0,0,1],
 mul(a,b){const o=new Array(16);for(let c=0;c<4;c++)for(let r=0;r<4;r++)o[c*4+r]=a[r]*b[c*4]+a[4+r]*b[c*4+1]+a[8+r]*b[c*4+2]+a[12+r]*b[c*4+3];return o},
 trs(x,y,z,ry=0,s=1,rx=0,rz=0){const[a,b,c]=Array.isArray(s)?s:[s,s,s],cy=Math.cos(ry),sy=Math.sin(ry),cx=Math.cos(rx),sx=Math.sin(rx),cz=Math.cos(rz),sz=Math.sin(rz);
  // Ry*Rx*Rz
  return[(cy*cz+sy*sx*sz)*a,(cx*sz)*a,(-sy*cz+cy*sx*sz)*a,0,(-cy*sz+sy*sx*cz)*b,(cx*cz)*b,(sy*sz+cy*sx*cz)*b,0,(sy*cx)*c,(-sx)*c,(cy*cx)*c,0,x,y,z,1]},
 persp(f,a,n,r){const t=1/Math.tan(f/2);return[t/a,0,0,0,0,t,0,0,0,0,(r+n)/(n-r),-1,0,0,2*r*n/(n-r),0]},
 ortho(l,r,b,t,n,f){return[2/(r-l),0,0,0,0,2/(t-b),0,0,0,0,-2/(f-n),0,-(r+l)/(r-l),-(t+b)/(t-b),-(f+n)/(f-n),1]},
 look(e,t){const n=v=>{const l=Math.hypot(...v)||1;return v.map(q=>q/l)},x=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]],d=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
  const f=n([t[0]-e[0],t[1]-e[1],t[2]-e[2]]),s=n(x(f,[0,1,0])),u=x(s,f);return[s[0],u[0],-f[0],0,s[1],u[1],-f[1],0,s[2],u[2],-f[2],0,-d(s,e),-d(u,e),d(f,e),1]},
 pt(m,p){const w=m[3]*p[0]+m[7]*p[1]+m[11]*p[2]+m[15];return[(m[0]*p[0]+m[4]*p[1]+m[8]*p[2]+m[12])/w,(m[1]*p[0]+m[5]*p[1]+m[9]*p[2]+m[13])/w,(m[2]*p[0]+m[6]*p[1]+m[10]*p[2]+m[14])/w,w]}
};

/* Materiały rozpoznawane w shaderze */
const MT={plain:0,leaf:1,rock:2,wood:3,tile:4,plaster:5,metal:6,crystal:7,glass:9,terrain:10,neon:11,cloth:12,skin:13,blink:14};

class Geo{
 constructor(){this.p=[];this.n=[];this.c=[];this.m=[];this.i=[];this.S=[M4.id()];this.set('#ffffff')}
 set(hex,ty=0,emi=0,sw=0){this.col=rgb(hex);this.ty=ty;this.emi=emi;this.sw=sw;return this}
 at(x,y,z,o,fn){if(typeof o==='function'){fn=o;o={}}const A=this.S[this.S.length-1];this.S.push(M4.mul(A,M4.trs(x,y,z,o.ry||0,o.s||1,o.rx||0,o.rz||0)));fn(this);this.S.pop();return this}
 v(x,y,z,a,b,c,k=1){const m=this.S[this.S.length-1];
  this.p.push(m[0]*x+m[4]*y+m[8]*z+m[12],m[1]*x+m[5]*y+m[9]*z+m[13],m[2]*x+m[6]*y+m[10]*z+m[14]);
  const C0=m[5]*m[10]-m[6]*m[9],C1=m[6]*m[8]-m[4]*m[10],C2=m[4]*m[9]-m[5]*m[8],C3=m[2]*m[9]-m[1]*m[10],C4=m[0]*m[10]-m[2]*m[8],C5=m[1]*m[8]-m[0]*m[9],C6=m[1]*m[6]-m[2]*m[5],C7=m[2]*m[4]-m[0]*m[6],C8=m[0]*m[5]-m[1]*m[4];
  let q=C0*a+C3*b+C6*c,r=C1*a+C4*b+C7*c,s=C2*a+C5*b+C8*c;const l=Math.hypot(q,r,s)||1;this.n.push(q/l,r/l,s/l);
  this.c.push(this.col[0]*k,this.col[1]*k,this.col[2]*k,this.emi*255);this.m.push(this.ty,this.sw*255,255,0);return this.p.length/3-1}
 tri(a,b,c){const P=this.p,N=this.n,e=(i,j,k)=>P[i*3+k]-P[j*3+k],x=e(b,a,1)*e(c,a,2)-e(b,a,2)*e(c,a,1),y=e(b,a,2)*e(c,a,0)-e(b,a,0)*e(c,a,2),z=e(b,a,0)*e(c,a,1)-e(b,a,1)*e(c,a,0);
  const d=x*(N[a*3]+N[b*3]+N[c*3])+y*(N[a*3+1]+N[b*3+1]+N[c*3+1])+z*(N[a*3+2]+N[b*3+2]+N[c*3+2]);d<0?this.i.push(a,c,b):this.i.push(a,b,c)}
 face(pts){const[a,b,c]=pts,u=b.map((v,i)=>v-a[i]),w=c.map((v,i)=>v-a[i]);const n=[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]],id=pts.map(p=>this.v(...p,...n));for(let i=2;i<id.length;i++)this.tri(id[0],id[i-1],id[i])}
 surf(nu,nv,f,{wrap=true,flat=false,k}={}){const W=wrap?nu:nu+1,P=[];for(let j=0;j<=nv;j++)for(let i=0;i<W;i++)P.push(f(i/nu,j/nv));const at=(i,j)=>j*W+(wrap?i%nu:i);
  const N=P.map(()=>[0,0,0]),T=[];const cr=(a,b,c)=>{const u=[b[0]-a[0],b[1]-a[1],b[2]-a[2]],w=[c[0]-a[0],c[1]-a[1],c[2]-a[2]];return[u[1]*w[2]-u[2]*w[1],u[2]*w[0]-u[0]*w[2],u[0]*w[1]-u[1]*w[0]]};
  for(let j=0;j<nv;j++)for(let i=0;i<nu;i++){const a=at(i,j),b=at(i+1,j),c=at(i,j+1),d=at(i+1,j+1);T.push([a,c,b],[b,c,d])}
  if(flat){for(const t of T){const n=cr(P[t[0]],P[t[1]],P[t[2]]);if(Math.hypot(...n)<1e-9)continue;const id=t.map(q=>this.v(...P[q],...n,k?k(P[q]):1));this.i.push(...id)}return}
  for(const t of T){const n=cr(P[t[0]],P[t[1]],P[t[2]]);for(const q of t)for(let z=0;z<3;z++)N[q][z]+=n[z]}
  if(wrap===false&&f.close)for(let j=0;j<=nv;j++){const a=at(0,j),b=at(nu,j);for(let z=0;z<3;z++)N[a][z]=N[b][z]=N[a][z]+N[b][z]}
  const id=P.map((p,q)=>this.v(...p,...N[q],k?k(p):1));for(const t of T)this.i.push(id[t[0]],id[t[1]],id[t[2]])}
 box(w,h,d,b=.03){b=Math.min(b,w/2.01,h/2.01,d/2.01);const H=[w/2,h/2,d/2],V={};
  for(let s=0;s<8;s++){const g=[s&1?1:-1,s&2?1:-1,s&4?1:-1];for(let a=0;a<3;a++){const p=g.map((q,i)=>q*(H[i]-(i===a?0:b)));p[1]+=h/2;const n=[0,0,0];n[a]=g[a];V[s+'|'+a]=this.v(...p,...n)}}
  const q=(a,b,c,d)=>{this.tri(a,b,c);this.tri(a,c,d)};
  for(let a=0;a<3;a++){const u=(a+1)%3,w2=(a+2)%3;for(const s of[0,1]){const c=(i,j)=>V[((s<<a)|(i<<u)|(j<<w2))+'|'+a];q(c(0,0),c(1,0),c(1,1),c(0,1))}
   for(const i of[0,1])for(const j of[0,1]){const c=(k,ax)=>V[((k<<a)|(i<<u)|(j<<w2))+'|'+ax];q(c(0,u),c(1,u),c(1,w2),c(0,w2))}}
  for(let s=0;s<8;s++)this.tri(V[s+'|0'],V[s+'|1'],V[s+'|2']);return this}
 disc(r,y,n,up=1,inner=0){const c=this.v(0,y,0,0,up,0);let a=null;for(let i=0;i<=n;i++){const t=i/n*TAU,b=this.v(Math.cos(t)*r,y,Math.sin(t)*r,0,up,0);if(a!==null)this.tri(c,a,b);a=b}return this}
 cyl(r0,r1,h,n=14,{cap=true,flat=false}={}){this.surf(n,1,(u,v)=>{const r=mix(r0,r1,v),t=u*TAU;return[Math.cos(t)*r,v*h,Math.sin(t)*r]},{flat});if(cap){if(r0>0)this.disc(r0,0,n,-1);if(r1>0)this.disc(r1,h,n,1)}return this}
 lathe(pts,n=20,o={}){const L=pts.length-1;this.surf(n,L,(u,v)=>{const[r,y]=pts[Math.round(v*L)],t=u*TAU;return[Math.cos(t)*r,y,Math.sin(t)*r]},o);return this}
 ball(r,{n=16,m=10,sy=1,nz=0,fq=2,sd=0,flat=false,cut=0}={}){this.surf(n,m,(u,v)=>{const a=u*TAU,b=(mix(cut,1,v)-.5)*Math.PI,cb=Math.cos(b),d=[Math.cos(a)*cb,Math.sin(b),Math.sin(a)*cb],k=nz?1+nz*2*(noise(d[0]*fq+sd,d[1]*fq+sd*2,d[2]*fq+7)-.5):1;return[d[0]*r*k,d[1]*r*k*sy,d[2]*r*k]},{flat});return this}
 torus(R,r,{n=24,m=8,arc=1}={}){this.surf(m,n,(u,v)=>{const a=v*TAU*arc,b=-u*TAU,q=R+Math.cos(b)*r;return[Math.cos(a)*q,Math.sin(a)*q,Math.sin(b)*r]});return this}
 tube(P,r0,r1=r0,n=8){const L=P.length-1;this.surf(n,L,(u,v)=>{const k=Math.round(v*L),p=P[k],a=P[Math.max(0,k-1)],b=P[Math.min(L,k+1)];let d=[b[0]-a[0],b[1]-a[1],b[2]-a[2]];const l=Math.hypot(...d)||1;d=d.map(q=>q/l);
   const h=Math.abs(d[1])>.9?[1,0,0]:[0,1,0];let s=[d[1]*h[2]-d[2]*h[1],d[2]*h[0]-d[0]*h[2],d[0]*h[1]-d[1]*h[0]];const m=Math.hypot(...s);s=s.map(q=>q/m);const t=[d[1]*s[2]-d[2]*s[1],d[2]*s[0]-d[0]*s[2],d[0]*s[1]-d[1]*s[0]],A=-u*TAU,r=mix(r0,r1,v),c=Math.cos(A)*r,e=Math.sin(A)*r;return[0,1,2].map(q=>p[q]+s[q]*c+t[q]*e)});return this}
 gable(w,h,d,t=.08){const a=w/2,c=d/2;for(const s of[1,-1]){const q=[[s*a,0,c],[s*a,0,-c],[0,h,-c],[0,h,c]],o=q.map(p=>[p[0],p[1]+t*1.35,p[2]]);this.face(s>0?o:[...o].reverse());this.face(s>0?[...q].reverse():q);this.face(s>0?[q[0],q[3],o[3],o[0]].reverse():[q[0],q[3],o[3],o[0]]);this.face(s>0?[q[1],q[2],o[2],o[1]]:[q[1],q[2],o[2],o[1]].reverse());this.face([q[0],q[1],o[1],o[0]])}return this}
 wall3(w,h,d){const a=w/2,c=d/2;this.face([[-a,0,c],[a,0,c],[0,h,c]]);this.face([[a,0,-c],[-a,0,-c],[0,h,-c]]);return this}
 // Korona drzewa: bryła + listki na powierzchni
 leaves(r,sd=1,{sy=.9,k=46,sz=.13,c2}={}){const q=this.col,lo=r<.15;this.ball(r,{n:lo?9:18,m:lo?6:12,sy,nz:.2,fq:2.4,sd});const R=rnd(sd*977+13);for(let i=0;i<k;i++){const a=R()*TAU,y=R()*1.7-.7,c=Math.sqrt(Math.max(0,1-y*y)),d=[Math.cos(a)*c,y,Math.sin(a)*c],e=r*(1+.2*(noise(d[0]*2.4+sd,d[1]*2.4+sd*2,d[2]*2.4+7)-.5)*2)*(.98+R()*.1);
   if(c2&&R()<.3)this.col=c2;else this.col=q.map(v=>clamp(v*(.86+R()*.32),0,255));const s=sz*(.7+R()*.7),t=R()*TAU,ux=[-Math.sin(a),0,Math.cos(a)],uy=[-d[1]*Math.cos(a),c,-d[1]*Math.sin(a)],P=(x,y2,o)=>[0,1,2].map(z=>(d[z]*(e+o)+(ux[z]*(x*Math.cos(t)-y2*Math.sin(t))+uy[z]*(x*Math.sin(t)+y2*Math.cos(t)))*s)*(z===1?sy:1));
   const id=[P(-.5,0,0),P(0,-1,.05),P(.5,0,0),P(0,1,.05)].map(p=>this.v(...p,...d));this.i.push(id[0],id[1],id[2],id[0],id[2],id[3])}this.col=q;return this}
 add(g){const o=this.p.length/3;for(const k of['p','n','c','m'])for(const v of g[k])this[k].push(v);for(const v of g.i)this.i.push(v+o);return this}
 // Zamiana dowolnego modelu na klocki (motyw Pixel Adventure)
 vox(s){const C=new Map(),P=this.p;for(let t=0;t<this.i.length;t+=3){const[a,b,c]=[this.i[t],this.i[t+1],this.i[t+2]],q=i=>[P[i*3],P[i*3+1],P[i*3+2]],A=q(a),B=q(b),D=q(c),L=Math.max(Math.hypot(A[0]-B[0],A[1]-B[1],A[2]-B[2]),Math.hypot(A[0]-D[0],A[1]-D[1],A[2]-D[2]),Math.hypot(D[0]-B[0],D[1]-B[1],D[2]-B[2])),n=Math.min(60,Math.ceil(L/s*1.5));
   for(let i=0;i<=n;i++)for(let j=0;j<=n-i;j++){const u=n?i/n:0,v=n?j/n:0,w=1-u-v,k=[0,1,2].map(z=>Math.floor((A[z]*w+B[z]*u+D[z]*v)/s+1e-4)),key=k[0]*4e6+k[1]*2e3+k[2];if(!C.has(key))C.set(key,[k,a])}}
  const o=new Geo(),F=[[1,0,0],[-1,0,0],[0,1,0],[0,-1,0],[0,0,1],[0,0,-1]];for(const[,[k,a]]of C){const j=.9+.2*h3(...k);o.col=[0,1,2].map(z=>clamp(this.c[a*4+z]*j,0,255));o.emi=this.c[a*4+3]/255;o.ty=[1,2,3,4,5,12,13].includes(this.m[a*4])?0:this.m[a*4];o.sw=0;
   for(const f of F){if(C.has((k[0]+f[0])*4e6+(k[1]+f[1])*2e3+k[2]+f[2]))continue;const u=f[0]?[0,1,0]:[1,0,0],w=[f[1]*u[2]-f[2]*u[1],f[2]*u[0]-f[0]*u[2],f[0]*u[1]-f[1]*u[0]],id=[[-1,-1],[1,-1],[1,1],[-1,1]].map(([x,y])=>o.v(...[0,1,2].map(z=>(k[z]+.5+f[z]*.5+u[z]*x*.5+w[z]*y*.5)*s),...f));o.tri(id[0],id[1],id[2]);o.tri(id[0],id[2],id[3])}}
  return o}
}

const Eng=(()=>{
let gl,cv,pr={},sh={},rt={},W=0,H=0,part,quad,hTex,ok=false;
const NOISE=`float h1(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float vn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fbm(vec3 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*vn(p);p=p*2.03+7.1;a*=.5;}return s;}
vec3 tone(vec3 c){c=max(c,0.);c=1.-exp(-c*1.35);float l=dot(c,vec3(.3,.59,.11));c=mix(vec3(l),c,1.1);return pow(clamp(c,0.,1.),vec3(.4545));}`;
const COM=`#version 300 es
precision highp float;precision highp int;precision highp sampler2DShadow;
uniform vec3 eye,sunD,sunC,ambS,ambG,hor,topc,wS,wD;uniform float T,night,level,wind,fogK;uniform sampler2DShadow SM;uniform mat4 LVP;
uniform vec4 LP[6];uniform vec3 LC[6];uniform int LN;
${NOISE}
float shadow(vec3 w,vec3 n){vec4 q=LVP*vec4(w+n*.05,1.);vec3 s=q.xyz*.5+.5;if(s.x<0.||s.x>1.||s.y<0.||s.y>1.||s.z>1.)return 1.;s.z-=.0012;float r=0.,k=1.1/float(textureSize(SM,0).x);
 r+=texture(SM,s+vec3(-k,-k*.4,0));r+=texture(SM,s+vec3(k*.4,-k,0));r+=texture(SM,s+vec3(k,k*.4,0));r+=texture(SM,s+vec3(-k*.4,k,0));r+=texture(SM,s);return r*.2;}
vec3 skyc(vec3 d){return mix(hor,topc,clamp(d.y*1.1+.1,0.,1.));}
vec3 fogd(vec3 c,vec3 w){float f=smoothstep(-.6,-5.6,w.y)*.75;f=max(f,smoothstep(-1.,14.,distance(w,eye)-distance(eye,vec3(0.,1.,0.)))*fogK);return mix(c,hor,clamp(f,0.,1.));}`;
const VS=`#version 300 es
layout(location=0)in vec3 p;layout(location=1)in vec4 n;layout(location=2)in vec4 c;layout(location=3)in vec4 m;
uniform mat4 VP,M;uniform float T,wind;out vec3 vw,vn_,vl;out vec4 vc;flat out int ty;out float ao;
void main(){vec4 w=M*vec4(p,1.);float s=m.y*wind;w.x+=sin(T*1.7+w.x*1.1+w.z*.8+w.y*.6)*.07*s;w.z+=cos(T*1.3+w.x*.9+w.y)*.05*s;vw=w.xyz;vn_=mat3(M)*n.xyz;vl=p;vc=c;ty=int(m.x*255.+.5);ao=m.z;gl_Position=VP*w;}`;
const FS=COM+`
in vec3 vw,vn_,vl;in vec4 vc;flat in int ty;in float ao;uniform vec3 gA,gB,sandC,rockC,pathC;uniform float gmode,flash,snow,cold;uniform vec4 PS[4];out vec4 o;
float seg(vec2 p,vec4 s){vec2 a=s.xy,b=s.zw-a;float h=clamp(dot(p-a,b)/dot(b,b),0.,1.);return length(p-a-b*h);}
void main(){vec3 N=normalize(vn_);if(!gl_FrontFacing&&ty!=1)N=-N;vec3 V=normalize(eye-vw),alb=pow(vc.rgb,vec3(2.2));float em=vc.a,gl=.0,sp=24.,fr=0.,trans=0.;vec3 l=vl;
 if(ty==1){float a=vn(l*4.),b=vn(l*13.);alb*=.7+.42*a+.3*(b-.4);trans=.55;gl=.05;}
 else if(ty==2){float s=vn(vec3(l.x*1.3,l.y*4.5+vn(l*1.5)*2.,l.z*1.3)),b=vn(l*9.);alb*=.66+.5*s+.16*b;gl=.06;}
 else if(ty==3){float g=vn(l*vec3(11.,1.6,11.)),k=vn(l*vec3(3.,22.,3.));alb*=.72+.36*g+.14*k;gl=.06;}
 else if(ty==4){float r=l.y*6.5,f=fract(r),u=atan(l.z,l.x)*4.+l.x*3.+l.z*3.+floor(r)*.5,q=abs(fract(u)-.5);alb*=(.62+.42*smoothstep(0.,.4,f))*(.86+.14*smoothstep(.5,.42,q))*(.9+.2*h1(vec3(floor(r),floor(u),1.)));gl=.12;}
 else if(ty==5){alb*=.9+.12*vn(l*7.)+.05*vn(l*30.);}
 else if(ty==6){gl=1.;sp=60.;fr=.55;}
 else if(ty==7){float f=pow(1.-max(dot(N,V),0.),2.);alb*=.65+.7*vn(l*3.+N*2.);em=max(em,.16+f*.5+.12*sin(T*1.6+l.x*4.));gl=1.4;sp=90.;fr=.35;}
 else if(ty==9){em*=.08+1.15*night;gl=1.;sp=80.;fr=.5;}
 else if(ty==13){gl=.07;trans=.25;}
 else if(ty==12){alb*=.93+.1*vn(l*18.);}
 else if(ty==0){alb*=.95+.08*vn(l*8.);gl=.12;sp=30.;}
 else if(ty==10){float n1=vn(vw*vec3(1.6,1.,1.6)),n2=vn(vw*vec3(7.,3.,7.)),n3=vn(vw*vec3(26.,8.,26.)),h=vw.y+(n1-.5)*.22+(n2-.5)*.1;
  vec3 g=mix(gA,gB,smoothstep(.35,.65,n1*.6+n2*.4));g*=.72+.5*n3;
  if(gmode>.5&&gmode<1.5){vec2 q=abs(fract(vw.xz*1.6)-.5);float ln=smoothstep(.46,.5,max(q.x,q.y));g=mix(g,vec3(.02,.9,1.),ln*.55);em=max(em,ln*.35*smoothstep(1.5,1.8,vw.y));}
  if(gmode>1.5&&gmode<2.5){float v=abs(fract(vw.x*.4+vw.z*.25+n1*.7)-.5);g=mix(g,vec3(.95),.0);}
  if(gmode>2.5&&gmode<3.5){float v=step(.5,fract((vw.x+vw.z)*.55+n1*.25));g=mix(g,gB*1.05,v*.45);}
  vec3 s=sandC*(.84+.2*n3+.1*sin(vw.x*9.+vw.z*5.+n1*9.));float pd=1e3;for(int i=0;i<4;i++)pd=min(pd,seg(vw.xz,PS[i]));
  float pm=smoothstep(.34,.24,pd+(n2-.5)*.16);vec2 st=vw.xz*3.4+vec2(floor(vw.z*3.4)*.5,0.);vec2 sq=abs(fract(st)-.5);float stn=smoothstep(.5,.4,max(sq.x,sq.y));vec3 pc=pathC*(.7+.38*stn)*(.88+.24*h1(vec3(floor(st),3.)));
  alb=mix(s,g,smoothstep(1.6,1.72,h));alb=mix(alb,pc,pm*smoothstep(1.55,1.7,vw.y));float sl=1.-N.y;alb=mix(alb,rockC*(.7+.5*vn(vw*vec3(2.,7.,2.))),smoothstep(.42,.6,sl));
  float wet=smoothstep(.22,.0,vw.y-level);alb*=1.-.42*wet;gl=.05+.35*wet;alb*=ao;
  float sk=snow*smoothstep(.05,.45,vw.y-level)*(1.-.5*pm*smoothstep(1.55,1.7,vw.y));if(sk>.01){vec3 sn=mix(vec3(.80,.87,.97),vec3(.93,.96,1.),n1*.6+n3*.4)*mix(.72,1.,ao);alb=mix(alb,sn,sk*smoothstep(.3,.62,N.y+(n2-.5)*.25));float tw=step(.988,h1(floor(vw*30.)));em=max(em,tw*sk*(.35+.35*sin(T*2.2+h1(floor(vw*30.)+3.)*40.)));}}
 if(snow*cold>.01&&ty<6){float up=smoothstep(.34,.72,N.y+(vn(vw*3.1)-.5)*.4)*step(level,vw.y);alb=mix(alb,vec3(.90,.94,1.)*(.93+.07*vn(vw*9.)),up*snow);gl=mix(gl,.04,up*snow);}
 float sh=shadow(vw,N);if(ty==13)sh=mix(sh,1.,.6);float nl=dot(N,sunD);float df=mix(max(nl,0.),clamp((nl+.45)/1.45,0.,1.),trans);
 vec3 lt=sunC*df*mix(1.,sh,.93)+mix(ambG,ambS,N.y*.5+.5);
 if(ty==13)lt*=1.22;
 for(int i=0;i<LN;i++){vec3 d=LP[i].xyz-vw;float r=dot(d,d);lt+=LC[i]*LP[i].w*clamp(dot(N,normalize(d))*.6+.4,0.,1.)/(1.+r*1.5);}
 vec3 c=alb*lt;vec3 HV=normalize(V+sunD);float s=pow(max(dot(N,HV),0.),sp)*gl*sh;c+=sunC*s*.55;
 float fn=pow(1.-max(dot(N,V),0.),4.);vec3 R=reflect(-V,N);if(fr>0.)c=mix(c,skyc(R)*mix(vec3(1.),alb*2.2,.6),fr*(.35+.65*fn));c+=skyc(N)*fn*.22*(1.-night*.3);
 if(vw.y<level&&vw.y>.005&&ty!=11&&dot(vw.xz,vw.xz)<54.8){float d=clamp((level-vw.y)*.9,0.,1.);float ca=pow(1.-abs(sin(vn(vw*vec3(1.9,1.,1.9)+T*.22)*6.+vn(vw*3.7-T*.3)*3.)),6.);c=mix(c*mix(vec3(1.),wS*1.5,.7),wD*.55,d*.55)+wS*ca*.28*sunC*max(N.y,0.)*sh;}
 vec3 e=pow(vc.rgb,vec3(2.2));c=mix(c,e*1.9,clamp(em,0.,1.));if(ty==11){c=e*2.4;em=1.;}if(ty==14){float bk=h1(floor(vl*6.)+2.);c=e*(1.+1.7*smoothstep(-.35,.6,sin(T*(1.6+bk*1.4)+bk*40.)));em=1.;}
 c+=flash*vec3(1.,.95,.8);c=fogd(c,vw);o=vec4(tone(c),clamp(em*.85+s*.4*step(.9,gl)+flash*.3,0.,1.));}`;
const WV=`#version 300 es
layout(location=0)in vec3 p;uniform mat4 VP;uniform float T,level,edge;out vec3 vw;out float side;
void main(){vec3 q=p;side=0.;if(p.y>.5||edge<.5){q.y=level+(sin(T*1.2+p.x*1.6)+sin(T*.9+p.z*2.1+p.x))*.022;}else q.y=.02;if(edge>.5)side=1.;vw=q;gl_Position=VP*vec4(q,1.);}`;
const WF=COM+`
in vec3 vw;in float side;uniform sampler2D HT;uniform float R;out vec4 o;
void main(){vec3 V=normalize(eye-vw);
 if(side>.5){vec3 n=normalize(vec3(vw.x,0.,vw.z));float t=clamp(vw.y/max(level,.01),0.,1.);float ed=smoothstep(.05,.0,level-vw.y);float f=pow(1.-abs(dot(n,V)),2.);vec3 c=mix(wD*.9,wS*1.15,t)*(ambS*.8+sunC*.55*(.5+.5*max(dot(n,sunD),0.)))+f*hor*.35+ed*.8;float cc=vn(vec3(atan(vw.z,vw.x)*9.,vw.y*3.-T*.25,T*.2));c+=wS*pow(cc,4.)*.6;o=vec4(tone(c),mix(.5,.72,f)+ed*.2);return;}
 float h=texture(HT,vw.xz/(2.*R)+.5).r;float d=level-h;if(d<-.02)discard;
 float e=.12;vec3 q=vec3(vw.xz*2.2,T*.35);float a=vn(q)+.5*vn(q*2.3+3.),b=vn(q+vec3(e,0,0))+.5*vn((q+vec3(e,0,0))*2.3+3.),c0=vn(q+vec3(0,e,0))+.5*vn((q+vec3(0,e,0))*2.3+3.);
 vec3 N=normalize(vec3((a-b)*1.1,1.,(a-c0)*1.1));float fn=.03+.97*pow(1.-max(dot(N,V),0.),4.);
 vec3 lt=ambS*.9+sunC*.6*shadow(vw,vec3(0,1,0));vec3 c=mix(wS,wD,smoothstep(.05,1.15,d))*lt;vec3 rf=reflect(-V,N);c=mix(c,skyc(rf),clamp(fn,0.,.75));
 float s=pow(max(dot(rf,sunD),0.),140.);float gt=step(.985,vn(vec3(vw.xz*16.,T*1.1)))*max(sunD.y,0.);c+=sunC*(s*2.2+gt*.7);
 float w=sin(d*22.-T*1.5+vn(vec3(vw.xz*3.,T*.3))*4.);float fo=smoothstep(.17,.02,d)*.9+smoothstep(.45,.1,d)*smoothstep(.72,.95,w)*.55;float r=length(vw.xz);fo+=smoothstep(R-.12,R-.02,r)*.35;c=mix(c,vec3(1.)*(ambS+sunC*.5),clamp(fo,0.,.9));
 for(int i=0;i<LN;i++){vec3 k=LP[i].xyz-vw;c+=LC[i]*LP[i].w*.25/(1.+dot(k,k)*.8);}
 o=vec4(tone(c),clamp(mix(.5,.93,smoothstep(0.,.9,d))+fo*.4+fn*.3,0.,.97));}`;
const QV=`#version 300 es
out vec2 uv;void main(){vec2 p=vec2((gl_VertexID<<1)&2,gl_VertexID&2);uv=p;gl_Position=vec4(p*2.-1.,1.,1.);}`;
/* Tło: każdy motyw ma własny świat za wyspą */
const SF=`#version 300 es
precision highp float;precision highp int;in vec2 uv;uniform vec3 hor,topc,sunC;uniform vec2 res,sunP;uniform float T,night,yaw,cloud,dusk;uniform int mode;out vec4 o;${NOISE}
float ridge(float x,float f,float s){return fbm(vec3(x*f+s,s*1.7,0.));}
float star(vec2 p,float d){vec2 i=floor(p),f=fract(p)-.5;float h=h1(vec3(i,d));vec2 q=vec2(h1(vec3(i,d+1.)),h1(vec3(i,d+2.)))-.5;float r=length(f-q*.7);return step(.72,h)*smoothstep(.09,.0,r)*(.55+.45*sin(T*(1.+h*2.)+h*40.));}
void main(){float as=res.x/res.y;vec2 u=uv;if(mode==7){float px=max(res.x/110.,1.);u=(floor(uv*res/px)+.5)*px/res;}vec2 p=vec2((u.x-.5)*as,u.y);float x=p.x+yaw*.55;float g=pow(clamp(u.y,0.,1.),.8);vec3 c=mix(hor,topc,g);float a=0.;
 vec2 sd=(p-sunP);float r=length(sd);vec3 sc=sunC/max(max(sunC.r,sunC.g),max(sunC.b,.2));
 float R=mode==9||mode==8?.105:mode==0?.08:mode==11?.05:mode==12?.042:.055;if(mode==3)R=.13;
 float disc=smoothstep(R,R-.006,r);if(mode==7)disc=step(max(abs(sd.x),abs(sd.y)),.055);vec3 dc=mix(vec3(1.,.95,.82),vec3(.92,.93,1.),night);
 if(night>.4&&mode!=3&&mode!=7){float cr=vn(vec3(sd*34.,2.));dc*=.86+.2*cr;}
 if(mode==3){float st=step(.35,fract((sd.y+R)*34.-0.))+step(0.,sd.y);disc*=clamp(st,0.,1.);dc=mix(vec3(1.,.2,.6),vec3(1.,.8,.3),clamp((sd.y+R)/(2.*R),0.,1.));}
 float show=mode==2?.35:mode==6?.0:1.;c=mix(c,dc,disc*show);a+=disc*show*.5;c+=sc*exp(-r*(5.+night*3.))*(.42-.2*night)*(1.-cloud*.6);
 float sn=night;if(mode==0||mode==9)sn=max(night,.35);if(mode==3)sn=max(night,.5);if(mode!=6&&mode!=7&&sn>.02){float s=star(vec2(x,p.y)*16.,1.)+.7*star(vec2(x,p.y)*31.,5.);s*=smoothstep(.1,.6,u.y)*(1.-disc);c+=s*sn*1.1;a+=s*sn*.5;}
 if(mode==0||mode==11){float b=fbm(vec3(x*1.6,p.y*2.2-T*.02,T*.03));float w=sin(p.y*11.+x*3.+b*7.+T*.15);vec3 au=mode==11?mix(vec3(.3,1.,.72),vec3(.5,.55,1.),b*1.3)*night*1.7:mix(vec3(.55,1.,.9),vec3(1.,.6,.95),b*1.3);c+=au*smoothstep(.55,1.,w)*.2*smoothstep(.25,.9,u.y);}
 if(mode==0||mode==1||mode==4||mode==5||mode==8||mode==9||mode>9||mode==2){float k=mode==2?.4:mode==12?.35:1.;vec2 q=vec2(x*1.7+T*.008,p.y*3.4);float f=fbm(vec3(q,T*.012+3.)),d=smoothstep(.56-cloud*.2,.86,f+.12*sin(q.y*2.));vec3 cc=mix(mix(hor*1.12+.1,vec3(1.),.55),mix(topc,hor,.7)*.9,night*.85);if(mode==5)cc=mix(cc,vec3(1.,.86,.95),.5);c=mix(c,cc,d*.72*k*(1.-night*.4));}
 if(mode==4||mode==8||mode==10||mode==1||mode==11){for(int i=0;i<3;i++){float fi=float(i);float hh=mode==10?.10+.05*sin(x*(1.6+fi)+fi*2.)-fi*.045+.09:ridge(x,1.4+fi*.8,fi*9.+2.)*(.52-fi*.1)-.03-fi*.05;if(mode==8&&i==1){float q=fract(x*.9+.2)-.5;float tw=step(abs(q),.018)*.27+step(abs(q-.05),.013)*.23+step(abs(q+.045),.013)*.21;float cn=max(0.,1.-abs(q)/.024)*.05*step(abs(q),.024);hh=max(hh,max(tw,step(abs(q),.07)*.2)+step(.001,tw)*cn);}float m=smoothstep(hh+.004,hh-.004,p.y);vec3 mc=mix(hor,topc*.75,.28+fi*.2);if(mode==10)mc=mix(mc,vec3(.45,.5,.2)*(1.-night*.7),.4);if(mode==11)mc=mix(mc,vec3(.93,.96,1.)*mix(1.,.42,night),smoothstep(hh-.16,hh-.01,p.y+(vn(vec3(x*26.,p.y*26.,fi))-.5)*.09)*.8);c=mix(c,mix(mc,hor,smoothstep(hh,hh-.3,p.y)*.8),m);}}
 if(mode==3){float bx=x*9.,id=floor(bx),h=.10+.26*h1(vec3(id,1.,4.))*step(.25,h1(vec3(id,2.,4.)));float m=step(p.y,h)*step(.06,fract(bx));vec3 bc=mix(vec3(.05,.02,.14),hor,.25);vec2 wq=vec2(fract(bx)*6.,p.y*48.);float wn=step(.62,h1(vec3(floor(wq),id)))*step(.3,fract(wq.x))*step(.35,fract(wq.y));bc=mix(bc,h1(vec3(id,7.,1.))>.5?vec3(.1,.95,1.):vec3(1.,.25,.75),wn*.85);c=mix(c,bc,m*.92);a+=m*wn*.6;}
 if(mode==12){for(int i=0;i<2;i++){float fi=float(i),bx=x*(8.-fi*2.)+fi*3.7,id=floor(bx),fx=fract(bx),h=.2-.05*fi+(.2-.03*fi)*h1(vec3(id,1.+fi,4.))+step(abs(fx-.5),.03)*.07*step(.55,h1(vec3(id,5.,fi)));float m=step(p.y,h)*step(.05,fx);vec3 bc=mix(mix(hor,topc,.55)*(.9-fi*.25),vec3(.02,.025,.08),.35+.4*night);vec2 wq=vec2(fx*6.,p.y*46.);float wn=step(.55,h1(vec3(floor(wq),id+fi*9.)))*step(.35,fract(wq.x))*step(.4,fract(wq.y))*step(p.y,h-.012);bc=mix(bc,vec3(1.,.8,.42),wn*(.25+.6*night));c=mix(c,bc,m*(.75+.2*fi));a+=m*wn*.35*night;}c+=vec3(1.,.72,.35)*exp(-p.y*7.)*.16*night;}
 if(mode==6){float ray=0.;for(int i=0;i<4;i++){float fi=float(i);ray+=pow(max(0.,sin((p.x+(1.-u.y)*.25*(fi-1.5))*(5.+fi*2.)+T*.2+fi*2.)),6.);}c+=vec3(.6,1.,.95)*ray*.13*smoothstep(.0,1.,u.y)*(1.-night*.5);float ca=1.-abs(sin(vn(vec3(x*7.,p.y*7.+T*.2,T*.25))*8.));c+=pow(ca,6.)*.12*u.y;float k=x*5.,q=fract(k)-.5;float kh=.08+.3*h1(vec3(floor(k),3.,3.));float kelp=smoothstep(.09,.05,abs(q+sin(p.y*22.+T+k)*.06))*step(p.y,kh);c=mix(c,topc*.45+vec3(0.,.12,.1),kelp*.45);}
 if(mode==5){float s=sin(atan(p.y+.3,p.x+yaw*.2)*18.);c=mix(c,c*1.05+.03,smoothstep(-.2,.2,s)*.5);}
 if(mode==7){float f=vn(vec3(floor(x*16.+T*.05),floor(p.y*22.),1.));float d=step(.66-cloud*.15,vn(vec3(floor(x*14.+T*.12)*.35,floor(p.y*30.)*.5,2.)));c=mix(c,mix(vec3(1.),hor,.35)*(1.-night*.55),d*.8*step(.25,u.y));float h=floor(ridge(floor(x*30.)/30.,1.5,3.)*13.)/26.-.06;c=mix(c,mix(hor,vec3(.25,.5,.35),.45)*(1.-night*.5),step(p.y,h));if(night>.3){vec2 z=floor(vec2(x,p.y)*70.);c+=step(.992,h1(vec3(z,1.)))*night;}}
 c=mix(c,vec3(dot(c,vec3(.33)))*.92,cloud*.4);c+=(h1(vec3(uv*res,T))-.5)*.012;o=vec4(c,clamp(a,0.,1.));}`;
const PV=`#version 300 es
layout(location=0)in vec4 a;layout(location=1)in vec4 c;layout(location=2)in vec4 k;uniform mat4 VP,V;out vec2 q;out vec4 vc;flat out int sh;out float ph;
void main(){vec2 v=vec2(gl_VertexID&1,gl_VertexID>>1)*2.-1.;q=v;sh=int(k.x+.5);ph=k.y;vc=c;float s=sin(k.y),z=cos(k.y);vec2 r=v;r.x*=k.z;r=vec2(r.x*z-r.y*s,r.x*s+r.y*z);vec3 R=vec3(V[0][0],V[1][0],V[2][0]),U=vec3(V[0][1],V[1][1],V[2][1]);gl_Position=VP*vec4(a.xyz+(R*r.x+U*r.y)*a.w,1.);}`;
const PF=`#version 300 es
precision highp float;precision highp int;in vec2 q;in vec4 vc;flat in int sh;in float ph;out vec4 o;
void main(){float r=length(q),a=0.;vec3 c=vc.rgb;float b=0.;
 if(sh==0){a=exp(-r*r*4.5)*(1.-smoothstep(.8,1.,r));b=a;}
 else if(sh==1){vec2 p=abs(q);a=smoothstep(1.,.0,p.x+p.y+3.*sqrt(p.x*p.y));b=a;}
 else if(sh==2){a=smoothstep(1.,.85,length(q*vec2(1.7,1.)+vec2(q.y*.2,0.)));c*=.85+.25*q.y;}
 else if(sh==3){a=step(max(abs(q.x),abs(q.y)),.8);}
 else if(sh==4){a=smoothstep(1.,.3,abs(q.x))*smoothstep(1.,.2,abs(q.y));}
 else if(sh==5){a=(smoothstep(1.,.9,r)*(.18+smoothstep(.6,.95,r)*.7))+smoothstep(.28,.0,length(q-vec2(-.4,.45)));}
 else if(sh==6){a=smoothstep(1.,.92,r);c*=r>.72?.72:(abs(q.x)<.13&&abs(q.y)<.42?.7:1.08);b=.25;c+=smoothstep(.35,.0,abs(q.x+q.y-.5))*.25;}
 else if(sh==7){vec2 p=q*1.25;p.y-=.25;float t=p.x*p.x+p.y*p.y-.55;a=1.-smoothstep(-.03,.03,t*t*t+p.x*p.x*p.y*p.y*p.y*-1.);}
 else if(sh==8){a=exp(-r*r*2.6)*.55*(1.-smoothstep(.75,1.,r));}
 else if(sh==9){float an=atan(q.y,q.x);float arm=abs(sin(an*3.))*r;a=smoothstep(.17,.05,arm)*smoothstep(1.,.86,r);float br=abs(fract(r*3.2)-.5);a=max(a,smoothstep(.3,.12,br)*smoothstep(.42,.2,arm)*step(.25,r)*smoothstep(1.,.8,r)*.8);}
 a*=vc.a;if(a<.01)discard;o=vec4(c*a,(sh==0||sh==1||sh==4)?b*a*.9:a);}`;
const DV=`#version 300 es
layout(location=0)in vec3 p;layout(location=3)in vec4 m;uniform mat4 VP,M;uniform float T,wind;void main(){vec4 w=M*vec4(p,1.);float s=m.y*wind;w.x+=sin(T*1.7+w.x*1.1+w.z*.8+w.y*.6)*.07*s;w.z+=cos(T*1.3+w.x*.9+w.y)*.05*s;gl_Position=VP*w;}`;
const DF=`#version 300 es
precision mediump float;void main(){}`;
const BF=`#version 300 es
precision highp float;in vec2 uv;uniform sampler2D A;uniform vec2 d;uniform int k;out vec4 o;
void main(){if(k==0){vec3 s=vec3(0.);for(int i=0;i<4;i++){vec2 q=vec2(i&1,i>>1)*2.-1.;vec4 t=texture(A,uv+q*d);s+=t.rgb*t.a;}o=vec4(s*.25,1.);return;}
 vec3 s=texture(A,uv).rgb*.196;float w[4]=float[4](.175,.121,.065,.027);for(int i=0;i<4;i++){vec2 q=d*(float(i)*1.7+1.2);s+=(texture(A,uv+q).rgb+texture(A,uv-q).rgb)*w[i]*1.03;}o=vec4(s,1.);}`;
const CF=`#version 300 es
precision highp float;in vec2 uv;uniform sampler2D A,B,C;uniform float bloom,vig;out vec4 o;
void main(){vec3 c=texture(A,uv).rgb;vec3 b=texture(B,uv).rgb+texture(C,uv).rgb*1.2;c=1.-(1.-c)*(1.-clamp(b*bloom,0.,1.));vec2 q=uv-.5;c*=1.-vig*dot(q,q);o=vec4(c,1.);}`;
function prog(n,v,f){const p=gl.createProgram();for(const[t,s]of[[gl.VERTEX_SHADER,v],[gl.FRAGMENT_SHADER,f]]){const h=gl.createShader(t);gl.shaderSource(h,s);gl.compileShader(h);if(!gl.getShaderParameter(h,gl.COMPILE_STATUS))throw Error(n+': '+gl.getShaderInfoLog(h));gl.attachShader(p,h)}
 gl.linkProgram(p);if(!gl.getProgramParameter(p,gl.LINK_STATUS))throw Error(n+' link: '+gl.getProgramInfoLog(p));const u={};for(let i=0,N=gl.getProgramParameter(p,gl.ACTIVE_UNIFORMS);i<N;i++){const a=gl.getActiveUniform(p,i),k=a.name.replace('[0]','');u[k]=[gl.getUniformLocation(p,a.name),a.type,a.size]}pr[n]={p,u}}
function U(P,o){for(const k in o){const q=P.u[k];if(!q)continue;const[l,t,s]=q,v=o[k];switch(t){case gl.FLOAT:gl.uniform1f(l,v);break;case gl.INT:case gl.SAMPLER_2D:case gl.SAMPLER_2D_SHADOW:gl.uniform1i(l,v);break;case gl.FLOAT_VEC2:gl.uniform2fv(l,v);break;case gl.FLOAT_VEC3:gl.uniform3fv(l,v);break;case gl.FLOAT_VEC4:gl.uniform4fv(l,v);break;case gl.FLOAT_MAT4:gl.uniformMatrix4fv(l,false,v)}}}
const tex=(w,h,i,f,t,filt,data=null)=>{const x=gl.createTexture();gl.bindTexture(gl.TEXTURE_2D,x);gl.texImage2D(gl.TEXTURE_2D,0,i,w,h,0,f,t,data);for(const[a,b]of[[gl.TEXTURE_MIN_FILTER,filt],[gl.TEXTURE_MAG_FILTER,filt],[gl.TEXTURE_WRAP_S,gl.CLAMP_TO_EDGE],[gl.TEXTURE_WRAP_T,gl.CLAMP_TO_EDGE]])gl.texParameteri(gl.TEXTURE_2D,a,b);return x};
const fbo=t=>{const f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.TEXTURE_2D,t,0);return f};
function shadowMap(n){if(sh.n===n)return;if(sh.t){gl.deleteTexture(sh.t);gl.deleteFramebuffer(sh.f)}sh={n};sh.t=tex(n,n,gl.DEPTH_COMPONENT24,gl.DEPTH_COMPONENT,gl.UNSIGNED_INT,gl.LINEAR);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE);gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_COMPARE_FUNC,gl.LEQUAL);
 sh.f=gl.createFramebuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,sh.f);gl.framebufferTexture2D(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.TEXTURE_2D,sh.t,0);gl.drawBuffers([gl.NONE]);gl.readBuffer(gl.NONE)}
function size(w,h){if(w===W&&h===H)return;W=w;H=h;cv.width=w;cv.height=h;for(const k in rt){const o=rt[k];if(o.t)gl.deleteTexture(o.t);if(o.f)gl.deleteFramebuffer(o.f);if(o.r)o.r.forEach(r=>gl.deleteRenderbuffer(r))}rt={};
 const S=Math.min(4,gl.getParameter(gl.MAX_SAMPLES)),f=gl.createFramebuffer(),c=gl.createRenderbuffer(),d=gl.createRenderbuffer();gl.bindFramebuffer(gl.FRAMEBUFFER,f);gl.bindRenderbuffer(gl.RENDERBUFFER,c);gl.renderbufferStorageMultisample(gl.RENDERBUFFER,S,gl.RGBA8,w,h);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.COLOR_ATTACHMENT0,gl.RENDERBUFFER,c);gl.bindRenderbuffer(gl.RENDERBUFFER,d);gl.renderbufferStorageMultisample(gl.RENDERBUFFER,S,gl.DEPTH_COMPONENT24,w,h);gl.framebufferRenderbuffer(gl.FRAMEBUFFER,gl.DEPTH_ATTACHMENT,gl.RENDERBUFFER,d);rt.ms={f,r:[c,d]};
 const mk=(k,w,h)=>{const t=tex(w,h,gl.RGBA8,gl.RGBA,gl.UNSIGNED_BYTE,gl.LINEAR);rt[k]={t,f:fbo(t),w,h}};mk('sc',w,h);const q=n=>[Math.max(1,w>>n),Math.max(1,h>>n)];mk('b1',...q(2));mk('b2',...q(2));mk('c1',...q(4));mk('c2',...q(4))}
function init(canvas){cv=canvas;gl=cv.getContext('webgl2',{alpha:false,antialias:false,depth:false,powerPreference:'default',preserveDrawingBuffer:false});if(!gl)return false;pr={};sh={};rt={};W=H=0;FN.length=0;
 prog('main',VS,FS);prog('water',WV,WF);prog('sky',QV,SF);prog('part',PV,PF);prog('depth',DV,DF);prog('blur',QV,BF);prog('comp',QV,CF);quad=gl.createVertexArray();
 const b=gl.createBuffer(),va=gl.createVertexArray();gl.bindVertexArray(va);gl.bindBuffer(gl.ARRAY_BUFFER,b);for(let i=0;i<3;i++){gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,4,gl.FLOAT,false,48,i*16);gl.vertexAttribDivisor(i,1)}gl.bindVertexArray(null);part={b,va};return ok=true}
function mesh(g){const N=g.p.length/3,ab=new ArrayBuffer(N*24),f=new Float32Array(ab),i8=new Int8Array(ab),u=new Uint8Array(ab);for(let i=0;i<N;i++){f[i*6]=g.p[i*3];f[i*6+1]=g.p[i*3+1];f[i*6+2]=g.p[i*3+2];const o=i*24;for(let k=0;k<3;k++){i8[o+12+k]=Math.round(g.n[i*3+k]*127);u[o+16+k]=clamp(g.c[i*4+k],0,255)}u[o+19]=clamp(g.c[i*4+3],0,255);for(let k=0;k<4;k++)u[o+20+k]=clamp(g.m[i*4+k],0,255)}
 const va=gl.createVertexArray();gl.bindVertexArray(va);const b=gl.createBuffer();gl.bindBuffer(gl.ARRAY_BUFFER,b);gl.bufferData(gl.ARRAY_BUFFER,ab,gl.STATIC_DRAW);[[3,gl.FLOAT,false,0],[4,gl.BYTE,true,12],[4,gl.UNSIGNED_BYTE,true,16],[4,gl.UNSIGNED_BYTE,true,20]].forEach(([n,t,z,o],i)=>{gl.enableVertexAttribArray(i);gl.vertexAttribPointer(i,n,t,z,24,o)});
 const e=gl.createBuffer();gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,e);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,new Uint32Array(g.i),gl.STATIC_DRAW);gl.bindVertexArray(null);return{va,b,e,n:g.i.length}}
const free=m=>{if(m){gl.deleteVertexArray(m.va);gl.deleteBuffer(m.b);gl.deleteBuffer(m.e)}};
function heights(n,data){if(hTex)gl.deleteTexture(hTex);hTex=tex(n,n,gl.R16F,gl.RED,gl.FLOAT,gl.LINEAR,data)}
const pbuf=new Float32Array(700*12);
function frame(s){const E=s.env,V=M4.look(s.eye,s.target),VP=M4.mul(M4.persp(s.fov,W/H,1,120),V),L=E.sunD,le=[L[0]*22,L[1]*22+1,L[2]*22],LVP=M4.mul(M4.ortho(-9.6,9.6,-9.6,9.6,2,44),M4.look(le,[0,.4,0]));
 const base={VP,V,LVP,T:s.T,wind:E.wind,eye:s.eye,sunD:L,sunC:E.sunC,ambS:E.ambS,ambG:E.ambG,hor:E.horL,topc:E.topL,night:E.night,level:s.level,fogK:E.fog,snow:E.snow||0,cold:1,wS:E.wS,wD:E.wD,SM:0,LN:Math.min(6,E.lights.length),LP:E.lights.slice(0,6).flatMap(l=>[l[0],l[1],l[2],l[3]]).concat(Array(24).fill(0)).slice(0,24),LC:E.lights.slice(0,6).flatMap(l=>l[4]).concat(Array(18).fill(0)).slice(0,18)};
 gl.disable(gl.BLEND);gl.enable(gl.DEPTH_TEST);gl.depthMask(true);gl.disable(gl.CULL_FACE);
 shadowMap(s.shadow);if(s.shadowNow){gl.bindFramebuffer(gl.FRAMEBUFFER,sh.f);gl.viewport(0,0,sh.n,sh.n);gl.clear(gl.DEPTH_BUFFER_BIT);gl.enable(gl.POLYGON_OFFSET_FILL);gl.polygonOffset(2,3);let P=pr.depth;gl.useProgram(P.p);U(P,{VP:LVP,T:s.T,wind:E.wind});for(const i of s.items){if(i.noShadow||!i.mesh)continue;gl.uniformMatrix4fv(P.u.M[0],false,i.M||ID);gl.bindVertexArray(i.mesh.va);gl.drawElements(gl.TRIANGLES,i.mesh.n,gl.UNSIGNED_INT,0)}gl.disable(gl.POLYGON_OFFSET_FILL)}
 gl.bindFramebuffer(gl.FRAMEBUFFER,rt.ms.f);gl.viewport(0,0,W,H);gl.clearColor(0,0,0,0);gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
 let P=pr.sky;gl.useProgram(P.p);gl.disable(gl.DEPTH_TEST);gl.bindVertexArray(quad);U(P,{hor:E.hor,topc:E.top,sunC:E.sunC,res:[W,H],sunP:E.sunP,T:s.T,night:E.night,yaw:s.yaw,cloud:E.cloud,mode:E.mode,dusk:E.dusk});gl.drawArrays(gl.TRIANGLES,0,3);gl.enable(gl.DEPTH_TEST);
 gl.activeTexture(gl.TEXTURE0);gl.bindTexture(gl.TEXTURE_2D,sh.t);P=pr.main;gl.useProgram(P.p);U(P,base);U(P,E.ground);let fl=-1,cd=1;for(const i of s.items){if(!i.mesh)continue;const wc=i.warm?0:1;if(wc!==cd){cd=wc;if(P.u.cold)gl.uniform1f(P.u.cold[0],wc)}gl.uniformMatrix4fv(P.u.M[0],false,i.M||ID);const f=i.flash||0;if(f!==fl){gl.uniform1f(P.u.flash[0],f);fl=f}gl.bindVertexArray(i.mesh.va);gl.drawElements(gl.TRIANGLES,i.mesh.n,gl.UNSIGNED_INT,0)}
 gl.enable(gl.BLEND);gl.depthMask(false);
 const parts=(from,to,glow)=>{const n=to-from;if(n<=0)return;P=pr.part;gl.useProgram(P.p);U(P,{VP,V});gl.bindVertexArray(part.va);gl.bindBuffer(gl.ARRAY_BUFFER,part.b);gl.bufferData(gl.ARRAY_BUFFER,pbuf.subarray(from*12,to*12),gl.STREAM_DRAW);glow?gl.blendFuncSeparate(gl.ONE,gl.ONE_MINUS_SRC_COLOR,gl.ONE,gl.ONE):gl.blendFuncSeparate(gl.ONE,gl.ONE_MINUS_SRC_ALPHA,gl.ZERO,gl.ONE);gl.drawArraysInstanced(gl.TRIANGLE_STRIP,0,4,n)};
 if(s.level>.03){P=pr.water;gl.useProgram(P.p);gl.activeTexture(gl.TEXTURE1);gl.bindTexture(gl.TEXTURE_2D,hTex);gl.activeTexture(gl.TEXTURE0);gl.blendFuncSeparate(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA,gl.ZERO,gl.ONE);U(P,{...base,HT:1,R:s.R,edge:0});gl.depthMask(true);gl.bindVertexArray(s.water.va);gl.drawElements(gl.TRIANGLES,s.water.n,gl.UNSIGNED_INT,0);gl.depthMask(false);U(P,{edge:1});gl.enable(gl.CULL_FACE);gl.cullFace(gl.BACK);gl.bindVertexArray(s.wall.va);gl.drawElements(gl.TRIANGLES,s.wall.n,gl.UNSIGNED_INT,0);gl.disable(gl.CULL_FACE)}
 // cząsteczki: kolor z góry przemnożony, przezroczystość w kanale .a koloru
 const GL=q=>q.sh===0||q.sh===1||q.sh===4,all=s.parts.filter(q=>!GL(q)).slice(0,400),nn=all.length;all.push(...s.parts.filter(GL).slice(0,300));all.forEach((p,i)=>{const o=i*12;pbuf[o]=p.x;pbuf[o+1]=p.y;pbuf[o+2]=p.z;pbuf[o+3]=p.s;pbuf[o+4]=p.c[0];pbuf[o+5]=p.c[1];pbuf[o+6]=p.c[2];pbuf[o+7]=p.a;pbuf[o+8]=p.sh;pbuf[o+9]=p.r||0;pbuf[o+10]=p.w??1;pbuf[o+11]=0});parts(0,nn,false);parts(nn,all.length,true);
 gl.depthMask(true);gl.disable(gl.BLEND);gl.bindFramebuffer(gl.READ_FRAMEBUFFER,rt.ms.f);gl.bindFramebuffer(gl.DRAW_FRAMEBUFFER,rt.sc.f);gl.blitFramebuffer(0,0,W,H,0,0,W,H,gl.COLOR_BUFFER_BIT,gl.NEAREST);gl.invalidateFramebuffer(gl.READ_FRAMEBUFFER,[gl.COLOR_ATTACHMENT0,gl.DEPTH_ATTACHMENT]);gl.disable(gl.DEPTH_TEST);gl.bindVertexArray(quad);
 const pass=(src,dst,d,k)=>{gl.bindFramebuffer(gl.FRAMEBUFFER,dst.f);gl.viewport(0,0,dst.w,dst.h);gl.bindTexture(gl.TEXTURE_2D,src.t);U(P,{A:0,d,k});gl.drawArrays(gl.TRIANGLES,0,3)};
 if(s.bloom>0){P=pr.blur;gl.useProgram(P.p);const a=rt.b1,b=rt.c1;pass(rt.sc,a,[1.2/W,1.2/H],0);pass(a,rt.b2,[1/a.w,0],1);pass(rt.b2,a,[0,1/a.h],1);pass(a,b,[1/b.w,0],1);pass(b,rt.c2,[0,1/b.h],1);pass(rt.c2,b,[1.6/b.w,0],1);pass(b,rt.c2,[0,1.6/b.h],1)}
 P=pr.comp;gl.useProgram(P.p);gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.viewport(0,0,W,H);[rt.sc,rt.b1,rt.c2].forEach((x,i)=>{gl.activeTexture(gl.TEXTURE0+i);gl.bindTexture(gl.TEXTURE_2D,x.t)});gl.activeTexture(gl.TEXTURE0);U(P,{A:0,B:1,C:2,bloom:s.bloom,vig:E.vig});gl.drawArrays(gl.TRIANGLES,0,3);const f=gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE,0);if(f){FN.push([f,performance.now()]);gl.flush()}return VP}
/* Najwyżej dwie klatki naraz: gdy układ graficzny nie nadąża, czekamy zamiast ustawiać kolejkę */
const FN=[];function busy(){while(FN.length){const[f,t]=FN[0];if(gl.clientWaitSync(f,0,0)===gl.TIMEOUT_EXPIRED&&performance.now()-t<2500)break;gl.deleteSync(f);FN.shift()}return FN.length>1}
const ID=M4.id();
return{init,mesh,free,size,frame,busy,heights,get ok(){return ok},get gl(){return gl},lost(){ok=false}}
})();
