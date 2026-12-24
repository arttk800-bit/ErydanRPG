"""Generate fitted outfits and three runtime meshes per body part."""
from pathlib import Path
import json
src=Path(__file__).with_name('sculpt.py').read_text()
exec(src[:src.index('groups=[];data=')]+src[src.index('metal='):src.index('def person(')])
groups=[]
heads=json.loads((root/'heads.json').read_text())
data=open(root/'armor.bin','wb')
def loft(rows,c,n=14):
 v=[(x+a*cos(i*tau/n),y+b*sin(i*tau/n),z) for z,x,y,a,b in rows for i in range(n)]
 f=[[k+i,k+(i+1)%n,k+n+(i+1)%n,k+n+i] for k in range(0,len(v)-n,n) for i in range(n)]
 add(v,f+[list(reversed(range(n))),list(range(len(v)-n,len(v)))],c)
def done():
 me=bpy.data.meshes.new(current);me.from_pydata(verts,[],faces)
 pal=list(dict.fromkeys(colors))
 for c in pal:me.materials.append(mat(c))
 for f,c in zip(me.polygons,colors):f.material_index=pal.index(c)
 me.update();ob=bpy.data.objects.new(current,me);s.collection.objects.link(ob)
 ob.parent=group;ob.location=pivot
 mod=ob.modifiers.new('Map LOD','DECIMATE');mod.use_collapse_triangulate=True
 me.calc_loop_triangles()
 counts=[]
 for level,limit in enumerate(([4700,1250,350] if current==group.name else [450,135,45])):
  mod.ratio=min(1.,limit/len(me.loop_triangles))
  bpy.context.view_layer.update()
  m=ob.evaluated_get(bpy.context.evaluated_depsgraph_get()).data;m.calc_loop_triangles()
  counts.append(len(m.loop_triangles))
  tag=current+str(level)
  data.write(tag.encode().ljust(24,b'\0')+struct.pack('<fffI',pivot.x,pivot.z,-pivot.y,len(m.loop_triangles)))
  for tri in m.loop_triangles:
   data.write(bytes.fromhex(pal[tri.material_index]))
   for k in reversed(tri.vertices):
    x,y,z=m.vertices[k].co;data.write(struct.pack('<fff',x,z,-y))
 ob.modifiers.remove(mod);print(current,counts)
def build(name,f,r):
 start(name);part(name)
 h=1.69 if f else 1.81
 t=h-1.81
 w=.9 if f else 1.
 coat=['812e32','365747','294968','5b463e'][2*f+r]
 cape=['9a3934','47604b','35577a','677044'][2*f+r]
 plate='774831' if r else '788593'
 rim='ae7341' if r else 'cdd6d6'
 skin='c08d69' if f else 'ab7553'
 a,b,eye=heads[f];add(a,b,skin)
 y=eye[1]+.067
 for d in (-1,1):
  x=abs(eye[0])*d
  ell((x,eye[1],eye[2]),(.014,.014,.014),bone,2)
  ell((x,eye[1]-.013,eye[2]),(.005,.003,.005),dark,2)
  rod((x*.55,eye[1]-.022,eye[2]+.018),(x*1.65,eye[1]-.012,eye[2]+.023),.005,.003,dark)
 # Quilted gambeson, cuirass, rolled collar, girdle
 body([(.747+t*.52,.24,.17,-.014),(.92+t*.53,.215,.149,-.01),(1.095+t,.165*w,.132,-.02),(1.35+t,.209*w,.15,-.02),(1.465+t,.23*w,.123,0),(1.535+t,.078,.084,y*.63)],coat,20)
 body([(.748+t*.52,.242,.173,-.014),(.775+t*.52,.24,.17,-.014)],gold,20)
 body([(1.04+t,.19*w,.151,-.022),(1.155+t,.173*w,.141,-.024),(1.32+t,.22*w,.174,-.024),(1.415+t,.229*w,.155,-.019),(1.48+t,.19*w,.114,-.01),(1.51+t,.1,.09,-.022)],plate,20)
 for z,rx,ry in [(1.112,.181,.148),(1.16,.178,.147),(1.207,.193,.158)]:
  body([(z+t,rx*w,ry,-.024),(z+.012+t,rx*w,ry,-.024)],rim,20)
 body([(1.012+t,.196*w,.16,-.021),(1.08+t,.191*w,.161,-.021)],dark,20)
 body([(1.454+t,.218*w,.142,-.017),(1.52+t,.146,.126,y*.6),(1.592+t,.11,.103,y)],cape,18)
 rod((0,-.179,1.05+t),(0,-.196,1.05+t),.037,.034,gold,8)
 rod((0,-.196,1.05+t),(0,-.2,1.05+t),.021,.021,dark,8)
 ell((-.166*w,-.127,1.01+t),(.059,.041,.08),leather,2)
 rod((-.166*w,-.167,1.025+t),(-.166*w,-.177,1.025+t),.011,.011,gold)
 # Back mantle
 loft([(.81+t,0,.197,.224,.036),(1.18+t,0,.143,.206,.051),(1.46+t,0,.094,.222,.063),(1.51+t,0,.04,.143,.065)],cape)
 for d in [-1,1]:
  rod((d*.162*w,-.105,1.46+t),(d*.162*w,-.136,1.46+t),.024,.022,gold,10)
  # Upper sleeves, segmented shoulders, cuffs and gloves
  A=Vector((.212*w*d,0,1.411+t));B=Vector((.295*w*d,-.026,1.148+t));C=Vector((.314*w*d,-.25,1.023+t))
  rod(A,B,.086*w,.061*w,coat,12)
  for j in range(3):
   ctr=A.lerp(B,j*.155);R=(.114-j*.007)*w
   loft([(ctr.z-.038,ctr.x,ctr.y,R,R*1.12),(ctr.z+.022,ctr.x,ctr.y,R*.9,R),(ctr.z+.083,ctr.x,ctr.y,R*.48,R*.52),(ctr.z+.089,ctr.x,ctr.y,.012,.014)],plate,12)
   rod(ctr-Vector((0,0,.041)),ctr-Vector((0,0,.03)),R*1.12,R*1.12,rim,12)
  ell(B,(.07,.073,.075),iron,2)
  rod(B,C,.07*w,.044*w,leather,12)
  rod(B.lerp(C,.16),B.lerp(C,.86),.073*w,.05*w,plate,12)
  for u in [.2,.78]:rod(B.lerp(C,u),B.lerp(C,u+.068),(.084-.036*u)*w,(.082-.036*u)*w,gold,12)
  ell(C,(.048,.062,.059),dark,2)
  for j in range(4):rod(C+Vector((-.026,-.036,.033-.019*j)),C+Vector((.027,-.036,.033-.019*j)),.012,.011,leather)
 # Headgear
 if r:
  for d in [-1,1]:
   loft([(1.52+t,.087*d,y,.057,.097),(1.68+t,.094*d,y,.034,.116),(1.768+t,.074*d,y,.048,.132),(1.833+t,.04*d,y,.049,.097)],cape)
  body([(1.53+t,.118,.092,y+.075),(1.764+t,.119,.1,y+.068),(1.85+t,.065,.066,y+.039)],cape)
  body([(1.751+t,.12,.156,y-.01),(1.81+t,.108,.13,y),(1.861+t,.046,.069,y+.03),(1.866+t,.019,.036,y+.043)],cape)
  for k in range(8):
   z=1.448-k*.044+t
   rod((-.13*w,-.18-k*.004,z),(-.105*w,-.19-k*.004,z-.044),.006,.006,gold)
  # Recurved bow, quiver, fletchings
  def limb(i):return (.314*w+.145*i+.155*i*i,-.258+.244*i*i-.057*i**8,1.023+t+.667*i)
  for i in range(-10,10):rod(limb(i/10),limb((i+1)/10),.018-.009*abs(i/10),.018-.009*abs((i+1)/10),'ba7640' if abs(i)>2 else dark)
  rod(limb(-1),limb(1),.0035,.0035,bone,5)
  a=Vector((.143,.21,.97+t));b=Vector((-.236,.203,1.54+t))
  rod(a,b,.055,.076,leather,12);rod(a.lerp(b,.93),b,.08,.08,gold,12)
  for i in range(6):
   q=b+Vector((.048*cos(i),.047*sin(i),.028*(i%3)))
   tip=q+Vector((-.124,0,.182))
   rod(q,tip,.005,.005,'d5b17b',5);rod(tip.lerp(q,.35),tip,.018,.009,bone if i%2 else red,5)
  rod((-.31*w,-.257,1.025+t),(-.31*w,-.56,.84+t),.025,.001,edge,4)
 else:
  body([(1.732+t,.115,.133,y),(1.795+t,.109,.126,y),(1.849+t,.063,.078,y),(1.877+t,.012,.019,y)],plate,18)
  body([(1.719+t,.141,.161,y),(1.742+t,.117,.137,y)],rim,18)
  body([(1.743+t,.118,.137,y),(1.76+t,.116,.135,y)],gold,18)
  for d in [-1,1]:
   ell((d*.095,y,1.663+t),(.02,.076,.094),iron,2)
   rod((0,-.202,1.305+t),(d*.12*w,-.161,1.404+t),.011,.005,gold)
  rod((0,y-.146,1.738+t),(0,y-.132,1.65+t),.017,.009,metal,6)
  # Sword and painted boss shield
  p=Vector((-.314*w,-.25,1.023+t));axis=Vector((-.19,-.59,.78)).normalized()
  def sword(a,b,r,R,c,n=8):rod(p+a*axis,p+b*axis,r,R,c,n)
  sword(-.15,.095,.019,.02,dark);sword(-.16,-.124,.039,.028,gold)
  q=p+axis*.094;rod(q+Vector((-.135,0,-.035)),q+Vector((.135,0,.035)),.017,.017,gold)
  sword(.105,.785,.041,.023,edge,4);sword(.785,.916,.023,.001,edge,4)
  ctr=Vector((.365*w,-.34,1.12+t));normal=Vector((.55,-.835,0));side=Vector((.835,.55,0))
  for j,(radius,col) in enumerate([(.356,dark),(.348,rim),(.323,coat),(.289,cape),(.137,gold),(.119,iron)]):
   rod(ctr+normal*(.012*j-.027),ctr+normal*(.012*j),radius,radius,col,32)
  for i in range(16):
   v=side*cos(i*pi/8)+Vector((0,0,sin(i*pi/8)))
   ell(ctr+normal*.026+v*.335,(.012,)*3,gold)
   if i%2==0:
    u=normal.cross(v)*.043
    a=ctr+normal*.044
    add([a+v*.1-u,a+v*.1+u,a+v*.278],[[0,1,2]],bone)
  ell(ctr+normal*.058,(.1,.1,.1),metal,2)
 done()
 for d in [-1,1]:
  x=.104*d
  part(name+('_L' if d<0 else '_R'),(x,0,.81+t*.5))
  def leg(rows,col):loft([(z*(1+t*.58),x*(1+.37*(1-z)),y,a*w,b) for z,y,a,b in rows],col,12)
  leg([(.39,0,.063,.069),(.54,-.019,.077,.082),(.687,-.012,.091,.111),(.85,-.016,.098,.126)],'443942' if r else '363640')
  leg([(.065,0,.061,.071),(.141,0,.057,.063),(.347,0,.078,.084),(.457,0,.076,.078)],leather)
  leg([(.412,0,.083,.086),(.47,0,.086,.092)],dark)
  leg([(.14,0,.061,.068),(.17,0,.066,.071)],dark)
  leg([(0,-.058,.075,.144),(.035,-.058,.075,.146)],'241e20')
  leg([(.032,-.058,.075,.144),(.081,-.062,.07,.131),(.132,-.011,.061,.076)],leather)
  if not r:
   leg([(.185,-.011,.064,.076),(.353,-.009,.081,.087),(.406,-.01,.082,.084)],metal)
   ell((x*1.18,-.077,.511*(1+t*.58)),(.078*w,.047,.09),plate,2)
  done()
for i,n in enumerate(['Warden','Ranger','Shieldmaiden','Huntress']):build(n,i//2,i%2)
data.close()
for i,g in enumerate(groups):
 g.location=((i-1.5)*1.44,0,0)
 g.rotation_euler.z=[.24,-.42,-.19,-.65][i]
exec(src[src.index('s.world=bpy.data.worlds'):src.index('bpy.ops.object.camera_add')])
bpy.ops.object.camera_add(location=(0,-12,2.4));cam=bpy.context.object;cam.rotation_euler=(Vector((0,0,.95))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=6.12;s.camera=cam
s.render.resolution_x=2592;s.render.resolution_y=1080;s.render.resolution_percentage=int(os.getenv('PCT',100));s.render.engine='CYCLES';s.cycles.samples=int(os.getenv('SAMPLES',24));s.cycles.use_denoising=False;s.view_settings.look='AgX - Medium High Contrast'
s.render.filepath='//Eirdan-Armory.png'
bpy.ops.wm.save_as_mainfile(filepath=str(out/'Eirdan-Armory.blend'),compress=True)
bpy.ops.render.render(write_still=True)
