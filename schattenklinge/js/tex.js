// Prozedurale PBR-Texturen (Albedo+Höhe, Normale+Rauheit), auf der GPU erzeugt und nahtlos kachelbar
import { THREE as T, pick } from './core.js';
const SRC = `
precision highp float;varying vec2 vUv;uniform float uPass;
float h1(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}
vec2 h2(vec2 p){return vec2(h1(p),h1(p+37.7));}
float n(vec2 p,float P){vec2 i=floor(p),f=fract(p);f=f*f*f*(f*(f*6.-15.)+10.);
 #define H(o) h1(mod(i+o,P))
 return mix(mix(H(vec2(0)),H(vec2(1,0)),f.x),mix(H(vec2(0,1)),H(vec2(1,1)),f.x),f.y);}
float fb(vec2 u,float P){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*n(u*P+float(i)*3.,P);P*=2.;a*=.5;}return s;}
vec3 vor(vec2 u,vec2 P){vec2 p=u*P,i=floor(p),f=fract(p);float a=9.,b=9.;float id=0.;
 for(int y=-1;y<2;y++)for(int x=-1;x<2;x++){vec2 g=vec2(x,y),o=h2(mod(i+g,P))*.8+.1;float d=length(g+o-f);if(d<a){b=a;a=d;id=h1(mod(i+g,P)+9.);}else if(d<b)b=d;}
 return vec3(a,b-a,id);}
vec2 warp(vec2 u,float P,float k){return u+k*(vec2(fb(u,P),fb(u+.37,P))-.5);}
void S(vec2 u,out vec3 c,out float h,out float r){
 c=vec3(.5);h=.5;r=.9;
#if KIND==0 // Gras
 float a=fb(u,8.),b=n(vec2(u.x*90.,u.y*24.)+a*4.,1e5);b=n(u*96.,96.);float s=fb(warp(u,6.,.12),24.);
 h=a*.5+s*.5;c=mix(vec3(.085,.13,.035),vec3(.2,.27,.08),smoothstep(.25,.75,s));c=mix(c,vec3(.25,.22,.1),smoothstep(.55,.8,a)*.45);c*=.8+.4*b;r=.95;
#elif KIND==1 // Erde
 float a=fb(warp(u,4.,.1),6.);vec3 v=vor(warp(u,8.,.03),vec2(18.));float st=smoothstep(.26,.1,v.x)*step(.8,v.z);
 h=a*.55+st*.45;c=mix(vec3(.13,.085,.05),vec3(.27,.19,.115),a);c=mix(c,vec3(.2,.175,.14)*(.6+.6*v.z),st*.8);r=mix(.95,.75,st);
#elif KIND==2 // Fels
 vec2 w=warp(u,4.,.16);float a=fb(w,5.);vec3 v=vor(w,vec2(5.,4.)),v2=vor(warp(u,8.,.05),vec2(13.));float cr=smoothstep(0.,.09,v.y),c2=smoothstep(0.,.12,v2.y);
 float la=fb(vec2(u.x,u.y)*vec2(1.,1.),12.);h=(a*.6+v.z*.25+la*.25)*mix(.55,1.,cr)*mix(.85,1.,c2);c=mix(vec3(.17,.16,.15),vec3(.4,.38,.35),h)*mix(.55,1.,cr);c=mix(c,vec3(.2,.22,.12),smoothstep(.55,.75,fb(u+.5,6.))*.45);r=.82+.12*a;
#elif KIND==3 // Kopfsteinpflaster
 vec3 v=vor(warp(u,6.,.02),vec2(9.,9.));float e=smoothstep(.02,.22,v.y);float d=fb(u,16.);h=e*(.75+.25*v.z)*(.85+.3*d)*.9;
 c=mix(vec3(.09,.075,.055),mix(vec3(.24,.23,.22),vec3(.36,.33,.29),v.z)*(.7+.6*d),e);r=mix(.95,.62,e);
#elif KIND==4 // Bretter
 float P=5.;float id=floor(u.y*P);float f=fract(u.y*P);float o=h1(vec2(id,3.));float g=fb(vec2(u.x*1.+o,u.y*8.),4.)*.5+n(vec2(u.x*8.+o*8.,u.y*160.),1e5)*.0;float gr=n(vec2(u.x*6.,u.y*120.+fb(u,4.)*10.),1e5);
 gr=.5+.5*sin((u.y*46.+fb(u+o,4.)*5.)*6.2832);float e=smoothstep(0.,.06,f)*smoothstep(1.,.94,f);h=e*(.65+.25*gr*g+.2*o);
 c=mix(vec3(.15,.09,.05),vec3(.34,.225,.13),gr*.5+g*.6)*(.7+.5*o)*mix(.3,1.,e);r=.82;
#elif KIND==5 // Putz
 float a=fb(warp(u,4.,.1),6.),b=fb(u,40.);vec3 v=vor(warp(u,4.,.14),vec2(3.));float cr=smoothstep(0.,.018,v.y);h=.5+.25*a+.2*b;h*=mix(.85,1.,cr);
 c=mix(vec3(.55,.47,.35),vec3(.78,.7,.56),a*1.1)*mix(.75,1.,cr)*(.85+.25*b);r=.93;
#elif KIND==6 // Schindeln
 float R=8.;float y=floor(u.y*R);float fy=fract(u.y*R);vec2 q=vec2(u.x*8.+mod(y,2.)*.5,y);float id=h1(vec2(mod(floor(q.x),8.),y));float fx=fract(q.x);
 float ex=smoothstep(0.,.07,fx)*smoothstep(1.,.93,fx);h=(1.-fy)*.75*ex+.2*id+.08*fb(u,24.);h*=step(fy,.96);c=mix(vec3(.2,.085,.05),vec3(.38,.17,.1),id)*(.55+.6*fb(u,16.))*mix(.35,1.,ex)*(.65+.45*(1.-fy));r=.85;
#elif KIND==7 // Bruchsteinmauer
 float R=6.;vec2 w=warp(u,8.,.02);float y=floor(w.y*R);float k=mod(y,6.);vec2 q=vec2(w.x*4.+h1(vec2(k,1.)),w.y*R);float ix=mod(floor(q.x),4.);float id=h1(vec2(ix,k)+5.);vec2 f=fract(q);
 vec2 e2=smoothstep(vec2(0.),vec2(.07,.1),f)*smoothstep(vec2(1.),vec2(.93,.9),f);float e=e2.x*e2.y;float d=fb(u,14.);h=e*(.65+.2*id)+.2*d;
 c=mix(vec3(.17,.15,.12),mix(vec3(.3,.285,.26),vec3(.42,.38,.32),id)*(.6+.75*d),e);c=mix(c,vec3(.13,.17,.06),smoothstep(.56,.75,fb(u+.2,7.))*.6);r=.88;
#elif KIND==8 // Stoff
 vec2 q=u*56.;float a=sin(q.x*6.2832)*.5+.5,b=sin(q.y*6.2832)*.5+.5;float ch=mod(floor(q.x)+floor(q.y),2.);float w=mix(a,b,ch);float d=fb(u,7.);h=w*.5+d*.5;c=vec3(.62+.3*(d-.5)+.22*(w-.5));r=.95;
#elif KIND==9 // Leder
 vec3 v=vor(warp(u,8.,.03),vec2(26.));float d=fb(warp(u,4.,.2),5.);h=smoothstep(0.,.2,v.y)*.4+d*.6;c=vec3(.42+.5*d)*mix(.72,1.,smoothstep(0.,.15,v.y));r=.5+.3*d;
#elif KIND==10 // Rinde
 vec2 w=warp(u,5.,.06);vec3 v=vor(w,vec2(12.,4.));float d=fb(u,12.);float e=smoothstep(0.,.35,v.y);h=e*.7+d*.3;c=mix(vec3(.05,.035,.025),vec3(.26,.2,.145),h);c=mix(c,vec3(.17,.2,.09),smoothstep(.6,.8,fb(u+.6,5.))*.5);r=.95;
#elif KIND==11 // Metall
 float d=fb(warp(u,4.,.1),8.);vec3 v=vor(u,vec2(14.));h=.6+.25*d-.1*smoothstep(.25,.0,v.x);c=vec3(.62+.45*(d-.45));r=.28+.45*d;
#elif KIND==12 // Stroh
 float a=n(vec2(u.x*110.,u.y*7.),1e5),P=110.;vec2 q=vec2(u.x*110.,u.y*6.+h1(vec2(mod(floor(u.x*110.),110.),1.))*6.);a=n(q,1e5);float row=fract(u.y*4.);h=a*.5+(1.-row)*.5;c=mix(vec3(.22,.16,.075),vec3(.52,.41,.2),a*.6+fb(u,6.)*.5)*(.6+.45*(1.-row));r=.95;
#elif KIND==13 // Basalt/Asche
 vec2 w=warp(u,4.,.08);vec3 v=vor(w,vec2(7.));float a=fb(u,10.);float e=smoothstep(.0,.1,v.y);h=e*(.5+.3*v.z)+.3*a;c=mix(vec3(.05,.047,.047),vec3(.17,.16,.155),a)*(.7+.5*v.z);r=.78;
#endif
}
void main(){vec3 c;float h,r;S(vUv,c,h,r);
 if(uPass<.5){gl_FragColor=vec4(c*mix(.55,1.12,smoothstep(.05,.8,h)),h);return;}
 vec3 q;float hx,hy,z;float e=1./SZ;S(vUv+vec2(e,0),q,hx,z);S(vUv+vec2(0,e),q,hy,z);
 vec3 N=normalize(vec3((h-hx)*BUMP,(h-hy)*BUMP,1.));gl_FragColor=vec4(N*.5+.5,r);}
`;
export const TEX = {};
const list = { grass: [0, 5], dirt: [1, 6], rock: [2, 9], cobble: [3, 7], planks: [4, 5], plaster: [5, 3], shingle: [6, 7], wall: [7, 8], cloth: [8, 2.2], leather: [9, 2.6], bark: [10, 8], metal: [11, 1.6], thatch: [12, 6], ash: [13, 7] };
export function makeTextures(renderer) {
  const SZ = pick(256, 512, 512), cam = new T.OrthographicCamera(-1, 1, 1, -1, 0, 1), sc = new T.Scene(), quad = new T.Mesh(new T.PlaneGeometry(2, 2)); sc.add(quad);
  for (const k in list) {
    const m = new T.ShaderMaterial({ defines: { KIND: list[k][0], SZ: SZ.toFixed(1), BUMP: (list[k][1] * SZ / 512).toFixed(2) }, uniforms: { uPass: { value: 0 } }, vertexShader: 'varying vec2 vUv;void main(){vUv=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: SRC, depthTest: false, depthWrite: false, blending: T.NoBlending });
    quad.material = m; TEX[k] = {};
    for (const p of [0, 1]) {
      const rt = new T.WebGLRenderTarget(SZ, SZ, { type: p ? T.UnsignedByteType : T.HalfFloatType, generateMipmaps: true, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping, depthBuffer: false, anisotropy: pick(1, 4, 8) });
      m.uniforms.uPass.value = p; renderer.setRenderTarget(rt); renderer.render(sc, cam); TEX[k][p ? 'n' : 'a'] = rt.texture;
    }
    m.dispose();
  }
  renderer.setRenderTarget(null);
}
