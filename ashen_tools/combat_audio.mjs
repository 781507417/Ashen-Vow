// Reproducible mono combat stems for Ashen Vow. No third-party samples.
import fs from 'node:fs';
const dir=new URL('../ashen_vow/art/combat_audio/',import.meta.url);
fs.mkdirSync(dir,{recursive:true});
const sr=44100, pi=Math.PI, tau=2*pi;
let buf, seed=4179, count=0;
const rnd=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/2147483648-1);
function layer(t0,len,fn){
  let i=Math.round(t0*sr),n=Math.round(len*sr);
  for(let j=0;j<n&&i+j<buf.length;j++)buf[i+j]+=fn(j/sr,j/n)*Math.min(1,(n-j)/240,j/16);
}
// Resonant filtered air movement with a swept spectral centre.
function air(t0,len,hz,to,vol,q=1.3,shape=0){
  let lo=0,band=0;
  layer(t0,len,(t,u)=>{
    let f=2*Math.sin(pi*(hz+(to-hz)*u)/sr);
    lo+=f*band; let high=rnd()-lo-band/q; band+=f*high;
    let env=shape===0?Math.sin(pi*u)**2:Math.exp(-u*shape);
    return (band*0.86+lo*0.22)*vol*env;
  });
}
function note(t0,len,hz,vol,decay=6,bend=0){
  layer(t0,len,(t,u)=>vol*Math.sin(tau*hz*(t+bend*0.025*(1-Math.exp(-40*t))))*Math.exp(-u*decay));
}
function metal(at,f,v,d=.28){
  [1,1.408,2.27,3.093,4.7].forEach((m,i)=>note(at+i*.0007,d*(1-.12*i),f*m,v/(1+i*.6),5.7,.014));
}
function snap(at,f,v){
  air(at,.042,5100,1720,v,1,8); note(at,.067,f,v*.36,6,1.2);
  metal(at+.006,f*1.9,v*.16,.058);
}
function thud(at,v,base=74){
  note(at,.19,base,v,5,2.15);note(at+.003,.15,base*1.67,v*.43,6,.8);
  air(at,.145,960,188,v*3,.95,6);
}
function crack(at,v){
  for(let i=0;i<12;i++)snap(at+.0018*i*i,315+rnd()*180,v*(1-i/13)*.55);
}
function chime(at,f,v,d=.53){
  [1,1.502,2,3.01].forEach((m,i)=>note(at+.026*i,d,f*m,v/(1+i*.4),5,.023));
}
function sound(name,d,fn,peak=.80){
  buf=new Float64Array(Math.ceil(d*sr)); fn();
  let high=.001;
  for(let i=0;i<buf.length;i++){
    if(i>sr*.03)buf[i]+=buf[i-1213]*.072;
    buf[i]=Math.tanh(buf[i]*1.15);high=Math.max(high,Math.abs(buf[i]));
  }
  let out=Buffer.alloc(44+buf.length*2);
  out.write('RIFF');out.writeUInt32LE(out.length-8,4);out.write('WAVEfmt ',8);
  out.writeUInt32LE(16,16);out.writeUInt16LE(1,20);out.writeUInt16LE(1,22);
  out.writeUInt32LE(sr,24);out.writeUInt32LE(sr*2,28);out.writeUInt16LE(2,32);
  out.writeUInt16LE(16,34);out.write('data',36);out.writeUInt32LE(buf.length*2,40);
  for(let i=0;i<buf.length;i++)out.writeInt16LE(Math.round(buf[i]*peak*32760/high*Math.min(1,(buf.length-i)/480)),44+i*2);
  fs.writeFileSync(new URL(name+'.wav',dir),out);count++;
}
function stroke(w,at,s=1,v=1){
  const len=[.172,.302,.19,.21,.168,.106,.25,.28,.227][w]*s;
  if(w===3){
    air(at,.046,3850,280,.54*v,1,7);note(at,.20,191/s,.35*v,6,1.25);
    for(let i=2;i<7;i++)note(at,.152,191*i/s,.29*v/i,6,.32);
    air(at+.01,len,3650,1070,.29*v,2.4);return;
  }
  if(w===4){
    snap(at,944,.96*v);thud(at,.27*v,127);snap(at+.033,518,.63*v);
    air(at,len,3100,640,.5*v,1.3);snap(at+.123,654,.27*v);return;
  }
  const f=[2100,770,3910,0,0,3180,1510,600,1480][w]/s;
  air(at,len,f,f*.17,v*1.37,1.56);
  air(at,len*.86,f*.36,f*.1,v*1.67,.91);
  if(w===5)air(at+.044,.091,4120,1120,.76*v,1.3);
  if(w===1)air(at+.04,len,410,130,3*v,1.82);
  if(w===2||w===8)air(at+.03,len*.76,f*.72,f*.38,v*.39,5.1);
  if(w===6||w===7)chime(at,w===6?590:293,.14*v);
  else metal(at+len*.25,f*.52,.050*v,.154);
}
for(let w=0;w<9;w++){
  sound('swing_'+w,.42,()=>stroke(w,0));
  sound('heavy_'+w,.54,()=>{stroke(w,0,1.21);air(.026,.244,880,152,.78,1.96)});
  sound('prep_'+w,.32,()=>{
    air(0,.28,194,760+83*w,.58,1.1);
    if(w===3){for(let j=0;j<6;j++)snap(.031*j,300+j*47,.13)}
    else if(w===4){snap(0,468,.82);snap(.102,934,.57)}
    else if(w<6)metal(.018,410+w*126,.068,.24);
    else chime(.007,220+w*19,.14);
  },.49);
  sound('art_'+w,.66,()=>{
    stroke(w,0,.95,.8);
    if(w===0){air(.012,.35,380,2940,.72,1.5);metal(.034,910,.105)}
    if(w===1){thud(.014,1);crack(.013,1);air(.01,.52,800,92,1.8,1.4)}
    if(w===2){metal(0,1630,.16);air(.005,.15,4840,1820,.75,3.2)}
    if(w===3){for(let j=0;j<5;j++)air(.042*j,.244,4200,901,.48,2.2)}
    if(w===4){metal(.074,780,.21);snap(.17,638,.51);thud(.009,.64)}
    if(w===5){stroke(5,.058,.85);metal(.017,1400,.10)}
    if(w>=6){chime(.004,[522,234,329][w-6],.21);air(.03,.41,630,2650,.62,3.0)}
  });
}
for(let w=0;w<3;w++){
  sound('block_'+w,.42,()=>{snap(0,660,.91);metal(.004,[839,489,1154][w],.28);thud(.001,.43)});
  sound('parry_'+w,.69,()=>{thud(0,.56);snap(0,1180,1);metal(.005,[1110,623,1459][w],.36,.54);chime(.046,[659,392,880][w],.22)});
}
for(let h=0;h<4;h++){
  const root=[329.63,493.88,587.33,246.94][h];
  sound('ward_'+h,.74,()=>{air(0,.5,410,2250,.47,2.6);chime(.018,root,.28);if(!h)metal(0,860,.16)});
  sound('class_'+h,.53,()=>{air(0,.4,1890,260,.84,2.4);chime(.012,root*.75,.21);if(!h)thud(.015,.46)});
  sound('awaken_'+h,1.0,()=>{air(0,.76,140,2470,.86,1.6);chime(.01,root*.5,.24,.86);chime(.26,root,.18,.68)});
  sound('resolve_'+h,.92,()=>{thud(.005,.85);air(0,.73,1500,166,1.35,1.8,4);chime(.016,root,.24,.78);chime(.072,root*1.5,.19,.64)});
}
for(const [type,f] of Object.entries({cut:1800,crush:560,pierce:2400,arrow:945,bolt:1550,knife:3280,frost:2100,orb:644,moon:1260})){
  sound('hit_'+type,.34,()=>{
    thud(0,type==='crush'?1:.72,type==='knife'?142:87);
    air(0,.153,f*1.7,f*.35,1.37,1.1,5);
    air(.015,.11,f,.23*f,.68,1.6);
    if(type==='crush')crack(.011,.66);
    if(type==='arrow'||type==='bolt')snap(.007,f*.5,.74);
    if(['pierce','bolt','moon'].includes(type))metal(.01,f*.63,.14,.235);
    if(['frost','orb'].includes(type))chime(.015,f*.37,.19,.3);
    if(type==='knife')air(.032,.075,3440,980,1,1.4,6);
  });
}
sound('armor',.32,()=>{metal(0,870,.31);snap(.001,618,.9)});
sound('finisher',.45,()=>{thud(0,1,62);crack(.006,.85);air(.01,.27,608,118,1.68,1.45)});
sound('crit',.44,()=>{snap(0,1305,1);metal(.003,1520,.31,.42);note(.027,.16,215,.58,6,1.2)});
sound('guard_raise',.17,()=>{snap(0,523,.61);air(.005,.131,790,1934,.52,1.2)},.43);
sound('guard_break',.65,()=>{metal(0,460,.25);thud(0,1,59);crack(.028,1);note(.022,.41,205,.32,5,.91)});
sound('quake',.58,()=>{thud(0,.99,66);crack(0,.89);air(0,.45,600,94,2,1.82)});
sound('kick',.16,()=>air(0,.142,795,273,1,1.45));
for(let i=0;i<7;i++){
  const f=[297,680,184,446,222,370,570][i];
  sound('warning_'+i,.64,()=>{
    note(0,.35,f,.26,5,.06);metal(0,f*1.53,.125,.26);
    note(.121,.4,f*(i%2?1.5:.75),.28,5,-.039);
    air(0,.32,280,1290,.44,1.35);
    if(i>=3)chime(.09,f*.5,.186,.43);
  },.66);
}
sound('enemy_axe',.35,()=>{air(0,.204,1260,120,2,1.61);thud(.088,.61)});
sound('enemy_arrow',.31,()=>{snap(0,512,1);air(.006,.23,1950,610,1.2,3.5)});
sound('boss_release',.48,()=>{thud(.01,.76);air(0,.36,2100,285,1.2,1.64);metal(.04,584,.13)});
console.log(count,'stems generated at',sr,'Hz');
