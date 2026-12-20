// Ashen Vow. A breakable, horned mask and gorget, registered to the demon's eyes at (32,30).
// Original pixel art, no input textures. Run with Node 22.15+.
import {deflateSync,crc32} from 'node:zlib';
import {mkdirSync,writeFileSync} from 'node:fs';
const W=64,H=64,R=Buffer.alloc(H*(4*W+1));
const {PI,sin,cos,atan2,abs,min,max,round,hypot,floor}=Math;
const TAU=2*PI;
const G=['0b0818','1f1427','462238','773d37','c17a3e','ecac56','ffda87','fff7c0','fffeed'];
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

const V=['100b20','25152f','47213b','732b3e','ad4443','da7054','ffac68','ffe39b'];
at(32,30);
const sides=[-1,1];
function side(s,paint){
 const mirror=pts=>pts.map(([x,y])=>[x*s,y]);
 paint((pts,c,edge=V[0])=>poly(mirror(pts),c,edge),(pts,c)=>path(mirror(pts),c),(x,y,c)=>dot(s*x,y,c))
}
// Layered ceremonial pauldrons, a blackened steel scale mail collar.
for (let s of sides) side(s,(fill,stroke,pix)=>{
 fill([[0,9],[15,6],[24,9],[30,17],[22,17],[15,22],[2,24]],V[2]);
 for(let i=1;i>=0;i--){
  let y=i*5;
  fill([[4,8+y],[15,4+y],[21,6+y],[28,12+y],[20,11+y],[10,16+y]],V[3-i]);
  stroke([[6,10+y],[15,5+y],[21,7+y],[26,11+y]],G[5-i]);
  stroke([[9,13+y],[18,9+y],[24,10+y]],G[4-i]);
  stroke([[14,7+y],[17,6+y],[19,7+y]],G[7-i]);
  pix(21,8+y,G[6-i]);
 }
 fill([[0,9],[15,13],[11,24],[0,31]],V[2]);
 for(let j=0;j<3;j++){
  stroke([[0,20+4*j],[11-j,15+4*j]],G[4-j]);
  stroke([[0,21+4*j],[10-j,17+4*j]],V[0]);
  stroke([[0,19+4*j],[5,17+4*j]],G[6-j]);
 }
 fill([[0,11],[12,10],[5,19],[0,25]],G[4]);
 stroke([[1,21],[6,15],[10,12]],G[6]);
});
// Charred horns edged in brass, swept back tips and glowing vents.
for (let s of sides) side(s,(fill,stroke,pix)=>{
 fill([[7,-2],[6,-10],[13,-14],[17,-19],[17,-28],[21,-21],[22,-13],[19,-6],[13,0]],V[2]);
 fill([[10,-6],[18,-14],[19,-23],[21,-19],[21,-13],[19,-7],[13,-3]],V[3],V[1]);
 stroke([[9,-10],[14,-13],[18,-18],[18,-24]],G[5]);
 stroke([[13,-10],[18,-16],[18,-17]],V[5]);
 stroke([[18,-24],[19,-20]],G[7]);
 for(let i=0;i<3;i++){
  const x=12+i*3,y=-7-i*4;
  stroke([[x,y],[x+3,y+3]],V[0]);stroke([[x,y-1],[x+3,y+2]],G[4]);pix(x+1,y,G[6]);
 }
 fill([[7,-7],[13,-12],[20,-4],[14,2]],G[4]);
 stroke([[10,-7],[13,-10],[18,-4]],G[6]);
 stroke([[12,-6],[17,-2]],V[1]);pix(15,-6,G[7]);
});
// Fluted mask and blade crest, the black band is left free for the eye flares.
poly([[-13,-6],[-8,-12],[0,-16],[9,-12],[13,-5],[11,6],[0,15],[-11,7]],V[1],V[0]);
for (let s of sides) side(s,(fill,stroke,pix)=>{
 fill([[1,-14],[7,-21],[8,-14],[12,-10],[13,-2],[4,0]],G[3]);
 stroke([[1,-12],[7,-17],[6,-11],[11,-9]],G[5]);
 stroke([[5,-15],[7,-18]],G[7]);
 stroke([[5,-9],[11,-6],[7,-5]],V[1]);
 fill([[1,-1],[12,-6],[16,-7],[10,-2],[4,1]],G[5]);
 stroke([[3,-1],[10,-4],[14,-6]],G[7]);
 stroke([[2,2],[10,0]],O[3]);
 stroke([[3,2],[8,1]],O[5]);stroke([[4,2],[7,1]],O[7]);pix(5,1,O[8]);
 fill([[2,5],[12,1],[16,-1],[12,8],[5,15]],G[4]);
 stroke([[4,5],[13,2],[10,7]],G[6]);stroke([[7,8],[12,5]],G[2]);
 stroke([[6,10],[10,8]],G[5]);stroke([[5,11],[9,9]],G[1]);
 fill([[1,4],[5,8],[3,13],[0,16]],V[2]);
 stroke([[2,7],[2,12]],G[4]);pix(3,8,G[6]);
});
poly([[-4,-9],[0,-20],[4,-9],[0,6]],G[4],V[0]);
poly([[-2,-8],[0,-15],[2,-8],[0,-2]],O[4],O[2]);
line(-1,-10,0,-12,O[7]);line(0,-10,0,-7,O[6]);dot(0,-9,O[8]);
line(0,-1,0,4,G[6]);
poly([[-3,18],[0,15],[3,18],[0,23]],O[4],G[1]);line(0,16,0,20,O[7]);dot(-1,18,O[8]);
const u32=n=>{const q=Buffer.alloc(4);q.writeUInt32BE(n);return q};
function chunk(tag,data){let t=Buffer.concat([Buffer.from(tag),data]);return Buffer.concat([u32(data.length),t,u32(crc32(t))])}
const dir=new URL('../ashen_vow/art/bosses/ember/',import.meta.url);
mkdirSync(dir,{recursive:true});
writeFileSync(new URL('crown.png',dir),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u32(W),u32(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(R)),chunk('IEND',Buffer.alloc(0))]));
