// Hand-authored bitmap type and interface pieces for Ashen Vow.
// Native glyph 7x11 plus italic bearing. No installed font dependencies.
import {deflateSync,crc32} from 'node:zlib';
import {writeFileSync} from 'node:fs';
const W=640,H=320,rgba=Buffer.alloc(H*(W*4+1));
const {round,abs,max,min,hypot,sin,cos,floor,PI}=Math;
const gold=['0a0714','291627','563044','83483d','ac6950','ce925c','f5be77','ffe6a5','fffbe6'];
const steel=['090715','151222','281d36','392845','543955','715060','997077','cea488','f5d7af'];
let X=0,Y=0;
function at(x,y){X=x;Y=y}
function dot(x,y,c){
 x=round(x+X);y=round(y+Y);
 if(typeof c==='number') c=gold[c];
 if(!c||x<0||y<0||x>=W||y>=H)throw Error([x,y,c]);
 rgba.writeUInt32BE(parseInt(c.length===6?c+'ff':c,16),y*(1+4*W)+4*x+1)
}
function fill(x,y,w,h,c){for(let i=x;i<x+w;i++)for(let j=y;j<y+h;j++)dot(i,j,c)}
function line(x,y,a,b,c){let n=max(abs(x-a),abs(y-b),1);for(let i=0;i<=n;i++)dot(x+(a-x)*i/n,y+(b-y)*i/n,c)}
function gem(x,y,w,h,p){
 for(let j=-h;j<=h;j++) for(let i=-w;i<=w;i++){
  let d=abs(i)/w+abs(j)/h;
  if(d<=1.05)dot(x+i,y+j,d>.94?0:d>.77?(j+i<0?7:4):d>.66?1:p[i<0&&j<=0?3:i>=0&&j>0?1:2]);
 }
 dot(x-1,y-1,8)
}
const glyph=[
'1c 3e 63 63 63 63 63 63 63 3e 1c',
'0c 1c 3c 0c 0c 0c 0c 0c 0c 0c 3f',
'3e 7f 67 07 07 0e 1c 38 71 7f 7f',
'3e 7f 47 07 0e 1c 07 07 67 7e 3c',
'06 0e 1e 36 66 66 66 7f 7f 06 0f',
'7e 7e 60 60 7c 7e 07 07 47 7e 3c',
'1e 3c 60 60 7e 7f 63 63 63 7f 3e',
'7f 7f 47 07 0e 0e 1c 1c 38 38 38',
'3e 77 67 67 3e 3e 73 73 73 7f 3e',
'3e 7f 63 63 63 7f 3f 03 03 3e 3c',
'00 00 00 00 7e 7e 00 00 00 00 00',
'00 00 0c 0c 7f 7f 0c 0c 00 00 00',
'38 38 38 38 38 30 30 00 38 38 38',
'00 00 00 00 00 00 00 00 00 38 38',
'00 00 00 38 38 00 00 00 38 38 00',
'00 00 00 00 63 36 1c 1c 36 63 00'];
const palettes=[
'fffef0 fff3d6 f3d2ad d49372 773f40', // ivory: physical
'fffde1 ffe7a0 ffae4b e66829 8f2924', // heavy
'ffffff fff19b ffc335 ff6d27 b52b28', // critical
'f1ffff a6f5ff 69d8ff 4f93fe 5232ad', // magic
'fff4ff f7dbff e7a3ff b372fa 7532b1', // magic heavy
'fffaf1 ffa694 ff616b f52c58 941939', // received
'f2ffdc adffbd 60efa4 1fc89a 137b71', // heal
'faffff b4f7ed 7fdbdc 4e98bf 245078', // block
'fff3ef ffd1f0 ff99c0 ea619b 8f3f73', // reflect
'fffdfd fff2c8 f9baff df71ff 9437b5', // magic crit
'fffdf3 ffdca5 e9a968 c47a50 783949' // combo
].map(x=>x.split(' '));
for(let row=0;row<palettes.length;row++)for(let n=0;n<glyph.length;n++){
 at(n*14,row*16);
 const ink=palettes[row],data=glyph[n].split(' ').map(x=>parseInt(x,16));
 const pixels=[];
 for(let y=0;y<11;y++)for(let x=0;x<7;x++){
  const bit=64>>x;
  if(!(data[y]&bit))continue;
  let light=!(data[y-1]&bit)||!(data[y]&(bit<<1));
  let tone= y<4?1:y===4?2:y===5?3:y<9?2:3;
  if(!(data[y+1]&bit))tone=y>7?3:2;
  if(light)tone=max(0,tone-1);
  pixels.push([x+2+floor((12-y)/5),y+2,tone])
 }
 for(let [x,y] of pixels)fill(x-1,y-1,3,4,'130b1c');
 for(let [x,y] of pixels)dot(x,y+1,ink[4]);
 for(let [x,y,v] of pixels)dot(x,y,ink[v]);
}
// Engraved rails and backplates. Native resolution is 640x360.
function frame(x,y,w,h,k,style){
 for(let j=0;j<h;j++)for(let i=0;i<w;i++){
  let u=min(i,w-1-i),v=min(j,h-1-j);
  let e=min(u,v,u+v-k);
  if(e<0)continue;
  let p=style?gold:steel;
  let glint=cos(i*.087)+sin(j*.94)+cos(i*.37);
  let c=e===0?0:e===1?p[min(7,max(2,round((j<h/2?4.6:3.5)+.45*glint)))]:e===2?1:e===3?steel[3]:(j<h*.4?'1c1629':'120f1e');
  if(e>3&&(i+j)%7===0)c=j<h*.4?'211a31':'181325';
  dot(x+i,y+j,c)
 }
}
const ruby=['140c1b','7f1139','cd2046','ff5373','ffcc9b'],jade=['0e1120','065052','129179','42e6b1','ffffde'],ice=['100e23','284276','437cec','82caff','ddf8ff'],amethyst=['1d1028','622563','a948ab','ed90ff','ffeaff'];
at(0,180);
for(let i=0;i<3;i++){
 let x=[0,216,422][i],w=[214,204,218][i];
 frame(x,0,w,52,7,1);
 for(let s of [-1,1]){
  let a=s===1?x+3:x+w-4;
  for(let j=0;j<2;j++){
   let y=j?48:3,b=j?-1:1;
   line(a,y+11*b,a+11*s,y,3);line(a,y+9*b,a+9*s,y,6);
   line(a+s*8,y+b,a+19*s,y+b,4);dot(a+14*s,y,7)
  }
  gem(a,25,2,4,amethyst)
 }
}
// A small, stepped medallion framing the in-game portrait.
at(0,236);
for(let j=-24;j<=24;j++)for(let i=-24;i<=24;i++){
 let r=round(hypot(i,j)),a=Math.atan2(j,i);
 if(r>23)continue;
 let light=round(1.1*sin(6*a)+cos(2*a)+.6*cos(11*a));
 let ink=r===23?0:r===22?5+light:r===21?2:r===20?steel[4+light]:r===19?4+light:r===18?1:null;
 if(ink!=null)dot(24+i,24+j,ink);
}
for(let s of [-1,1]){
 gem(24,24+s*21,4,3,ruby);
 gem(24+s*21,24,3,5,ruby)
}
// Sockets, bevels and cooled-down slots.
for(let i=0;i<3;i++){
 at(56+28*i,236);frame(0,0,26,26,4,i!==0);
 for(let s of [0,1])for(let b of [0,1]){
  let x=s?23:2,y=b?23:2;
  line(x,y+(b?-4:4),x+(s?-4:4),y,i===2?7:i===1?5:steel[4]);
  dot(x+(s?-1:1),y+(b?-1:1),i?7:steel[5]);
 }
 at(144+22*i,236);frame(0,0,20,20,3,i!==0)
}
for(let i=0;i<4;i++){
 at(56+i*16,264);gem(7,7,6,7,[ruby,jade,ice,amethyst][i])
}
at(232,0);
const fills=[
'631433 f59b87 ff5b63 f6344b d62145 b3103b 94143a 601438',
'0b414b 97f8be 42e8ab 20bd9d 1d9b88 0a6d73 113c51',
'22235a b7efff 68caff 558cfa 4969dc 3b3c96 211941',
'542256 fddaff ea97fc d86aec bb4cce 9c3fac 722c88 381945',
'631239 ffe3b4 ff827d fa3d5e df2150 b41046 901442 4e1538'];
for(let row=0;row<5;row++){
 let colors=fills[row].split(' ');
 for(let x=0;x<400;x++)for(let y=0;y<colors.length;y++){
  let v=y;
  if(y>=3&&y<colors.length-1&&((x+y)%19<2||sin((x+2*y)*.31)>.91))v--;
  dot(x,row*10+y,colors[v])
 }
}
at(232,54);frame(0,0,372,14,4,1);
for(let s of [-1,1]){
 let x=s===1?4:367;
 line(x+s*9,2,x,7,6);line(x,7,x+s*9,12,4);
 gem(x+s*4,7,5,6,amethyst)
}
at(232,71);frame(0,0,115,14,3,1);
at(232,87);frame(0,0,115,13,3,0);
at(232,102);frame(0,0,126,19,6,1);
// Stylized crescent, tapered quills and enamel discs.
for(let i=0;i<4;i++){
 at(232+i*80,126);
 let p=[amethyst,ruby,jade,ice][i];
 for(let s of [-1,1]){
  for(let k=0;k<3;k++){
   let a=40+s*8,b=40+s*(38-k*6),y=1+k*6;
   for(let t=0;t<5;t++)line(a,14+t+k*2,b-s*t,y+t,[0,6,4,2,0][t]);
   line(a+s*4,16+k*2,b-s*5,y+4,5);dot(b-s*4,y+3,8)
  }
 }
 for(let x=-14;x<=14;x++)for(let y=-14;y<=14;y++){
  let d=round(hypot(x,y));
  if(d>14)continue;
  let a=Math.atan2(y,x);
  let col=d===14?0:d===13?5+round(1.7*cos(5*a)):d===12?2:d===11?4:d===10?0:'1d132a';
  if(d<=9&&hypot(x-3,y+3)>8)col=d===9?7:y<x?4:6;
  dot(40+x,15+y,col)
 }
 gem(40,16,4,7,p);dot(45,10,8);dot(46,8,6)
}
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b};
const chunk=(tag,d)=>{let t=Buffer.concat([Buffer.from(tag),d]);return Buffer.concat([u(d.length),t,u(crc32(t))])};
writeFileSync(new URL('../ashen_vow/art/ui/impact.png',import.meta.url),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(W),u(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(rgba)),chunk('IEND',Buffer.alloc(0))]));
