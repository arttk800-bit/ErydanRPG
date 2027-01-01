extends RefCounted
# Per-job state. The terrain is read-only. Changes are copied before dispatch.
var field: Image
var rng=RandomNumberGenerator.new()
var grass=2
var felled={}
var result={}
var crowns={}
var stamp:Image
var make_stamps=true
func generate(keys,detail):
 for key in keys:
  if make_stamps and detail<=2:
   stamp=Image.create(14*(detail+1),14*(detail+1),false,Image.FORMAT_RGBA8)
   crowns[key]=stamp
  result[key]=scatter_local(key,detail)
var inlet
var relief:Image
func sample_bank(x,y):
 var c=relief.get_pixel(x,y)
 return c.r
func bank(p):
 if p.x<443.31 or p.x>446.5 or p.y<455.51 or p.y>456.73:return 0.
 var uv=(p-Vector2(443.,456.))*400.+Vector2(64,208)
 var x=floori(uv.x)
 var y=floori(uv.y)
 return lerpf(lerpf(sample_bank(x,y),sample_bank(x+1,y),uv.x-x),lerpf(sample_bank(x,y+1),sample_bank(x+1,y+1),uv.x-x),uv.y-y)
func height(p:Vector2):
 var a=clampi(floori(p.x),0,1534)
 var b=clampi(floori(p.y),0,1022)
 var s=p.x-a
 return (inlet.sample(p).r if inlet else 0.)+bank(p)+lerpf(lerpf(read(a,b),read(a+1,b),s),lerpf(read(a,b+1),read(a+1,b+1),s),p.y-b)
func read(x,y):
 var c=field.get_pixel(x,y)
 return c.r*85.+c.g*.33203125-16.
# One world unit is 100 m, one square is a hectare.
var losses={}
var stands:PackedByteArray
func record(cell):
 if cell.x<0 or cell.y<0 or cell.x>=1536 or cell.y>=1024:return 6291456
 return 6291456+stands.decode_u32(4*(cell.x+cell.y*1536))
func population(cell):
 return maxi(0,stands[record(cell)]-losses.get(cell,0))
func moisture(cell):
 return Vector4(field.get_pixel(cell.x,cell.y).a,field.get_pixel(cell.x+1,cell.y).a,field.get_pixel(cell.x,cell.y+1).a,field.get_pixel(cell.x+1,cell.y+1).a)
func pine_probability(a,uv,latitude):
 var wet=lerpf(lerpf(a.x,a.y,uv.x),lerpf(a.z,a.w,uv.x),uv.y)
 return .52+.48*maxf(1.-smoothstep(228.,295.,latitude),smoothstep(.59,.77,wet))
func populate(cell,groups,detail):
 var offset=record(cell)
 var n=stands[offset]-losses.get(cell,0)
 if n<=0:return
 var j=cell.x*73856093 ^ cell.y*19349663
 var wet=moisture(cell)
 var proxy=posmod(j,mini(12,n))
 var untouched=not losses.has(cell)
 var rank=0
 var bits=0
 for index in 196:
  if (index&7)==0:bits=stands[offset+1+(index>>3)]
  if (bits & (1<<(index&7)))==0:continue
  if detail==3 and untouched:
   rank+=1
   if (rank-1)%12!=proxy:continue
  var id=(cell.y*1536+cell.x)*196+index
  var jitter=(id*1664525+1013904223)^(id*22695477+1)
  var p=Vector2(cell)+(Vector2(index%14,index/14)+Vector2(.11,.11)+Vector2((jitter>>8)&255,(jitter>>21)&255)*(.78/256.))/14.
  if Rect2(442.69,456.09,.47,.26).has_point(p):continue
  if felled.has(p) or (inlet and inlet.depth(p)>-.22):continue
  if detail==3 and not untouched:
   rank+=1
   if (rank-1)%12!=proxy:continue
  rng.seed=j+index*104729
  var y=height(p)
  var k=rng.randi_range(0,2) if rng.randf()<pine_probability(wet,p-Vector2(cell),p.y) else rng.randi_range(3,6)
  var metres=rng.randf_range(8.,27.) if k<3 else rng.randf_range(6.,21.)
  var scale=metres/(100.*(3.31 if k<3 else 2.74))
  var width=scale*(.77 if k<3 else 1.)
  if stamp!=null:
   var grid=p*14.
   var local=grid.floor()-Vector2(cell)*14.
   var at=Vector2i(local)+Vector2i(posmod(cell.x,detail+1),posmod(cell.y,detail+1))*14
   var delta=grid-grid.floor()
   stamp.set_pixel(at.x,at.y,Color(delta.x,delta.y,metres/30.,minf(1.,width*14.)))
  if detail==3:
   width*=sqrt(float(mini(12,n)))*.95
   scale*=1.58
   k=1 if k<3 else 3+(index%4)
  var tr=Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled_local(Vector3(width,scale,width)),Vector3(p.x,y-.001,p.y))
  groups[k].append(tr)
func scatter_local(key,detail):
 var groups=[]
 for i in 12:groups.append([])
 var edge=[1,2,3,6][detail]
 for y in edge:
  for x in edge:
   var cell=key*edge+Vector2i(x,y)
   populate(cell,groups,detail)
   if detail>=2 or cell.x<1 or cell.y<1 or cell.x>=1535 or cell.y>=1023:continue
   rng.seed=cell.x*51797+cell.y*127031
   for j in (105 if detail==0 else 32):
    var p=Vector2(cell)+Vector2(rng.randf(),rng.randf())
    if p.x>443.03 and p.x<446.:
     var q=(p-Vector2(443.,456.))*100.
     var lane=23.+smoothstep(8.,45.,q.x)*(6.*sin(q.x*.057)+3.*sin(q.x*.139))
     if absf(q.y-lane)<17. or q.distance_to(Vector2(284,23))<10.:continue
    if inlet and inlet.depth(p)>-.06:continue
    var alt=height(p)
    if alt<.002 or alt>13.:continue
    var k=rng.randi_range(7,9) if j<54 else 10
    if k==10 and grass==0:continue
    var s=rng.randf_range(.002,.011) if k<10 else rng.randf_range(.009,.027)
    var dims=Vector3.ONE*s
    if detail==0 and k<10:dims=Vector3(1.7,.76,1.35)*s
    if k==10:dims=Vector3(.34,.19,.34)*s
    groups[k].append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(dims),Vector3(p.x,alt-dims.y*.16,p.y)))
 return groups
func trees_at(cell):
 var g=[[],[],[],[],[],[],[]]
 populate(cell,g,0)
 var trees=[]
 for k in 7:
  for tr in g[k]:
   trees.append({"pos":Vector2(tr.origin.x,tr.origin.z),"kind":k,"transform":tr,"height":tr.basis.y.length()*(3.31 if k<3 else 2.74)})
 return trees
