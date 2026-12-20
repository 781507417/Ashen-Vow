// Orthographic sprite baker. Run node bake.mjs from ashen_tools. No packages needed.
// Right-handed model in source pixels: Y up, Z toward camera. Z-buffered
// ellipsoids and tapered sections. Non-opaque foreground pixels store UV + light.
import {writeFileSync,mkdirSync} from 'node:fs';
import {deflateSync,crc32} from 'node:zlib';
const {min,max,sin,cos,hypot,atan2,sqrt,round,abs,PI,exp}=Math, tau=2*PI;
function png(name,w,h,data){
 const u=n=>{let b=Buffer.alloc(4); b.writeUInt32BE(n);return b};
 const chunk=(tag,d)=>{let t=Buffer.concat([Buffer.from(tag),d]);return Buffer.concat([u(d.length),t,u(crc32(t))])};
 let pixels=Buffer.alloc((w*4+1)*h);
 for(let j=0;j<h;j++) data.copy(pixels,j*(w*4+1)+1,j*w*4,(j+1)*w*4);
 writeFileSync(name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(w),u(h),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(pixels)),chunk('IEND',Buffer.alloc(0))]));
}
const W=208,H=176,X=90,Y=151,N=W*H,depth=new Float32Array(N),img=new Uint32Array(N);
const clamp=(x,l=0,h=1)=>min(h,max(x,l)),mix=(x,y,t)=>x+(y-x)*t, smooth=x=>clamp(x)**2*(3-2*clamp(x));
const add=([x,y,z],a,b,c=0)=>[x+a,y+b,z+c], along=(p,a,l,z=0)=>add(p,l*cos(a),l*sin(a),z);
const between=(a,b,t)=>a.map((x,i)=>mix(x,b[i],t));
const ink=0x24162b, night=0x392945, leather=0x804334, gold=0xe79039, glint=0xffdf8a, white=0xfff6dc, steel=0x939bbf, skin=0xffba8d, scarlet=0xc21c43, gem=0x64e6f2;
const lut=new Map();
function palette(c){
 if(!lut.has(c)){
  let ramp=[];
  for(let i=0;i<16;i++){
   let l=[.23,.36,.43,.55,.62,.73,.82,.91,.98,1.04,1.09,1.16,1.23,1.32,1.48,1.65][i];
   let channel=(v,b)=>clamp(round(v*l+b*max(0,1.15-l)+max(0,l-1.12)*175),0,255);
   ramp.push(0xff000000|(channel(c&255,41)<<16)|(channel((c>>8)&255,12)<<8)|channel(c>>16,20))
  }
  lut.set(c,ramp)
 }
 return lut.get(c)
}
const uv=(u,v,l)=>round(clamp(u)*255)|(round(clamp(v)*255)<<8)|(255<<16)|(round(clamp(l,0.08,.94)*255)<<24);
function ball([x,y,z],rx,ry,c,rz=rx,shine=0){
 let pal=palette(c);
 for(let j=max(0,Math.ceil(y-ry+H-Y));j<=min(H-1,y+ry+H-Y);j++){
  let dy=(j-H+Y-y)/ry;
  for(let i=max(0,Math.ceil(X+x-rx));i<=min(W-1,X+x+rx);i++){
   let dx=(i-X-x)/rx,r=1-dx*dx-dy*dy;
   if(r<0)continue;
   let dz=sqrt(r),k=(H-j-1)*W+i,d=z+dz*rz;
   if(depth[k]>d)continue;
   let l=0.34*dz+0.78*dy-0.39*dx;
   let b=4.4+7.4*l+shine*(l>.84?4:l>.53?-1.5:0)+(dz<.45&&dx>.32?3:0);
   img[k]=c<0?uv(.5+dx*.49,.5-dy*.49,b/14):pal[clamp(Math.floor(b),0,15)];depth[k]=d;
  }
 }
}
// Tapered section. For blades the UV is measured directly in grip space,
// independent of the image crop, body pose, and screen-space angle.
function bar(a,b,r,s,c,blade=0){
 let [x,y,z]=a,dx=b[0]-x,dy=b[1]-y,dz=b[2]-z,L=hypot(dx,dy)||.001;
 dx/=L;dy/=L;let R=max(r,s),pal=palette(c);
 let lo=max(0,Math.ceil(X+min(x,b[0])-R)),hi=min(W-1,X+max(x,b[0])+R);
 for(let j=max(0,Math.ceil(min(y,b[1])+H-Y-R));j<=min(H-1,max(y,b[1])+H-Y+R);j++){
  let v=j-H+Y-y;
  for(let i=lo;i<=hi;i++){
   let u=i-X-x,t=(u*dx+v*dy)/L;
   if(t<0||t>1) continue;
   let rad=mix(r,s,t),q=(v*dx-u*dy)/max(.001,rad);
   if(abs(q)>1) continue;
   let k=(H-j-1)*W+i,nt=blade?1-abs(q):sqrt(1-q*q);
   let d=z+t*dz+nt*rad*(blade?.38:.78);
   if(depth[k]>d)continue;
   let sh=5+4*nt+(dx*.77+dy*.31)*q*8;
   if(blade){
    let lum=abs(q)>.79?.96:abs(q)<.12?.93:q<0?.42:.76;
    img[k]=uv((blade-1)*.78+t*(blade==1?.78:.22),.5+q*.48,lum)
   }else img[k]=c<0?uv(t,.5+q*.47,sh/16):pal[clamp(Math.floor(sh),0,15)];
   depth[k]=d;
  }
 }
}
function lock(a,b,c,r,col=gold){
 let m=a;
 for(let j=1;j<=8;j++){
  let t=j/8,n=between(between(a,b,t),between(b,c,t),t);
  bar(m,n,r*(1-(j-1)/8),r*(1-t)+.45,col);
  if(j<8)ball(n,r*(1-t),r*(1-t),col);
  m=n;
 }
}
function limb(a,b,r,s,c){
 bar(a,b,r,s,c);ball(a,r,r,c);ball(b,s,s,c);
}
function knee(a,b,L,sign=1){
 let dx=b[0]-a[0],dy=b[1]-a[1],d=hypot(dx,dy)||.01;
 let reach=sqrt(max(0,L*L-(d*d+(a[2]-b[2])**2)*.25));
 return add(between(a,b,.5),-dy/d*reach*sign,dx/d*reach*sign,0);
}
function copyFrame(buf,f,cols){
 let pos=((f/cols|0)*H*cols+(f%cols))*W;
 for(let j=0;j<H;j++){
  for(let i=0;i<W;i++){
   let k=j*W+i,c=img[k];
   if(!c && (img[k-1]||img[k+1]||img[k-W]||img[k+W])) c=0xff25101b;
   else if(c && (c>>>24)==255 && (depth[k+W]>depth[k]+6||depth[k+1]>depth[k]+7)){
    c=((c&0xfefefe)>>>1)+0xff100911;
   }
   buf.writeUInt32LE(c>>>0,(pos+i)*4)
  }
  pos+=W*cols;
 }
}

function head(p,h,flick,attack,blink){
 const knight=h==0,elf=h==1,mage=h==2,demon=h==3;
 const hair=elf?0xffb535:mage?0xe1d8fa:0xffdaee;
 const accent=[scarlet,0x269263,0x7941a5,0xb51450][h];
 const P=(...args)=>add(p,...args);
 if(knight){
  ball(P(-3,2,0),16,16,steel,14,1);
  ball(P(-7,15,-2),6,6,gold);
  lock(P(-7,16,-4),P(-21,35+flick,-4),P(-41,10+flick,-3),6,0x9e1436);
  lock(P(-6,17,-3),P(-19,30+flick,-2),P(-32,12+flick,0),6,scarlet);
  lock(P(-23,20+flick,1),P(-34,7+flick,0),P(-42,15+flick,0),4,0xb51a39);
  lock(P(-8,20,4),P(-18,29+flick,3),P(-30,17+flick,3),1.6,0xff8754);
  bar(P(-5,17,8),P(9,7,16),2,1.7,gold);
  bar(P(-12,3,14),P(8,10,16),1.8,1.4,gold);
  bar(P(7,10,15),P(17,5,10),1.5,1.2,glint);
  ball(P(6,-1,13),11,8,ink,3);
  bar(P(3,3,17),P(13,1,17),1.2,.8,0xffba4f);
  bar(P(5,3,19),P(11,1,19),.7,.7,white);
  bar(P(0,-3,15),P(12,-5,15),5,7,steel);
  bar(P(12,-4,15),P(17,-2,13),9,4,0xb0b8d5);
  for(let i=0;i<4;i++)bar(P(3+3*i,-1,22),P(4+3*i,-7-i,22),.9,.6,ink);
  bar(P(-2,2,21),P(13,-1,23),1.4,1,glint);
  bar(P(-4,0,16),P(10,-13,19),2,1,0x66668e);
  ball(P(-5,0,18),4,4,gold);ball(P(-5,0,22),2,2,0xffce76);
  for(let j=0;j<3;j++)bar(P(-9,2-j*3,13),P(-20,9-j*4,7),2,0,0xffca63);
  return;
 }
 ball(P(-3,2,-3),17,18,hair,14);
 if(elf){
  ball(P(-17,11,-6),7,7,accent);
  lock(P(-18,14,-7),P(-34,29+flick,-8),P(-42,-6+flick,-7),8,hair);
  lock(P(-27,15,-6),P(-49,3+flick,-6),P(-53,11+flick,-6),6,0xf7a332);
  lock(P(-25,18,-1),P(-38,22+flick,-1),P(-45,1+flick,-1),2,glint);
 }
 for(let j=0;j<4;j++)lock(P(-8,-1,-9-j),P(-17,-23-j*4,-9-j),P(-36-j*4,-16-j*5+flick,-9-j),6,hair);
 ball(P(3,-1,6),13,14,skin,10);
 ball(P(6,-6,9),9,8,0xffd1a6,8);
 if(elf||demon)bar(P(-7,-4,14),P(-21,2,15),4,.4,skin);
 ball(P(-9,-5,19),2.1,2.3,gold);
 ball(P(-9,-9,19),1.4,2.4,demon?scarlet:gem);
 let eye=demon?0xff2961:elf?0x00aa82:0x517fea;
 for(let j=0;j<2;j++){
  let x=j?14:5,rx=j?1.8:3.4;
  if(!blink){
   ball(P(x,-3,17),rx+1,4.45,ink,2);
   ball(P(x,-3.5,19),rx,4,white,1);
   ball(P(x+.65,-3,20),rx*.83,3.55,eye,1.2);
   ball(P(x+.7,-2,21),rx*.55,2.23,ink,1);
   ball(P(x,-1,22),1,1,white);
   ball(P(x+.7,-5,22),.8,.7,0xffe5db);
  }
  bar(P(x-rx-2,blink?-2:2+attack,21),P(x+rx,blink?-2:1-attack,21),1.3,.75,ink);
 }
 bar(P(8,-10,18),P(11,-9.8,18),.66,.66,0x862e49);
 ball(P(0,10,11),14,8,hair,7);
 for(const [cx,ex,ey,r] of [[-15,-11,-22,5],[-5,-6,-14,4],[3,-4,-4,5],[8,3,4,4],[14,18,1,4]]){
  lock(P(2,13,16),P(cx,10,18),P(ex,ey,18),r,hair);
 }
 if(mage){
  bar(P(-4,13,0),P(-10,29,0),18,10,0x56307f);
  bar(P(-9,28,-1),P(-29,24,-2),10,4,0x63358c);
  bar(P(-29,24,-3),P(-35,34,-3),4,.25,0x63358c);
  ball(P(-35,34,0),2.7,2.7,gold);
  bar(P(-19,17,17),P(10,21,17),2.8,2.5,gold);
  limb(P(-27,7,20),P(21,15,20),3.7,2.5,0x482060);
  bar(P(-28,9,24),P(19,17,24),1,.8,0xcb84ff);
  ball(P(1,19,22),5,5,gold);ball(P(1,19,26),3.3,3.7,gem);
 }else if(demon){
  for(let side of [-1,1]){
   let z=side<0?20:3;
   lock(P(side*10,10,z),P(side*26,15,z),P(side*19,29,z),5,0x482544);
   lock(P(side*12,11,z+3),P(side*23,16,z+3),P(side*19,25,z+3),1.4,scarlet);
   bar(P(side*14,11,23),P(3,6,23),2,.7,gold);
  }
  for(let j=-1;j<=1;j++)bar(P(3+j*5,12,22),P(3+j*9,26-abs(j)*5,22),3,.3,0x731738);
  ball(P(3,9,25),3,5,0xff1746);
 }else{
  for(let j=0;j<3;j++)bar(P(-12,5,19),P(-23,7+j*4,20),2,.2,glint);
 }
}

function blade(hand,a,L,width,w,tilt){
 let f=t=>along(hand,a,t*cos(tilt),t*sin(tilt));
 let side=(p,v)=>along(p,a+PI/2,v);
 let rear=w==1?17:10;
 limb(f(-rear),f(6),1.8,2,leather);
 for(let t=-rear+1;t<5;t+=3)bar(f(t),f(t+.8),2.2,2.2,gold);
 ball(f(-rear),3,3,gold);
 bar(f(6),f(L*.78),width,width*.76,-1,1);
 bar(f(L*.78),f(L),width*.76,.05,-1,2);
 let guard=add(f(6),0,0,2);
 for(let d of [-1,1]){
  bar(guard,side(guard,d*(width+5)),2.9,1.4,gold);
  bar(side(guard,d*(width+4)),along(side(guard,d*(width+6)),a,5),1.6,.3,glint);
 }
 ball(add(guard,0,0,2),3,3,glint);
 ball(add(guard,0,0,5),1.9,2.1,w==0?scarlet:gem);
 return f(L);
}
function handgear(w,p,a,bowT,tilt){
 let f=t=>along(p,a,t),q=(x,y)=>along(f(x),a+PI/2,y);
 if(w<3||w==5)return blade(p,a,[55,77,70,0,0,29][w],[4.1,8.5,3.2,0,0,3.4][w],w,tilt);
 if(w==3||w==4){
  let bow=w==3,spread=bow?34:14,reach=bow?0:22,back=bow?-8-bowT*25:4;
  for(let d of [-1,1]){
   let edge=q(reach-8-6*bowT,d*spread),m=q(reach+3,d*spread*.5);
   bar(edge,q(back,0),.65,.65,0xded6ec);
   bar(f(reach),m,2.4,2.7,-1);bar(m,edge,2.7,1.1,-1);
   ball(m,2,2,gold);ball(edge,1.4,1.4,glint);
   bar(q(reach,d*4),q(reach+6,d*10),2,.5,gold);
  }
  if(!bow){
   limb(f(-12),f(21),4.5,3.3,leather);
   bar(q(-6,3),q(24,3),2,2,-1);
   ball(q(14,0),3,3,gold);
   bar(q(17,3),q(17,9),1.7,1,gold);
  }
  if(bowT>.12){
   bar(q(back,1),q(back+42,1),.94,.73,glint);
   bar(q(back+39,1),q(back+46,1),2.6,.1,white);
  }
  return f(reach+4);
 }
 if(w==7){
  ball(p,11,11,-1);
  for(let d of [-1,1])lock(add(p,0,-12,5),add(p,12*d,-9,6),add(p,d*12,1,6),2.5,gold);
  ball(add(p,-3,5,10),2,2,white);return p;
 }
 let sc=w==8;
 limb(f(-30),f(39),1.8,2,0x502652);
 for(let t of [-28,-9,7,31,36])bar(f(t),f(t+2),2.4,2.4,gold);
 if(sc){
  let u=q(42,-14),v=q(32,-31);
  bar(q(39,11),u,1,5,-1,1);bar(u,v,5,3,-1,1);bar(v,q(13,-40),3,0,-1,2);
  bar(q(43,0),q(55,4),3,.3,gold);
  ball(f(39),6,6,gold);ball(add(f(39),0,0,5),4,4,-1);
  return q(13,-40);
 }
 for(let side of [-1,1])lock(q(32,0),q(40,side*18),q(52,side*7),3,gold);
 ball(f(43),8,8,-1);ball(add(f(43),-3,3,8),1.8,2,white);
 return f(43);
}


const beats=[.25,.49,.29,.32,.28,.19,.36,.32,.37];
const impacts=[[1,1,1],[1,2],[1,1,2],[1,2,3],[1,3,1],[1,1,1,2],[1,2,1],[1,2,3],[1,2,1]];
function pose(w,f){
 const h=w<3?0:w<6?1:w<8?2:3, elf=h==1,mag=h==2,demon=h==3;
 const accent=[scarlet,0x208260,0x6836a0,0xa11043][h],cloth=[0x63213b,0x134e4c,0x3b265f,0x391436][h];
 const plate=h==0?steel:h==3?0x6b4767:leather;
 const loop=(f%16)/16*tau,breath=sin(loop),idle=f<16;
 let lift=idle?breath*1.4:0,bend=0,stride=0,wind=idle?sin(loop-.6)*3:0,hipX=0,step=0,raise=0,arm=0;
 let angle=[.82,.32,-.32,.03,.07,-.44,1.06,.6,.99][w],hx=[14,16,11,24,12,14,18,21,19][w],hy=[-12,-12,-10,-6,-8,-13,-14,-3,-9][w],tilt=.04;
 let pull=.1,weight=0,spin=0,other=null,fall=0,land=0,blink=idle&&f==12,feet=[];
 let run=f>=16&&f<32,air=f>=32&&f<48;
 let kneel=f>=52&&f<56;
 if(idle){angle+=.05*breath;hy+=breath*.5}
 if(run){
  bend=7;wind=12+4*sin(loop*2);lift=-2-2*cos(2*loop);
  angle+=.21*sin(loop);hx+=sin(loop)*6;hy+=sin(loop)*4;
  for(let d of [0,PI])feet.push([20*cos(loop+d),max(0,-sin(loop+d))*13]);
 }else if(air){
  let k=(f-32)/15,arc=sin(k*PI);
  bend=5-7*k;lift=2;wind=8-19*cos(k*PI);angle+=.72*cos(k*PI);hy+=8*arc;
  feet=[[mix(-12,-15,k),12*sin(k*PI)**2],[12+9*arc,17*arc]];
 }else if(f<56&&!idle){
  let t=(f-48)%4/3;
  land=kneel?1:.6*sin((.18+t*.82)*PI);bend=8*land;lift=-17*land;
  angle=mix(angle,w<=2?.05:.26,land);hy+=3*land;wind=-6*land;
 }else if(f>=56&&f<64){
  let t=sin((f-55)/9*PI);bend=13*t;lift=-12*t;wind=16*t;step=9*t;
  angle+=t*(w<=2?1.98:1.1);hy+=t*8;hx-=t*12;
 }else if(f>=64&&f<80){
  let t=f<72?sin((f-63)/9*PI):smooth((f-72)/7);
  fall=f<72?0:t;lift=-5*t;blink=t>.35;bend=-8*t;hx-=6*t;angle+=.57*t;wind=-5*t;
 }else if(f>=80){
  const normal=f<144,slot=f<144?0:f<168?1:f<192?2:f<216?3:f<232?4:5;
  let c=normal?min((f-80)>>4,impacts[w].length-1):slot-1;
  let t=normal?((f-80)%16)/15:slot==4?(f-216)/15:slot==5?(f-232)/23:((f-144)%24)/23;
  let rel=normal?beats[w]:slot==1?[.21,.207,.239,.31][h]:slot==2?.34:slot==3?.43:.42;
  let hits=normal?impacts[w][c]:1,gap=hits==3?.21:.28,end=rel+(hits-1)*gap;
  let load=smooth(t/(rel*.62)),swing=smooth((t-rel*.46)/(.74*rel)),out=smooth((t-end-.18)/(.82-end));
  weight=load*(1-out);
  let thrust=exp(-(((t-rel-.045)/.145)**2));
  if(hits>1)for(let i=1;i<hits;i++)thrust=max(thrust,exp(-(((t-rel-i*gap-.03)/.095)**2)));
  let drive=weight*(swing*1.65-.65),heavy=w==1||slot==3;
  bend=(heavy?8:5)*drive;hipX=drive*4;lift=-weight*(heavy?7:4);step=weight*(heavy?10:7);wind=drive*12;
  let target=(x,y,a)=>{hx=mix(hx,x,weight);hy=mix(hy,y,weight);angle=mix(angle,a,weight)};
  if(slot==4){
   bend=-4*weight;step=0;lift=weight*2;target(5,18,1.45);other=[16,2];
  }else if(w==3||w==4){
   let bow=w==3, aimed=slot==3||slot==2&&bow;
   pull=smooth(t/rel)*(1-out);
   let fire=normal?hits:slot==1?6:slot==2?3:1;
   let interval=normal?gap:slot==1?.134:.14;
   for(let n=0;n<fire;n++)pull*=1-exp(-(((t-rel-n*interval-.032)/.055)**2));
   if(t>rel+(fire-1)*interval)pull*=1-smooth((t-rel-(fire-1)*interval)/.05);
   let kick=(1-pull)*thrust;
   let aim=aimed?.84:normal&&c==2?.21-.25*t:0;
   bend=-2*weight-3*kick;
   if(!bow&&c==1)lift-=10*weight;
   target((bow?32:14)-kick*5,aim*18-2+kick*3,aim+kick*.2);
  }else if(w==7){
   let liftOrb=slot==3||c==2;
   if(liftOrb)target(5+14*swing,21-15*swing,1);
   else target((c==1?-13:9)+(c==1?39:18)*swing,(c==1?12:4)*sin(swing*PI)-3+(c==1?4*thrust:0),.6);
  }else if(w==6){
   let sky=slot==3||c==2;
   target(1+20*swing,-7+11*swing,sky?1.68-swing*.44:2.29-swing*2.04+(normal&&c==1?.68*(1-thrust):0));
   other=[6+19*swing,-7+7*swing];
  }else if(w==2&&c!=1&&slot!=3){
   let push=max(thrust,.42*swing);
   target(-3+30*push,-11+10*push,-.14+.2*push);
   tilt=.36*(1-push);other=[-14,-9];
  }else if(demon&&slot>=1&&slot!=2){
   let high=slot==3||slot==5;
   target(9+9*swing,high?18:4,2.2-swing*(high?.72:1.62));
   other=[-2+24*swing,high?14:-2];
   lift+=weight*8;
  }else{
   let reverse=normal&&(c==1&&w!=1||c==3);
   let horizontal=normal&&c==2||slot==1||slot==3;
   let power=heavy?2.54:2.25,low=w==1?-.34:w==8?.26:-.45;
   let a=mix(power,low,swing);
   if(reverse)a=mix(-.55,1.8,swing);
   if(horizontal)a=mix(2.94,-.15,swing);
   if(w==1&&normal&&c==1){
    a=mix(2.03,-.37,swing)+.31*exp(-(((t-.63)/.07)**2));
    lift-=3*weight;
   }
   if((w==5||w==8)&&normal&&hits>1){
    a=mix(a,w==5?-0.39:0.37,smooth((t-rel-.04)/gap));
   }
   if(slot==2&&w!=1)a=mix(-.57,1.62,swing);
   if(w==5)a+=.17;
   let sweep=sin(PI*swing);
   tilt=(horizontal?1.27:.58)*sweep+.05;
   if(reverse||slot==2&&w!=1)tilt+=.52*(1-swing);
   tilt+=w==1?.25:0;
   if(w==5&&normal&&c==2)other=[mix(-12,18,swing),mix(-8,6,swing)];
   let handA=horizontal?-.18:a*.79-.36;
   target(horizontal?-6+31*swing:4+19*cos(handA),horizontal?-9+8*swing:sin(handA)*16-4,a);
   if(w==1){hy-=2*weight;tilt=max(tilt,.35)}
   if(w==5&&!other)other=[mix(18,-11,swing),-2-8*swing];
  }
 }
 const root=[hipX,31+lift,0],shoulder=add(root,bend,20-abs(bend)*.25,0);
 const crown=add(shoulder,2+bend*.28,17,-1);
 if(!feet.length)feet=[[-12-step,0],[12+step,0]];
 for(let i of [1,0]){
  let side=i?1:-1,z=-side*6;
  let foot=[feet[i][0],5+feet[i][1],z],joint=add(root,side*4,-2,z*.62);
  let k=knee(joint,foot,14.35);
  limb(joint,k,6,4.8,night);
  limb(k,foot,5.4,4.6,plate);
  ball(add(foot,2,-1),8,4.3,plate,5.8,1);
  bar(add(foot,-5,-3,4),add(foot,10,-3,4),1,1,ink);
  bar(add(foot,-5,-1,5),add(foot,9,-1,5),.7,.7,gold);
  ball(add(k,2,0,1),5.4,5.4,gold);
  ball(add(k,2,0,3),4.7,4.5,plate,5,1);
 }
 // Cloak and articulated wing feathers behind the shoulders.
 for(let j=0;j<12;j++){
  let flap=sin(f*.42+j*.17)*2+wind;
  let corner=add(root,-19-j*1.3-flap*.46,-17+j*1.72+flap,-22);
  lock(add(shoulder,-5,3,-20),add(root,-13-j,-6+flap,-22),corner,7,j==0?gold:j%4==1?accent:cloth);
  ball(corner,2.6,2,j==0?gold:accent);
 }
 if(demon)for(let s of [-1,1]){
  let start=add(shoulder,-6,-2,-28);
  let flap=(idle?breath:sin(f*.46))*6+weight*10;
  for(let j=0;j<6;j++){
   let len=(52-3*j)*(s==1?.85:1);
   let tip=add(start,s*len,22-j*8+flap,-7);
   lock(start,add(start,s*23,9-j*5+flap,-4),tip,6,j%2?0x5c1547:0x872240);
   bar(add(start,s*20,6-j*4+flap,-1),add(tip,0,0,5),1,.3,scarlet);
  }
 }
 limb(root,shoulder,10,12,cloth);
 bar(add(root,0,-8),add(root,0,8),14,8,accent);
 bar(add(root,0,1,6),add(root,0,6,6),11,10,leather);
 ball(add(root,3,4,14),3.5,3.4,gold);
 ball(add(root,4,4,17),1.9,1.9,gem);
 ball(add(shoulder,1,-7,1),11,10,h==0?steel:accent,11,1);
 for(let dx of [-1,1])bar(add(shoulder,dx*9,1,10),add(shoulder,3,-12,13),1.6,1,gold);
 ball(add(shoulder,0,3,1),14.5,5,accent,13);
 ball(add(shoulder,5,0,13),3,3,gold);
 ball(add(shoulder,5,0,16),2,2,h==3?scarlet:gem);
 head(crown,h,wind*.56,weight,blink);
 if(w<=2){
  let extent=[55,77,70][w]*cos(tilt);
  angle=clamp(angle,-Math.asin(clamp((shoulder[1]+hy-1)/extent)),PI);
 }
 let grip=add(shoulder,hx,hy,20),off=add(shoulder,...(other||[12,-16]),-5);
 if(w==1||w==8)off=add(along(grip,angle,-10),0,0,-1);
 if(w==3)off=add(along(grip,angle,-8-25*pull),0,0,1);
 if(w==4)off=add(along(grip,angle,8),1,-4,-2);
 if(w==7)off=add(grip,6,-8,-4);
 if(run&&[0,2,5,6].includes(w))off=add(off,-8-13*sin(loop),5*sin(loop));
 if(w==5)handgear(w,off,weight*1.8-.78,.1,.1);
 let tip=handgear(w,grip,angle,pull,tilt);
 for(let near of [false,true]){
  let start=add(shoulder,near?-5:6,-1,near?12:-8);
  let end=near?(w==7?add(grip,-6,-7,4):grip):off;
  let joint=knee(start,end,16,-1);
  joint[2]+=near?2:-1;
  limb(start,joint,4.7,4.1,cloth);
  limb(joint,end,4.4,3.2,plate);
  let cuff=between(joint,end,.65);
  ball(cuff,4.8,4.6,gold);
  ball(start,8,7.8,gold,8);
  ball(add(start,0,1.6,1),7.7,6.8,h==0?steel:accent,8,1);
  ball(add(start,-2,0,9),1.6,1.6,glint);
  let glove=add(end,0,0,3),color=h==0?steel:elf?leather:skin;
  ball(glove,4.7,4.9,color,4.9,1);
  for(let i=0;i<3;i++)ball(add(glove,i*2-2,-1,4),1.45,2.6,color,1.8);
  ball(add(glove,2,2,4),2.4,1.7,color);
 }
 if(fall){
  // Rotate the assembled figure about the hip and settle onto the floor.
  let frame=img.slice();img.fill(0);
  let a=fall*1.53,x0=X+5*fall,y0=Y-mix(30,50,fall);
  for(let j=0;j<H;j++)for(let i=0;i<W;i++){
   let x=round((i-x0)*cos(a)-(j-y0)*sin(a)+X),y=round((j-y0)*cos(a)+(i-x0)*sin(a)+Y-30);
   if(x>=0&&x<W&&y>=0&&y<H)img[j*W+i]=frame[y*W+x];
  }
  let bottom=H-1;
  while(bottom>0&&!img.subarray(bottom*W,bottom*W+W).some(Boolean))bottom--;
  let dy=max(0,Y-bottom);
  img.copyWithin(dy*W,0);
  img.fill(0,0,dy*W);
 }
 return [tip[0],tip[1],grip[0],grip[1]].map(round)
}

const names=['knight/arming','knight/great','knight/long','ranger/bow','ranger/cross','ranger/daggers','mage/staff','mage/orb','lise/scythe'];
for(const dir of ['knight','ranger','mage','lise'])mkdirSync('../ashen_vow/art/motion/'+dir,{recursive:true});
mkdirSync('../ashen_build/preview',{recursive:true});
// The inventory icon uses the same crescent geometry as the wielded weapon.
depth.fill(-200);img.fill(0);
handgear(8,[-3,55,0],.97,0,0);
for(let k=0;k<N;k++)if(img[k]&&(img[k]>>>24)!=255)img[k]=palette(0xce8eee)[(img[k]>>>28)];
let icon=Buffer.alloc(N*4);copyFrame(icon,0,1);png('../ashen_vow/art/motion/lise/icon.png',W,H,icon);
const sample=process.argv.includes('--sample');
const table=[];
const review=[0,20,40,82,85,88,90,98,107,120,155,181];
let sheet=Buffer.alloc(W*H*4*review.length*9);
for(let w=0;w<9;w++){
 let out=sample?null:Buffer.alloc(W*H*4*256),t=[],edges=[];
 for(let f=0;f<256;f++){
  if(sample&&!review.includes(f))continue;
  depth.fill(-200);img.fill(0);
  t.push(pose(w,f));
  if(img.subarray(0,W).some(Boolean)||img.subarray(-W).some(Boolean)||img.some((v,i)=>v&&(i%W==0||i%W==W-1)))edges.push(f);
  if(!sample)copyFrame(out,f,16);
  if(review.includes(f)){
   for(let k=0;k<N;k++)if(img[k]&&(img[k]>>>24)!=255)img[k]=palette(0x80ceff)[(img[k]>>>28)];
   copyFrame(sheet,w*review.length+review.indexOf(f),review.length);
  }
 }
 if(!sample)png('../ashen_vow/art/motion/'+names[w]+'.png',16*W,16*H,out);
 console.log(names[w],edges.length,edges.slice(0,20));
 table.push(t);
}
png('../ashen_build/preview/rig.png',review.length*W,9*H,sheet);
if(!sample)writeFileSync('../ashen_vow/game/rig_data.gd','# Generated by ashen_tools/bake.mjs. Per frame tip XY, grip XY.\nextends RefCounted\nconst MARKERS=[\n'+table.map(t=>'\t'+JSON.stringify(t)).join(',\n')+'\n]\n');

