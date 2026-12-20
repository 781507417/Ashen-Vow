// Original 2D brass, stained-glass and enamel interface sprites for Ashen Vow.
// Rebuild with Node 26. Coordinates and offsets below are native 1x pixels.
// The renderer displays this texture at exactly 2x with nearest-neighbor filtering.
import {deflateSync,crc32} from 'node:zlib';
import {writeFileSync,mkdirSync} from 'node:fs';
const {floor,round,max,min,hypot,cos,sin,atan2,abs,PI}=Math;
const W=640,H=320,rgba=Buffer.alloc(H*(W*4+1));
const shades=['0d0917','261423','543030','844834','b06b40','d59956','ffc776','ffe2a0','fffbde'];
const metal=['0c0a18','1d1526','271c35','413147','62455b','875874','a08390','dcc7ae','fff0cd'];
const gem=['190b20','4a1333','ac1545','f14467','ffae9c'];
const blue=['140f2b','213b71','2167b3','5cbdf8','c8f3ff'];
const green=['091c28','005565','0c9991','44efd2','d9ffdb'];
const purple=['260e2b','61236f','ac4ed8','e881ff','ffdcff'];
let X=0,Y=0;
function origin(x,y){X=x;Y=y}
function tone(i,p=shades){return p[max(0,min(p.length-1,round(i)))]}
function put(x,y,c){
 if(typeof c==='number') c=tone(c);
 let i=(Y+round(y))*(W*4+1)+(X+round(x))*4+1;
 rgba.writeUInt32BE(parseInt(c.length==6?c+'ff':c,16),i);
}
function fill(x,y,w,h,c){
 for(let j=0;j<h;j++)for(let i=0;i<w;i++)put(x+i,y+j,c)
}
function line(x,y,a,b,c){
 let len=max(abs(a-x),abs(b-y),1);
 for(let i=0;i<=len;i++)put(x+(a-x)*i/len,y+(b-y)*i/len,c)
}
function polygon(points,c){
 let ys=points.map(p=>p[1]);
 for(let j=min(...ys);j<max(...ys);j++){
  let e=[];
  for(let i=0;i<points.length;i++){
   let [x,y]=points[i],[a,b]=points[(i+1)%points.length];
   if((y<=j&&b>j)||(y>j&&b<=j))e.push(x+(a-x)*(j-y)/(b-y));
  }
  e.sort((a,b)=>a-b);
  for(let i=0;i<e.length;i+=2)line(e[i],j,e[i+1],j,c)
 }
}
function trace(points,c){
 for(let i=1;i<points.length;i++)line(...points[i-1],...points[i],c)
}
function facet(x,y,w,h,p=gem) {
 for(let j=-h;j<=h;j++){
  let r=round(w*(1-abs(j)/h));
  for(let i=-r;i<=r;i++) {
   let d=abs(i)/w+abs(j)/h, v=i<=0&&j<=0?3:i>0&&j>=0?1:2;
   let c=d>.97?0:d>.74?(i*j>0?6:4):d>.62?1:p[v+(i===0||j===0?1:0)];
   put(x+i,y+j,c)
  }
 }
 put(x-1,y-1,8);put(x,y-h+1,7)
}
function rail(x,y,n,inv=false,d=0) {
 for(let i=0;i<n;i++){
  let l=round(0.7*cos(i*.18)+.42*sin(i*.57));
  for(let j=0;j<4;j++)put(x+i,y+j,tone(([0,6+l,3+l,1])[inv?3-j:j]-d))
 }
}
// Gilt feathers taper to an outlined dark point. A small gap between
// barbs keeps the silhouette readable against glowing backgrounds.
function wing(x,y,s,scale=1,ox=0){
 let m=(u,v)=>[x+s*round(u*scale),y+round(v*scale)];
 for(let n=3;n>=0;n--){
  let u=32-5*n+ox,v=-17+9*n;
  let path=[m(0,2),m(7,-5+3*n),m(u-8,v+4),m(u,v),m(u-6,v+8),m(12-n,6+3*n),m(0,9)];
  polygon(path,3);trace([...path,path[0]],0);
  trace([m(4,1+n*2),m(u-7,v+5),m(u-2,v+2)],5);
  trace([m(7,1+n*2),m(u-8,v+5)],7);
  trace([m(7,2+n*2),m(u-9,v+7)],4);
  put(...m(u-6,v+5),7);
 }
}
function twirl(x,y,d,q,brightness=0) {
 const m=(u,v)=>[x+d*u,y+q*v]
 for(let j of [1,0])trace([[0,0],[5,0],[9,4],[14,4],[17,1],[20,1],[21,2],[21,4],[19,6],[16,6],[15,5]].map(([u,v])=>m(u,v+j)),j?2:5+brightness)
 trace([m(3,0),m(8,0),m(13,5)],3+brightness);
 trace([m(6,2),m(11,7),m(15,7)],5+brightness);
 put(...m(19,4),7+brightness);put(...m(9,5),7+brightness)
}
function rosette(x,y,p){
 for(let dir of [-1,1]) {
  let t=(a,b)=>[x+a*dir,y+b]
  for(let k of [0,1]) {
   let path=[t(2,-1+k*3),t(10,-4+k*5),t(14,-8+k*6),t(12,0+k*5),t(4,6+k*3)];
   polygon(path,3);trace([...path,path[0]],0);
   trace([t(5,1+3*k),t(12,-5+k*6),t(8,1+k*5)],6)
  }
  line(...t(1,-2),...t(6,-12),0);line(...t(2,-2),...t(5,-9),6)
 }
 facet(x,y,7,11,p);
}
function orb(x,y,p) {
 for (let j=-34;j<=34;j++)for(let i=-34;i<=34;i++){
  let d=hypot(i,j),a=atan2(j,i),l=cos(a+2.28),n=round((a+PI)*8/PI);
  if(d>33)continue;
  let c=0;
  if(d>32)c=0;
  else if(d>31)c=tone(5+l*2);
  else if(d>30)c=tone(3+l*1);
  else if(d>27)c=tone(3.7+1.8*l+.4*cos(a*16),metal);
  else if(d>26)c=tone(3-1.6*l);
  else if(d>25)c=tone(6-1.5*l);
  else if(d>24)c='130d20';
  else c=d>22?'181327':d>19?'231c32':d>14?'302338':'362942';
  put(x+i,y+j,c)
 }
 for(let n=0;n<16;n++){
  let a=n*PI/8;
  let u=x+round(29*cos(a)),v=y+round(29*sin(a));
  fill(u-1,v-1,3,3,1);fill(u-1,v-1,2,2,5);put(u,v,7);
 }
 for(let side of [-1,1]){
  for(let d of [-1,1]){
   let P=(u,v)=>[x+side*u,y+d*v]
   let poly=[P(1,27),P(15,25),P(24,19),P(29,10),P(26,21),P(17,28),P(8,31),P(0,30)];
   polygon(poly,3);trace([...poly,poly[0]],1);
   trace([P(7,28),P(15,26),P(24,20),P(27,15)],6);
   trace([P(12,28),P(19,25),P(25,21)],4);
   put(...P(23,21),8);put(...P(12,27),7)
  }
  facet(x+29*side,y,4,6,p);
 }
 facet(x,y-29,6,7,p);facet(x,y+29,5,7,p);
}
for(let [k,p] of [gem,green,blue].entries()){
 origin(k*110,0);wing(34,34,-1,.75);wing(76,34,1,.75);orb(55,36,p)
}
// Liquid and its light caustic are separate from glass, cropped at runtime.
for(let [k,p] of [[0,['2d0a24','4a0c2c','7d1133','ac1639','d31c39','e82e45','ff4956','ff8a72','ffcbc1']],
[1,['09192a','062934','034455','08635d','058370','08ab88','1bd8a6','80f7c8','baffde']],
[2,['170e32','181450','202873','2143a7','2160cf','278aec','32b7ff','79daff','dcf9ff']]]){
 origin(332+k*50,0);
 for(let j=-24;j<=24;j++)for(let i=-24;i<=24;i++){
  let d=hypot(i,j);
  if(d>24)continue;
  let l=3.8-2.4*(d/24)**2+1.35*sin(j*.135-1.4)+.54*sin((i+j)*.23)+.4*cos(j*.27);
  if(d>19&&d<22)l+=.75;
  if(d>22)l-=1.5;
  if(j>12&&i>2&&d>19&&d<21)l=6.4;
  put(24+i,24+j,tone(l,p))
 }
}
origin(482,0);
for(let j=-24;j<=24;j++)for(let i=-24;i<=24;i++){
 let d=hypot(i,j);
 if(d>23)continue;
 if(d>=21&&d<=22&&i<-3&&j<-12)put(24+i,24+j,'ffffffbb');
 if(d>=19&&d<21&&i<-5&&j<-9)put(24+i,24+j,'ffe9fe4a');
 if(d>18&&d<20&&j>10&&i>4)put(24+i,24+j,'ffead43d');
 if(d<20&&d>12&&i<-7&&j<-10)put(24+i,24+j,'fffff03c')
}
fill(9,9,4,3,'fff6f4af');fill(10,9,3,2,'fff7da');fill(6,15,2,2,'fffdc3');
origin(536,0);rosette(18,18,gem);origin(574,0);rosette(18,18,purple);
origin(536,36);rosette(18,18,green);origin(574,36);rosette(18,18,blue);
function panel(w,h,active=false,ruby=false){
 const pad=5;
 function band(m,c){
  for(let y=m;y<h-m;y++){
   let dx=max(m,pad-min(y,h-1-y)+m);
   let tint=typeof c=='function'?c(y):c;
   fill(dx,y,w-2*dx,1,tint)
  }
 }
 band(0,0);band(1,active?6:4);band(2,active?3:2);band(3,0);
 let colors=ruby?['642138','762d39','852c37','902735','79202e','601c29','4b1626']:active?['40243c','372039','2c1c33','25192d','201529','22162b']:['21182c','1c1528','171124','130e21','100c1c'];
 band(4,y=>colors[floor(y/h*colors.length)]);
 for(let q of [-1,1])for(let d of [-1,1]){
  let x=d>0?1:w-2,y=q>0?1:h-2;
  let P=(u,v)=>[x+d*u,y+q*v]
  trace([P(2,13),P(2,5),P(5,2),P(13,2)],active?7:5);
  trace([P(4,11),P(4,8),P(8,4),P(12,4)],active?4:3);
  trace([P(5,0),P(11,0),P(13,2),P(16,2),P(18,0)],active?7:5);
  facet(...P(4,4),3,3,ruby?gem:active?gem:metal);
  put(...P(9,6),active?5:3)
 }
}
for(let k=0;k<2;k++){
 origin(0,76+k*51);panel(136,49,k==1);
 for(let side of [-1,1]){
  let x=68+side*57;
  twirl(x,14,-side,1,k==1?0:-1);
  line(x,15,x-side*15,15,k==1?5:3)
 }
}
for(let k=0;k<2;k++){
 origin(138,76+k*35);panel(144,32,true,true);
 if(k){for(let y=7;y<25;y++)for(let i=13;i<131;i++)put(i,y,y<15?'973139':'822635')}
}
for(let k=0;k<3;k++){
 origin(284+k*47,76);
 let w=44,h=41;
 fill(1,1,w-2,h-2,0);fill(2,1,w-4,h-2,k==0?3:k==1?5:2);
 fill(1,2,w-2,h-4,k==0?3:k==1?5:2);
 fill(2,2,w-4,h-4,1);fill(3,3,w-6,h-6,k==1?'352036':'1e172b');
 for(let x=3;x<w-3;x++){
  put(x,1,k==2?3:k==1?7:5);
  put(x,h-2,k==2?2:k==1?5:3);
  put(x,28,k==2?2:k==1?4:3);
  put(x,29,0)
 }
 fill(13,3,27,25,0);fill(14,4,25,23,'100b19');
 for(let q of [-1,1])for(let d of [-1,1]){
  let x=d>0?2:w-3,y=q>0?2:h-3;
  line(x+d*3,y,x,y+q*3,k==2?3:6);
  put(x,y,k==2?3:7);put(x+d,y+q,k==2?2:4)
 }
 fill(3,4,10,10,'4a2f37');fill(3,4,10,1,k==2?3:5);fill(3,13,10,1,1);
}
origin(425,76);
for(let x of [9,38]){
 let p=x<20?gem:purple;
 twirl(x,8,1,1);
 facet(x,8,4,7,p)
}
origin(426,100);wing(0,20,1);origin(464,100);wing(32,20,-1);
origin(138,146);
rail(0,0,473);rail(0,46,473,true);fill(1,4,471,42,'110e1f');
for(let j=0;j<16;j++){
 let x=4+j*31;
 facet(x,2,2,2);facet(x,47,2,2);
}
origin(0,199);
rail(7,1,402);rail(7,11,402,true);
fill(6,5,404,6,0);
for(let n=1;n<10;n++)for(let d of [-1,1]){
 let x=208+round((n-5)*39.2);
 let y=d<0?3:12;
 put(x,y,7);put(x,y+d,4);put(x+1,y+d,1);
}
for(let side of [-1,1]){
 let x=208+side*198;
 twirl(x,3,-side,1);twirl(x,12,-side,-1)
}
origin(0,218);
for(let n=0;n<2;n++){
 let p=n==0?purple:gem;
 origin(n*83,218);wing(31,20,-1,.93);rosette(41,20,p);
}
origin(170,218);
for(let side of [-1,1]){
 wing(42+side*10,19,side,.92);
 twirl(42+side*27,21,-side,1);
}
facet(42,21,8,14,gem);facet(42,17,3,6,gem);
origin(261,218);
for(let side of [-1,1])wing(23+side*4,18,side,.58);
facet(23,18,6,11,gem);
origin(310,218);
for(let n=0;n<2;n++){
 for(let i=0;i<124;i++) for(let j=0;j<4;j++)put(i,j+n*8,tone([3,5,4,2][j]+sin(i*.09),n==0?purple:gem));
}
origin(440,218);
for(let k=0;k<3;k++){
 let p=[gem,green,blue][k];
 for(let i=0;i<48;i++) for(let j=0;j<3;j++)put(i,j+k*4,p[4-j]);
}
// Header trims for subwindows and keyboard hints.
origin(0,265);
for(let k=0;k<5;k++){
 let p=[gem,purple,green,blue,['1b1327','743d2c','c58340','ffc35e','fff0c5']][k];
 origin(k*46,265);facet(22,16,5,8,p);
 for(let side of [-1,1]){
  let m=(u,v)=>[22+side*u,16+v];
  for(let i=0;i<3;i++){
   let pts=[m(1,5+i*3),m(12-i*3,0+i*3),m(20-i*4,-9+i*3),m(13-i*3,3+i*3),m(1,8+i*3)]
   polygon(pts,i==2?1:3);trace(pts,0);
   trace([m(2,6+i*3),m(12-i*3,1+i*3),m(17-i*4,-5+i*3)],i==2?4:6);
  }
 }
}
origin(240,265);for(let i=0;i<2;i++){origin(241+i*160,265);twirl(0,5,1,1);twirl(149,5,-1,1);line(10,5,139,5,4);facet(75,5,4,5,i==1?purple:gem)}
origin(544,208);
for(let k=0;k<2;k++){
 let p=k==0?purple:gem;
 origin(544,208+k*42);wing(51,20,1,.93);rosette(41,20,p)
}
origin(276,279);
facet(18,18,5,8,gem);
for(let side of [-1,1]){
 twirl(18+side*6,17,side,1,1);
 twirl(18+side*6,18,side,-1,-1);
}
// 2D station plaques and action prompts.
for(let i=0;i<2;i++){
 origin(505,77+i*27);panel(83,24,i==1)
}
origin(456,254);panel(83,24,true,true);
origin(328,286);panel(146,27,true);
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b};
const chunk=(tag,d)=>{let t=Buffer.concat([Buffer.from(tag),d]);return Buffer.concat([u(d.length),t,u(crc32(t))])};
const dir=new URL('../ashen_vow/art/ui/',import.meta.url);
mkdirSync(dir,{recursive:true});
writeFileSync(new URL('brass.png',dir),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(W),u(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(rgba)),chunk('IEND',Buffer.alloc(0))]));
