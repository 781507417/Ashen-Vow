// Ashen Vow | Four original rupture animations and their impact accents.
// node rupture.mjs    (22.15+; no modules, assets or input audio required)
// Each animation is a single native-resolution texture lookup at runtime.
import {writeFileSync,mkdirSync} from 'node:fs';
import {crc32,deflateSync} from 'node:zlib';
const out=new URL('../ashen_vow/art/bosses/impact/',import.meta.url);
mkdirSync(out,{recursive:true});
const {PI,sin,cos,exp,round,ceil,floor,max,min,sqrt,hypot,abs,tanh}=Math;
const TAU=PI*2,rate=44100;
const clamp=x=>max(0,min(1,x));
let seed=998342;
function random(){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return seed/4294967296}
function voice(t0,len,fn){
  const pos=round(t0*rate),n=round(len*rate);
  for(let j=0;j<n && pos+j<pcm.length;j++)
    pcm[pos+j]+=fn(j/rate,j/n)*min(1,j/15,(n-j)/170);
}
// Exponential pitch drop with continuous phase. Keep the low end short; these
// voices layer on top of a weapon hit and can coexist with a boss's cast cue.
function ring(t0,len,f,v,drop=0,tau=.015,decay=6){
  voice(t0,len,(t,k)=>v*sin(TAU*(f*t+tau*drop*(1-exp(-t/tau))))*exp(-k*decay));
}
function metal(t0,len,root,v){
  [1,1.479,2.361,3.714,5.802].forEach((ratio,j)=>
    ring(t0+.00039*j,len*(1-.117*j),root*ratio,v/(1+j*.94),root*.06,.009));
}
// Band-pass via an exact-pole resonator. Bright transients and a darker tail.
function breath(t0,len,hz,to,bw,amount,decay=5){
  let x=0,y=0;
  const r=exp(-TAU*bw/rate),q=sqrt(1-r*r);
  voice(t0,len,(t,k)=>{
    const phase=TAU*hz*(to/hz)**k/rate;
    const c=r*cos(phase),s=r*sin(phase),old=x;
    x=c*x-s*y+q*(random()*2-1);
    y=c*y+s*old;
    return amount*x*(decay>0?exp(-k*decay):sin(PI*k)**1.5);
  });
}
function strike(t0,f,v) {
  ring(t0,.176,f,v,226,.009,5.3);
  ring(t0+.004,.123,f*1.63,v*.34,75,.011);
  breath(t0,.108,980,280,242,v*1.7);
  breath(t0,.047,4750,1660,960,v*.74);
}
function grit(t0,w,f,v,n) {
  for(let j=0;j<n;j++){
    let at=t0+w*(j/n)**1.65;
    const gain=(1-j/n)*v, hz=f*(.6+1.4*random());
    breath(at,.017+random()*.022,hz,hz*.47,hz*.11,gain);
    ring(at,.043+random()*.024,hz*.75,gain*.24,hz*.45,.001);
  }
}
let pcm;
function exportAudio(name,len,peak,compose){
  pcm=new Float64Array(round(rate*len));
  compose();
  const pcm16=Buffer.alloc(44+pcm.length*2);
  pcm16.write('RIFF');pcm16.writeUInt32LE(pcm16.length-8,4);pcm16.write('WAVEfmt ',8);
  pcm16.writeUInt32LE(16,16);pcm16.writeUInt16LE(1,20);pcm16.writeUInt16LE(1,22);
  pcm16.writeUInt32LE(rate,24);pcm16.writeUInt32LE(rate*2,28);
  pcm16.writeUInt16LE(2,32);pcm16.writeUInt16LE(16,34);
  pcm16.write('data',36);pcm16.writeUInt32LE(pcm.length*2,40);
  let dc=0,pk=0,rms=0;
  for(let i=0;i<pcm.length;i++) {
    const sample=pcm[i]+.092*(pcm[i-1321]||0)+.062*(pcm[i-1901]||0);
    dc+=.005*(sample-dc);
    pcm[i]=tanh((sample-dc)*1.35)*min(1,(pcm.length-i)/650);
    pk=max(pk,abs(pcm[i]));
    rms+=pcm[i]**2;
  }
  for(let i=0;i<pcm.length;i++)pcm16.writeInt16LE(round(pcm[i]*peak/pk*32760),44+i*2);
  console.log(name,len+'s, RMS', (20*Math.log10(sqrt(rms/pcm.length)*peak/pk)).toFixed(1)+'dBFS');
  writeFileSync(new URL('rupture_'+name+'.wav',out),pcm16);
}
exportAudio('crit',.315,.72,()=>{
  strike(.006,91,.96);
  breath(0,.072,1050,6500,1190,.52);
  ring(.011,.274,291,.32,46);
  metal(.009,.251,755,.26);
  grit(.024,.138,2940,.62,11);
  breath(.026,.154,2240,240,524,.48,3.5);
});
exportAudio('skill',.433,.73,()=>{
  strike(.004,66,.83);
  breath(.009,.216,2600,200,322,1.04,3.1);
  breath(.052,.26,520,2440,117,.51,0);
  ring(.008,.337,147,.53,240,.021,5.0);
  ring(.046,.351,441,.22,133,.024);
  for(let j=0;j<6;j++) {
    let hz=[440,587.33,880,1174.66,1468.32,2349.32][j];
    let at=.048+j*.017;
    ring(at,.225,hz,.178-j*.015,-hz*.017,.024,4.5);
    ring(at+.007,.201,hz*1.011,.089-j*.007);
  }
});
exportAudio('chain',.346,.69,()=>{
  [0,.056,.117].forEach((at,j)=>{
    const v=[.53,.48,.81][j];
    strike(at,185-j*32,v*.82);
    breath(at,.071,3880,820,350,v*1.35);
    metal(at+.005,j===2?.199:.119,[587,784,1174][j],v*.51);
    ring(at+.003,.092,1120+j*285,.22,387);
  });
});
exportAudio('break',.541,.82,()=>{
  breath(.001,.068,227,2900,357,1.1,0);
  metal(.001,.084,493,.265);
  strike(.043,58,1.04);
  strike(.064,87,.59);
  ring(.047,.25,67,.56,29,.038);
  metal(.052,.417,214,.29);
  breath(.052,.28,1760,186,415,1.38,4.7);
  grit(.046,.27,3700,1.1,26);
  for(let i=0;i<8;i++){
    const at=.072+.005*i*i;
    let f=680+random()*1500;
    metal(at,.17,f,.17-i*.013);
    breath(at,.03,f,f*.49,285,.48-i*.045);
  }
});

// Eight 192x160 cells per row. Anchor at (96,80). All timing here is at
// 60 Hz. Tracers and silhouettes use integer pixel contours, no filtering.
const W=192,H=160,COLS=8,COUNT=96,AW=W*COLS,AH=H*COUNT/COLS;
const data=Buffer.alloc(AH*(AW*4+1));
const frame=new Uint32Array(W*H);
function tint(rgb,a=1){return (rgb<<8|round(255*clamp(a)))>>>0}
function pixel(x,y,c){
  x=round(x)+W/2; y=round(y)+H/2;
  if(x<1||y<1||x>=W-1||y>=H-1||!(c&255)) return;
  const j=y*W+x;
  if((frame[j]&255)*.78<=(c&255)) frame[j]=c;
}
function line(x,y,b,d,c){
  const steps=max(1,ceil(max(abs(b-x),abs(d-y))));
  for(let i=0;i<=steps;i++)pixel(x+(b-x)*i/steps,y+(d-y)*i/steps,c);
}
function path(pts,c){for(let i=1;i<pts.length;i++)line(...pts[i-1],...pts[i],c)}
function fill(pts,c){
  let ys=pts.map(p=>p[1]);
  for(let y=ceil(min(...ys));y<=floor(max(...ys));y++){
    const hits=[];
    for(let j=0;j<pts.length;j++){
      const [x1,y1]=pts[j],[x2,y2]=pts[(j+1)%pts.length];
      if((y1<=y&&y<y2)||(y2<=y&&y<y1))hits.push(x1+(x2-x1)*(y-y1)/(y2-y1));
    }
    hits.sort((a,b)=>a-b);
    for(let i=1;i<hits.length;i+=2)
      for(let x=ceil(hits[i-1]);x<=floor(hits[i]);x++)pixel(x,y,c);
  }
  path([...pts,pts[0]],c);
}
function polar(x,y,r,t,sy=1){return [x+r*cos(t),y+r*sin(t)*sy]}
function flare(x,y,r,outer,inner,a=1){
  if(r<.6)return;
  for(let j=-floor(r);j<=floor(r);j++){
    let h=abs(j)/r, k=1-h;
    const w=max(0,floor(k*k*r*.5));
    for(let i=-w;i<=w;i++){
      const c=abs(i)<.3+h*k && h<.7?inner:outer;
      pixel(x+i,y+j,tint(c,a));pixel(x+j*.8,y+i,tint(c,a));
    }
  }
  pixel(x,y,tint(0xfffeef,a));
}
function diamond(x,y,ang,w,h,pal,a=1){
  if(w<.4||h<.7)return;
  let tip=polar(x,y,h,ang),tail=polar(x,y,-h,ang);
  let left=polar(x,y,w,ang-PI/2),right=polar(x,y,w,ang+PI/2);
  fill([tail,left,tip,right],tint(pal[0],a));
  fill([tail,left,tip],tint(pal[1],a));
  path([tail,tip],tint(pal[2],a));
}
function ray(x,y,t,r0,r1,w,pal,a=1){
  if(r1<r0+.55||w<.2)return;
  let tip=polar(x,y,r1,t),tail=polar(x,y,r0,t);
  let p=polar(x,y,r0+(r1-r0)*.29,t);
  let left=polar(...p,w,t-PI/2),right=polar(...p,w*.7,t+PI/2);
  fill([tail,left,tip,right],tint(pal[0],a));
  fill([tail,left,tip],tint(pal[1],a));
  path([tail,polar(x,y,r1-(r1-r0)*.17,t)],tint(pal[2],a));
}
function arc(x,y,ang,sweep,r,sy,c){
  const steps=max(1,ceil(abs(r*sweep)));
  for(let i=0;i<=steps;i++)pixel(...polar(x,y,r,ang+sweep*i/steps,sy),c);
}
const sun=[0xe33a24,0xff9a29,0xfffcad],rose=[0xa9204e,0xff4a46,0xffd565];
const ice=[0x4556de,0x59daff,0xeeffff],star=[0x7b39c8,0xea88ff,0xfff5ff];
const mint=[0x037e91,0x45ffcd,0xedffe3];
function scatter(k,arcs,span,reach,fall,pal,spin=0){
  for(let j=0;j<arcs;j++){
    let delay=random()*.17;
    let t=(k-delay)*(1+random()*.6);
    let r=reach*(.47+.53*random());
    let ang=span[0]+(span[1]-span[0])*random();
    let s=.64+random()*1.75;
    if(t<0||t>=1)continue;
    let d=r*(1-(1-t)**2);
    let x=d*cos(ang+spin*t),y=d*sin(ang+spin*t)+fall*t*t,alpha=1-t**3;
    if(j%6===0)flare(x,y,(1-t)*4,pal[1],pal[2],alpha);
    else if(j%2)diamond(x,y,ang+t*4,s*(1-t),s*2.1*(1-t),pal,alpha);
    else ray(0,fall*t*t,ang+spin*t,max(0,d-12*(1-t)**3),d,.9*(1-t),pal,alpha);
  }
}
// A fractured, forward-pointing corona. The incoming blade owns the centre.
function crit(i){
  const k=(i+.55)/16, spread=1-(1-k)**6, soft=1-k**2;
  for(let j=0;j<11;j++){
    let a=j/10*2.07-1.21;
    let r=spread*(30+random()*43);
    let shift=-4*k;
    if(j%2===0)ray(0,shift,a,r*min(1,k*1.44),r,1.44*soft,sun,soft);
    if(k<.34&&j%2===1)ray(0,0,a+1.36,7+51*k,30*spread,1.35*soft,rose,soft*.8);
  }
  for(let [a,r,b] of [[-.59,102,5],[-.15,87,3.5],[.41,62,2.7],[-1.13,58,2.1]]){
    ray(0,-4*k,a,r*spread*min(1,k*1.43),r*spread,b*soft*soft,sun,soft);
    ray(0,-4*k,a+.081,r*spread*min(1,k*1.88),r*spread*.9,1.2*soft,rose,soft);
  }
  if(k<.42)flare(0,0,14*(1-k*2),0xffaf32,0xfff6a6);
  scatter(k,28,[-1.68,.49],92,24,sun);
  scatter(k,9,[-3.7,-1.7],44,9,rose);
  // Keep a few coals drifting beyond the high-velocity streaks.
  for(let j=0;j<6;j++){
    let a=-1.38+j*.27;
    let r=(48+j%3*13)*(1-(1-k)**2);
    let x=r*cos(a), y=r*sin(a)+k*k*17;
    let heat=clamp((k-.20)*4);
    pixel(x,y,tint(sun[1],heat*.88));
    pixel(x-1,y,tint(rose[0],heat*.77));
    if(k<.83)pixel(x,y+1,tint(sun[2],heat));
  }
}
// A cold sixfold seal. The orbit pulls into focus then separates at its joints.
function skill(i){
  const k=(i+.5)/24, spread=1-(1-k)**5, fade=1-k**3;
  const spin=-.6+.92*spread+.37*k, r=13+43*spread,inner=r+2;
  for(let j=0;j<6;j++){
    let t=spin+j*TAU/6, pal=j%2?star:ice;
    let width=(1-k**1.6)*.64;
    arc(0,0,t-width*.54,width,r,.94,tint(pal[0],fade));
    arc(0,0,t-width*.54,width*.72,r+1,.94,tint(pal[1],fade));
    arc(0,0,t+.08,width*.36,r+4,.94,tint(pal[2],fade*.85));
    let knot=polar(0,0,r+1,t,.94);
    let h=9*fade*(j%2?.86:1);
    diamond(...knot,t,3.4*fade,h,pal,fade);
    if(k<.4)ray(0,0,t,7+k*82,r-8,1.4,pal,(1-k*2.5)*.8);
    let axial=t+PI/6+(.65-k)*.45;
    let p=polar(0,0,inner*.77,axial,.94);
    flare(...p,(2+3*sin((k+j)*PI)**2)*fade,pal[1],pal[2],fade);
    for(let s of [-1,1]){
      let a=t+.077*s;
      ray(0,0,a,r+5,r+5+8*fade,1*fade,pal,.72*fade);
    }
  }
  scatter(k,24,[-PI,PI],75,1,ice,.63);
}
// Three blade sweeps. Their tips open at the same offsets as the sound.
function chain(i){
  const k=(i+.5)/24;
  for(let j=0;j<3;j++){
    const t=clamp((i+.6-[0,3.36,7.02][j])/(j===2?17:15));
    if(!t||t>=1)continue;
    const prog=1-(1-t)**4, scale=1-t*t;
    const reach=j===2?82:66;
    const theta=[-.49,.52,-.09][j], offset=[-8,9,16][j], curve=[-16,19,-18][j];
    const pal=j===0?mint:j===1?[0x842680,0xff93ca,0xfffcda]:[0xb2500b,0xffde42,0xfffee3];
    const front=prog*2-1, end=-1+1.78*t**1.17;
    function pos(u,w=0){
      const x=u*reach,y=offset+u*u*curve+w;
      return [x*cos(theta)-y*sin(theta),x*sin(theta)+y*cos(theta)];
    }
    for(let n=0;n<=166;n++){
      const s=n/166,u=front+(end-front)*s;
      const width=(.28+sqrt(s)*(1-s)**1.7*18)*scale;
      const light=(.99-.1*s)*scale;
      path([pos(u,-.3),pos(u,width)],tint(pal[0],light));
      path([pos(u,-.3),pos(u,width*.64)],tint(pal[1],light));
      if(s<.83)path([pos(u),pos(u,width*.25)],tint(pal[2],light));
      if(s>.16&&s<.53||s>.72&&s<.82){
        pixel(...pos(u,-4),tint(pal[1],light*.81));
        if(s>.23&&s<.4)pixel(...pos(u,width+3),tint(pal[2],light*.66));
      }
    }
    const tip=pos(front);
    flare(...tip,(j===2?9:6)*scale,pal[1],pal[2],scale);
    for(let n=1;n<4;n++){
      const u=front+(end-front)*(.08+n*.19);
      diamond(...pos(u,(n===2?-1:1)*(6+8*prog)),theta+u,.98*scale,2.8*scale,pal,scale);
    }
  }
  scatter(k,21,[-PI,PI],67,8,mint,-.39);
}

// Broken crest. Two brass-edged halves pivot away from their shared crack.
// The fault reaches the rim in three frames, at the low drum transient.
function broken(i){
  const k=clamp((i-2.55)/29), spread=1-(1-k)**4, fade=1-k*k;
  const split=1-(1-k)**2;
  if(i>=2){
    for(let j=0;j<10;j++){
      const t=-.78+j*TAU/10;
      let r=(j%2?61:75)*spread;
      let a=clamp(1-k*1.55);
      ray(0,0,t,r*min(1,k*1.66),r,2.7*a,j%2?sun:rose,a);
      if(j%2)arc(0,0,t-.21,.31*a,r*.86,1,tint(rose[1],a*.8));
    }
  }
  for(let s of [-1,1]){
    let t=s*(.06+.51*split+.36*k),sc=1-k**2;
    let dx=s*(25*spread+10*k),dy=28*k*k-26*k+4*s*spread;
    function tr(x,y){
      x*=sc;y*=sc;
      return [dx+x*cos(t)-y*sin(t),dy+y*cos(t)+x*sin(t)];
    }
    function paint(shape,c,a=1){fill(shape.map(p=>tr(...p)),tint(c,a*fade))}
    function outline(pts,c,a=1){path(pts.map(p=>tr(...p)),tint(c,a*fade))}
    const fault=[[-1,-20],[3,-9],[-3,-6],[1,1],[-3,3],[1,10],[-2,13],[1,21]];
    let edge=[[8,-15],[18,-13],[17,0],[13,11],[7,16]].map(([x,y])=>[s*x,y]);
    paint([fault[0],...edge,...fault.slice(1).reverse()],0x39142e);
    outline([fault[0],...edge,fault.at(-1)],0xff8949);
    outline([[s*3,-16],[s*9,-12],[s*16,-11],[s*15,1],[s*11,10],[s*3,17]],0xffdb7c);
    outline([[s*7,-14],[s*16,-12],[s*15,-6]],0xfffcbd);
    paint([[s*4,-11],[s*13,-9],[s*12,0],[s*5,11]],0xbe2948);
    paint([[s*5,-9],[s*11,-8],[s*6,-1]],0xff714b);
    outline([[s*5,5],[s*8,1],[s*12,-4]],0xffeb9a);
    for(let h=0;h<2;h++)
      outline([[s*7,-8+h*4],[s*8,-7+h*4]],0xffd269);
    outline(fault,0xff6c4e);
    outline(fault.slice(0,min(8,2+i*2)),0xffffc5);
    if(i<9)flare(...tr(s*12,-11),4*(1-i/9),0xffad45,0xfffab5);
  }
  if(i>=2&&i<=13){
    const t=clamp((i-2)/12);
    let a=1-t;
    for(let s of [-1,1])ray(0,0,-1.13+PI*(s>0?1:0),47*t,32+32*t,4.5*a,sun,a);
    flare(0,0,13*a,0xff5e58,0xffefc5,a);
  }
  if(i>=3){
    scatter(k,30,[-PI,PI],80,27,sun);
    scatter(k,23,[-PI,PI],63,24,rose);
  }
}
function writeCell(id,fade){
  let x0=(id%COLS)*W,y0=floor(id/COLS)*H;
  for(let y=0;y<H;y++)for(let x=0;x<W;x++){
    let ix=y*W+x,c=frame[ix];
    if(!c){
      // Hard one-native-pixel keyline keeps silhouettes apart in the forge.
      let a=max(frame[ix-W]&255, frame[ix-1]&255,frame[ix+1]&255,frame[ix+W]&255);
      if(!a)continue;
      c=tint(0x1a1026,a*.6/255);
    }
    let k=clamp(min(x,W-x-1,y,H-y-1)/6);
    let a=round((c&255)*fade*k);
    data.writeUInt32BE(((c&0xffffff00)|a)>>>0,1+(x0+x)*4+(y0+y)*(AW*4+1));
  }
}
let id=0;
for(let [kind,total] of [[crit,16],[skill,24],[chain,24],[broken,32]]){
  for(let i=0;i<total;i++){
    seed=24598+total;
    frame.fill(0);kind(i);
    writeCell(id++,clamp((total-i)/4));
  }
}
const u32=x=>{let b=Buffer.alloc(4);b.writeUInt32BE(x);return b};
function part(tag,bytes){
  const buf=Buffer.concat([Buffer.from(tag),bytes]);
  return Buffer.concat([u32(bytes.length),buf,u32(crc32(buf))]);
}
writeFileSync(new URL('rupture.png',out),Buffer.concat([
  Buffer.from('89504e470d0a1a0a','hex'),
  part('IHDR',Buffer.concat([u32(AW),u32(AH),Buffer.from([8,6,0,0,0])])),
  part('IDAT',deflateSync(data,{level:9})),part('IEND',Buffer.alloc(0))
]));
console.log(id,'native pixel cells',AW+'x'+AH);