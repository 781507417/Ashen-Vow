// Native pixel sheet for Ashen Vow. Node 22.15+, no source bitmaps.
// Each row: 112 px ledge, 80 px ledge, 40 px mechanism. Row 5: prism.
import {writeFileSync} from 'node:fs'
import {deflateSync,crc32} from 'node:zlib'
const W=232,H=232,S=1+4*W,buf=Buffer.alloc(S*H)
let X=0,Y=0,seed=1367
const rnd=n=>((seed=(Math.imul(seed,1664525)+1013904223)>>>0)>>>8)%n
const {abs,cos,sin,round,PI}=Math
const ink='120e20',deep='241831',brass='a35638',gold='ffbf64',pale='fff5be'
function dot(x,y,c){
  x=round(x)+X;y=round(y)+Y
  if(x>=0&&x<W&&y>=0&&y<H)buf.writeUInt32BE(parseInt(c+'ff',16),S*y+x*4+1)
}
function rect(x,y,w,h,c){for(let i=0;i<w;i++)for(let j=0;j<h;j++)dot(x+i,y+j,c)}
function line(x,y,u,v,c){let n=Math.ceil(Math.max(abs(u-x),abs(v-y),1));for(let i=0;i<=n;i++)dot(x+(u-x)*i/n,y+(v-y)*i/n,c)}
function ring(x,y,r,c,ry=r,angle=0){
  for(let i=0;i<r*12;i++){let t=i*PI/6/r, a=r*cos(t),b=ry*sin(t);dot(x+a*cos(angle)-b*sin(angle),y+b*cos(angle)+a*sin(angle),c)}
}
function disk(x,y,r,c){for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++)if(i*i+j*j<=r*r)dot(x+i,y+j,c)}
function gem(x,y,w,h,c,d,l){
  for(let j=-h;j<=h;j++)for(let i=-w;i<=w;i++){
    let f=abs(j/h)+abs(i/w)
    if(f<=1.08)dot(x+i,y+j,f>.92?ink:f>.77?l:i<0?(j<0?l:c):j<0?c:d)
  }
  dot(x-1,y-1,'ffffff')
}
const pal=[
 ['352344','684273','af7394','f8c384','9746cf','ff91ee'],
 ['371f30','673849','bb6344','ffba63','da3920','ffed7a'],
 ['192441','2c4161','5c80ac','ffd287','3375ca','70fffc'],
 ['1b2531','385043','938565','f1db9c','209f82','7effb0']]
function ledge(k,w){
  let [a,b,c,d,f,l]=pal[k],m=w/2
  if(k===0){
    for(let x=8;x<w-7;x+=16){
      for(let s of [-1,1]){
        for(let n=0;n<3;n++)line(x+s*n,18,x+s*8,8+n,n===0?ink:n===1?brass:a)
      }
      gem(x,15,3,6,f,a,l)
    }
    for(let s of [-1,1])for(let r=13;r>=10;r--)ring(m+s*17,10,r,[c,b,brass,ink][r-10],r*.7)
    for(let x of [9,w-10,m]){rect(x-1,14,3,11,ink);rect(x,16,1,8,d);gem(x,24,3,6,gold,a,pale)}
  }else if(k===1){
    for(let x=9;x<w-10;x+=14){
      rect(x-2,6,12,10,ink);rect(x,8,8,7,b)
      for(let j=0;j<3;j++)line(x+2*j,8,x+2*j-2,13,ink)
      line(x-1,15,x+7,15,brass)
    }
    for(let x of [13,w-14]){
      for(let r=9;r>0;r--)disk(x,13,r,[l,f,ink,f,a,b,c,brass,ink][r-1])
      for(let j=0;j<8;j++)dot(x+6*cos(j*PI/4),13+6*sin(j*PI/4),d)
    }
    rect(4,6,w-8,3,ink);rect(5,6,w-10,1,f)
  }else if(k===2){
    for(let r=0;r<3;r++)ring(m,5,m-2-6*r,[brass,d,b][r],13+3*r)
    for(let s of [-1,1]){
      for(let j=0;j<5;j++)line(m+s*5,16+j,m+s*(m-13),6+j,[d,b,a,ink,brass][j])
      gem(m+s*(m-12),12,4,6,f,a,l)
    }
  }else{
    for(let x=6;x<w-4;x+=9){
      let h=8+rnd(15)
      for(let j=0;j<h;j++){
        let e=round(x+2*sin(.26*j)),w=round((1-j/h)*4)
        rect(e-w,j+5,2*w+1,1,ink)
        if(w>0)rect(e-w+1,j+5,2*w-1,1,j<7?b:c)
        if(w>1)dot(e-w+1,j+5,d)
      }
    }
    for(let x=4;x<w;x+=6){
      let n=6+rnd(11)
      for(let y=5;y<n;y++)dot(x+round(sin(y*.6)),y,y===n-1?l:'2b835f')
    }
  }
  rect(0,0,w,7,ink);rect(1,1,w-2,4,b)
  for(let i=1;i<w;i++){
    let gap=i%16===0
    dot(i,1,gap?b:d);dot(i,2,gap?ink:rnd(4)?c:b)
    dot(i,4,gap?ink:rnd(3)?a:c)
    if(i%8===3)dot(i,3,d)
    if(i%8===5)dot(i,1,pale)
  }
  line(2,0,w-3,0,d)
  if(k===1)for(let x=4;x<w-3;x+=10){
    line(x,2,x-2,5,ink);line(x+1,2,x-1,5,ink)
  }
  for(let s of [-1,1]){
    let x=s<0?4:w-5
    gem(x,5,4,5,c,a,d)
    for(let j=0;j<5;j++)line(m+s*5,12+j,m+s*(19-j*2),6,[ink,brass,d,b,ink][j])
  }
  disk(m,11,8,ink);ring(m,11,7,brass);ring(m,11,6,d)
  gem(m,11,5,8,f,a,l)
}
function device(k){
  let [a,b,c,d,f,l]=pal[k]
  if(k===0){
    disk(20,31,4,ink);disk(20,31,3,gold)
    ring(20,8,5,ink);ring(20,8,4,d)
    for(let j=0;j<22;j++){
      let w=round(4+Math.sqrt(j)*1.25+Math.max(j-16,0))
      rect(20-w,9+j,2*w+1,1,ink);rect(21-w,9+j,2*w-1,1,brass);rect(23-w,9+j,w,1,gold);dot(24-w,j+9,pale)
      if([4,16,17,20].includes(j))rect(21-w,9+j,w*2-1,1,j===16?ink:d)
    }
    gem(20,20,4,6,f,a,l)
  }else if(k===1||k===2){
    for(let j=0;j<12;j++){
      let t=j*PI/6
      for(let s=-1;s<2;s++)line(20+11*cos(t),20+11*sin(t),20+17*cos(t+s*.05),20+17*sin(t+s*.05),s===0?gold:ink)
    }
    for(let r=15;r>=10;r--)ring(20,20,r,[ink,d,brass,c,d,ink][r-10])
    if(k===1)for(let j=0;j<4;j++){
      let u=20+10*cos(j*PI/2),v=20+10*sin(j*PI/2)
      line(20,20,u,v,brass);line(19,19,u-1,v-1,gold)
    }else{
      line(20,20,13,15,l);line(20,20,25,13,pale)
    }
    gem(20,20,5,6,f,a,l)
  }else{
    for(let s of [-1,1])for(let j=0;j<26;j++){
      let x=20+s*(12-round(11*(j/26)**3)),w=round(5*sin(j*PI/29))
      rect(x-w,6+j,2*w+1,1,ink);if(w)rect(x-w+1,6+j,2*w-1,1,c)
      if(w>1)dot(x+s*(w-1),j+6,d)
    }
    gem(20,19,7,12,f,b,l);ring(20,30,9,brass,3);ring(20,29,9,d,3)
  }
}
for(let k=0;k<4;k++){
  X=0;Y=40*k;ledge(k,112);X=112;ledge(k,80);X=192;device(k)
}
X=0;Y=160
{
  for(let r=15;r>=12;r--)ring(20,20,r,[ink,brass,gold,ink][r-12])
  gem(20,20,10,17,'936cff','423179','92ffff')
  for(let j of [-1,1]){ring(20,20,18,gold,6,j*.44);gem(20+14*j,20-7*j,4,5,'ad76ff','4b1b7a',pale)}
  gem(20,20,6,9,'e27cff','7b29b9','fff2ff')
  gem(20,20,3,5,'69e3ff','6442c4','ffffff')
}
// Four tiling ground fascias, 64 x 14. The bright lip is the walkable y.
for(let k=0;k<4;k++){
  X=56;Y=176+14*k
  const [a,b,c,d,f,l]=pal[k]
  rect(0,0,64,14,ink);rect(0,0,64,2,c);line(0,0,63,0,d)
  for(let i=0;i<64;i++){
    if(i%16===0)dot(i,1,a)
    if(rnd(6)===0)dot(i,1,d)
  }
  if(k===0){
    for(let i=0;i<64;i+=16){
      for(let j=0;j<3;j++){
        line(i,3+j,i+8,10+j,[c,b,a][j])
        line(i+8,10+j,i+15,3+j,[c,b,a][j])
      }
      gem(i+8,6,3,4,f,b,l)
    }
  }else if(k===1){
    for(let i=0;i<64;i+=16){
      rect(i,3,15,9,a);line(i,3,i+14,3,b)
      for(let j=3;j<14;j+=3){
        line(i+j,5,i+j-2,10,ink);line(i+j+1,5,i+j-1,10,brass)
        dot(i+j-1,9,f);dot(i+j,9,gold)
      }
    }
  }else if(k===2){
    rect(0,3,64,9,a);line(0,10,63,10,c)
    for(let i=0;i<64;i+=4)line(i,3,i,i%16===0?8:5,i%8===0?d:c)
    gem(32,7,6,6,f,b,l)
  }else{
    for(let i=0;i<64;i+=8){
      for(let j=0;j<6;j++){
        let h=4+round(4*sin(j*.6))+rnd(2)
        rect(i+j,2,1,h,b);dot(i+j,2+h,f);dot(i+j,3,c)
        if(j%3===0)dot(i+j,h+1,d)
      }
    }
  }
}
const u=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
function part(tag,data){let b=Buffer.concat([Buffer.from(tag),data]);return Buffer.concat([u(data.length),b,u(crc32(b))])}
writeFileSync(new URL('../ashen_vow/art/bosses/arena.png',import.meta.url),Buffer.concat([
 Buffer.from('89504e470d0a1a0a','hex'),part('IHDR',Buffer.concat([u(W),u(H),Buffer.from([8,6,0,0,0])])),
 part('IDAT',deflateSync(buf,{level:9})),part('IEND',Buffer.alloc(0))]))
