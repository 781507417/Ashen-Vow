// Reproducible mono combat stems for Ashen Vow. No third-party samples.
import fs from 'node:fs';
const dir=new URL('../ashen_vow/art/bosses/voices/',import.meta.url);
fs.mkdirSync(dir,{recursive:true});
const sr=44100, pi=Math.PI, tau=2*pi;
let buf, seed=8257, count=0;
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

function growl(at,base,dur,v){
 for(let m=1;m<=7;m++){
  layer(at,dur,(t,u)=>Math.sin(tau*(base*m*t+.03*m*Math.sin(39*t)+.085*Math.cos(9*t)))*Math.sin(pi*u)**.68*(.8+.18*Math.cos(t*108))*v/(m*.85))
 }
}
sound('warning_forge',.87,()=>{metal(0,238,.32,.57);metal(.145,356,.28,.54);air(.04,.67,145,1340,.87,2);growl(.1,76,.64,.25)});
sound('release_forge',.59,()=>{thud(.001,1.1,59);crack(.004,.8);air(.009,.53,1620,111,1.91,1.3,4);metal(.002,327,.21,.48)});
sound('shift_forge',1.44,()=>{thud(.001,1.3,67);metal(.05,201,.51,.8);growl(.11,62,1.22,.38);air(.17,1.1,150,1459,1.45,2);crack(.83,.81)});
sound('warning_dial',.91,()=>{for(let i=0;i<3;i++){snap(i*.162,677+i*94,.23);chime(i*.162,[523,784,988][i],.137,.51)}air(0,.68,2200,356,.49,1.7)});
sound('release_dial',.74,()=>{metal(.001,587,.32,.53);metal(.052,1166,.21,.48);air(.01,.47,4700,208,.94,2.5,3.4);thud(.003,.44,127)});
sound('shift_dial',1.5,()=>{for(let i=0;i<6;i++){note(.085*i,1.03,196*2**(i/3),.27,3);metal(.088*i,396+i*47,.12,.84)}air(0,1.26,197,3810,.71,1.73);thud(.49,.85,68);chime(.56,588,.19,.87)});
sound('warning_bone',.81,()=>{for(let i=0;i<6;i++)snap(.07*i,412-31*i,.56-i*.054);air(.04,.65,238,2388,1.07,1.57);growl(.005,113,.56,.16)});
sound('release_bone',.62,()=>{thud(.002,.85,98);for(let i=0;i<5;i++){snap(.019*i,701-74*i,.59);air(i*.047,.28,3120,377,.57,1.73,5)}growl(.054,112,.5,.17)});
sound('shift_bone',1.45,()=>{growl(0,105,1.28,.31);air(.05,1.16,830,5720,1.25,1.1);for(let i=0;i<15;i++)snap(i*.058,433+i*17,.49);crack(.59,.66);thud(.81,.86)});
console.log('rendered',count,'boss cues');
