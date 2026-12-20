"""AETHER. Blender 4.3 Cycles. Each collection is a separate orthographic master."""
import bpy as b, os, sys, random
from math import sin,cos,pi,sqrt
from mathutils import Vector
D=os.path.dirname(os.path.abspath(__file__))
quick='preview' in sys.argv
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.render.use_stamp_filename=False
sc.render.engine='CYCLES'
sc.cycles.samples=24 if quick else 192
sc.cycles.adaptive_threshold=.012
sc.cycles.use_denoising=False
sc.cycles.max_bounces=16
sc.cycles.transmission_bounces=12
sc.cycles.glossy_bounces=10
sc.cycles.sample_clamp_indirect=7
sc.render.resolution_x=sc.render.resolution_y=512
sc.render.resolution_percentage=42 if quick else 100
sc.render.film_transparent=True
sc.render.image_settings.file_format='PNG'
sc.render.image_settings.color_mode='RGBA'
sc.view_settings.view_transform='Khronos PBR Neutral'
sc.world=b.data.worlds.new("Charcoal cyclorama")
sc.world.use_nodes=True
sc.world.node_tree.nodes.get('Background').inputs[0].default_value=(.035,.044,.065,1)
b.ops.object.camera_add(location=(0,0,9))
cam=sc.camera=b.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=2
def area(name,pos,energy,w,h,rgb,angle=0):
 b.ops.object.light_add(type='AREA',location=pos)
 ob=b.context.object; ob.name=name
 ob.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 ob.rotation_euler.rotate_axis('Z',angle)
 ob.data.shape='RECTANGLE'; ob.data.energy=energy*.36; ob.data.color=rgb; ob.data.size=w; ob.data.size_y=h
area("Softbox",(-3,4,4),330,3.8,1.3,(1,.96,.93),-.25)
area("Strip left",(-4,.4,1),90,.38,3.3,(.76,.86,1),.2)
area("Rim",(3,2,-1),195,.56,4,(.85,.94,1),-.4)
area("Transmitted",(1,-4,-3),300,3,.8,(1,.93,.8))
area("Specular",(1,4,3),45,.5,.5,(1,1,1))
area("Board bounce",(-1.5,-1.7,-4),90,3,3,(.8,.89,1))
def mat(name,rgb,trans,ior=1.6,rough=.052,metal=.07,em=.032,coat=.25):
 m=b.data.materials.new(name);m.use_nodes=True
 p=m.node_tree.nodes['Principled BSDF']
 for k,v in {'Base Color':(*rgb,1),'Transmission Weight':trans,'IOR':ior,'Roughness':rough,'Metallic':metal,'Coat Weight':coat,'Coat Roughness':.085,'Emission Color':(*rgb,1),'Emission Strength':em}.items(): p.inputs[k].default_value=v
 return m
def mesh(name,verts,faces,m,smooth=False,bev=0):
 d=b.data.meshes.new(name);d.from_pydata(verts,[],faces);d.update()
 ob=b.data.objects.new(name,d);sc.collection.objects.link(ob)
 d.materials.append(m)
 b.context.view_layer.objects.active=ob
 ob.select_set(True);b.ops.object.mode_set(mode='EDIT');b.ops.mesh.select_all(action='SELECT');b.ops.mesh.normals_make_consistent(inside=False);b.ops.object.mode_set(mode='OBJECT');ob.select_set(False)
 if smooth:
  for p in d.polygons:p.use_smooth=True
 if bev:
  mod=ob.modifiers.new('Polished edge','BEVEL');mod.width=bev;mod.segments=4;mod.harden_normals=True
  wn=ob.modifiers.new('Facet normals','WEIGHTED_NORMAL');wn.keep_sharp=True
 return ob
def gem(name,xy,layers,m,bevel,split=False):
 n=len(xy);verts=[];faces=[list(range(n))]
 for i,(r,z,offset) in enumerate(layers):
  for j,(x,y) in enumerate(xy):
   u,v=xy[(j+1)%n]
   verts.append((r*(x*(1-offset)+u*offset),r*(y*(1-offset)+v*offset),z))
   if i:
    a=(i-1)*n+j;c=(i-1)*n+(j+1)%n
    if split and offset!=layers[i-1][2]:
     if offset>layers[i-1][2]:faces.extend([(a,c,a+n),(c,c+n,a+n)])
     else:faces.extend([(a,c,c+n),(a,c+n,a+n)])
    else:faces.append((a,c,c+n,a+n))
 faces.append(list(range(len(verts)-n,len(verts)))[::-1])
 obj=mesh(name,verts,faces,m,bev=bevel)
 if name.startswith('Obsidian'): return obj
 for factor in [.45,.75,1.08,1.36]:
  zone=m.copy()
  bs=zone.node_tree.nodes['Principled BSDF']
  c=bs.inputs['Base Color'].default_value[:3]
  bs.inputs['Base Color'].default_value=tuple(min(1,v*factor) for v in c)+(1,)
  bs.inputs['Emission Strength'].default_value=max(0,(factor-.74)*.31)
  obj.data.materials.append(zone)
 for i,face in enumerate(obj.data.polygons):
  if face.center.z>.042:
   f=face.normal
   level=(.5-.54*f.x+.53*f.y+.245*cos(i*4.9))
   face.material_index=1+int(max(0,min(3,level*3.35)))
 return obj
def lathe(name,func,m,N=100,K=96):
 verts=[];faces=[]
 for i in range(N+1):
  for j in range(K):
   verts.append(func(.0001+.9998*i/N,j*pi*2/K))
   if i:
    p=(i-1)*K+j;q=(i-1)*K+(j+1)%K
    faces.append((p,q,q+K,p+K))
 faces.extend([list(range(K)),list(range(N*K,N*K+K))])
 return mesh(name,verts,faces,m,True)
def sphere(name,pos,r,m,quality=24):
 b.ops.mesh.primitive_uv_sphere_add(segments=quality*2,ring_count=quality,radius=r,location=pos)
 ob=b.context.object;ob.name=name;ob.data.materials.append(m)
 for p in ob.data.polygons:p.use_smooth=True
 return ob
def card(name,pos,w,h,intensity,color=(1,1,1),angle=0):
 b.ops.mesh.primitive_plane_add(size=2,location=pos)
 ob=b.context.object;ob.name=name
 ob.rotation_euler=(-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 ob.rotation_euler.rotate_axis('Z',angle)
 ob.scale=(w*.5,h*.5,1);ob.visible_camera=False;ob.visible_shadow=False;ob.visible_diffuse=False
 m=b.data.materials.new(name);m.use_nodes=True;nt=m.node_tree;nt.nodes.clear()
 p=nt.nodes.new("ShaderNodeEmission");p.inputs[0].default_value=(*color,1);p.inputs[1].default_value=intensity
 nt.links.new(p.outputs[0],nt.nodes.new("ShaderNodeOutputMaterial").inputs[0]);ob.data.materials.append(m)
card("North silk",(-3,4,3.8),4.6,1.3,9,(1,.97,.94),.22)
card("Blue rim",(-4,.85,-2),.9,5,4,(.7,.88,1))
card("Stripbox",(3,-1.3,0),1.1,3.6,4)
card("Rear silk",(1.4,-3,-4),6.8,2.4,6,(1,.88,.62),.1)
card("Sky",(-2,1.2,-4),1.85,4,2,(.66,.86,1),.85)
card("Foot",(-1,-5,2),1,2.2,1.2)
groups=[]
def start(name):
 col=b.data.collections.new(name);sc.collection.children.link(col)
 groups.append(col)
def finish():
 for o in list(sc.collection.objects):
  if o.type=='MESH' and o.visible_camera:
   groups[-1].objects.link(o);sc.collection.objects.unlink(o)
start("Ignis")
gem("Ruby • six-point rose",[(0,.86),(-.70,.432),(-.81,-.32),(0,-.84),(.81,-.32),(.70,.432)],[(.08,-.66,0),(.68,-.31,.5),(.99,-.036,0),(1,.028,0),(.85,.244,.5),(.42,.407,0)],mat("Corundum",(.95,.035,.092),.89,1.76),.016,True)
finish()
start("Terra")
gem("Emerald • octagonal step",[(-.46,.77),(-.755,.45),(-.755,-.45),(-.46,-.77),(.46,-.77),(.755,-.45),(.755,.45),(.46,.77)],[(.17,-.62,0),(.67,-.31,0),(.94,-.11,0),(1,-.027,0),(1,.028,0),(.91,.142,0),(.69,.274,0),(.57,.306,0)],mat("Beryl",(.028,.76,.405),.87,1.58),.014)
finish()
start("Aqua")
def drop(t,a):
 r=.716*sqrt(1-(2*t-1)**2)*t**.755*1.387
 return (r*cos(a),.89-1.76*t,.89*r*sin(a))
lathe("Liquid glass • pear",drop,mat("Water",(.034,.32,.985),.926,1.46,.095,.035,.085,.29))
air=mat("Capillary air",(.56,.93,1),.92,1.16,.038)
for x,y,z,r in [(.29,-.34,.455,.077),(.155,-.49,.45,.042),(.35,-.19,.47,.029),(-.22,.19,.32,.022)]:sphere("Suspended bubble",(x,y,z),r,air)
finish()
start("Solaris")
sphere("Sun • outer shell",(0,0,0),.78,mat("Honey",(.99,.559,.046),.91,1.50,.042,.044,.037),80)
sphere("Resin heart",(0,0,.01),.502,mat("Sunlight",(1,.52,.034),.43,1.29,.18,.07,.40),56)
rng=random.Random(137)
fleck=mat("Native inclusion",(1,.66,.23),.09,1.45,.14,.67,.67)
for i in range(58):
 a=rng.uniform(-pi,pi);d=rng.uniform(.39,.714)
 pos=(d*cos(a),d*sin(a),sqrt(.745**2-d**2)*rng.uniform(.4,.96))
 ob=sphere("Mica",pos,rng.uniform(.004,.024),fleck,6);ob.scale=(1.68,.7,.42);ob.rotation_euler[2]=a+.5
finish()
start("Aether")
gem("Amethyst • lozenge",[(0,.94),(-.694,0),(0,-.94),(.694,0)],[(.10,-.62,.5),(.76,-.28,.5),(.996,-.045,0),(1,.03,0),(.82,.242,0),(.85,.34,.5),(.16,.51,0)],mat("Purple quartz",(.503,.133,1),.785,1.602,.054,.072,.058),.014,True)
finish()
start("Luna")
moon=mat("Nacre",(.65,.82,.99),.11,1.49,.204,.22,.22,.36)
nt=moon.node_tree;p=nt.nodes['Principled BSDF']
layer=nt.nodes.new("ShaderNodeLayerWeight");layer.inputs['Blend'].default_value=.32
ramp=nt.nodes.new("ShaderNodeValToRGB");cr=ramp.color_ramp
cr.elements[0].color=(.76,.872,.994,1);cr.elements[1].color=(1,.71,.46,1)
for k,c in [(.21,(.59,.77,1,1)),(.45,(.34,.445,.7,1)),(.68,(.78,.555,.79,1)),(.87,(.48,.9,1,1))]:cr.elements.new(k).color=c
nt.links.new(layer.outputs['Facing'],ramp.inputs[0]);nt.links.new(ramp.outputs[0],p.inputs['Base Color'])
layer.location=(-760,350);ramp.location=(-520,350)
def crescent(t,a):
 theta=1.17+t*4.85
 r=.352*sin(pi*t)**.86
 u=.865-r+r*cos(a)
 return (.005+u*cos(theta),.035+u*sin(theta),r*.76*sin(a))
lathe("Moon • nacre",crescent,moon,160,80)
finish()
start("Obsidian")
gem("Obsidian seam",[(-.66,.86),(-.91,.54),(-.91,-.6),(-.55,-.89),(.6,-.89),(.91,-.65),(.91,.55),(.65,.86)],[(.8,-.4,0),(1,0,0),(.85,.23,0),(.54,.335,.5),(.22,.38,0)],mat("Obsidian",(.045,.054,.086),.22,1.52,.244,.56,0,.055),.026,True)
finish()
for i,g in enumerate(groups):
 for h in groups: h.hide_render=h.hide_viewport=(h!=g)
 sc.render.filepath=os.path.join(D,'proofs' if quick else 'masters',g.name+'.png')
 if not quick and i==0:
  sc.render.filepath='//masters/Ignis.png'
  b.ops.wm.save_as_mainfile(filepath=os.path.join(D,'AETHER.blend'))
 b.ops.render.render(write_still=True)
