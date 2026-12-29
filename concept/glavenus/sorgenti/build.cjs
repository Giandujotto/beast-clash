const {PNG}=require('pngjs'),sharp=require('sharp'),fs=require('fs'),assert=require('node:assert')
const {min,max,round,abs,floor,sin,cos}=Math,cl=x=>max(0,min(1,x)),dir='../Godot/bc_beta/inferno_blade/'
const {f,c,enemy,anchors}=require('./timings.json')
const seq={
 idle:[24,24,0,0,0,1,1,1,1,0,0,0,24,24,24,24],
 walk:[3,3,4,4,5,5,5,0,0,3],run:[3,3,6,6,5,5,4,4,0,3],
 jump:[9,3,6,7,7,7],fall:[7,7,8,8,8],land:[8,9,9,0,0],dodge:[0,9,3,6,6,5,9,9,0],
 charge:[0,9,9,12,12,12,12,12,12,12],hit:[0,10,10,1,24,0],ko:[10,10,2,1,9,11,11,11,11,11],
 win:[0,24,1,2,2,2,2,10,10,2,2,1,1,24,0,0],rage:[0,9,24,2,2,2,2,10,10,2,2,2,1,24,0],
 normal_neutral:[[0,9,21],[21,22],[22,9,0]],
 normal_forward:[[0,9,12,13,15],[15,16,16,17],[17,18,13,9,0]],
 normal_up:[[0,9,13,18],[17,16,15],[15,13,12,0]],
 normal_down:[[0,9,9,23],[18,18,17],[17,18,23,9,0]],
 normal_backward:[[0,9,12,12],[12,0,3,-17],[-17,3,1,0]],
 special_neutral:[[0,9,13,13,14,14,23,23],[23],[14,13,2,1,24,0]],
 special_forward:[[0,9,13,14,23,13,15],[15,16,16,17],[17,17,18,13,12,9,0]],
 special_up:[[0,9,9,13,18],[17,16,19,19],[19,19,15,13,7,7,8]],
 special_down:[[0,9,12,13,15,15,15],[15,16,17,17,17],[17,17,17,17,18,13,9,0]],
 special_backward:[[0,13,14,23,9,-17],[-17,-16,12,12],[12,13,14,13,9,0]],
 chain_2:[[22,9,13],[23,14],[14,13,9]],
 chain_3:[[9,13,15],[16,16,17],[17,18,13,9,0]],
 air_down:[[7,13,19],[19,20,20],[20,20,8,9]]
}
const areas=[
[278,226,217,183,22,116,188,144,435,160],[267,226,210,157,24,74,191,120,416,121],[271,226,220,174,21,89,193,129,433,61],
[273,216,218,162,20,99,191,133,440,134],[270,219,218,157,17,82,179,128,430,119],[279,216,196,151,15,88,181,125,446,134],
[262,205,186,148,16,102,191,110,440,140],[276,192,218,173,23,121,199,119,427,61],[271,211,216,120,26,109,170,71,392,161],
[248,218,203,188,39,73,170,140,397,173],[252,217,210,167,25,90,183,128,379,60],[267,218,215,190,20,183,182,196,433,187],
[256,244,218,175,82,10,187,144,414,195],[245,245,0,0,316,189,129,150,324,113],[250,243,0,0,394,142,146,153,335,126],
[236,235,0,0,457,8,311,130,96,175],[224,232,0,0,498,110,321,135,62,171],[232,235,0,0,479,228,355,124,70,181],
[241,225,0,0,143,197,362,157,111,161],[233,220,0,0,449,7,285,123,97,103],[235,190,0,0,406,248,327,105,125,86],
[276,214,199,168,18,114,193,130,445,110],[270,213,215,174,14,119,196,128,421,152],[261,224,0,0,383,145,145,148,355,134],
[1085,743,829,513,13,238,748,321,1796,435]]
const bounds={
13:[[83,127,204],[139,83,225],[155,95,228],[164,164,231],[196,180,232],[230,194,228],[265,196,220],[300,194,208],[326,186,191]],
14:[[103,120,199],[144,72,206],[165,96,214],[170,153,222],[205,179,234],[285,185,225],[316,181,214],[352,172,196],[402,134,144]],
18:[[138,193,201],[176,208,227],[235,209,249],[266,204,256],[301,191,254],[320,182,251],[325,142,250],[340,95,248],[417,118,215]],
23:[[97,110,183],[127,78,192],[155,67,207],[161,140,210],[188,158,218],[230,168,225],[274,170,224],[328,163,210],[356,156,192],[389,139,147]]
}
function mask(j,x,y){
 if(bounds[j]){
 let a=bounds[j]
 for(let i=1;i<a.length;i++){
 let [l,t,b]=a[i-1],[r,v,w]=a[i],f=(x-l)/(r-l)
 if(f<0||f>1)continue
 return Math.min((y-t-(v-t)*f+3)*7,(b+(w-b)*f-y+3)*7,j===18?(380-x)*.85:(x-124)*.92)
 }
 return 0
 }
 if([15,16,17,19,20].includes(j))return x-[0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,304,298,327,0,280,287][j]
 return Math.min(areas[j][2]-x,(areas[j][3]-y)*3)/(j===24?4:1)
}
const frames=[],meta=[],old=c,keys=new Set()
for(let [k,obj] of Object.entries(old)){
 let by=seq[k]
 for(let [n,[i,d]] of obj.frames.entries()){
 let ph=anchors[i].phase,j
 if(typeof by[0]==='number')j=by[n]
 else {let q=ph<0?0:ph<=1?1:2,ar=by[q],pos=cl(ph+1-q);j=ar[round(pos*(ar.length-1))]}
 let mirrored=j<0;j=abs(j);keys.add(j)
 let [ax,ay,_,__,tx,ty,rx,ry,hx,hy]=areas[j],s=j===24?.084:.332
 if([13,14,18,23].includes(j))s=.355
 let off=[21,22].includes(j)?5:0
 if(k==='normal_neutral'&&ph>=0&&ph<=1)off=8
 if(k==='special_down'&&j===17)off=-9
 if(k==='special_neutral'&&j===23)off=round(2*sin(n*1.7))
 let dy=(k==='rage'||k==='win')&&j===2?-round(1.7*sin(n*1.1)**2):0
 let facing=mirrored?-1:1,pt=(x,y)=>[round((x-ax)*s*facing+off),round((y-ay)*s+dy)]
 let [x,y]=pt(hx,hy)
 let m=anchors[i];m.edge=pt(tx,ty);m.root=pt(rx,ry);m.pose=mirrored?-j:j
 m.body_boxes=[[-20+off,21+off,0,26],[-23+off,24+off,10,j===11?29:48],[x-12,x+11,max(0,-y-10),max(10,-y+11)]]
 frames.push({i,j,d,ax,ay,s,off,dy,mirrored,k,ph})
 }
}
const read=name=>PNG.sync.read(fs.readFileSync(name+'.png')),save=(name,im)=>fs.writeFileSync(name+'.png',PNG.sync.write(im)),json=(name,v)=>fs.writeFileSync(dir+name+'.json',JSON.stringify(v,null,2))
const cache=new Map(),W=192,H=128
const imgs=['body','attacks','master'].map(read)
async function pose(j,sc,h){
 let key=[j,sc,h].join('-')
 if(cache.has(key))return cache.get(key)
 let src=imgs[floor(j/12)],w=j===24?src.width:512,hh=j===24?src.height:256
 let left=j===24?0:j%3*512,top=j===24?0:floor(j%12/3)*256
 let x=new PNG({width:w,height:hh});PNG.bitblt(src,x,left,top,w,hh,0,0)
 let resized=await sharp(x.data,{raw:{width:w,height:hh,channels:4}}).resize(round(w*sc),round(hh*sc),{fit:'fill'}).sharpen({sigma:.64,m1:1.02,m2:1.38}).raw().toBuffer({resolveWithObject:true})
 let {width,height}=resized.info,b=resized.data
 for(let y=0;y<height;y++)for(let u=0;u<width;u++){
 let p=(y*width+u)*4
 if(b[p+3]<102){b.fill(0,p,p+4);continue}
 const [r,g,d]=[b[p],b[p+1],b[p+2]],l=(r*.22+g*.42+d*.36)/255
 let z=cl(mask(j,u/sc,y/sc)/31)
 if(r>d*1.4)z*=.2
 let rgb=[r*1.16,g*1.11,d*1.12]
 if(h&&z>0){
 const a=h===1?[45+440*l,4+130*l*l,12+81*l]:[115+665*l,15+476*l,4+369*l**2]
 rgb=rgb.map((v,k)=>v*(1-z)+min(255,a[k])*z)
 }
 for(let k=0;k<3;k++)b[p+k]=max(0,min(255,round(rgb[k])))
 b[p+3]=255
 }
 let v={width,height,data:b};cache.set(key,v);return v
}
async function cell(fr,h,extra=1){
 const {j,ax,ay,s,off,dy,mirrored}=fr,sc=s*extra,src=await pose(j,sc,h),out=new PNG({width:W,height:H})
 for(let v=0;v<src.height;v++)for(let u=0;u<src.width;u++){
 let ix=(v*src.width+u)*4
 if(!src.data[ix+3])continue
 let x=96+off+(mirrored?-1:1)*(u-round(ax*sc)),y=104+dy+v-round(ay*sc)
 assert(x>0&&x<W-1&&y>0&&y<H-1,[fr.k,fr.i,j,x,y].join(' '))
 src.data.copy(out.data,(y*W+x)*4,ix,ix+4)
 }
 return out
}
function exportRes(name){
 let s='[gd_resource type="SpriteFrames" load_steps=419 format=3]\n\n[ext_resource type="Texture2D" path="res://bc_beta/inferno_blade/'+name+'.png" id="1_glav"]\n\n'
 for(let {i} of frames)s+='[sub_resource type="AtlasTexture" id="Pose_'+i+'"]\natlas = ExtResource("1_glav")\nregion = Rect2('+i%16*192+', '+floor(i/16)*128+', 192, 128)\n\n'
 s+='[resource]\nanimations = ['+Object.entries(c).map(([k,v])=>'{\n"frames": ['+v.frames.map(([i,d])=>'{"duration": '+d+'.0, "texture": SubResource("Pose_'+i+'")}').join(',\n')+'],\n"loop": '+v.loop+',\n"name": &"'+k+'",\n"speed": 60.0\n}').join(', ')+']\n'
 fs.writeFileSync(dir+name.replace('atlas','frames')+'.tres',s)
}
;(async()=>{
 const qa=new PNG({width:W*6,height:H*5})
 for(let h=0;h<3;h++){
 let atlas=new PNG({width:3072,height:3456}),name='atlas'+(h?'_'+h:''),fx='fx'+(h?'_'+h:'')
 for(let fr of frames){
 let tile=await cell(fr,h)
 PNG.bitblt(tile,atlas,0,0,W,H,fr.i%16*W,floor(fr.i/16)*H)
 if((h===2&&!fr.mirrored)||fr.j===0||fr.j===24){
 const n=h===2?fr.j:fr.j===0?25+h:27+h;PNG.bitblt(tile,qa,0,0,W,H,n%6*W,floor(n/6)*H)
 }
 }
 save(dir+name,atlas);exportRes(name);exportRes(fx);fs.copyFileSync('fx'+h+'.png',dir+fx+'.png')
 }
 save('../../review',qa)
 save('../Modello/inferno_blade',await cell(frames[0],0));save('../Modello/inferno_blade_grande',await cell({...frames[0],off:6},0,1.08))
 for(let n of [28,36,84,256])await sharp('master.png').extract({left:1457,top:171,width:485,height:485}).extend({top:12,bottom:12,left:12,right:12,background:'#00000000'}).png().toBuffer().then(buff=>sharp(buff).resize(n,n).sharpen(.65).png().toFile('../Modello/icona_'+n+'.png'))
 json('fighter',f);json('clips',c);json('anchors',anchors)
 console.log('Drawings:',keys.size,'frames:',frames.length)
})()
