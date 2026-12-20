// Ashen Vow. Pixel art backdrops at native stage resolution.
// Rebuild from the sa folder using Node.js 26. No external textures.
import {deflateSync,crc32} from 'node:zlib'
import {writeFileSync} from 'node:fs'
const W=640,H=288,S=W*4+1,im=Buffer.alloc(S*H);
const {PI,hypot,sin,cos,floor,max,min,round,abs}=Math;
let seed=4906
function rnd(){seed=(seed*1664525+1013904223)>>>0;return seed/4294967296}
function pick(n){return floor(n*rnd())}
function rgb(n){return [n>>16,n>>8&255,n&255]}
function mix(a,b,t){t=min(max(t,0),1);let l=rgb(a),r=rgb(b);return l.reduce((v,c,i)=>(v<<8)+round(c+(r[i]-c)*t),0)}
function dot(x,y,c,a=1){
 x=round(x);y=round(y);if(x<0||y<0||x>=W||y>=H)return
 let i=y*S+1+4*x;if(a<1)c=mix(im.readUIntBE(i,3),c,a)
 im.writeUInt32BE(c*256+255,i)
}
function rect(x,y,w,h,c,a=1){for(let i=0;i<w;i++)for(let j=0;j<h;j++)dot(x+i,y+j,c,a)}
function line(x,y,b,d,c,a=1){let n=max(1,round(max(abs(b-x),abs(d-y))));for(let i=0;i<=n;i++)dot(x+(b-x)*i/n,y+(d-y)*i/n,c,a)}
function cloud(x,y,w,h,c,a=.5){for(let j=-h;j<=h;j++)for(let i=-w;i<=w;i++){let s=1-i*i/(w*w)-j*j/(h*h);if(s>0)dot(x+i,y+j,c,a*s*s)}}
function disk(x,y,r,c,a=1){for(let i=-r;i<=r;i++){let h=floor(Math.sqrt(r*r-i*i));line(x-h,y+i,x+h,y+i,c,a)}}
function arc(x,y,w,h,c,rot=0,b=0,e=PI*2,a=1){
 let n=round(9*w);
 for(let i=0;i<=n;i++){let q=b+(e-b)*i/n,u=cos(q)*w,v=sin(q)*h;dot(x+cos(rot)*u-sin(rot)*v,y+sin(rot)*u+cos(rot)*v,c,a)}
}
function grad(list){
 for(let j=0;j+1<list.length;j++){
 let [y1,c]=list[j],[y2,d]=list[j+1];
 for(let y=y1;y<y2;y++)rect(0,y,W,1,mix(c,d,round((y-y1)/(y2-y1)*24)/24))
 }
}
function stars(n,c){
 for(let i=0;i<n;i++){
 let x=pick(W),y=pick(217)
 dot(x,y,c,.3+.6*rnd())
 if(i%22===0){line(x-2,y,x+2,y,c,.75);line(x,y-3,x,y+3,c,.75);cloud(x,y,8,9,c,.21)}
 }
}
const uint=i=>{let b=Buffer.alloc(4);b.writeUInt32BE(i);return b}
const chunk=(s,d)=>{let b=Buffer.concat([Buffer.from(s),d]);return Buffer.concat([uint(d.length),b,uint(crc32(b))])}
function finish(name){
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
 let v=max(0,(80-y)/90,(y-183)/172,abs(x-320)/495-.42)
 dot(x,y,0x0a0717,v)
 }
 writeFileSync(new URL('../ashen_vow/art/bosses/'+name+'.png',import.meta.url),Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([uint(W),uint(H),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(im)),chunk('IEND',Buffer.alloc(0))]))
}
function links(x,y,length,c,b){
 for(let i=0;i<length;i+=10){
 rect(x-3,y+i,7,9,c);rect(x-2,y+i+1,5,7,b);rect(x-1,y+i+2,3,5,c);rect(x-1,y+i+5,3,7,c);line(x,y+i+6,x,y+i+10,b)
 }
}
function rampart(y,c,lit){
 for(let x=-15;x<W;x+=17+pick(8)){
 let h=16+pick(40),w=14+pick(8)
 rect(x,y-h,w,h+105,c)
 rect(x+2,y-h-3,w-4,3,c)
 if(pick(3)==0)for(let j=0;j<24;j++)line(x+w/2-6+j/4,y-h-3-j,x+w/2+6-j/4,y-h-3-j,c)
 for(let i=0;i<8;i++) if(pick(3)==0)rect(x+3+5*(i%3),y-h+6+10*floor(i/3),2,4,lit,.67)
 }
 rect(0,y+3,W,100,c)
}
function tower(x,y,w,hue,ink){
 rect(x-w,y,2*w,290-y,ink)
 for(let i=0;i<29;i++){let m=1+floor(w*(i/29)**1.9);line(x-m,y-28+i,x+m,y-28+i,ink)}
 for(let i=0;i<5;i++){rect(x-w-3,y+i*19,2*w+6,4,ink);line(x-w-3,y+i*19,x+w+3,y+i*19,hue,.43)}
 line(x-w+1,y,x-w+1,279,hue,.28)
 for(let i=-1;i<2;i++)rect(x+i*4,y+6,2,8,hue,.39)
}
// Volcanic iron foundry. Recessed arches built from individual voussoirs.
grad([[0,0x120d22],[96,0x501934],[171,0xc24c34],[206,0xff9744],[288,0x2e1220]])
cloud(320,163,230,113,0xff8929,.33)
for(let i=0;i<375;i++)rect(pick(W),55+pick(126),5+pick(62),1+pick(4),0x51203a,rnd()*.28)
for(let x=0;x<W;x++){
 let y=155+round(18*sin(x*.031)+9*sin(x*.068)+6*cos(x*.143)+pick(3));
 if(abs(x-320)<99)y=min(y,108+round(abs(x-320)*.73)+pick(4));
 rect(x,y,1,160,0x813039)
 if(abs(x-320)<36)rect(x,y,1,2+pick(10),0xff7e2c,.91)
}
for(let s of [-1,1])for(let i=0;i<12;i++)line(320+s*pick(9),107+pick(5),320+s*(41+pick(22)),161+pick(10),0xe95526,.29)
cloud(320,107,78,59,0xffad44,.58)
rampart(222,0x582437,0xff993e)
for(let x of [68,167,262,391,463,562]){
 tower(x,119+pick(46),14,0xd15835,0x341d2b)
 for(let i of [-4,0,4])rect(x+i,178,2,76,0xfa7429,.37)
 cloud(x,205,27,43,0xe44929,.42)
}
for(let x=0;x<W;x+=3)rect(x,244+pick(12),3,55,0xe25422,.83)
for(let i=0;i<525;i++)rect(pick(W),250+pick(39),pick(20),1,0xffac41,.57)
for(let x of [23,209,431,617]){
 rect(x-18,0,37,288,0x1e1324)
 for(let j=0;j<286;j+=12){
 rect(x-15,j,30,11,pick(3)?0x331e2b:0x29172a)
 rect(x-11,j,23,1,0x552738)
 rect(x+13,j,2,10,0x723238)
 }
 for(let i of [-1,1]){rect(x+i*9,70,2,198,0x7d3035);rect(x+i*8,80,1,179,0xc74d2d)}
 for(let y of [58,147,226,256]){
 for(let j=0;j<8;j++)rect(x-23+j,y+j,47-2*j,1,j==1?0x8c4337:0x291829)
 rect(x-20,y+8,41,5,0x1b1121)
 }
 links(x,15,97,0x160f21,0x603038)
}
for(let s of [-1,1]){
 let a=s<0?126:514
 for(let r=73;r<116;r++)arc(a,155,r,r+44,r%11==0?0x160f1d:0x291625,0,PI,PI*2)
 for(let r of [73,77,94,107])arc(a,155,r,r+44,0x894234,0,PI,PI*2)
 for(let x of [a-34,a+31])links(x,0,85+pick(50),0x1b1120,0x713234)
}
for(let i=0;i<410;i++)dot(pick(W),pick(255),0xffb45f,.58)
finish('foundry')
// Celestial observatory. Layered brass orbits, star fields, domed turrets.
grad([[0,0x060e24],[104,0x1c2952],[166,0x266284],[230,0x5c91a0],[288,0x191d3b]])
for(let i=0;i<500;i++){
 let x=pick(W),y=round(186-.22*x+22*sin(.02*x))+pick(57)-28
 cloud(x,y,pick(33)+12,4+pick(14),pick(2)?0x4785c2:0x9563b6,.068)
}
stars(765,0xb6eae7)
cloud(319,138,132,112,0x83c7ed,.33)
disk(320,134,55,0x76adca)
disk(321,133,53,0x6192b2)
for(let i=0;i<151;i++){let x=pick(85)-42,y=pick(85)-42,r=2+pick(9);if(hypot(x,y)<53-r)disk(321+x,133+y,r,0x304b85,.11)}
disk(333,126,49,0x1f3560,.87)
for(let k of [93,96,131])arc(320,134,k,24+floor(k/8),0xb1dbde,-.34,0,2*PI,.6)
for(let k of [67,83,85])arc(320,134,k,k,0xb8986d,0,0,2*PI,.8)
for(let i=0;i<60;i++){
 let u=i*PI/30,a=72,b=i%5===0?86:77;
 line(320+cos(u)*a,134+sin(u)*a,320+cos(u)*b,134+sin(u)*b,0xe4b388,.7)
}
for(let i=0;i<19;i++){
 let q=i*PI*2/19
 if(i%3===0){disk(320+cos(q)*90,134+sin(q)*90,4,0xd2aa78);disk(320+cos(q)*90,134+sin(q)*90,3,0x162741)}
}
rampart(249,0x244063,0x77c4d1)
for(let x of [49,123,212,428,517,591]){
 let y=x===212||x===428?153:121
 tower(x,y,18,0xffcf9e,0x152344)
 for(let r=1;r<=18;r++)arc(x,y,r,r+6,0x20365a,0,PI,PI*2)
 for(let r of [7,15,19])arc(x,y,r,25,0x938470,0,PI,PI*2)
 line(x,y-52,x,y-24,0xabb3b3)
 disk(x,y-42,3,0xc79c6d)
 for(let s of [-1,1]){rect(x+12*s,y+4,2,70,0x284968);rect(x+11*s,y+6,1,58,0x756564)}
}
for(let x of [20,175,465,620]){
 rect(x-10,0,20,H,0x101428)
 for(let j of [-8,-6,0,7])rect(x+j,0,2,H,j==7?0x755662:0x293452)
 for(let y of [79,172,233]){
 rect(x-17,y,35,9,0x15162b);rect(x-18,y,37,1,0x916950)
 rect(x-14,y+6,29,1,0x865d53)
 disk(x,y+4,5,0x765357);disk(x,y+4,3,0x64aabc)
 }
}
for(let x of [98,542])for(let r=70;r<=91;r++){
 arc(x,139,r,r+15,r%7===0?0x80655a:0x14192f,0,PI,PI*2)
}
for(let x of [69,263,377,571]){
 let h=48+pick(54);line(x,0,x,h,0xb39675,.7)
 for(let j=-9;j<=9;j++){let r=3-round(abs(j)/3);line(x-r,h+j,x+r,h+j,0xc99e75)}
 disk(x,h,2,0x7ae6f2)
}
for(let i=0;i<210;i++){let x=pick(W),y=222+pick(66);cloud(x,y,39+pick(36),3+pick(10),0x3a6695,.11)}
finish('zenith')
// Ossuary. Cold green sinkhole, eroded fossil ribs, vertical mineral curtains.
grad([[0,0x081216],[87,0x1b4143],[167,0x42756b],[236,0x274442],[288,0x111927]])
cloud(327,125,191,127,0xb9c685,.52)
for(let i=0;i<130;i++){
 let x=pick(W),y=66+pick(111)
 line(x,y,x+pick(32),y+pick(88),0x96f2ae,.12)
}
for(let layer=0;layer<3;layer++)for(let j=0;j<41;j++){
 let x=pick(W),n=5+pick(19),h=12+pick(75)+round(abs(x-320)*.17)-layer*6;
 let c=[0x325a54,0x193b3e,0x12272d][layer]
 for(let y=0;y<h;y++){
 let r=round(n*(1-y/h)**1.9)+pick(2)
 line(x-r,y,x+r,y,c)
 }
 for(let y=0;y<h*.75;y++){
 let r=round(n*(1-y/(h*.75))**1.5)
 line(x-r,260-y,x+r,260-y,c)
 }
}
for(let i=0;i<30;i++){let x=pick(W);rect(x,0,2,130+pick(64),0x61b79c,.1)}
for(let side of [-1,1])for(let i=0;i<4;i++){
 let x=320+side*(45+i*72),y=249+pick(14),w=46+pick(28),h=82+pick(75)
 for(let j=0;j<h;j++){
 let t=j/h,mid=x+side*round(w*sin(t*PI*.91)),r=round(1+(17-i)*(1-t)**.75)
 line(mid-r,y-j,mid+r,y-j,0x15262e)
 line(mid-r*.59,y-j,mid+r*.54,y-j,0x284043)
 line(mid-r*side,y-j,mid-r*.72*side,y-j,0x48635b)
 dot(mid-r*side,y-j,0x77917b,.78)
 if(j%19===0)line(mid-r,y-j,mid+r*.15,y-j,0x0d2531)
 }
}
for(let i=0;i<670;i++){
 let x=pick(W),y=83+pick(170);dot(x,y,0xa3df84,rnd()*.7)
}
rect(0,240,W,49,0x0b2932)
for(let i=0;i<1050;i++){
 let x=pick(W),y=240+pick(48)
 rect(x,y,2+pick(24),1,pick(2)?0x388378:0x234f53,.49)
}
for(let i=0;i<49;i++){
 let x=pick(W),h=14+pick(108)
 for(let y=0;y<h;y++){
 let u=x+sin(y*.08)*3
 dot(u,y,0x102428)
 if(pick(8)==0)line(u,y,u+pick(11)-5,y+5,0x17362e)
 }
 if(i%3===0){disk(x,h,3,0x78be82);cloud(x,h,22,24,0x78bf85,.35)}
}
for(let s of [-1,1])for(let i=0;i<6;i++){
 let x=s===1?i*17:639-i*17
 for(let y=0;y<130-i*12;y++)line(x-12,y,x+11,y,0x081820,.25)
}
for(let i=0;i<66;i++)cloud(pick(W),230+pick(55),20+pick(65),8+pick(24),0x84b788,.15)
finish('ossuary')
