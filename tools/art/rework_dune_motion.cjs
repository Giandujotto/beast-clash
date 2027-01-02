// Ricostruisce solo KO, Spallata e Colpo di coda di Dune Titan dall'atlante originale.
// Uso (dalla radice del progetto): node tools/art/rework_dune_motion.cjs
// Dipendenza: pngjs (gia' usata dai builder in concept/).
const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const { PNG } = require('pngjs');

const ART = path.resolve(__dirname, '../../creatures/dune_titan/art');
const W = 192, H = 128, FLOOR = 104, COLUMNS = 10, FIRST = 859;
const SRC = PNG.sync.read(fs.readFileSync(path.join(ART, 'atlas.png')));
assert.equal(SRC.width, 3840);
assert.equal(SRC.height, 5504);
const clamp = (x, a=0, b=1) => Math.min(b, Math.max(a, x));
const mix = (a,b,t) => a+(b-a)*t;
const smooth = (x) => {const t=clamp(x);return t*t*(3-2*t);};
const rad = Math.PI/180;
const id = (x,y) => [x,y];
const mirror = (x,y) => [W-1-x, y];

function cell(n) {
  const tile = new PNG({width:W,height:H});
  PNG.bitblt(SRC,tile,(n%20)*W,Math.floor(n/20)*H,W,H,0,0);
  return tile;
}
const oldRage = fs.readFileSync(path.join(ART, 'rage_breath.tres'),'utf8');
const originalPoints = oldRage.match(/"atlas\.png": PackedVector3Array\(([^)]*)\)/)[1].split(',').map(Number);
const points=[], tiles=[];

// A pixel-preserving mesh deformation using inverse sampling instead of scaling a
// whole frame. The body, neck, tail and lower legs have separate motion profiles.
function render(source, map) {
  const dst = new PNG({width:W,height:H});
  for(let y=0;y<H;y++) for(let x=0;x<W;x++) {
    // Solve the source -> destination mapping for this output pixel.
    let u=x,v=y;
    for(let i=0;i<7;i++) {
      const [a,b]=map(u,v), dx=a-x, dy=b-y;
      if(dx*dx+dy*dy<0.0001) break;
      const [ax,bx]=map(u+0.1,v), [ay,by]=map(u,v+0.1);
      const A=(ax-a)*10,B=(ay-a)*10,C=(bx-b)*10,D=(by-b)*10;
      const det=A*D-B*C;
      if(Math.abs(det)<0.02) break;
      u -= clamp((D*dx-B*dy)/det,-25,25);
      v -= clamp((A*dy-C*dx)/det,-25,25);
    }
    const p=map(u,v);
    if(Math.hypot(p[0]-x,p[1]-y)>0.8) continue;
    const sx=Math.round(u), sy=Math.round(v);
    if(sx<0||sx>=W||sy<0||sy>=H) continue;
    const s=(sy*W+sx)*4, d=(y*W+x)*4;
    source.data.copy(dst.data,d,s,s+4);
  }
  return dst;
}
function pose(n,map=id, dead=false, flipped=false) {
  const raw=cell(n);
  let img=map===id&&!flipped?raw:render(raw, flipped?(x,y)=>map(...mirror(x,y)):map);
  const old=originalPoints.slice(n*3,n*3+3);
  let point=[-1,-1,0];
  if(!dead && old.length===3 && old[0]>=0) {
    const m=flipped?(x,y)=>map(...mirror(x,y)):map;
    const [x,y]=m(old[0],old[1]);
    const [dx,dy]=m(old[0]+5*Math.cos(old[2]*rad),old[1]+5*Math.sin(old[2]*rad));
    point=[Math.round(x),Math.round(y),Math.round(Math.atan2(dy-y,dx-x)/rad)];
    assert(x>=0&&x<W&&y>=0&&y<H,'socket outside cell');
  }
  tiles.push(img);points.push(point);
}

// KO: the body drops, the head falls at the neck, and the knees fold. All
// armor, horns and tail retain their thickness. Settle once on the final pose.
function collapse(drop, head, retreat, legs, jolt=0) {
  return (x,y)=>{
    const neck=smooth((x-114)/15);
    const a=head*rad, dx=x-122, dy=y-70;
    const rx=122+dx*Math.cos(a)-dy*Math.sin(a);
    const ry=70+dx*Math.sin(a)+dy*Math.cos(a);
    let u=mix(x,rx,neck), v=mix(y,ry,neck);
    // Keep the torso/wing at natural thickness. Compress just the legs.
    const height=clamp((FLOOR-v)/22);
    const lower=smooth((v-83)/21);
    const tail=smooth((80-u)/32);
    u+=retreat + legs*lower*(u<98?1:-1)*smooth((u-65)/20)*(1-smooth((u-129)/15));
    v+=drop*height + jolt*tail*height;
    // Keep pixels inside the floor even during the head's fall.
    v=Math.min(FLOOR,v);
    return [u,v];
  };
}
const koParams=[
  [0,0,0,0,0], [1,-4,-1,0,0], [2,-8,-3,0,0],
  [4,-2,-4,1,1], [6,7,-5,2,1], [9,15,-6,3,1],
  [12,22,-7,4,1], [15,29,-8,6,1], [16,32,-8,7,0],
  [14,29,-8,6,0], [15,30,-8,7,0], [15.5,31,-8,7,0],
  [15.5,31,-8,7,0], [15.5,31,-8,7,0]
];
for(const p of koParams) pose(80,collapse(...p),true);
assert.equal(tiles.length,14);
const KO=[0,14];

// Spallata: crouch, tuck the head into the shoulder, drive the chest forward
// with wings folded, then absorb the weight through the legs. The character's
// original impulse remains the only movement applied to the Fighter.
function shoulder(lead,tuck,drop,headDrop,step,tail) {
  return(x,y)=>{
    const upper=clamp((FLOOR-y)/35), neck=smooth((x-109)/29);
    const tailWeight=smooth((80-x)/32);
    const feet=smooth((y-86)/18);
    const foreLeg=smooth((x-96)/30);
    return [
      x + lead*upper - tuck*neck*upper + step*feet*foreLeg - 1.5*tailWeight*lead/12,
      y + drop*upper + headDrop*neck*upper + tail*tailWeight*upper
    ];
  };
}
const shoulderParams=[
  // tick 9..30; 13,14,15 are the active frames; lower the horns, not the wing.
  [-1,2,0.5,0,0,0], [-2,4,1,1,0,-0.5], [-2,6,1.5,2,0,-1], [-1,8,2,3,1,-1],
  [14,8,3,6,5,-1], [18,9,3.5,7,8,0], [15,9,3,6,8,1],
  [11,9,2.5,4.5,8,1], [9,8,2,3.5,7,1], [7,8,1.5,3,6,1],
  [6,7,1.5,3,5,1], [5,6,1,2.5,5,0.5], [4,5,1,2,4,0],
  [3,4,0.5,2,4,0], [3,3,0.5,1.5,3,0], [3,2,0,1,3,0],
  [3,2,-0.5,1,2,0], [3,1,-0.5,0.5,2,0], [3,1,-1,0.5,2,0],
  [3,0,-1,0,2,0], [3,0,-1,0,1,0], [3,0,-1,0,1,0]
];
for (let t=0;t<39;t++) {
  if(t<9 || t>=31) pose(199+t);
  else pose(207,shoulder(...shoulderParams[t-9]));
}
const SHOULDER=[14,39];

// 360°: project the longitudinal silhouette as it turns, keeping a broader
// torso (minimum 78% of profile) while the long head/tail foreshorten.
// No crushed intermediate source cells are reused. The two real contact poses
// at ticks 10 and 14 retain the long tail and original timing.
function yaw(q,bob=0,drift=0) {
  const core=mix(0.78,1,q), tip=mix(0.42,1,q);
  return(x,y)=>{
    const d=x-96,a=Math.abs(d);
    const projected=Math.min(a,24)*core+Math.max(a-24,0)*tip;
    const ht=clamp((FLOOR-y)/40);
    return [96+Math.sign(d)*projected+drift, y+bob*ht];
  };
}
// One uninterrupted turn; no seven-tick hold of the compressed pose. The
// underlying full-profile drawings already contain both tail acceleration poses.
for(let t=0;t<40;t++){
  if(t<=2 || (t>=10&&t<=20) || t>=37) {pose(605+t);continue;}
  if(t>=3&&t<=6){
    const q=[0.94,0.78,0.48,0.12][t-3];
    pose(609,yaw(q,1-q,-1));
  } else if(t>=7&&t<=9){
    const q=[0.12,0.45,0.82][t-7];
    pose(609,yaw(q,1-q,0),false,true);
  } else if(t>=21&&t<=26){
    const q=[0.86,0.70,0.52,0.35,0.18,0.05][t-21];
    pose(624,yaw(q,1-q,1));
  } else if(t>=27&&t<=36){
    const q=[0.05,0.16,0.29,0.43,0.58,0.71,0.82,0.90,0.96,1][t-27];
    pose(643,yaw(q,1-q,0));
  }
}
const TAIL=[53,40];
assert.equal(tiles.length,93);

// One separate atlas; no byte of the original is changed. All cells remain
// 192x128 and share the old foot origin (96,105).
const rows=Math.ceil(tiles.length/COLUMNS);
const atlas=new PNG({width:COLUMNS*W,height:rows*H});
tiles.forEach((pic,i)=>PNG.bitblt(pic,atlas,0,0,W,H,(i%COLUMNS)*W,Math.floor(i/COLUMNS)*H));
fs.writeFileSync(path.join(ART,'motion_refined.png'),PNG.sync.write(atlas));
while(points.length<rows*COLUMNS) points.push([-1,-1,0]);

// Maintain matching clip metadata, actual SpriteFrames and Rage mouth sockets.
const edits=[['ko',KO,2],['normal_down',SHOULDER,1],['special_backward',TAIL,1]];
const clipsPath=path.join(ART,'clips.json'), framesPath=path.join(ART,'frames.tres');
let clips=JSON.parse(fs.readFileSync(clipsPath,'utf8'));
for(const [name,[start,count],duration] of edits){
  assert.equal(clips[name].ticks,count*duration);
  clips[name].frames=Array.from({length:count},(_,i)=>[FIRST+start+i,duration]);
  clips[name].texture='motion_refined.png';clips[name].first_id=FIRST;clips[name].columns=COLUMNS;
}
fs.writeFileSync(clipsPath,JSON.stringify(clips,null,2)+'\n');
let frames=fs.readFileSync(framesPath,'utf8');
if(!frames.includes('id="2_motion"')){
  frames=frames.replace(/load_steps=(\d+)/,(_,n)=>'load_steps='+(Number(n)+tiles.length+1));
  frames=frames.replace('[sub_resource type="AtlasTexture" id="A0"]','[ext_resource type="Texture2D" path="res://creatures/dune_titan/art/motion_refined.png" id="2_motion"]\n\n[sub_resource type="AtlasTexture" id="A0"]');
  const added=tiles.map((_,i)=>`[sub_resource type="AtlasTexture" id="M${i}"]\natlas = ExtResource("2_motion")\nregion = Rect2(${(i%COLUMNS)*W}, ${Math.floor(i/COLUMNS)*H}, ${W}, ${H})\n`).join('\n');
  frames=frames.replace('[resource]\nanimations = ',added+'\n[resource]\nanimations = ');
}
for(const [name,[start,count],duration] of edits){
  const needle=new RegExp('(\\{"name": &"'+name+'", "speed": 60\\.0, "loop": false, "frames": \\[)[\\s\\S]*?(\\]\\})');
  const body=Array.from({length:count},(_,i)=>`{"duration": ${duration}.0, "texture": SubResource("M${start+i}")}`).join(',\n');
  assert(needle.test(frames),name);
  frames=frames.replace(needle,(_,open,close)=>open+body+close);
}
fs.writeFileSync(framesPath,frames);
const newEntry='"motion_refined.png": PackedVector3Array('+points.flat().join(', ')+')';
let rage=oldRage;
if(rage.includes('"motion_refined.png"'))rage=rage.replace(/"motion_refined\.png": PackedVector3Array\([^)]*\)/,newEntry);
else rage=rage.replace(/\)\n\}\)\s*$/,'),\n'+newEntry+'\n})\n');
assert(rage.includes(newEntry));
fs.writeFileSync(path.join(ART,'rage_breath.tres'),rage);
console.log('Dune Titan: '+tiles.length+' nuove celle, KO 28 tick, Spallata 39 tick, Codata 40 tick.');
