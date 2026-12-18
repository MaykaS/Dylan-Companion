"""Run with Blender 4.5 --background --factory-startup --python tools/standin.py"""
import bpy as b
from math import sin, cos, pi
from pathlib import Path
root = Path(__file__).resolve().parents[1]
ops = b.ops
ops.wm.read_factory_settings(use_empty=True)
scene = b.context.scene
scene.render.fps = 30
scene.frame_end = 240
ops.object.armature_add(enter_editmode=True)
rig = b.context.object
bones = rig.data.edit_bones
bones.remove(bones[0])

def bone(name, p, parent=None):
    a = bones.new(name)
    a.head = p
    a.tail = (p[0], p[1], p[2]+.06)
    if parent:
        a.parent = bones[parent]

bone('Root',(0,0,0))
bone('Chest',(0,-.18,.47),'Root')
bone('Head',(0,-.34,.64),'Chest')
bone('Jaw',(0,-.41,.657),'Head')
bone('Tail',(0,.29,.48),'Root')
for i,s in enumerate([-1,1]):
    bone('Ear'+str(i),(s*.087,-.37,.754),'Head')
    bone('Eye'+str(i),(s*.052,-.462,.724),'Head')
    for j,y in enumerate([-.205,.22]):
        name = ('Front','Rear')[j]+str(i)
        for k,(z,d) in enumerate([(.49,0),(.285,(-.02 if j else .04)),(.103,(.083 if j else 0)),(.04,0)]):
            bone(name+str(k),(s*.087,y+d,z),name+str(k-1) if k else 'Root')
ops.object.mode_set(mode='OBJECT')

def mat(name,c,rough=.83):
    m=b.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes['Principled BSDF'].inputs
    p['Base Color'].default_value=(*c,1)
    p['Roughness'].default_value=rough
    return m

cream=mat('Ivory',(.79,.77,.722))
tan=mat('Honey',(.57,.351,.205))
ear=mat('Caramel',(.41,.24,.148))
black=mat('Leather',(.015,.012,.013),.36)
brown=mat('Iris',(.095,.037,.012),.18)
pink=mat('Tongue',(.73,.185,.215),.43)
white=mat('Glint',(1,1,1))
# Closed elliptical sections along vertical or longitudinal axis.
def loft(rows,m=cream,parent='Head',long=False):
    v=[]; f=[]; weights={}
    for k,(x,y,z,w,r,*bind) in enumerate(rows):
        for n in range(16):
            a=n*pi/8
            v.append((x+w*cos(a),y+(0 if long else r*sin(a)),z+(r*sin(a) if long else 0)))
            weights.setdefault(bind[0] if bind else parent,[]).append(len(v)-1)
            if k:
                h=(k-1)*16+n
                t=(k-1)*16+(n+1)%16
                f.append((h,t,t+16,h+16))
    f.extend([tuple(reversed(range(16))),tuple(range(len(v)-16,len(v)))])
    mesh=b.data.meshes.new(m.name)
    mesh.from_pydata(v,[],f)
    if long: mesh.flip_normals()
    obj=b.data.objects.new(m.name,mesh)
    scene.collection.objects.link(obj)
    obj.parent=rig
    mesh.materials.append(m)
    if long:
        mesh.materials.append(tan)
        for face in mesh.polygons:
            x,y,z=face.center
            face.material_index=int(y>-.18 and z>.472+.04*sin(20*y)+.014*sin(32*x))
    for p in mesh.polygons:p.use_smooth=True
    for name,ids in weights.items():obj.vertex_groups.new(name=name).add(ids,1,'REPLACE')
    obj.modifiers.new('Smooth','SUBSURF').render_levels=2
    obj.modifiers[0].levels=2
    if long:
        b.context.view_layer.objects.active=obj
        ops.object.modifier_apply(modifier='Smooth')
        for face in obj.data.polygons:
            x,y,z=face.center
            edge=.445+.066*cos(15*y)+.017*sin(31*y+8*x)+.01*sin(46*y)
            edge+=max(0,-.1-y)*1.24
            face.material_index=int(z>edge)
    obj.modifiers.new('Skin','ARMATURE').object=rig

def oval(x,y,z,w,d,h,m=cream,parent='Head'):
    loft([(x,y,z+h*sin(t*pi/10),w*cos(t*pi/10),d*cos(t*pi/10)) for t in range(-5,6)],m,parent)

loft([(0,-.335,.44,.04,.06),(0,-.26,.436,.145,.189),(0,-.13,.426,.154,.178),(0,.09,.458,.109,.118),(0,.232,.444,.146,.146,'Root'),(0,.34,.436,.082,.098,'Root'),(0,.358,.44,.02,.02,'Root')],cream,'Chest',True)
loft([(0,-.24,.353,.082,.077),(0,-.238,.49,.143,.157),(0,-.286,.57,.129,.142),(0,-.338,.674,.087,.098,'Head'),(0,-.368,.73,.07,.08,'Head')],cream,'Chest')
loft([(0,-.398,.607,.052,.058),(0,-.39,.649,.107,.102),(0,-.386,.71,.121,.112),(0,-.376,.791,.098,.091),(0,-.374,.821,.045,.049)])
lip=mat('Lip',(.026,.014,.018),.62)
nostril=mat('Nares',(.003,.002,.004),.96)
oval(0,-.483,.65,.058,.086,.033,lip,'Jaw')
oval(0,-.488,.622,.049,.074,.019,cream,'Jaw')
loft([(0,-.565,.598,.016,.006),(0,-.566,.608,.029,.012),(0,-.562,.626,.032,.018),(0,-.534,.643,.033,.034)],pink,'Jaw')
oval(0,-.577,.615,.0017,.002,.016,ear,'Jaw')
loft([(0,-.596,.687,.026,.018),(0,-.562,.681,.055,.037),(0,-.501,.684,.064,.043),(0,-.446,.702,.068,.066),(0,-.417,.721,.065,.062)],cream,'Head',True)
loft([(0,-.592,.679,.016,.012),(0,-.596,.692,.035,.022),(0,-.591,.713,.04,.023),(0,-.586,.723,.025,.017)],black)
for side in [-1,1]:
    oval(side*.017,-.612,.704,.009,.005,.007,nostril)
    oval(side*.028,-.55,.678,.033,.042,.029)
    for n in range(4):
        oval(side*(.046+.003*(n%2)),-.574+.008*n,.672+.006*(n%2),.002,.002,.002,ear)
    oval(side*.045,-.537,.642,.005,.007,.01,white)
for i,s in enumerate([-1,1]):
    eye='Eye'+str(i)
    oval(s*.052,-.462,.724,.021,.012,.016,black,eye)
    oval(s*.052,-.471,.725,.015,.009,.014,brown,eye)
    oval(s*.051,-.478,.725,.009,.004,.011,black,eye)
    oval(s*.046,-.482,.731,.0036,.002,.0036,white,eye)
    oval(s*.07,-.381,.753,.042,.085,.054,tan)
    loft([(s*.15,-.374,.635,.011,.016),(s*.143,-.37,.67,.017,.045),(s*.132,-.366,.723,.026,.068),(s*.109,-.37,.785,.04,.052),(s*.081,-.37,.795,.022,.023)],ear,'Ear'+str(i))
    for j,y in enumerate([-.205,.22]):
        name=('Front','Rear')[j]+str(i)
        x=s*.087
        oval(x,y-.022,.033,.044,.066,.034,cream,name+'3')
        for a in [-1,0,1]:oval(x+a*.024,y-.065,.025,.018,.029,.024,cream,name+'3')
        rows=[(.026,0,.026,.032,3),(.094,.045 if j else 0,.024,.027,2),(.145,.056 if j else .005,.026,.03,1),(.23,.023 if j else .027,.034,.046,1),(.286,-.027 if j else .039,.044,.065,0),(.39,0,.073,.118 if j else .078,0),(.49,0,.066,.089,0),(.544,0,.032,.04,0)]
        loft([(x,y+d,z,w,r,name+str(k)) for z,d,w,r,k in rows])
loft([(0,.275,.45,.028,.03),(0,.382,.488,.054,.074),(0,.444,.579,.069,.092),(0,.421,.695,.081,.111),(0,.35,.762,.074,.115),(0,.267,.786,.047,.085),(0,.193,.771,.014,.019)],cream,'Tail')
# Seeded tapered strands skinned to the nearest supporting joint.
from random import Random
from mathutils import Vector
rng=Random(401)
verts=[]; faces=[]; normals=[]; colors=[]; groups={}
b.context.view_layer.update()
deps=b.context.evaluated_depsgraph_get()
for obj in list(scene.objects):
    if obj.type!='MESH' or obj.data.materials[0] not in (cream,ear,tan):continue
    mesh=obj.evaluated_get(deps).data
    mesh.calc_loop_triangles()
    for tri in mesh.loop_triangles:
        a,c,d=[mesh.vertices[i] for i in tri.vertices]
        if not a.groups:continue
        joint=obj.vertex_groups[max(a.groups,key=lambda g:g.weight).group].name
        if joint.startswith('Eye'):continue
        material=obj.data.materials[tri.material_index]
        length=.012
        flow=Vector((0,.55,-1))
        if joint=='Tail':
            length=.055
            flow=Vector((0,-.5,-1))
        elif joint=='Chest':
            length=.031 if a.co.y<-.23 else .021
        elif joint.startswith('Ear'):
            length=.024
        elif joint=='Head':
            length=.004 if a.co.y<-.435 else .012
        elif joint.startswith('Rear') and a.co.z>.29:length=.036
        elif a.co.z<.1:continue
        for _ in range(int(tri.area*23500+rng.random())):
            u,v=rng.random(),rng.random()
            if u+v>1:u,v=1-u,1-v
            pos=a.co*(1-u-v)+c.co*u+d.co*v
            n=(a.normal*(1-u-v)+c.normal*u+d.normal*v).normalized()
            direction=(flow-n*flow.dot(n)).normalized()
            across=n.cross(direction).normalized()
            width=across*rng.uniform(.0007,.00185)
            tip=pos+(direction+across*rng.uniform(-.32,.32)+n*rng.uniform(.21,.52))*length*rng.uniform(.53,1.22)
            start=pos-n*.0013
            idx=len(verts)
            verts.extend((start+width,start-width,tip))
            normals.extend([n]*3)
            faces.append((idx,idx+1,idx+2))
            groups.setdefault(joint,[]).extend(faces[-1])
            colors.append([cream,tan,ear].index(material)*2+rng.randrange(2))
coat=b.data.meshes.new("Groom")
coat.from_pydata(verts,[],faces)
coat.update()
for base in (cream,tan,ear):
    color=base.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value
    for shade in (.91,1.06):
        coat.materials.append(mat(base.name+' fiber',tuple(v*shade for v in color[:3])))
for face,color in zip(coat.polygons,colors):
    face.material_index=color
    face.use_smooth=True
coat.normals_split_custom_set_from_vertices(normals)
fur=b.data.objects.new("Groom",coat)
scene.collection.objects.link(fur)
fur.parent=rig
for name,ids in groups.items():fur.vertex_groups.new(name=name).add(ids,1,'REPLACE')
fur.modifiers.new('Skin','ARMATURE').object=rig

for frame in range(241):
    t=2*pi*frame/240
    for p in rig.pose.bones:
        p.rotation_mode='XYZ'
        if p.name=='Chest':
            p.location.y=.004*sin(t*3)
            p.scale.x=1+.019*sin(t*3)
        elif p.name=='Jaw':
            p.rotation_euler.x=.063+.054*sin(14*t+.45*sin(3*t))
        elif p.name=='Tail':
            p.rotation_euler.z=.48*sin(t*8+.35*sin(t*5))*(.49+.41*cos(t*2)+.1*cos(t*3))
            p.rotation_euler.x=.072*cos(t*5)
        elif p.name.startswith('Ear'):
            p.rotation_euler.y=(-1 if p.name=='Ear0' else 1)*(.035*sin(t*4)+.28*max(0,1-abs(frame-87)/7))
        elif p.name.startswith('Eye'):
            p.scale.y=1-.94*max(0,1-min(abs(frame-60),abs(frame-191))/3)
        else:continue
        for key in ['rotation_euler','location','scale']:p.keyframe_insert(key,frame=frame)
rig.animation_data.action.name='Idle'
scene.frame_start=0
scene.frame_set(0)
ops.wm.save_as_mainfile(filepath=str(root/'tools/preview.blend'))
ops.export_scene.gltf(filepath=str(root/'app/assets/preview.glb'),export_apply=True,export_animation_mode='ACTIVE_ACTIONS',export_nla_strips_merged_animation_name='Idle')



