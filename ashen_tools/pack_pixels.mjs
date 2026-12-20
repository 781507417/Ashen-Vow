// Inventory UI source. Run "node pack_pixels.mjs" in Node 26.
// Pixel geometry is drawn at one logical pixel per 2x2 display pixels.
// Regenerates the packed RGBA atlas and region table; no images are read.
import {crc32,deflateSync} from "node:zlib";
import {mkdirSync,writeFileSync} from "node:fs";
import {fileURLToPath} from "node:url";
const root=fileURLToPath(new URL("../ashen_vow/",import.meta.url));
mkdirSync(root+"art/ui/pack",{recursive:true});
const {abs,min,max,round,floor,ceil,hypot,sin,cos,PI}=Math;
const atlasWidth=1024, art=Buffer.alloc(atlasWidth*2048*4), meta={};
let offX=0,offY=0,right=0,bottom=0,w,h;
function tile(id,W,H) {
  w=W;h=H;
  if(right+W>atlasWidth){offY=bottom;right=0;}
  offX=right;right=offX+W+2;bottom=max(bottom,offY+H+2);
  if(bottom>2048)throw Error("atlas overflowing");
  meta[id]=[offX,offY,W,H];
}
function px(x,y,c,a=255) {
  x=round(x);y=round(y);
  if(x<0||x>=w||y<0||y>=h)return;
  const k=((offY+y)*atlasWidth+offX+x)*4;
  art[k]=(c>>16)&255;art[k+1]=(c>>8)&255;art[k+2]=c&255;art[k+3]=a;
}
function line(x,y,u,v,c,a=255) {
  const n=max(1,ceil(max(abs(x-u),abs(y-v))));
  for(let i=0;i<=n;i++)px(x+(u-x)*i/n,y+(v-y)*i/n,c,a);
}
function block(x,y,W,H,c,a=255){
  for(let i=0;i<H;i++)for(let j=0;j<W;j++)px(x+j,y+i,c,a)
}
function stroke(points,c,a=255) {
  let p=points[0];
  for(let q of points.slice(1)){line(...p,...q,c,a);p=q;}
}
function ring(x,y,r,c,a=255,phase=0,amt=2*PI){
  let n=ceil(r*amt*1.66);
  for(let j=0;j<=n;j++){
    let t=phase+amt*j/n;
    px(x+r*cos(t),y+r*sin(t),c,a);
  }
}
function lozenge(x,y,r,c,a=255){
  for(let j=-r;j<=r;j++)block(x+j,y-(r-abs(j)),1,1+2*(r-abs(j)),c,a)
}
function blend(c,d,u) {
  u=min(1,max(0,u));
  let res=0;
  for(let bit of [0,8,16])res|=(round(((c>>bit)&255)*(1-u)+((d>>bit)&255)*u))<<bit;
  return res;
}
let state=755101;
function rand(){state=(1664525*state+1013904223)>>>0;return state/4294967296;}
function shade(top,base,u,x,y,n=12){
  return blend(top,base,floor(n*u+((x+y)%2 ? 0.78:0.22))/n)
}
function box(k,r,c,a=255) {
  let x=k,y=k,u=w-k-1,v=h-k-1;
  stroke([[x+r,y],[u-r,y],[u,y+r],[u,v-r],[u-r,v],[x+r,v],[x,v-r],[x,y+r],[x+r,y]],c,a);
}
function fill(k,r,c,d=c){
  for(let y=k;y<h-k;y++){
    let margin=k+max(0,r+k-min(y,h-1-y));
    for(let x=margin;x<w-margin;x++)px(x,y,shade(c,d,y/h,x,y));
  }
}
const black=0x090712, ink=0x191323,dim=0x251e37, steel=0x4b3f62,shadow=0x532d36,bronze=0x955639,
  copper=0xc47b49,gold=0xf1b864,light=0xffe593,ivory=0xffffd2,ruby=0xe84675,lilac=0xbc9beb;
function cutStone(x,y,c=0xff397a,r=3) {
  lozenge(x,y,r+1,black);lozenge(x,y,r,gold);
  lozenge(x,y,r-1,shadow);lozenge(x,y-1,r-2,c);
  px(x,y+1,blend(c,shadow,.46));px(x-1,y-1,light);px(x,y-2,ivory);
}
function star(x,y,r,c=ivory,a=255){
  line(x-r+1,y,x+r-1,y,c,a);line(x,y-r,x,y+r,c,a);
  px(x,y,ivory,a);
}
function stamp(x,y,shape,palette,sx=1,sy=1) {
  shape.forEach((line,j)=>[...line].forEach((p,i)=>{if(palette[p]!==undefined)px(x+i*sx,y+j*sy,palette[p])}))
}
const metal={a:black,b:shadow,c:bronze,d:copper,e:gold,f:light,g:ivory,r:ruby,v:0x74213e,p:lilac};
const trim=[
"....e.....c...........",
"...efe...ceddbb.......",
"..eecefeeedc..db...c..",
".efdaabdeba..abc..dddb",
"edb..cea..ceecceb..bb.",
".ea.cd.b..e..a....b...",
".ebea...cda...dadcc...",
".ddb...ac....bece.....",
"cc..dadb.....deb......",
".da..b.......cb.......",
".ea..c.....cc.........",
".ddb.ecebcd...........",
"..cb..dbba............",
"..db..................",
".eb...................",
"cb...................."];
function corners(clr=metal){
  for(let sy of [-1,1])for(let sx of [-1,1]){
    const x=sx==1?1:w-2,y=sy==1?1:h-2;
    stamp(x,y,trim,clr,sx,sy);
  }
}
function panel(id,width,height,header=true) {
  tile(id,width,height); fill(0,5,black); fill(3,3,0x211a32,0x100d1e);
  for(let i=0;i<120;i++)px(3+rand()*(w-7),4+rand()*(h-8),rand()>.5?0x21192c:0x251c31);
  box(1,4,0x71454a); box(2,4,0xc78b56);box(3,3,0x482836);box(4,3,0x0f0c1b);
  line(12,2,w-13,2,light);line(14,4,w-15,4,0x875450);
  if(header){
    for(let y=5;y<=23;y++)for(let x=5;x<w-5;x++){
      let l=1-abs(x-w*.5)/(w*.5);
      px(x,y,shade(0x191427,0x503042,(1-(y-12)**2/180)*l,x,y));
    }
    for(let i=0;i<2;i++){
      let a=i?3:w-4,b=i?1:-1;
      line(a,24,a+b*(w/2-5),24,0x583241);
      for(let k=0;k<3;k++){
        let xx=w/2+b*(29+4*k);
        lozenge(xx,14,2-k%2,[gold,bronze,0x744044][k]);
      }
      line(w/2+b*41,14,a+15*b,14,0x7f4c44);
    }
    let mid=round(w/2);
    for(let j=-7;j<=7;j++)px(mid+j,24+max(0,4-abs(j)),copper);
    cutStone(mid,24,ruby,3);
  }
  corners();
}
function rose(cx,cy,R,cloth,deep,edge){
  for(let y=-R;y<=R;y++)for(let x=-R;x<=R;x++){
    let rad=hypot(x,y),th=Math.atan2(y,x);
    if(rad>R-2)continue;
    let v=rad/R;
    let wave=cos(th*12)*.7+cos(th*6)*.2+cos(th*24)*.1;
    px(cx+x,cy+y,shade(deep,cloth,.25+.61*(1-v)+.15*wave+.10*rand(),x+R,y+R));
  }
  for(let j=0;j<12;j++){
    let angle=j*PI/6,d=R*.705;
    let x=cx+cos(angle)*d,y=cy+sin(angle)*d;
    ring(x,y,round(R*.182),edge);
    let p=[[cx,cy],[cx+cos(angle-.26)*R*.38,cy+sin(angle-.26)*R*.38],[x,y],
           [cx+cos(angle+.26)*R*.38,cy+sin(angle+.26)*R*.38],[cx,cy]];
    stroke(p,edge);
    let a=angle+PI/12;
    line(cx+cos(a)*R*.38,cy+sin(a)*R*.38,cx+cos(a)*R*.9,cy+sin(a)*R*.9,edge);
    if(R>=30)lozenge(x,y,1,cloth);
  }
  ring(cx,cy,R*.38,edge);ring(cx,cy,R*.44,edge);ring(cx,cy,R*.9,edge);
  ring(cx,cy,R,edge); ring(cx,cy,R-1,deep);
}
tile("field",640,360);
for(let y=0;y<h;y++)for(let x=0;x<w;x++){
  let t=abs(y-h/2)/h*2;
  px(x,y,shade(0x0a0814,0x22152b,t*(.8+.2*sin(x/55))+.1*rand(),x,y,14));
}
for(let i=0;i<17;i++){
  let x=i*40;
  for(let j=0;j<4;j++)stroke([[x-23,176],[x-23,65],[x-17-j,45],[x,18-j],[x+17+j,45],[x+23,65],[x+23,176]],j==1?0x36213a:0x171124);
}
for(let i=0;i<600;i++)px(rand()*640,rand()*360,rand()>.7?0x65354d:0x412440);
for(let y of [6,354]){
  line(0,y,639,y,0x764450);line(0,y-2,639,y-2,0x452639);
  for(let x=0;x<645;x+=32){lozenge(x,y,2,bronze);px(x,y,light);}
}
panel("stats",132,274); panel("worn",110,274);panel("vault",200,274);panel("info",164,274);
panel("stock",314,262,false);panel("offer",264,262,false);
tile("window",149,69);
for(let i=0;i<5;i++){
  let x=10+32*i;
  stroke([[x-13,62],[x-13,24],[x-9,13],[x,3],[x+9,13],[x+13,24],[x+13,62]],0x46304a);
  stroke([[x-11,62],[x-11,24],[x-7,14],[x,7],[x+7,14],[x+11,24],[x+11,62]],0x322441);
  line(x,14,x,59,0x392a42);
}
rose(74,33,32,0x634164,0x2e2346,0x261935);
for(let i=0;i<70;i++)px(5+rand()*138,7+rand()*52,rand()>.5?0x805769:0x473556);
for(let i=0;i<9;i++)star(12+rand()*125,7+rand()*48,2,0xffd396,128);
for(let x of [4,145]) {
  for(let d=-1;d<=1;d++)line(x+d,6,x+d,56,d==0?0x80525b:0x482b41);
  for(let y of [3,9,56,60])lozenge(x,y,2,y==3?gold:0x7e4f51);
}
for(let y of [62,64])line(0,y,148,y,0x64404a);
for(let x of [18,130])lozenge(x,63,2,copper);
function slot(id,W,H,selected,grade){
  tile(id,W,H);
  let c=[0x8d87a0,0x5ac7ac,0xae71e6,0xe79d48][grade];
  fill(0,2,0x0c0a18);
  fill(2,1,selected?0x442039:blend(0x15101f,c,.12),selected?0x623044:0x100e1d);
  for(let x=1;x<w-1;x++)for(let y=1;y<h-1;y++){
    let u=min(1,hypot((x-w*.44)/w,(y-h*.43)/h)*2);
    let v=0.11*u+.15*sin(PI*y/h)+.08*(1-u);
    let col=shade(selected?0x642941:0x100d1a,selected?0xc46442:c,v,x,y);
    if(x%4===0&&y%4===0)col=blend(col,black,.06);
    px(x,y,col);
  }
  box(1,1,selected?light:blend(c,black,.5));
  line(3,h-2,w-4,h-2,selected?copper:blend(c,black,.34));
  for(let sx of [1,-1]){
    for(let sy of [1,-1]){
      let x=sx==1?1:w-2,y=sy==1?1:h-2;
      let bright=selected?ivory:blend(c,ivory,.25);
      line(x+sx,y,x+sx*6,y,selected?gold:c);
      line(x,y+sy,x,y+sy*6,selected?gold:c);
      px(x+sx,y+sy,bright);
      px(x+sx*2,y,bright);px(x,y+sy*2,bright);
      if(selected){
        px(x+sx*3,y+sy*3,gold);
        px(x+sx*4,y+sy*2,bronze);
        px(x+sx*2,y+sy*4,bronze);
      }
    }
  }
  if(selected){
    for(let x of [1,w-2])lozenge(x,round(h*.5),1,ivory);
    for(let y of [1,h-2])lozenge(round(w*.5),y,1,ivory);
  }
}
for(let [tag,W,H] of [["bag",29,33],["wear",100,33],["service",43,42],["recipe",63,60],["list",289,51]]){
  for(let i=0;i<=4;i++)slot(tag+i,W,H,i==4,min(3,i));
  tile(tag+"5",W,H);
  fill(0,2,0x0f0c19);
  box(0,2,0x35223a);box(1,1,0x1e1629);
  for(let sy of [-1,1])for(let sx of [-1,1])px(sx==1?2:w-3,sy==1?2:h-3,0x684054);
  lozenge(round(w*.5),round(h*.5),2,0x271b2b);
  px(round(w*.5),round(h*.5),0x181424);
}
function button(id,width,height,mode){
  tile(id,width,height);
  let lit=mode>0;
  let base=mode==2?0x82324b:mode==1?0x4d2d3d:0x33243b;
  let rim=mode==2?gold:mode==1?copper:0x70505c;
  fill(0,3,black);
  fill(1,3,base,blend(base,black,.5));
  box(1,2,rim);box(2,2,lit?0x773839:0x432737);
  line(4,1,w-5,1,lit?light:0xad7371);line(4,3,w-5,3,lit?0xb65351:0x583444);
  line(4,h-3,w-5,h-3,lit?bronze:0x251a2e);
  for(let j=3;j<w-3;j++)px(j,floor(h/2),blend(base,black,.13));
  if(lit){
    for(let x of [3,w-4]){
      let y=round(h/2);
      lozenge(x,y,2,shadow);lozenge(x,y,1,gold);px(x,y,ivory);
      if(width>=60){
        let d=x==3?1:-1;
        for(let sy of [-1,1])stroke([[x+2*d,y],[x+4*d,y+2*sy],[x+4*d,y+4*sy],[x+7*d,y+7*sy]],copper);
      }
    }
  }
}
for(let [id,W,H] of [["filter",36,21],["page",31,20],["back",66,24],["equip",136,22],["tab",66,25],["tabSmall",56,24],["spage",40,19],["action",192,28]])
  for(let i=0;i<=2;i++)button(id+i,W,H,i);
tile("crest",108,26);
for(let dir of [-1,1]){
  const x=54;
  line(x+dir*13,14,x+dir*50,14,bronze);
  line(x+dir*21,16,x+dir*45,16,shadow);
  for(let k=0;k<4;k++){
    let z=dir*(13+k*6),y=10-k;
    stroke([[x+z,y+6],[x+z+dir*3,y+2],[x+z+dir*6,y+1],[x+z+dir*10,y-3]],copper);
    stroke([[x+z,y+7],[x+z+dir*3,y+3],[x+z+dir*7,y+2]],shadow);
    line(x+z+dir*2,y+3,x+z+dir*4,y+2,gold);
  }
  for(let k=0;k<3;k++)lozenge(x+dir*(43+k*5),14,2-k,bronze);
  px(x+dir*43,14,ivory);
}
for(let r=9;r>0;r--)ring(54,13,r,r==9?copper:r==8?shadow:r==7?gold:ink);
for(let r=5;r>=0;r--)ring(54,13,r,r==5?ivory:gold);
for(let r=5;r>=0;r--)ring(57,11,r,ink);
star(57,11,2);
for(let y of [3,23])cutStone(54,y,ruby,2);
tile("divider",145,7);
for(let s of [1,-1]){
  line(72+s*6,3,72+s*70,3,0x6f3e4b);
  line(72+s*13,4,72+s*55,4,0x492a3b);
  for(let j of [13,58,68])lozenge(72+s*j,3,1,copper);
}
cutStone(72,3,ruby,3);
tile("coin",14,14);
for(let r=6;r>=0;r--)ring(6,6,r,[0xca6d2e,0xc8702a,0xe58e30,0xffca45,0x995031,0xf4aa3d,0x652f2c][r]);
ring(6,6,5,0xffe264,255,2.5,2.7);
lozenge(6,6,2,0xffeb7f);px(6,6,0xb94d18);star(3,3,2);
tile("mark",9,9);lozenge(4,4,4,black);lozenge(4,4,3,0x0da782);lozenge(4,3,2,0x56f9bf);px(3,3,ivory);
tile("tick",7,7);lozenge(3,3,3,shadow);lozenge(3,3,2,gold);px(3,2,ivory);px(3,4,bronze);
const icons={
 hp:[".XX.XX.","XXXXXXX","XXXXXXX",".XXXXX.","..XXX..","...X..."],
 stamina:["...XXXX","..XXXX.",".XXXX..","XXXXXX.","..XXX..","..XX...",".X....."],
 mana:["...X...","..XXX..","..XXX..",".XX.XX.","XX..XXX","XXXXXXX",".XXXXX."],
 attack:[".....XX","....XXX","...XXX.","X.XXX..",".XXX...","..XXX..","XX..X.."],
 armor:["XXXXXXX","X.XX..X","X.XX..X","X.XX..X",".XXXX..","..XXX..","...X..."],
 physical:["...X...",".X.X.X.","..XXX..","XXX.XXX","..XXX..",".X.X.X.","...X..."],
 magic:["...X...","..XXX..","X.X.X.X",".XX.XX.",".XXXXX.","..XXX..","...X..."],
 power:["X....XX",".X..XX.","...XX..","..XXX..","X.XXX.X","..XXX..",".X...X."],
 damage:["...XX..","..XX...",".XX..XX","XX..XX.","...XX..","..XX...","..X...."],
 haste:["XX.XX..",".XX.XX.","..XX.XX","..XX.XX",".XX.XX.","XX.XX.."],
 leech:["...X...","..XX...",".XXXX..","XXXXXX.","XX.XXX.","XXXXXX.",".XXXX.."],
 reflect:["...X...","X..XX..","XX..XX.","XXXXXXX","XX..XX.","X..XX..","...X..."],
 evade:["..XXX..",".X...X.","X..X..X",".X.X.X.","..XXX..","...X..."],
 recovery:["..XXX..","..XXX..","XXXXXXX","XXXXXXX","XXXXXXX","..XXX..","..XXX.."],
 move:["..XXXXX",".XXXX..","XXX....","..XXXX.","..XX...","..X...."],
 jump:["...X...","..XXX..",".XX.XX.","XX...XX","..XXX..","...X...","...X..."],
 regen:["...X...","..XXX..",".XX.XX.","XX...XX","X.....X",".X...X.","..XXX.."],
 cdr:["XXXXXXX",".XXXXX.","..XXX..","...X...","..XXX..",".X...X.","XXXXXXX"]
};
for(const [name,shape] of Object.entries(icons)){
  tile(name,9,9);
  let tone=name=="hp"||name=="leech"?0xe85a6f:name=="stamina"||name=="recovery"||name=="regen"?0x69cfaf:name=="mana"||name=="armor"?0x78a3e8:name=="magic"?lilac:gold;
  for(let j=0;j<shape.length;j++)for(let i=0;i<7;i++){
    if(shape[j][i]!="X")continue;
    px(i+1,j+2,black);
    px(i+1,j+1,j+i<4?blend(tone,ivory,.65):blend(tone,shadow,j*.09));
  }
}
const num=n=>{let b=Buffer.alloc(4);b.writeUInt32BE(n);return b};
function chunk(t,d){let p=Buffer.concat([Buffer.from(t),d]);return Buffer.concat([num(d.length),p,num(crc32(p))])}
let data=Buffer.alloc((atlasWidth*4+1)*bottom);
for(let y=0;y<bottom;y++)art.copy(data,y*(atlasWidth*4+1)+1,y*atlasWidth*4,(y+1)*atlasWidth*4);
const png=Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),chunk('IHDR',Buffer.concat([num(atlasWidth),num(bottom),Buffer.from([8,6,0,0,0])])),chunk('IDAT',deflateSync(data)),chunk("IEND",Buffer.alloc(0))]);
writeFileSync(root+"art/ui/pack/reliquary.png",png);
let code='# Generated by ashen_tools/pack_pixels.mjs at 2x display scale.\nextends RefCounted\nconst ATLAS=preload("res://art/ui/pack/reliquary.png")\nconst REGION={\n';
for(let [id,r] of Object.entries(meta))code+='\t"'+id+'":Rect2('+r.join(',')+'),\n';
code+='}\n\nstatic func paint(canvas,id,x,y,color=Color.WHITE):\n\tvar rect: Rect2=REGION[id]\n\tcanvas.draw_texture_rect_region(ATLAS,Rect2(Vector2(roundf(x),roundf(y)),rect.size*2),rect,color)\n';
writeFileSync(root+"game/reliquary.gd",code);
console.log("Built",Object.keys(meta).length,"regions in",atlasWidth,bottom);

