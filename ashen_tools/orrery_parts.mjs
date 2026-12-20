// Star-clock sprite atlas for Ashen Vow. Original art, generated with Node 22.15+.
// Run from any directory. Draws all sprites at their 1x sizes without filtering.
import {deflateSync,crc32} from 'node:zlib';
import {mkdirSync,writeFileSync} from 'node:fs';
const W=256,H=160,R=Buffer.alloc(H*(4*W+1));
const {PI,sin,cos,atan2,abs,min,max,round,hypot,floor}=Math;
const TAU=2*PI;
const G=['0b0818','1f1427','462238','773d37','c17a3e','ecac56','ffda87','fff7c0','fffeed'];
const B=['080618','15122a','202046','253763','305486','498bb7','8ac9ed','e6efff','fffdf7'];
const A=['060c21','111c3c','0c3654','095e7d','0e8c9d','1cbdb5','48f6ec','a0ffff','efffff'];
const O=['10071b','470e2e','962647','db3944','fc6c37','f89040','ffce6b','fff7ab','ffffff'];
let u=0,v=0;
function at(x,y){u=x;v=y}
function dot(x,y,c){
 x=round(x)+u;y=round(y)+v;
 if(x<0||y<0||x>=W||y>=H||!c)throw Error([x,y,c]);
 R.writeUInt32BE(parseInt(c+'ff',16),(4*W+1)*y+x*4+1)
}
function line(x,y,z,w,c){
 let l=max(abs(z-x),abs(w-y),1);
 for(let i=0;i<=l;i++)dot(x+(z-x)*i/l,y+(w-y)*i/l,c)
}
function path(pts,c){
 for(let i=0;i<pts.length-1;i++)line(...pts[i],...pts[i+1],c)
}
function poly(pts,c,edge=null){
 let ys=pts.map(p=>p[1]);
 for(let y=min(...ys);y<=max(...ys);y++){
  let hit=[];
  pts.forEach(([x1,y1],i)=>{
   let [x2,y2]=pts[(i+1)%pts.length];
   if((y1<=y&&y<y2)||(y2<=y&&y<y1))hit.push(x1+(x2-x1)*(y-y1)/(y2-y1))
  });
  hit.sort((a,b)=>a-b);
  for(let i=0;i<hit.length;i+=2)line(hit[i],y,hit[i+1],y,c)
 }
 if(edge)path([...pts,pts[0]],edge)
}
function polar(a,r){return [round(r*cos(a)),round(r*sin(a))]}
function radial(a,r,R,c){line(...polar(a,r),...polar(a,R),c)}
function roundel(x,y,rad,f){
 for(let i=-rad;i<=rad;i++)for(let j=-rad;j<=rad;j++){
  let r=hypot(i,j);
  if(r>rad+.35)continue;
  let c=f(round(r),atan2(j,i),i,j,r);
  if(c)dot(x+i,y+j,c)
 }
}
function pin(x,y,r,p=G){
 roundel(x,y,r,(d,a,i,j)=>d===r?p[0]:p[min(8,max(1,round(5-(i+j)*4/r)))]);
 dot(x-1,y-1,p[8])
}
function shine(a){return round(1.15*sin(3*a)-.8*sin(7*a)-.8*sin(a))}
function emerald(x,y,w,h,p=A){
 for(let j=-h;j<=h;j++)for(let i=-w;i<=w;i++){
  let d=abs(i)/w+abs(j)/h;
  if(d>1.09)continue;
  let c=d>.98?G[0]:d>.83?G[i+j<0?6:4]:d>.68?G[1]:p[i===0?6:j===0?5:i*j<0?3:i<0?7:4];
  dot(x+i,y+j,c);
 }
 dot(x-1,y-1,p[8])
}
// Opaque astronomical face. The separate outer wheel moves behind this.
at(48,48);
roundel(0,0,37,(r,a,i,j)=>{
 let k=shine(a),w=abs(sin(12*a));
 if(r===37)return G[0];
 if(r===36)return G[5+k];
 if(r===35)return G[3];
 if(r===34)return B[1];
 if(r===33)return G[5];
 if(r===32)return B[2];
 if(r===25||r===24)return G[28-r];
 if(r===22||r===15)return A[4];
 if(r===21||r===16)return A[2];
 if(r===19&&w<.48)return A[6];
 if(r<=13)return A[1];
 return B[2+(j<0?1:0)+(i+j>20?0:1)*Number(w<.105)]
});
for(let i=0;i<60;i++){
 let a=i*PI/30;
 if(i%5===0){
  radial(a,26,32,G[1]);
  radial(a,27,31,G[7]);
  for(let s of [-1,1])radial(a+s*.045,28,31,G[5]);
  dot(...polar(a,19),A[8]);
 }else radial(a,30,31,G[5]);
}
for(let i=0;i<6;i++){
 let a=i*TAU/6;
 line(...polar(a,23),...polar(a+2*PI/3,23),A[4]);
 line(...polar(a+PI/6,16),...polar(a+5*PI/6,16),B[5]);
}
for(let i=0;i<4;i++){let a=i*PI/2;emerald(...polar(a,31),3,4,A)}
// Counter-rotating gilded gear, transparent hub.
at(146,48);
roundel(0,0,46,(r,a)=>{
 let b=abs(sin(a*12)),k=shine(a);
 if(r>41){
  if(b>.68)return;
  if(b>.5||r===46)return G[0];
  return G[min(8,max(1,(r===45?6:4)+k))]
 }
 if(r<32)return;
 if(r===41||r===34)return G[0];
 if(r===40||r===35)return G[5+k];
 if(r===37&&b<.65)return A[6];
 return B[2]
});
for(let i=0;i<12;i++)pin(...polar(i*PI/6,43),2,A);
// Crown and jewel with the twelve-point compass.
at(224,25);
for(let s of [-1,1]){
 let f=pts=>pts.map(([x,y])=>[x*s,y]);
 poly(f([[0,7],[7,-4],[10,-17],[16,0],[26,-13],[21,9],[8,15],[0,14]]),B[2],G[0]);
 poly(f([[2,7],[11,-10],[13,3],[24,-9],[19,8],[8,13]]),G[4]);
 poly(f([[5,6],[14,6],[21,-2],[18,7],[9,11]]),A[3]);
 path(f([[4,6],[10,-7],[13,4],[24,-9]]),G[7]);
 path(f([[3,8],[12,8],[22,0]]),A[6]);
 path(f([[0,12],[12,10],[23,4]]),G[6]);
 pin(s*17,5,2,G)
}
emerald(0,-4,10,20);
at(224,73);
for(let i=0;i<8;i++){
 let a=i*PI/4;
 let r=i%2===0?20:14;
 poly([polar(a-.38,9),polar(a,r),polar(a+.38,9)],G[5],G[0]);
 radial(a,10,r-2,G[7])
}
roundel(0,0,13,(r,a,x,y)=>r===13?G[1]:r===12?G[6]:r===11?G[3]:r===10?A[0]:A[min(8,max(1,round(4.5-.26*(x+y)+1.25*cos(a*5))))]);
emerald(0,0,7,10);
line(0,-7,0,7,A[8]);line(-3,0,3,0,A[8]);
// Individual articulated pinion. Back edge is toothed, with a gold spine.
at(7,131);
let p=[[0,-5],[12,-12],[22,-11],[78,-29],[67,-14],[55,-6],[57,-10],[39,1],[42,-4],[22,7],[8,8],[0,4]];
poly(p,B[1],B[0]);
poly([[10,-6],[32,-12],[73,-25],[64,-15],[36,-6],[20,3],[7,5]],A[3]);
poly([[22,-7],[73,-25],[59,-14],[37,-9]],A[5]);
path([[13,-4],[41,-12],[73,-25],[66,-16],[53,-9]],A[7]);
path([[56,-11],[37,-2],[39,-7],[22,4],[13,5]],A[5]);
poly([[0,-5],[12,-11],[23,-10],[76,-27],[53,-17],[32,-10],[14,-4],[5,3]],G[4],G[1]);
path([[0,-5],[12,-10],[21,-9],[70,-25]],G[7]);
path([[1,3],[14,-5],[45,-14]],G[5]);
poly([[3,2],[10,-9],[21,-7],[27,-2],[10,7]],B[2],G[5]);
emerald(13,-2,7,6);
pin(0,0,6,G);pin(0,0,4,A);
// Pendulum, minute hand and two clock projectiles.
at(111,105);
for(let s of [-1,1])line(2*s,1,2*s,34,G[4]);
line(0,0,0,34,G[6]);pin(0,3,5);emerald(0,37,9,14);
at(141,145);
poly([[0,-44],[5,-30],[2,-31],[2,4],[0,10],[-2,4],[-2,-31],[-5,-30]],G[5],G[0]);
line(0,-41,0,-1,G[8]);emerald(0,-31,4,8);
at(172,131);
poly([[0,-24],[6,-9],[3,-11],[2,11],[7,16],[0,14],[-7,16],[-2,11],[-3,-11],[-6,-9]],O[4],O[0]);
line(0,-22,0,12,O[7]);line(-1,-15,-1,5,G[7]);
emerald(0,11,6,9,O);
at(207,132);
for(let s of [-1,1]){
 poly([[-8,-14*s],[8,-14*s],[8,-10*s],[0,0],[-8,-10*s]],A[3],G[0]);
 line(-6,-8*s,0,0,G[6]);line(6,-8*s,0,0,G[6]);
 poly([[-5,-10*s],[5,-10*s],[0,-2*s]],O[5]);
 for(let j=0;j<3;j++)line(-10,(-15+j)*s,10,(-15+j)*s,G[6-j]);
 pin(-10,-13*s,2);pin(10,-13*s,2);
}
pin(0,0,2,A);
const u32=n=>{const q=Buffer.alloc(4);q.writeUInt32BE(n);return q};
function chunk(tag,data){let t=Buffer.concat([Buffer.from(tag),data]);return Buffer.concat([u32(data.length),t,u32(crc32(t))])}
const dir=new URL('../ashen_vow/art/bosses/orrery/',import.meta.url);
mkdirSync(dir,{recursive:true});
writeFileSync(new URL('clock.png',dir),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u32(W),u32(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(R)),chunk('IEND',Buffer.alloc(0))]));
