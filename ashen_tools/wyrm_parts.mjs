// Ashen Vow | original pencil-to-pixel Maw Wyrm. Node 22.15+; no libraries.
// Coordinates are local to unmirrored sprites facing right. The cut sheet
// intentionally separates the jaw hinge, articulated vertebrae and upper skull.
import {deflateSync,crc32} from "node:zlib"
import {writeFileSync,mkdirSync} from "node:fs"
const out=new URL("../ashen_vow/art/bosses/wyrm/",import.meta.url)
mkdirSync(out,{recursive:true})
const W=192,H=104
const ink=['0b101d','21172b','38263a','624457','906864','b68b76','dcbb91','f9e1b0','fff7d7',
'091d26','12303b','104348','136253','168367','28b485','53ec9d','c8ffe0','fcfff0',
'672e43','ad4d4c','f1a451','ffe588']
const canvas=Array(W*H).fill(-1)
let x0=0,y0=0
const pen=(x,y)=>{x0=x;y0=y}
function put(x,y,i){
 x=x0+Math.round(x); y=y0+Math.round(y)
 if(x<0||y<0||x>=W||y>=H||ink[i]===undefined)throw Error([x,y,i])
 canvas[x+y*W]=i
}
function line(i,...pts){
 for(let j=2;j<pts.length;j+=2){
  const x=pts[j-2],y=pts[j-1],dx=pts[j]-x,dy=pts[j+1]-y,n=Math.max(1,Math.abs(dx),Math.abs(dy))
  for(let k=0;k<=n;k++) put(x+k*dx/n,y+k*dy/n,i)
 }
}
function shape(i,...p){
 let n=p.length,ys=p.filter((v,j)=>j%2)
 for(let y=Math.min(...ys);y<Math.max(...ys);y++){
  let xx=[]
  for(let j=0;j<n;j+=2){
   let a=p[j],b=p[j+1],c=p[(j+2)%n],d=p[(j+3)%n]
   if((b<=y&&d>y)||(d<=y&&b>y))xx.push(a+(c-a)*(y-b)/(d-b))
  }
  xx.sort((a,b)=>a-b)
  for(let j=0;j<xx.length;j+=2)line(i,xx[j],y,xx[j+1],y)
 }
 line(i,...p,p[0],p[1])
}
function jewel(x,y,s){
 for(let i=s;i>=1;i--){
  shape([16,15,14,13,1,20,2,0][Math.min(i,7)],x-i,y,x,y-i-1,x+i,y,x,y+i+1)
 }
 put(x-1,y-1,17)
}
// Skull: rear antler, teal tendrils, articulated arc of the larger horn.
pen(0,0)
shape(2,44,28,34,12,36,4,38,12,46,17,42,8,42,3,53,18,53,26)
shape(5,44,24,35,11,36,7,37,13,48,19,43,8,52,19,51,24)
line(7,36,8,37,13,43,17);line(6,46,13,51,19)
shape(10,48,27,29,21,17,25,1,19,12,32,25,33,5,33,23,45,11,46,33,55,26,60,45,57,60,43)
shape(12,39,28,29,24,18,27,5,23,16,31,29,30,11,34,34,41,17,46,34,49)
line(14,4,22,17,27,30,23,39,26);line(15,8,34,18,37,31,36)
line(13,20,43,15,44,10,41,4,41,2,44);put(2,44,15)
shape(11,44,29,32,22,13,18,6,10,1,3,14,9,24,12,19,3,31,13,38,14,44,20)
shape(4,41,23,25,18,14,17,5,8,19,13,26,14,22,7,32,15,39,16)
shape(6,42,21,30,16,13,15,5,7,15,12,28,14,24,9,33,15,38,15)
line(8,4,6,14,12,26,14);line(7,24,9,32,15,38,15,42,19)
line(1,31,17,29,20);line(2,21,15,20,18);line(7,12,12,17,14)
// Far fang silhouettes.
shape(1,50,28,81,32,90,44,85,48,82,55,73,48,56,52,40,44)
shape(10,54,38,80,39,85,45,70,45,55,49)
for(let j=0;j<5;j++){
 let x=57+j*5,y=45+Math.round(j/2)
 shape(3,x,y,x+4,y,x+2,y+6+(j%3));line(6,x+1,y+1,x+2,y+4)
}
shape(2,82,43,89,43,88,52,82,59,84,50)
shape(6,84,45,88,45,87,51,84,56,85,50)
line(8,88,46,87,51,85,54)
// Ivory plates along the mandible and crest.
shape(1,31,40,37,24,45,17,54,17,61,13,59,18,67,22,74,30,85,31,91,27,89,35,96,38,97,44,92,48,76,46,68,49,54,46,48,54,38,54)
shape(4,34,38,40,22,51,19,59,16,58,20,66,23,73,31,85,33,90,30,88,36,95,39,96,44,92,47,76,44,69,48,56,44,45,50,39,51)
shape(6,38,36,42,23,50,20,55,20,58,17,57,21,65,24,72,32,85,34,87,32,86,37,94,39,94,43,76,42,67,46,59,43,43,47)
shape(7,40,29,45,22,51,20,57,19,55,22,62,23,69,30,65,30,53,27,42,32)
shape(8,41,26,45,21,53,20,47,23,50,25)
line(8,57,22,64,24,70,30,69,30);line(8,74,33,84,34,87,32)
shape(2,42,33,49,25,58,27,68,35,66,39,59,42,52,40)
shape(0,46,33,51,29,64,34,65,38,58,40,53,39)
shape(12,50,31,61,34,64,37,57,38,52,35)
shape(15,52,32,62,35,63,37,58,37)
line(17,55,34,61,36);line(9,59,34,59,38)
line(14,57,39,52,43,49,43,45,47);put(52,44,16)
shape(3,42,29,50,23,66,31,72,32,67,36,59,31,49,28)
shape(7,44,28,50,24,65,30,70,32,65,32,52,27)
line(8,46,27,50,24,60,28,67,31)
// muzzle, gouges and bone ripple.
shape(2,69,35,73,37,75,42,71,40);line(3,68,40,72,42,66,44)
shape(7,75,36,84,36,93,39,93,41,82,40)
shape(1,85,38,89,37,92,40,90,42,86,41);line(12,88,39,90,40)
line(8,77,35,83,35);line(8,92,38,95,40,95,43)
line(4,79,36,78,39,81,42);line(7,79,40,80,42)
line(3,76,43,80,43,83,45);line(7,69,46,75,44,78,45)
line(6,86,44,94,45);put(92,44,8)
shape(1,76,45,82,46,81,53,76,60,78,52)
shape(7,77,45,81,46,80,52,77,57,79,51)
line(8,81,46,80,51,78,55)
for(let i=0;i<3;i++){
 let x=60+i*5
 shape(1,x,46,x+6,47,x+3,52)
 shape(6,x+1,47,x+4,47,x+3,50)
}
line(15,79,54,77,59);put(76,60,16);put(76,62,13)
// Swept cheek spikes.
shape(1,49,32,38,33,13,28,22,37,34,41,17,42,33,50,44,49,37,57,50,56,58,45)
shape(5,48,34,37,34,17,30,28,37,42,40,22,43,36,48,47,46,41,55,49,54,56,45)
shape(7,47,35,37,36,20,31,31,37,43,39)
line(8,18,31,34,35,41,35);line(6,25,43,32,44,42,42)
line(7,24,43,34,45,46,42);line(2,38,41,45,38)
shape(6,54,43,52,49,47,53,43,54,47,49);jewel(45,42,6)
shape(2,33,28,22,23,38,23,48,16,45,22,41,28)
shape(6,34,27,25,24,38,24,45,19,40,27)
line(8,28,24,38,24,45,19)
line(3,41,30,39,32,31,33);put(44,29,8)
line(15,44,51,37,54,32,55,24,51,20,52,17,55)
line(12,36,56,30,57,24,54)
line(14,56,40,63,39,68,36);put(62,38,17)
// Lower jaw local pivot 5,4. Separate hinge permits sharp bites.
pen(103,0)
shape(0,1,6,9,0,21,10,44,10,50,7,46,17,39,22,18,19,8,14,4,15)
shape(11,3,6,10,2,21,11,45,11,48,9,46,15,25,15,10,12)
line(14,12,9,21,12,44,12);line(15,19,14,42,14)
for(let x=15;x<=44;x+=6){
 shape(2,x,12,x+3,6+(x%4),x+5,12)
 shape(7,x+1,11,x+3,7+(x%4),x+4,11)
}
shape(2,9,12,15,13,29,16,44,13,48,10,46,17,40,20,28,21,19,19,11,16,7,20)
shape(6,9,14,27,17,42,15,47,12,45,17,38,19,21,18,13,15,9,17)
line(8,18,16,28,18,40,16,46,13);line(3,25,18,27,21)
line(13,24,21,18,24,7,23,4,26)
shape(1,39,15,44,13,48,4,43,8)
shape(7,41,14,44,11,46,7,42,10)
line(8,45,8,43,12,41,13)
jewel(9,10,4)

// Ivory vertebra with dorsal spines and gold-rimmed venom glands.
for(let n=0;n<3;n++){
 pen(2+n*49,65)
 shape(0,3,23,9,15,13,13,21,12,30,13,39,19,44,26,40,33,26,37,14,35,6,31)
 shape(10,4,23,9,17,16,15,27,14,38,20,42,26,37,32,25,35,14,33,8,30)
 shape(12,5,25,13,20,30,19,37,24,34,30,26,33,15,31)
 line(14,9,31,14,31,19,33,29,33,34,31);line(15,15,31,23,33,28,33)
 shape(2,9,18,7,10,3,6,11,8,19,13,12,1+n*3,22,5+n*2,32,15,24,19)
 shape(6,13,15,6,8,12,11,19,16,15,4+n*3,22,8+n*2,30,14,25,17)
 line(8,16,5+n*3,23,10+n,26,14)
 shape(2,4,17,15,13,23,10,33,12,36,17,42,23,34,23,24,28,18,27,8,24,1,19,11,19)
 shape(5,4,17,21,12,30,12,37,18,40,21,31,22,21,27,9,22,5,20,13,20)
 shape(7,7,17,19,13,29,12,35,16,24,17,15,21,17,17)
 line(8,7,17,20,13,29,13,33,15);line(7,15,23,25,20,29,19);line(6,30,20,36,20)
 line(3,22,17,26,15,29,16);line(3,31,23,33,27,23,30,11,26)
 shape(2,14,22,9,22,18,29,24,32,33,27,37,22,25,26)
 shape(6,14,23,21,25,26,26,34,24,29,27,23,30,19,29)
 line(8,12,23,21,26,25,27,32,25)
 jewel(23,21,6-n)
 line(13,21,13,22,17);put(22,16,16)
}
// Poison glob and ground splatter.
pen(162,4)
for(let y=-10;y<=10;y++)for(let x=-10;x<=10;x++){
 let r=Math.hypot(x,y)
 if(r<=10)put(10+x,10+y,r>9?10:r>8?14:r>7?16:r>6?15:r>3?13:12)
}
line(17,4,8,5,6,8,4);line(14,10,10,13,9,15,13,14,15,10,15,8,12);put(10,11,16)
pen(105,34)
shape(9,3,14,13,11,20,11,24,10,19,2,27,8,29,5,31,12,39,13,48,12,53,9,51,16,48,18,36,19,22,18,11,19,6,17)
shape(12,5,14,21,12,26,12,22,6,27,10,29,8,31,13,43,15,51,12,48,17,31,17,22,16,10,17)
line(15,7,14,15,13,27,13,25,10);line(16,19,15,32,16,38,14)
for(let i=0;i<8;i++){let x=5+i*6,y=4+i*13%7;put(x,y,14);put(x+1,y,16)}
// Single-pixel exterior keyline.
let outline=canvas.slice()
for(let i=0;i<canvas.length;i++)if(canvas[i]<0&&[1,-1,W,-W].some(d=>canvas[i+d]>=0))outline[i]=0
function save(w,h,zoom,name){
 let raw=Buffer.alloc(zoom*h*(4*w*zoom+1))
 for(let i=0;i<w*h;i++){
  if(outline[i]<0)continue
  for(let j=0;j<zoom;j++)for(let k=0;k<zoom;k++)
   raw.writeUInt32BE(parseInt(ink[outline[i]]+'ff',16),1+(Math.floor(i/w)*zoom+j)*(4*w*zoom+1)+4*((i%w)*zoom+k))
 }
 const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
 const chunk=(tag,d)=>{let t=Buffer.concat([Buffer.from(tag),d]);return Buffer.concat([u(d.length),t,u(crc32(t))])}
 writeFileSync(name,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([u(w*zoom),u(h*zoom),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(raw)),chunk('IEND',Buffer.alloc(0))]))
}
save(W,H,1,new URL("ossuary.png",out))
save(W,H,4,new URL("wyrm_parts.png",import.meta.url))
