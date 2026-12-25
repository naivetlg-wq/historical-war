// Gemi fenerleri ve yangın ışığı: karanlıkta yanan lambalar, parıltı, güverteyi aydınlatan ışık
import {THREE,GU,lam} from './gfx.js';
const N=140;
export class Fener{constructor(sc,wsc,nl){this.v=new THREE.Vector3();this.M=new THREE.Matrix4();
  const mk=(g,m)=>{const o=new THREE.InstancedMesh(g,m,N);o.frustumCulled=false;o.count=0;o.instanceMatrix.setUsage(THREE.DynamicDrawUsage);sc.add(o);return o};
  this.cam=new THREE.MeshBasicMaterial({color:0xffc060,fog:false});this.a=mk(new THREE.CylinderGeometry(.15,.11,.34,7),this.cam);
  const cap=new THREE.ConeGeometry(.21,.18,7);cap.translate(0,.26,0);const b=new THREE.CylinderGeometry(.17,.13,.05,7);b.translate(0,-.19,0);this.k=mk(cap,lam({color:0x3a2c1a}));this.t=mk(b,lam({color:0x3a2c1a}));
  const g=this.g=new THREE.BufferGeometry();this.p=new THREE.BufferAttribute(new Float32Array(N*3),3);this.q=new THREE.BufferAttribute(new Float32Array(N*2),2);g.setAttribute('position',this.p);g.setAttribute('k',this.q);
  this.pt=new THREE.Points(g,new THREE.ShaderMaterial({transparent:true,depthWrite:false,blending:THREE.AdditiveBlending,uniforms:{...GU,H:{value:800}},vertexShader:'attribute vec2 k;uniform float H;varying float a;varying float f;void main(){vec4 m=viewMatrix*vec4(position,1.);gl_Position=projectionMatrix*m;gl_Position.z-=.02*gl_Position.w/max(1.,-m.z);a=k.x;f=k.y;gl_PointSize=clamp(H*(k.y>0.?7.:2.9)/max(1.,-m.z),4.,k.y>0.?420.:190.);}',
   fragmentShader:'varying float a;varying float f;void main(){float r=length(gl_PointCoord-.5)*2.;float g=pow(max(0.,1.-r),2.6)*.55+pow(max(0.,1.-r*3.2),2.)*.9*(1.-f);gl_FragColor=vec4(mix(vec3(1.,.55,.20),vec3(1.,.36,.10),f)*g*a,1.);}'}));this.pt.frustumCulled=false;this.pt.renderOrder=6;wsc.add(this.pt);
  this.L=[];for(let i=0;i<nl;i++){const l=new THREE.PointLight(0xffa04a,0,30,1.7);sc.add(l);this.L.push(l)}}
 // l: görünen gemiler; W3: yerel → dünya
 update(l,me,cam,t,W3,isk){const n=GU.uGece.value,on=THREE.MathUtils.smoothstep(n,.18,.7);let c=0,g=0;const P=this.p.array,K=this.q.array,li=[];this.cam.color.setRGB(.30+2.6*on,.24+1.45*on,.14+.55*on);this.pt.material.uniforms.H.value=innerHeight*.9;
  for(const s of l){if(!s.m||s.sink>.25)continue;const lan=s.m.userData.g.lan||[],d=Math.hypot(s.x-cam.position.x,s.z-cam.position.z);s.fnr=on?(s.q.L<16?.5:1):0;
   for(let i=0;i<lan.length;i++){if(d>420&&i)break;const v=W3(s,...lan[i]);if(d<160&&c<N){this.M.makeTranslation(v.x,v.y,v.z);this.a.setMatrixAt(c,this.M);this.k.setMatrixAt(c,this.M);this.t.setMatrixAt(c++,this.M)}if(on&&g<N){const f=.86+.14*Math.sin(t*7+i*2.3+s.i)*Math.sin(t*4.1+i);P[g*3]=v.x;P[g*3+1]=v.y;P[g*3+2]=v.z;K[g*2]=on*f*(i?.75:1);K[g*2+1]=0;g++;if(s===me&&i<2||!i&&d<150)li.push([v.x,v.y-.1,v.z,30*on*f,s===me?-100+i:d,26])}}
   if(s.fire>0&&s.fp)for(const q of s.fp){const v=W3(s,q.x,q.y+1.2,q.z);if(g<N){const f=.7+.3*Math.sin(t*13+q.x*3)*Math.sin(t*7.7);P[g*3]=v.x;P[g*3+1]=v.y;P[g*3+2]=v.z;K[g*2]=Math.min(1,.25+s.fire)*f*(.35+.65*n);K[g*2+1]=1;g++;if(q===s.fp[0])li.push([v.x,v.y+.8,v.z,(50+130*s.fire)*f*(.4+.6*n),d-200,38])}}}
  for(const o of[this.a,this.k,this.t]){o.count=c;o.visible=c>0;o.instanceMatrix.needsUpdate=true}this.g.setDrawRange(0,g);this.pt.visible=g>0;this.p.needsUpdate=this.q.needsUpdate=true;
  if(isk)for(const q of isk){const k=q.l/q.L;li.push([q.x,q.y,q.z,q.g*k*k*(.45+.55*n),-900+Math.hypot(q.x-cam.position.x,q.z-cam.position.z)*.1,46])}li.sort((a,b)=>a[4]-b[4]);this.L.forEach((o,i)=>{const q=li[i];if(q){o.position.set(q[0],q[1],q[2]);o.intensity=q[3];o.distance=q[5]}else o.intensity=0})}}
