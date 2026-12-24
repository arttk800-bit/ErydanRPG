"""blender -b --factory-startup -P sculpt.py. Build the editable source and runtime meshes."""
from pathlib import Path
import bpy,bmesh,math,struct,os
from math import sin,cos,pi,tau
from mathutils import Vector,Matrix
root=Path(__file__).resolve().parent
out=Path(os.environ.get("EIRDAN_ART",str(root.parent)))
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
s=bpy.context.scene
palette={}
def mat(h):
 if h not in palette:
  m=bpy.data.materials.new(h);m.diffuse_color=tuple((x/255)**2.2 for x in bytes.fromhex(h))+(1,);m.roughness=.69;palette[h]=m
 return palette[h]
def part(name,origin=(0,0,0)):
 global verts,faces,colors,pivot,current
 current=name;pivot=Vector(origin);verts=[];faces=[];colors=[]
def add(v,f,col):
 i=len(verts);verts.extend([Vector(q)-pivot for q in v]);faces.extend([[i+j for j in q] for q in f]);colors.extend([col]*len(f))
def ell(p,d,col,det=1,rot=0):
 bm=bmesh.new();bmesh.ops.create_icosphere(bm,subdivisions=det,radius=1);bm.verts.index_update()
 tr=Matrix.Rotation(rot,3,'X')@Matrix.Diagonal(Vector(d))
 add([tr@v.co+Vector(p) for v in bm.verts],[[v.index for v in f.verts] for f in bm.faces],col);bm.free()
def rod(a,b,r,R,col,n=7):
 a,b=Vector(a),Vector(b);axis=(b-a).normalized();u=axis.orthogonal().normalized();v=axis.cross(u)
 vs=[p+k*(u*cos(tau*i/n)+v*sin(tau*i/n)) for p,k in [(a,r),(b,R)] for i in range(n)]
 add(vs,[[i,(i+1)%n,n+(i+1)%n,n+i] for i in range(n)]+[list(reversed(range(n))),list(range(n,n*2))],col)
def body(levels,col,n=10):
 vs=[(w*cos(tau*i/n),y+d*sin(tau*i/n),z) for z,w,d,y in levels for i in range(n)]
 f=[[k+i,k+(i+1)%n,k+n+(i+1)%n,k+n+i] for k in range(0,len(vs)-n,n) for i in range(n)]
 add(vs,f+[list(reversed(range(n))),list(range(len(vs)-n,len(vs)))],col)
def obj():
 me=bpy.data.meshes.new(current);me.from_pydata(verts,[],faces)
 pal=list(dict.fromkeys(colors))
 for c in pal:me.materials.append(mat(c))
 for f,c in zip(me.polygons,colors):f.material_index=pal.index(c)
 me.update();ob=bpy.data.objects.new(current,me);s.collection.objects.link(ob)
 ob.parent=group;ob.location=pivot
 me.calc_loop_triangles()
 data.write(current.encode().ljust(24,b'\0')+struct.pack('<fffI',pivot.x,pivot.z,-pivot.y,len(me.loop_triangles)))
 for tri in me.loop_triangles:
  data.write(bytes.fromhex(pal[tri.material_index]))
  for k in reversed(tri.vertices):
   x,y,z=me.vertices[k].co
   data.write(struct.pack('<fff',x,z,-y))
def start(name):
 global group
 group=bpy.data.objects.new(name,None);s.collection.objects.link(group);groups.append(group)
groups=[];data=open(root/'figures.bin','wb')
metal='87929a';edge='c8c9bc';iron='404b55';leather='633927';dark='30231f';gold='cc984b';red='a33c32';black='191b21';bone='e3cd9c'
def person(idx,name,female=False,gob=False):
 start(name);variant=idx%2;part(name)
 skin=('78874a' if not variant else '77825c') if gob else ('c28865' if not variant else 'a26449')
 coat=['883332','315761','276052','794457','6b3930','443748'][idx]
 h=1.48 if gob else 1.55 if female else 1.59
 hair=['573425','28211c','a34b29','352627','392d27','392d27'][idx]
 waist=.155 if female else .19
 shoulder=.238 if female else .27
 body([(.57,.276,.193,.026),(.8,.243,.18,.0),(1.02,waist,.138,0),(1.27,shoulder,.155,-.02),(1.37,.184,.137,-.01)],coat)
 body([(.58,.278,.194,.026),(.615,.275,.194,.026)],gold)
 body([(.945,waist+.029,.16,0),(1.038,waist+.022,.15,0)],dark)
 ell((0,-.153,.99),(.063,.022,.045),gold)
 for j in [-1,1]:
  ell((j*.215,.016,.918),(.071,.098,.107),leather)
  x=shoulder*j
  elbow=(x*1.35,-.061,1.04);hand=(j*.32,-.29,.94)
  rod((x,-.01,1.28),elbow,.103,.08,coat)
  rod(elbow,hand,.086,.057,leather)
  rod((x*1.35,-.093,1.023),(j*.327,-.237,.965),.093,.071,iron if not variant else dark)
  ell(hand,(.068,.068,.075),dark,2)
  ell((x,.0,1.281),(.144,.178,.128),iron if not variant else leather,2)
  ell((x,-.02,1.321),(.147,.18,.107),metal if not variant else '986039')
 if not variant:
  body([(1.064,waist+.04,.159,-.008),(1.235,shoulder+.004,.197,-.012),(1.34,.212,.155,0)],iron)
  rod((-.178,-.161,1.31),(.127,-.185,1.079),.032,.03,leather)
  ell((0,-.199,1.236),(.046,.025,.054),gold)
 else:
  rod((-.18,-.11,1.32),(.172,-.136,1.03),.033,.032,leather)
  rod((-.178,.19,.86),(-.21,.19,1.54),.081,.102,dark)
  for j in range(4):rod((-.24+.034*j,.19,1.49),(-.26+.034*j,.18,1.68+.037*(j%3)),.011,.019,bone)
 rod((0,0,1.31),(0,-.05,h),.104,.097,skin)
 ell((0,0,1.378),(.25,.213,.088),coat,2)
 y=-.119 if gob else -.067
 ell((0,y,h),(.195 if gob else .157,.167,.189),skin,2)
 ell((0,y-.065,h-.066),(.137 if gob else .11,.125,.11),skin)
 for j in [-1,1]:
  ell((j*.062,y-.152,h+.014),(.033,.023,.017),black)
  rod((j*.016,y-.171,h+.033),(j*.109,y-.112,h+.061),.021,.015,hair,5)
  if gob:
   rod((j*.144,y,h+.01),(j*.386,y+.062,h+.145),.096,.008,skin)
   rod((j*.082,y-.17,h-.098),(j*.108,y-.227,h-.013),.027,.001,bone,5)
 ell((0,y-.154,h-.023),(.047,.094 if gob else .046,.048),skin)
 if female:
  ell((0,y+.045,h+.069),(.18,.179,.168),hair,2)
  for j in [-1,1]:rod((j*.137,y,h+.08),(j*.142,y-.041,h-.145),.051,.019,hair)
  for k in range(6):ell((.02*(-1)**k,y+.197+.02*k,h-.07*k),(.077-k*.006,.072,.089),hair)
  rod((0,y+.089,h+.16),(0,y+.18,h+.26),.086,.072,hair)
 elif not gob:
  ell((0,y-.097,h-.099),(.141,.117,.13),hair,2)
  rod((0,y-.143,h-.158),(0,y-.166,h-.257),.082,.015,hair)
 if not variant and not female:
  ell((0,y,h+.088),(.196,.204,.161),metal,2)
  rod((0,y,h+.04),(0,y,h+.08),.217,.189,iron,10)
  rod((0,y-.201,h+.068),(0,y-.212,h-.052),.024,.016,metal,5)
  if gob:
   for j in [-1,1]:rod((.123*j,y,h+.163),(.232*j,y,h+.336),.058,.002,bone)
 elif not female:
  ell((0,y+.062,h+.097),(.195,.204,.18),coat,2)
  rod((0,y+.102,h),(0,.147,1.371),.168,.217,coat)
 if not variant:
  rod((-.334,-.323,.978),(-.334,-.384,.978),.319,.323,edge,12)
  rod((-.334,-.384,.978),(-.334,-.409,.978),.29,.29,coat,12)
  rod((-.334,-.412,.978),(-.334,-.435,.978),.108,.072,gold,9)
  rod((.30,-.295,.06),(.343,-.293,1.968),.024,.018,leather)
  rod((.343,-.293,1.94),(.351,-.293,2.24),.057,.001,edge,5)
 else:
  pts=[(.32,-.12,.315),(.32,-.32,.67),(.32,-.35,.96),(.32,-.32,1.26),(.32,-.12,1.651)]
  for a,b in zip(pts,pts[1:]):rod(a,b,.025,.02,'aa7244')
  rod(pts[0],pts[-1],.005,.005,bone,4)
 obj()
 for j in [-1,1]:
  x=.122*j;part(name+('_L' if j<0 else '_R'),(x,0,.76))
  rod((x,0,.78),(x,-.028,.432),.113,.088,'463936')
  rod((x,-.02,.459),(x,.0,.111),.093,.068,leather)
  rod((x,-.025,.426),(x,-.021,.374),.103,.097,dark)
  ell((x,-.062,.087),(.095,.167,.087),dark,2)
  obj()
def animal(name,bear,pale):
 start(name);part(name)
 fur,light,back=[('645e56','b2a488','39383a'),('bcbbb1','e2ddcb','787c80'),('65412b','9e7042','452d22'),('323039','99714c','202025')][int(bear)*2+int(pale)]
 B=int(bear);z=.62+.28*B;scale=1.+.42*B
 ell((0,0,z),(.198*scale,.565*scale,.253*scale),fur,2)
 ell((0,-.325*scale,z+.051),(.228*scale,.327*scale,.319*scale),back,2)
 ell((0,.365*scale,z-.032),(.192*scale,.26*scale,.25*scale),fur,2)
 ell((0,-.45*scale,z+.14),(.23*scale,.257*scale,.28*scale),fur,2,.34)
 y=-.642*scale;H=z+.237-.071*B
 ell((0,y,H),(.198*scale,.218*scale,.202*scale),fur,2)
 rod((0,y-.089,H-.04),(0,y-.398,H-.089),.132*scale,.081*scale,light)
 ell((0,y-.401,H-.062),(.082*scale,.058,.063),black,2)
 rod((0,y-.12,H-.128),(0,y-.343,H-.155),.08,.054,back)
 for j in [-1,1]:
  ell((j*.104*scale,y-.18*scale,H+.04),(.043,.032,.039),black)
  ell((j*.111*scale,y-.201*scale,H+.043),(.016,.017,.016),gold)
  if bear:ell((j*.187,y+.074,H+.241),(.092,.066,.102),back,2)
  else:rod((j*.117,y+.062,H+.108),(j*.178,y+.073,H+.324),.094,.004,back,5)
  for k in range(3):
   rod((j*.145*scale,y+.12+k*.105,H-.008),(j*.239*scale,y+.233+k*.126,H-.16-.042*k),.105,.007,back if k==1 else fur,5)
 if not bear:
  rod((0,.492,z),(.041,.81,z-.14),.075,.117,back)
  rod((.041,.81,z-.14),(.053,1.08,z-.392),.121,.031,light if pale else fur)
 obj()
 for j in [-1,1]:
  part(name+('_L' if j<0 else '_R'),(0,0,z))
  for front in [True,False]:
   x=(j if front else -j)*.116*scale;Y=(-.36 if front else .34)*scale
   knee=(x,Y+(.044 if front else -.121),z*.61)
   heel=(x,Y+(.02 if front else .119),z*.27)
   rod((x,Y,z),knee,(.111+.032*B)*scale,(.071+.045*B)*scale,fur)
   rod(knee,heel,(.074+.042*B)*scale,(.055+.036*B)*scale,back if bear else fur)
   rod(heel,(x,Y,.081),(.05+.048*B)*scale,(.046+.046*B)*scale,back if bear else light)
   ell((x,Y-.049,.064),((.076+.037*B)*scale,(.112+.03*B)*scale,.066+.024*B),back if bear else light,2)
  obj()
for i,n in enumerate(['Warden','Ranger','Shieldmaiden','Huntress','GoblinGuard','GoblinScout']):person(i,n,i in (2,3),i>3)
for i,n in enumerate(['Wolf','SnowWolf','BrownBear','BlackBear']):animal(n,i>=2,i%2)
start('Wayfarer');part('Wayfarer')
for i in range(-5,5):
 a=i/5;b=(i+1)/5
 def rim(t,k=1):return (k*1.04*(1-.955*t*t),t*3,.74+.63*t**4)
 def keel(t):return (0,t*3,-.24+.56*t**4)
 for j in [-1,1]:
  def band(t,d):return Vector(rim(t,j)).lerp(Vector(keel(t)),d)
  for level in range(5):
   u=level*.2;v=u+.2
   add([band(a,u),band(b,u),band(b,v),band(a,v)],[[0,1,2,3]],['ae7343','784128','633620','814727','432319'][level])
  rod(rim(a,j),rim(b,j),.059,.059,'c99a59',5)
 add([rim(a),rim(a,-1),rim(b,-1),rim(b)],[[0,1,2,3]],'996139')
for j in [-1,1]:
 rod((0,j*2.7,.34),(0,j*3.1,1.93),.123,.067,leather)
 for i in range(-3,4):
  x,y,z=rim(i/5,j)
  rod((x,y,z-.19),(x+j*.08,y,z-.19),.218,.218,red if i%2 else iron,9)
  rod((x+j*.08,y,z-.19),(x+j*.113,y,z-.19),.071,.068,gold)
 rod((0,-.15,4.63),(0,2.95*j,1.27),.017,.017,dark,5)
rod((0,-.15,.66),(0,-.15,5.08),.094,.055,leather)
rod((-1.94,-.19,4.59),(1.94,-.19,4.59),.057,.042,leather)
for i in range(9):
 for k in range(7):
  def cloth(I,K):
   t=K/7;s=I/9*2-1
   return (1.79*s*(1-.13*t),-.21-.68*sin(t*pi)+.14*s*s*t,4.58-2.67*t+.29*t*s*s)
  add([cloth(i,k),cloth(i+1,k),cloth(i+1,k+1),cloth(i,k+1)],[[0,1,2,3]],red if i%2==0 else 'dfd1a7')
add([(0,-.15,5.03),(0,-.15,4.68),(0,1.31,4.79)],[[0,1,2]],red)
obj();data.close()
# Studio staging
for i,g in enumerate(groups[:10]):
 row=0 if i<6 else 1
 g.location=((i-2.5)*1.69 if i<6 else (i-7.5)*2.56,1.75 if i<6 else -1.84,0)
 g.rotation_euler.z=(-.42 if i<3 and i<6 else .49) if i<6 else (1.05 if i<8 else -.95)
groups[-1].location=(10,0,0)
s.world=bpy.data.worlds.new("Sky");s.world.use_nodes=True;s.world.node_tree.nodes['Background'].inputs[0].default_value=(.235,.292,.39,1)
bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.024));bpy.context.object.data.materials.append(mat('343f42'))
for loc,w,col in [((-4,-5,7),1340,(1,.82,.63)),((3,4,6),1800,(.72,.84,1)),((4,-4,4),465,(.83,.91,1))]:
 bpy.ops.object.light_add(type='AREA',location=loc);l=bpy.context.object;l.data.energy=w;l.data.shape='DISK';l.data.size=5;l.data.color=col;l.rotation_euler=(-Vector(loc)).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=(0,-16,6.85));camera=bpy.context.object;camera.rotation_euler=(Vector((0,.12,.87))-camera.location).to_track_quat('-Z','Y').to_euler();camera.data.type='ORTHO';camera.data.ortho_scale=10.61;s.camera=camera
s.render.resolution_x=1728;s.render.resolution_y=930;s.render.resolution_percentage=100;s.render.engine='CYCLES';s.cycles.samples=24;s.cycles.use_denoising=False;s.view_settings.look='AgX - Medium High Contrast'
s.render.filepath='//Eirdan-Cast.png'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Eirdan-Cast.blend'),compress=True)
bpy.ops.render.render(write_still=True)
