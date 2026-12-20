// Original mechanism and hazard stems. Node, no samples or dependencies.
import {writeFileSync} from 'node:fs'
const rate=44100,tau=2*Math.PI
const {round,max,min,exp,sin,cos}=Math
let track,seed=5841
function rand(){return ((seed=(Math.imul(seed,1664525)+1013904223)>>>0)>>>8)/8388608-1}
function layer(start,len,gain,fn){
  const pos=round(start*rate),n=round(len*rate)
  for(let j=0;j<n && j+pos<track.length;j++)
    track[pos+j]+=fn(j/rate,j/n)*gain*min(1,j/55,(n-j)/400)
}
function chord(at,duration,base,levels,vol){
  levels.forEach(([ratio,amp],i)=>layer(at+i*.001,duration*(1-i*.09),vol*amp,(t,k)=>
    sin(tau*base*ratio*(t+.0008*(1-exp(-90*t))))*exp(-5*k)))
}
function impact(at,gain,hz=67){
  layer(at,.29,gain,(t,k)=>exp(-6*k)*sin(tau*(hz*t+3*(1-exp(-48*t)))))
}
function hiss(at,duration,hz,end,vol){
  let u=0,v=0
  layer(at,duration,vol,(t,k)=>{
    let phase=tau*hz*(end/hz)**k/rate,w=u
    u=.989*(w*cos(phase)-v*sin(phase))+.13*rand()
    v=.989*(w*sin(phase)+v*cos(phase))
    return u*min(1,k*19)*(1-k)**1.4
  })
}
function cue(name,length,make){
  track=new Float64Array(round(rate*length))
  make()
  const b=Buffer.alloc(44+track.length*2)
  b.write('RIFF');b.writeUInt32LE(b.length-8,4);b.write('WAVEfmt ',8)
  b.writeUInt32LE(16,16);b.writeUInt16LE(1,20);b.writeUInt16LE(1,22)
  b.writeUInt32LE(rate,24);b.writeUInt32LE(rate*2,28);b.writeUInt16LE(2,32)
  b.writeUInt16LE(16,34);b.write('data',36);b.writeUInt32LE(b.length-44,40)
  let peak=.02
  for(let x of track)peak=max(peak,Math.abs(x))
  for(let i=0;i<track.length;i++)b.writeInt16LE(round(track[i]*24500/peak),44+i*2)
  writeFileSync(new URL('../ashen_vow/art/bosses/voices/'+name+'.wav',import.meta.url),b)
}
const brass=[[1,.7],[2.004,.52],[2.41,.29],[3.035,.16],[4.11,.09]]
cue('switch_bell',1.78,()=>{
  chord(0,1.76,293.66,brass,.86)
  chord(.012,1.63,294.7,brass,.41)
  impact(.002,.23,146)
})
cue('switch_sluice',1.18,()=>{
  impact(0,.7);impact(.084,.54,95)
  hiss(.1,1.06,1200,380,.52);hiss(.13,.55,4100,1400,.19)
  for(let j=0;j<32;j++)impact(.15+.67*rand()**2,.063,175+rand()*72)
})
cue('switch_clock',.94,()=>{
  for(let i=0;i<4;i++){
    chord(i*.114,.52,[1175,880,587,440][i],[[1,1],[2.71,.27]],.4)
    hiss(i*.114,.053,4700,800,.52)
  }
  hiss(0,.84,340,900,.13)
})
cue('switch_bait',.83,()=>{
  for(let j=0;j<10;j++){
    let t=.34*(j/10)**2
    impact(t,.45,121+53*rand());hiss(t,.073,1200+500*rand(),640,.8)
  }
  hiss(.14,.64,410,180,.82)
})
cue('warning_tide',1.24,()=>{
  hiss(0,1.23,285,760,.38)
  for(let j=0;j<3;j++)chord(.31*j,.52,147*2**(j/3),[[1,1],[2,.33]],.63)
})
cue('oath_spear',.44,()=>{
  hiss(0,.31,3320,1130,.4)
  chord(.017,.37,830,[[1,.57],[1.52,.32],[2,.14]],.5)
})
