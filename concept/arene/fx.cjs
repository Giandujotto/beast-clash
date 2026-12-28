// One shared effects track. Coordinates in backdrop space. 15 Hz, 12 s loop.
const fs=require('fs'),base=__dirname+'/../Godot/bc_beta/stages/'
const {sin,cos,PI,round,max,min}=Math
const count=180
const tracks=require(base+'stages.json')
for(const {id} of tracks){
 let frames=[],palette=[]
 for(let n=0;n<count;n++){
  let data=[],t=n/count*2*PI
  function dot(x,y,w,h,col){
   x=round(x);y=round(y);w=round(w);h=round(h)
   if(x<0||x>=608||y<0||y>=160||w<=0||h<=0)return
   if(!palette.includes(col))palette.push(col)
   data.push(x&255,x>>8,y,min(255,w),min(160-y,h),palette.indexOf(col))
  }
  function glint(x,y,r,col){
   if(r<.4)return
   r=round(r);dot(x-r,y,2*r+1,1,col);dot(x,y-r,1,2*r+1,col)
  }
  function drops(x0,x1,y0,y1,amount){
   for(let j=0;j<amount;j++){
    const a=sin(t*(4+j%3)+j*2.7),x=x0+(j*131)%(x1-x0)+6*sin(t+j),y=y0+(j*17)%(y1-y0)
    if(a>0)dot(x,y,1+a*(3+j%9),1,a>.8?'fffdecc9':'c9fffb74')
    if(a>.94&&!(j%4))glint(x+2,y,1,'ffffffdf')
   }
  }
  function bolt(x,y,n0,len,dx){
   const f=(n+count-n0)%count
   if(f>4)return
   for(let i=0;i<len;i++){
    let p=x+i*dx+2*sin(i*.36)+sin(i*.67)
    dot(p-2,y+i,5,1,f===0?'ffffb740':'ecefff19')
    dot(p,y+i,2,1,['fffffaff','fff7cea0','fffacf50','fffffce0','fffed659'][f])
    if(i>len*.42&&i<len*.68)dot(p+(i-len*.42)*1.1,y+i,1,1,'ffffd8a8')
   }
  }
  if(id==='moga'){
   drops(236,486,140,159,67);drops(5,45,138,159,15)
   for(let j=0;j<5;j++){
    let x=(n/count*718+19*j)%718-60,y=40+j*4+10*sin(t*2+j*.2)
    for(let i=-5;i<=5;i++){
     let dy=2*sin(t*9+j)*Math.sin(Math.abs(i)*.45)-Math.abs(i)*.32
     dot(x+i,y+dy,1,2,'285580bf');dot(x+i,y+dy,1,1,'fffbe3')
    }
   }
  }else if(id==='forest'){
   drops(162,492,137,159,79)
   for(let i=0;i<19;i++){
    let q=((n*5+i*23)%60)
    dot(491+i%11-9*Math.sqrt(q/60),67+q,1,min(11,70-q),'f8fffd8a')
    let p=((n+i*17)%10)/10
    dot(487+(i%2?1:-1)*p*(5+i%14),133-22*p*(1-p),2,1,'fffdf3bf')
   }
   for(let i=0;i<30;i++){
    let x=40+((i*73)%530)+12*sin(t+i),y=76+(7*i)%76+9*cos(t*2+i)
    if(sin(i+t*4)>.16){dot(x-2,y-2,5,5,'edfe681c');dot(x,y,1+i%2,1,'fff997')}
   }
   for(let i=0;i<10;i++){
    let p=(n/count+i*.175)%1
    let x=(71*i+72*p+15*sin(11*p+i))%608
    dot(x,160*p,3+sin(t*12),1,'bfdb5a');dot(x+1,160*p+1,2,1,'658439')
   }
  }else if(id==='crystal'){
   for(let j=0;j<51;j++){
    let u=(n/count*(2+j%3)+j*.134)%1
    dot(44+j*47%122+17*sin(4*u+j)+24*u,145-u*(50+j%47),1,1+j%2,u>.72?'ed694e77':j%2?'ff8443cc':'ffcc68ef')
   }
   const tips=[[367,57],[401,40],[435,70],[470,21],[495,62],[529,4],[551,80],[580,29],[355,117],[384,89],[429,106],[505,105],[509,38],[171,145]]
   tips.forEach(([x,y],j)=>{let r=sin(t*3+j*3.2+j*j*.27);if(r>.85)glint(x,y,(r-.85)*24,'f7feffff')})
   bolt(170,36,37,56,.12);bolt(151,38,124,48,-.38)
  }else{
   bolt(490,26,17,45,-.58);bolt(524,22,93,61,-.65);bolt(461,10,146,34,-.16)
   for(let i=0;i<65;i++){
    let u=(n/count*(3+i%3)+i*.137)%1
    let x=620-u*680,y=91+i*23%64+8*sin(t*3+i)
    dot(x,y,i%3===0?16:5,1,i%3===0?'ffedbd55':'ffdf8899')
    if(i%4===0)dot(x,y+1,2,1,'bf7534c0')
   }
   for(let i=0;i<5;i++){
    let x=613-((n/count+i*.19)%1)*430
    let y=110+5*sin(2*t+i)+i*5
    for(let j=0;j<10;j++)dot(x+j*11,y-4*sin(.32*j),12,2+1.6*sin(.32*j),'ffe3b426')
   }
   for(let i=0;i<63;i++){
    let x=(53*i+9)%608
    if(x>30&&x<190)continue
    for(let k=0;k<4;k++)dot(x-k*(1+sin(t*5+x*.09)*.75),159-k*2,1,2,k<2?'cb7c3399':'ffd466ab')
   }
  }
  frames.push(Buffer.from(data).toString('base64'))
 }
 fs.writeFileSync(base+id+'_fx.json',JSON.stringify({palette,frames,step:4}))
}
