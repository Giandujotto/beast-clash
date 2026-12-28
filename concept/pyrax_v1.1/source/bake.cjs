const {createCanvas,loadImage}=require('@napi-rs/canvas'),{PNG}=require('pngjs'),fs=require('fs'),path=require('path')
process.chdir(path.join(__dirname,'..'))
const fighter=require('../fighter.json'), W=192,H=128,X=96,Y=105,S=5,D=Math.PI/180,T=Math.PI*2
const sin=Math.sin,cos=Math.cos,round=Math.round,clamp=x=>Math.min(1,Math.max(0,x)),lerp=(a,b,t)=>a+(b-a)*t
const C=createCanvas(W*S,H*S),ctx=C.getContext('2d')
let img,meta={size:[W,H],pivot:[X,Y],hz:60,clips:{}}
const pal='190f20 2f182c 462034 652034 872031 a7292a cd3425 ed4a2d ff7241 2b243a 44354a 685066 96707b 803a38 a65942 c07853 df9b67 f1bb7d fbd595 fff1bd fffff4 ffc32e ff9322 fe6119'.split(' ').map(a=>a.match(/../g).map(x=>parseInt(x,16)))
const lut=new Map()
function quant(r,g,b){
 let key=(r>>3)*1024+(g>>3)*32+(b>>3)
 if(lut.has(key))return lut.get(key)
 let best=Infinity,out
 for(let c of pal){let d=(r-c[0])**2*.9+(g-c[1])**2*1.1+(b-c[2])**2;if(d<best){best=d;out=c}}
 lut.set(key,out);return out
}
function raster(outline=true){
 let a=ctx.getImageData(0,0,W*S,H*S).data,b=new PNG({width:W,height:H}),z=b.data
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  let r=0,g=0,bl=0,A=0
  for(let i=0;i<S;i++)for(let j=0;j<S;j++){
   let k=((y*S+i)*W*S+x*S+j)*4,v=a[k+3];A+=v;r+=a[k]*v;g+=a[k+1]*v;bl+=a[k+2]*v
  }
  if(A<S*S*115)continue
  let c=quant(r/A*1.05,g/A,bl/A),k=4*(x+y*W)
  z[k]=c[0];z[k+1]=c[1];z[k+2]=c[2];z[k+3]=255
 }
 if(outline){
 let a=Buffer.from(z)
 for(let k=W*4;k<z.length-W*4;k+=4)if(!a[k+3]&&[4,-4,W*4,-W*4].some(d=>a[k+d+3])){z[k]=25;z[k+1]=15;z[k+2]=32;z[k+3]=255}
 }
 return b
}
const parts={
head:[98,10,412,214,320,147],jaw:[776,56,294,159,827,132],torso:[20,238,524,365,286,436],wing:[550,230,685,387,1180,560],leg:[112,605,299,271,228,675],foot:[161,853,266,104,235,885],tail:[484,650,744,253,1188,766],neck:[52,967,466,281,126,1160],fold:[599,957,611,290,1143,1142]}
let sprites={}
function draw(id,x,y,angle,scale=1,sy=scale,far=false){
 let [l,t,w,h,ax,ay]=parts[id]
 ctx.save();ctx.translate(x,y);ctx.rotate(angle*D);ctx.scale(scale*.068,sy*.068)
 ctx.drawImage(sprites[id+(far?'Far':'')],l-ax,t-ay);ctx.restore()
}
function start(){ctx.resetTransform();ctx.clearRect(0,0,W*S,H*S);ctx.scale(S,S);ctx.translate(X,Y)}
function offset(x,y,ang,dx,dy){return [x+cos(ang*D)*dx-sin(ang*D)*dy,y+sin(ang*D)*dx+cos(ang*D)*dy]}
function paint(p){
 start()
 let {x,y,a,n,h,o,w,q,l,tail,sw,kick,flight,stride,step,farstep,charge}=p
 let cx=x-3,cy=-23+y
 let [sx,sy]=offset(cx,cy,a,6,-6),[nx,ny]=offset(cx,cy,a,10,-3)
 let [hx,hy]=offset(nx,ny,n,16,-4)
 let [tx,ty]=offset(cx,cy,a,-12,1)
 let [mouthX,mouthY]=offset(hx,hy,h,11,3+o*.1)
 let [legX,legY]=offset(cx,cy,a,-5,2)
 let wing=q?'fold':'wing'
 draw(wing,sx+3,sy+1,w+36,l*.82,l*.88,true)
 function leg(far){
   let u=far?1:-1,px=legX+u*5,py=legY+1
   let dx=p.gait?(far?-1:-5):(far?8:-13), lift=far?farstep:step
   let targetX=dx+stride*u+flight*(far?-7:-9)+(far?.7:1)*kick
   let targetY=-5.15-lift-flight*(far?8:6)-Math.abs(kick)*.41
   let ang=Math.atan2(py-targetY,px-targetX)/D+90+2
   let len=Math.hypot(px-targetX,py-targetY)
   let r=Math.min(1.8,Math.max(.53,len/14.4))
   draw('leg',px,py,ang,far?1.06:1.2,r,far)
   let toe=offset(px,py,ang,.55,14.4*r);draw('foot',toe[0],toe[1],-flight*17-kick*1.1,1,1,far)
 }
 function taildraw(){
   let s=cos(sw*Math.PI)
   if(!p.freeTail && s>.05){let lim=Math.asin(clamp((-ty-5)/(Math.abs(s)*48*(1+.1*p.extend))))/D;tail=Math.max(tail,-lim)}
   draw('tail',tx,ty,tail,s*(1+.1*p.extend),1)
 }
 if(sw<.5)taildraw()
 leg(true)
 draw('torso',cx,cy,a,1.24,1.30)
 draw('neck',nx,ny,n,.99,1.16)
 leg(false)
 draw(wing,sx,sy,w,l,l)
 if(sw>=.5)taildraw()
 draw('jaw',hx+.1,hy+1.6,h+o+13,.86,.85)
 draw('head',hx,hy,h,1.17,1.17)
 ctx.fillStyle='#ffcb34';let eye=offset(hx,hy,h,6.95,-1.2);ctx.fillRect(eye[0]-.9,eye[1]-.7,2.1,1.7)
 if(charge>0)flame(mouthX,mouthY,charge,0,p.t)
 return {mouth:[round(mouthX),round(mouthY)],eye:eye.map(round)}
}
function flame(x,y,rad,angle,t){
 ctx.save();ctx.translate(x,y);ctx.rotate(angle*D)
 for(let j=0;j<4;j++){
 ctx.fillStyle=['#a7292a','#ff6119','#ffc32e','#fff1bd'][j];ctx.beginPath()
 for(let i=0;i<24;i++){
 let u=i*T/24,r=rad*(1-j*.21)*(1+.18*sin(5*u+t*24)+.08*cos(8*u+t*50))
 ctx.lineTo(cos(u)*r,sin(u)*r)}
 ctx.fill()}
 ctx.restore()
}
let neutral={x:0,y:0,a:0,n:6,h:5,o:11,w:4,q:0,l:1.25,tail:-12,sw:0,kick:0,flight:0,stride:0,step:0,farstep:0,charge:0,extend:0}
function write(file,png){fs.writeFileSync(file,PNG.sync.write(png))}
async function init(){
 img=await loadImage('source/parts.png')
 for(let [id,[x,y,w,h]] of Object.entries(parts))for(let far of [false,true]){
 let part=createCanvas(w,h),c=part.getContext('2d');c.drawImage(img,x,y,w,h,0,0,w,h)
 if(far){c.globalCompositeOperation='source-atop';c.fillStyle='rgba(25,11,39,.48)';c.fillRect(0,0,w,h)}
 sprites[id+(far?'Far':'')]=part
 }
}
const base={idle:[8,7,true],walk:[8,5,true],run:[8,3,true],jump:[6,3],fall:[4,5,true],landing:[6,2],hurt:[4,2],stun:[4,6,true],block:[6,3],knockback:[6,3],recovery:[6,3],victory:[10,5],defeat:[10,5]}
function between(A,B,u){
 let p={}
 for(let k in neutral)p[k]=lerp(A[k]??neutral[k],B[k]??neutral[k],u)
 p.q=round(p.q)
 return p
}
function poses(id,i,count,groups){
 let t=i/count,v=t*T,b=sin(v),c=cos(v)
 const run=id==='run',pace=run?13:8
 let fly={y:-4,w:18,tail:-18,flight:1,n:18,h:10}
 let crouch={y:6,a:8,n:19,h:10,w:-10,q:1,tail:-9}
 let rise={y:-7,a:-19,n:-32,h:-32,o:37,w:33,tail:-25,l:1.28}
 let lift={...rise,flight:1}
 const cycle=(...keys)=>{let r=(i+.28)/(count-.72)*(keys.length-1),k=Math.min(Math.floor(r),keys.length-2);return between(keys[k],keys[k+1],r-k)}
 switch(id){
 case 'idle':return {y:-1.3*b,n:6-4*sin(v-.5),h:4-4*b,o:10+3*b,w:5+4*sin(v-.8),tail:-12+4*c}
 case 'walk':case 'run':return {x:run?4:0,y:(run?-1:0)+Math.cos(v*2)*(run?2.4:1.5),a:run?9:2,n:(run?13:7)+4*b,h:5+3*cos(v*2),o:run?25:10,w:(run?-9:2)+6*sin(v*2-.25),q:run?1:0,tail:-9+5*sin(v-.55),stride:-pace*(2/Math.PI)*Math.asin(b),step:Math.max(c,0)*(run?9:6),farstep:Math.max(-c,0)*(run?9:6)}
 case 'jump':return cycle(crouch,{...rise,flight:.35}, {...lift,w:-15,tail:-31},fly)
 case 'fall':return {...fly,y:1-b,w:6+10*b,tail:8+6*c,n:15+4*b,h:12+c*5,flight:.55}
 case 'landing':return cycle({...fly,flight:.2},crouch,{...crouch,w:-13,n:25},{})
 case 'hurt':return cycle({x:-6,a:-16,n:-26,h:-27,o:40,w:21},{x:-5,y:2,a:-9,n:2,h:10,w:4},{y:4,w:-10,n:23})
 case 'stun':return {x:b*2,y:4+c*2,n:26+10*b,h:15+8*c,w:-6+6*b,o:19+c*7,q:1,tail:-7-4*c}
 case 'block':return cycle({},{x:-4,y:3,n:17,w:22,tail:-18},{x:-5,y:6,n:26,h:22,w:35,l:1.32,tail:-14})
 case 'knockback':return cycle({x:-5,n:-40,h:-46,a:-20,o:44,w:16,flight:.6},{...lift,a:-35,w:-12,tail:-35},{...fly,a:-20,w:1,tail:-36,n:-11})
 case 'recovery':return cycle({y:8,n:25,h:23,w:-8,q:1,tail:-9},{y:4,a:12,h:9,w:3},{a:-6,n:-5,w:13},{})
 case 'victory':return cycle({},crouch,rise,{...rise,a:-26,n:-60,h:-66,w:12,o:55,y:-4},{...rise,n:-46,h:-54,w:18,o:43,y:-5})
 case 'defeat':return cycle({},{a:-12,h:-26,n:-20,o:32,w:28},crouch,{x:2,y:8,a:7,n:19,h:14,o:5,w:-10,q:1,tail:-4,flight:.15},{x:4,y:9,a:5,n:22,h:9,w:-15,q:1,l:1.1,tail:-3,flight:.2})
 }
 let [s,h,e]=groups
 let key=(wind,hit,end,back={})=>{
 if(i<s)return between({},wind,(i+.32)/s)
 if(i<s+h)return between(hit,end,h===1?0:(i-s)/(h-1))
 let u=(i-s-h+1)/(e+.25)
 return u<.44?between(end,back,u/.44):between(back,{},(u-.44)/.56)
 }
 switch(id){
 case 'normal_neutral':return key({x:-5,h:-22,n:1,o:36,w:14},{x:6,n:11,h:-8,o:38,w:-4},{x:8,n:18,h:8,o:0,w:-8},{x:2,y:3,h:10,n:20})
 case 'normal_forward':return key(crouch,{x:4,y:-4,a:-12,n:4,h:8,flight:.55,kick:24,w:21},{x:7,y:-3,a:-12,n:11,o:29,w:-9,flight:.34,kick:29},{...crouch,x:4})
 case 'normal_up':return key({...crouch,w:-16,q:0},{...rise,w:48,n:-18},{...rise,w:109,n:-44,tail:-21},{...rise,y:-2,w:50,n:-20})
 case 'normal_down':return key({x:-3,y:3,a:8,w:18,tail:-16,sw:.32},{x:1,y:5,n:11,w:7,tail:10,sw:.71},{x:4,y:4,n:0,w:18,tail:12,sw:1,extend:1.6},{y:3,tail:2,sw:.55,w:12})
 case 'normal_backward':return key({x:4,a:8,y:4,tail:16,sw:.23,w:16},{x:-6,y:0,a:8,tail:-2,extend:1.7,n:17},{x:-8,y:2,a:12,tail:5,extend:1.8,n:19,w:15},{x:1,y:-1,tail:16,w:8})
 case 'special_neutral':return key({x:-5,a:-11,n:-21,h:-31,o:51,w:22,charge:5},{x:7,a:6,n:9,h:-12,o:39,w:-5,charge:6},{x:7,a:6,n:9,h:-12,o:39,w:-5,charge:6},{x:-4,a:-9,n:-13,h:-19,o:22,w:13})
 case 'special_forward':return key({...crouch,x:-5,tail:5},{...fly,x:4,y:-6,a:2,n:2,h:-4,o:15,w:-5,q:1,kick:22,tail:1},{...fly,x:7,y:-3,a:7,h:4,n:8,o:32,w:-13,q:1,kick:27,tail:5},{x:5,w:14,y:1,a:12,n:14,tail:4})
 case 'special_up':return key({...crouch,w:35,q:0},{...lift,w:34,n:-43,h:-40},{...lift,a:-22,w:-21,n:-36,h:-25,tail:-38},{...fly,w:-8,tail:-29,n:-10,a:-8})
 case 'special_down':return key({...fly,a:4,n:20,h:6,o:39,w:24,charge:4},{...fly,a:10,n:32,h:23,o:46,w:18,y:-10,tail:6},{...fly,a:15,n:38,h:28,o:40,w:31,y:-6,tail:15},{...fly,w:-4,y:-4,o:18})
 case 'special_backward':return key({x:4,y:4,n:16,h:-7,o:35,charge:3,w:-4},{x:3,n:11,h:-13,o:47,w:13,charge:6},{x:-5,y:-3,n:6,h:-21,o:42,w:28,flight:.5},{...crouch,x:-4})
 }
}
const groups=[[3,2,3],[3,3,4],[3,3,4],[4,4,4],[3,3,4],[6,1,7],[5,5,6],[4,4,6],[5,5,6],[4,3,5]]
function clip(id,num,durations,loop,g){
 let sheet=new PNG({width:W*num,height:H}),coords=[]
 for(let i=0;i<num;i++){
 let p={...neutral,...poses(id,i,num,g),t:i/num,gait:['walk','run'].includes(id),freeTail:['knockback','special_up','jump'].includes(id)}
 let sockets=paint(p)
 let im=raster()
 if(!p.freeTail && !['special_down','fall'].includes(id))im.data.fill(0,W*Y*4)
 PNG.bitblt(im,sheet,0,0,W,H,i*W,0)
 coords.push(sockets)}
 write('sprites/'+id+'.png',sheet)
 meta.clips[id]={durations,loop:!!loop,sockets:coords}
}
function split(n,q){return Array.from({length:q},(_,i)=>Math.floor((i+1)*n/q)-Math.floor(i*n/q))}
async function build(){
 await init()
 for(let [id,[n,d,l]] of Object.entries(base))clip(id,n,["walk","run"].includes(id)?[3,2,3,2,3,2,3,2]:Array(n).fill(d),l)
 for(let [i,m] of fighter.moves.entries()){
 let g=groups[i],d=[m.startup,m.active,m.recovery].flatMap((t,j)=>split(t,g[j]))
 clip(m.id,m.target_poses,d,false,g)
 meta.clips[m.id].phases=g
 }
 fs.writeFileSync('clips.json',JSON.stringify(meta,null,2))
}
function effects(){
 let atlas={}
 for(let type of ['fireball','breath','burst','impact']){
  let num=type==='breath'?8:6,size=128,piv=64
  let strip=new PNG({width:num*size,height:size})
  for(let f=0;f<num;f++){
   start()
   let t=f/num
   let spark=(x,y,n,color)=>{ctx.fillStyle=color;ctx.fillRect(x,y,n,n)}
   if(type==='fireball'){
    for(let i=12;i>=0;i--){
     let u=i/12
     flame(-i*2,Math.sin(i*.65+t*T)*2*u,8*(1-.89*u),0,t+.17*i)
    }
    for(let i=0;i<12;i++){
     let u=(t+i*.618)%1;spark(-30*u,9*sin(i*3.1+2*u),i%2+1,'#ffb62b')
    }
   }else if(type==='impact'){
    for(let i=0;i<11;i++){
     let r=i*T/11+.1,w=4+26*t
     ctx.save();ctx.rotate(r);ctx.fillStyle=i%2?'#ffcd57':'#fff4d5'
     ctx.beginPath();ctx.moveTo(w-3,-3*(1-t));ctx.lineTo(w+9*(1-t),0);ctx.lineTo(w-3,3*(1-t));ctx.fill();ctx.restore()
    }
    flame(0,0,(1-t)*9,0,t)
   }else{
    let beam=type==='breath',n=beam?49:33
    ctx.rotate(beam?D*55:0)
    let spread=beam?1:1.55
    for(let pass=0;pass<4;pass++){
     ctx.fillStyle=['#a7292a','#ff6119','#ffc32e','#fff1bd'][pass]
     for(let i=0;i<n;i++){
      let u=i/n,amp=(3+u*10)*spread,noise=1+.22*sin(t*T-i*.62)+.11*sin(i*3-t*T*2)
      let r=amp*noise*(1-.21*pass),v=2.8*sin(i*.27-t*T)*u
      ctx.fillRect(i,v-r,1.3,2*r)
     }
    }
    for(let i=0;i<20;i++){let u=(i*.382+t)%1;spark(8+u*43,(i%2?1:-1)*(6+u*12+sin(i)*3),1+(i%3)*.65,i%3?'#ffb62b':'#f46920')}
   }
   PNG.bitblt(raster(false),strip,X-piv,Y-62,size,84,f*size,2)
   // Include the lower edge of the descending jet in the centered effect tile.
   if(type==='breath'){
     start()
     ctx.translate(0,-48)
     ctx.rotate(D*55)
     for(let pass=0;pass<4;pass++){
       ctx.fillStyle=['#a7292a','#ff6119','#ffc32e','#fff1bd'][pass]
       for(let i=0;i<49;i++){
        let u=i/49,r=(3+u*10)*(1+.22*sin(t*T-i*.62)+.11*sin(i*3-t*T*2))*(1-.21*pass),v=2.8*sin(i*.27-t*T)*u
        ctx.fillRect(i,v-r,1.3,2*r)
       }
     }
     for(let i=0;i<20;i++){let u=(i*.382+t)%1;spark(8+u*43,(i%2?1:-1)*(6+u*12+sin(i)*3),1+(i%3)*.65,i%3?'#ffb62b':'#f46920')}
     PNG.bitblt(raster(false),strip,X-piv,0,size,121,f*size,7)
   }
  }
  write('effects/'+type+'.png',strip);atlas[type]={size,frames:num,pivot:[64,64]}
 }
 fs.writeFileSync('effects.json',JSON.stringify(atlas,null,2))
 start();draw('jaw',2,-30,-7+34,1.46,1.46);draw('head',2,-32,-7,1.88,1.88)
 let face=new PNG({width:64,height:64});PNG.bitblt(raster(),face,X-32,Y-65,64,64,0,0);write('portrait.png',face)
}
build().then(effects)
