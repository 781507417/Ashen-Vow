// Original furnace knight: 8 breathing, braced and broken cells, plus eight relics.
import {deflateSync,crc32} from 'node:zlib';
import {mkdirSync,writeFileSync} from 'node:fs';
const W=896,H=336,R=Buffer.alloc(H*(4*W+1));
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

function jewel(x,y,r,c){
 for(let i=r;i>=0;i--){
 let shade=i===r?G[0]:i===r-1?G[6]:i===r-2?G[2]:i>r*.42?c:G[7]
 poly([[x-i,y],[x,y-i],[x+i,y],[x,y+i]],shade,shade)
 }
 dot(x,y-1,'ffffff')
}
for(let state=0;state<3;state++)for(let n=0;n<8;n++){
 let t=TAU*n/8, b=state==2?5:state==1?-3:0;
 at(56+n*112,42+state*96)
 for(let s of sides)side(s,(fill,stroke,pix)=>{
  let wave=round(4*sin(t+s))
  // Ash-lined split mantle and brass hem.
  fill([[1,-8],[20,-24+b],[33,-20+b],[37,2],[46+wave,24],[52,39+wave],[39,32],[41,43],[26,36],[22,46],[4,37]],V[1])
  for(let j=0;j<4;j++){
   let x=13+j*6, z=20+j*7+wave
   fill([[x,-8],[x+6,-8],[z+6,32+wave],[z+1,27],[z,38-j%2*6],[z-7,20]],V[3+j%2],V[2])
   stroke([[x+5,0],[z+2,26],[z,22]],V[5])
   stroke([[z-6,25],[z,33-j%2*6]],G[4])
  }
  // Articulated sabatons.
  let ky=round(2*sin(t)*s)
  fill([[2,19],[15,15],[18,29+ky],[14,47+ky],[6,45],[3,33]],V[1])
  for(let y of [28,33,38]){
   stroke([[6,y+ky],[12,y+ky+3],[16,y+ky-2]],G[4])
   stroke([[10,y+ky+1],[12,y+ky+2],[15,y+ky-1]],G[6])
  }
  fill([[2,10],[15,9],[21,24],[9,35],[1,23]],V[2])
  stroke([[5,19],[10,30],[18,23],[14,10]],G[5])
  stroke([[7,21],[10,26],[15,19]],V[5])
  stroke([[9,25],[11,26]],G[7])
  // Ridged shoulder armour with blade fins.
  let y=b+round(2*sin(t+s))
  fill([[9,-12],[23,-25+y],[36,-32+y],[32,-19+y],[44,-23+y],[37,-8+y],[47,-5+y],[31,7+y],[13,1]],V[2])
  stroke([[16,-16],[34,-29+y],[30,-17+y],[41,-21+y],[34,-7+y],[43,-4+y],[30,4+y]],G[4])
  for(let j=0;j<3;j++){
   let x=15+j*6,h=y+j*4
   fill([[x,h-11],[x+10,h-19],[x+7,h-8],[x+12,h-8],[x+1,h+2]],V[3])
   stroke([[x+1,h-10],[x+9,h-17],[x+6,h-8]],G[5])
   stroke([[x+2,h-10],[x+7,h-14]],G[7])
   stroke([[x+2,h-4],[x+6,h-6]],O[4])
  }
 })
 poly([[-20,-14],[20,-14],[16,14],[0,29],[-16,14]],V[1],G[0])
 for(let j=0;j<5;j++)for(let s of sides)side(s,(fill,stroke,pix)=>{
  let x=23-j*2,y=j*5
  fill([[0,y-1],[x,y-10],[x-3,y],[0,y+8]],V[2],G[0])
  stroke([[0,y+5],[x-4,y-2],[x-2,y-7]],G[4])
  stroke([[4,y+3],[9,y+1]],G[6])
  stroke([[x-7,y-3],[x-4,y-5]],O[4])
 })
 jewel(0,7,state==2?13:10,O[4+(n%3)])
 // Face visible behind the detachable helm.
 poly([[-14,-22],[-8,-32],[8,-32],[14,-22],[10,-8],[0,-1],[-10,-8]],V[1],G[0])
 for(let s of sides)side(s,(fill,stroke,pix)=>{
  stroke([[0,-27],[9,-25],[13,-18],[9,-10],[1,-4]],G[4])
  stroke([[2,-16],[11,-21]],O[3])
  stroke([[3,-16],[9,-19]],O[6])
  stroke([[1,-11],[9,-15]],O[4])
  stroke([[2,-8],[7,-11]],G[5])
 })
}
const gems=['fa5798','fd375e','ec4120','ff9435','27cfba','529bff','63d889','8bc83f'];
for(let j=0;j<8;j++){
 at(24+48*j,312)
 const c=gems[j]
 const both=fn=>sides.forEach(s=>side(s,fn))
 if(j===2||j===7){
  both((fill,stroke,pix)=>{
   fill([[0,-9],[10,-17],[21,-10],[16,-4],[10,-2],[13,12],[0,20]],V[2])
   for(let i=0;i<4;i++){
    let y=i*4;
    stroke([[0,y+6],[10,y-1],[11,y-4]],G[i%2?4:6])
    stroke([[1,y+7],[10,y+1]],V[0])
   }
   fill([[4,-10],[13,-20],[21,-14],[22,-6],[9,-8]],G[3])
   stroke([[6,-10],[14,-17],[20,-12]],G[6])
   stroke([[10,-11],[14,-14],[19,-10]],c)
   stroke([[1,-6],[5,-13]],G[5])
  })
  jewel(0,-2,8,c)
 }else if(j===3||j===0){
  for(let y=-18;y<=20;y++)for(let x=-18;x<=18;x++){
   let d=round(hypot(x,y-3))
   if(d>=10&&d<=17)dot(x,y,G[[0,6,4,2,3,5,7,0][d-10]])
  }
  both((fill,stroke,pix)=>{
   fill([[4,-7],[21,-17],[19,-7],[13,0],[10,0]],V[2])
   stroke([[4,-6],[20,-15],[12,-2]],G[6])
   stroke([[5,-3],[16,-10]],c)
  })
  jewel(0,-11,10,c)
  if(!j){line(0,-14,0,-8,V[0]);dot(0,-14,G[8])}
 }else if(j===6){
  poly([[-12,-18],[12,-18],[6,1],[12,7],[20,11],[20,17],[-11,17],[-14,6]],V[2],G[0])
  for(let y=-15;y<=-3;y+=5)path([[-11,y],[1,y+3],[11,y-2]],G[6])
  for(let i=0;i<3;i++){
   poly([[-4,6-i*3],[-21,-9-i*5],[-14,3-i*4]],'247165',G[0])
   line(-18,-6-i*5,-6,5-i*3,c)
  }
  path([[-10,14],[17,14],[18,12],[7,5],[4,9]],G[6]);line(-9,16,18,16,G[4])
  jewel(0,4,7,c)
 }else if(j===4){
  both((fill,stroke,pix)=>{
   fill([[0,-1],[9,-11],[10,-16],[0,-16]],'28415c')
   fill([[0,1],[9,11],[10,16],[0,16]],'28415c')
   for(let y of [-17,17])for(let k=-2;k<=2;k++)stroke([[0,y+k],[14,y+k]],G[5-abs(k)*2])
   stroke([[13,-14],[11,0],[13,14]],G[6])
   stroke([[1,-6],[6,-11],[1,-11]],c)
   stroke([[0,9],[6,13],[0,13]],c)
  })
  jewel(0,0,5,c)
 }else{
  both((fill,stroke,pix)=>{
   stroke([[0,-4],[13,-19]],G[4])
   for(let i=0;i<4;i++)pix(i*3,-5-i*3,G[7])
   for(let k=0;k<3;k++){
    let y=6*k;
    fill([[2,y+1],[21-k*3,y-13],[16-k*3,y-2],[5,y+4]],V[2])
    stroke([[5,y],[19-k*3,y-11],[14-k*3,y-3]],G[6])
    stroke([[5,y+1],[14-k*3,y-5]],c)
   }
  })
  jewel(0,3,11,c);jewel(0,16,5,c)
 }
}
const u32=n=>{const q=Buffer.alloc(4);q.writeUInt32BE(n);return q};
function chunk(tag,data){let t=Buffer.concat([Buffer.from(tag),data]);return Buffer.concat([u32(data.length),t,u32(crc32(t))])}
const dir=new URL('../ashen_vow/art/bosses/ember/',import.meta.url);
mkdirSync(dir,{recursive:true});
writeFileSync(new URL('regalia.png',dir),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u32(W),u32(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(R)),chunk('IEND',Buffer.alloc(0))]));

