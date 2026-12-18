"""Dylan, a metric study sculpted from the standing, sit and field portraits.
Blender 4.5. X lateral, -Y towards nose, Z height. No photo files are embedded.
"""
import bpy
from math import pi, sin, cos, exp
from mathutils import Vector as V
from pathlib import Path
from random import Random

root = Path(__file__).resolve().parents[1]
op = bpy.ops
op.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
rng = Random(92)
op.object.armature_add(enter_editmode=True)
rig = bpy.context.object
rig.name = 'Dylan'
bones = rig.data.edit_bones
bones.remove(bones[0])

def joint(name, xyz, parent=None):
    bone = bones.new(name)
    bone.head = xyz
    bone.tail = V(xyz)+V((0,0,.045))
    if parent:
        bone.parent = bones[parent]

joint('Root',(0,0,0))
joint('Pelvis',(0,.208,.461),'Root')
joint('Chest',(0,-.211,.457),'Pelvis')
joint('Head',(0,-.307,.635),'Chest')
joint('Jaw',(0,-.409,.648),'Head')
plume=[(.297,.51),(.401,.596),(.394,.707),(.313,.761),(.247,.702)]
for i,(y,z) in enumerate(plume):
    joint('Tail'+(str(i) if i else ''),(0,y,z),'Tail'+(str(i-1) if i>1 else '') if i else 'Pelvis')
legs={'Front':[(-.211,.457),(-.16,.29),(-.218,.087),(-.22,.035)],
      'Rear':[(.208,.461),(.148,.301),(.286,.15),(.237,.036)]}
for i,s in enumerate((-1,1)):
    joint(f'Ear{i}',(s*.085,-.348,.766),'Head')
    joint(f'Eye{i}',(s*.05,-.446,.72),'Head')
    for pair,line in legs.items():
        for k,(y,z) in enumerate(line):
            joint(f'{pair}{i}{k}',(s*.083,y,z),f'{pair}{i}{k-1}' if k else ('Chest' if pair=='Front' else 'Pelvis'))
op.object.mode_set(mode='OBJECT')

def finish(name,rough):
    material=bpy.data.materials.new(name)
    material.use_nodes=True
    tree=material.node_tree
    paint=tree.nodes.new("ShaderNodeVertexColor")
    paint.layer_name="Col"
    shader=tree.nodes.get("Principled BSDF")
    tree.links.new(paint.outputs['Color'],shader.inputs['Base Color'])
    shader.inputs['Roughness'].default_value=rough
    return material

matte=finish('Double coat',.89)
wet=finish('Cornea and lip',.24)
leather=finish('Rhinarium',.51)
milk=V((.915,.902,.871))
sand=V((.67,.494,.326))
umber=V((.24,.124,.064))
ink=V((.012,.009,.013))
def sat(t):
    return min(max(t,0),1)
def fade(t):
    t=sat(t)
    return t*t*(3-2*t)
def mix(a,b,t):
    return a.lerp(b,fade(t))

# Volumes are joined in a single voxel sculpt before painting or skinning.
def surface(name,verts,faces):
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    mesh.update()
    obj=bpy.data.objects.new(name,mesh)
    sc.collection.objects.link(obj)
    return obj

def tube(name,rows,axis='z',count=24):
    # Transverse radii at anatomical landmarks. Closed volumes only.
    verts=[]; faces=[]
    for j,(x,y,z,w,d) in enumerate(rows):
        for k in range(count):
            a=k*2*pi/count
            u,v=w*cos(a),d*sin(a)
            verts.append((x+u,y+(v if axis=='z' else 0),z+(v if axis=='y' else 0)))
            if j:
                a=(j-1)*count+k
                b=(j-1)*count+(k+1)%count
                faces.append((a,b,b+count,a+count))
    faces.extend([tuple(reversed(range(count))),tuple(range(len(verts)-count,len(verts)))])
    if axis=='y':
        faces=[f[::-1] for f in faces]
    return surface(name,verts,faces)

def egg(name,p,r):
    x,y,z=p; w,d,h=r
    return tube(name,[(x,y,z+h*sin(a),w*cos(a),d*cos(a)) for a in [j*pi/16 for j in range(-8,9)]])

def smooth(obj,level=1):
    bpy.context.view_layer.objects.active=obj
    m=obj.modifiers.new('Round','SUBSURF')
    m.levels=level
    op.object.modifier_apply(modifier=m.name)
    return obj

def unify(parts):
    op.object.select_all(action='DESELECT')
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    op.object.join()
    obj=parts[0]
    obj.data.remesh_voxel_size=.0052
    op.object.voxel_remesh()
    m=obj.modifiers.new('Relax','SMOOTH')
    m.factor=.82
    m.iterations=6
    op.object.modifier_apply(modifier=m.name)
    return obj

def paint(obj,colors,weights,material=matte):
    obj.parent=rig
    mesh=obj.data
    mesh.materials.append(material)
    col=mesh.color_attributes.new(name="Col",type='FLOAT_COLOR',domain='POINT')
    sets={}
    for i,(color,weight) in enumerate(zip(colors,weights)):
        col.data[i].color=(*color,1)
        for name,value in weight.items():
            q=round(value*64)
            if q:
                sets.setdefault(name,{}).setdefault(q,[]).append(i)
    for name,buckets in sets.items():
        group=obj.vertex_groups.new(name=name)
        for q,ids in buckets.items():
            group.add(ids,q/64,'REPLACE')
    for f in mesh.polygons:
        f.use_smooth=True
    obj.modifiers.new('Deform','ARMATURE').object=rig

def fixed(obj,name,color,material=matte):
    paint(obj,[color]*len(obj.data.vertices),[{name:1}]*len(obj.data.vertices),material)

parts=[tube('Dylan coat',[(0,y,z,w,h) for y,z,w,h in [
    (-.327,.462,.038,.063),(-.292,.448,.097,.135),(-.221,.445,.124,.159),
    (-.132,.441,.131,.155),(-.045,.452,.127,.14),(.056,.469,.106,.112),
    (.123,.476,.098,.099),(.201,.461,.126,.132),(.266,.458,.112,.118),(.32,.459,.048,.068)]],'y'),
    tube('Ruff',[(0,y,z,w,h) for y,z,w,h in [
    (-.211,.384,.09,.074),(-.234,.479,.129,.115),(-.253,.531,.119,.12),
    (-.284,.595,.098,.098),(-.311,.661,.082,.089),(-.328,.734,.069,.056)]]),
    tube('Cranium',[(0,y,z,w,h) for y,z,w,h in [
    (-.378,.607,.045,.055),(-.369,.642,.085,.08),(-.358,.683,.106,.096),
    (-.355,.724,.104,.101),(-.352,.764,.092,.088),(-.35,.794,.065,.06),(-.35,.806,.026,.031)]]),
    tube('Nasal bridge',[(0,y,z,w,h) for y,z,w,h in [
    (-.571,.671,.032,.024),(-.536,.674,.047,.037),(-.483,.68,.053,.043),
    (-.449,.691,.061,.049),(-.427,.706,.075,.055),(-.39,.703,.081,.056)]],'y')]
for s in (-1,1):
    parts.append(egg('Flew',(s*.025,-.517,.658),(.031,.045,.029)))
    parts.append(egg('Brow',(s*.05,-.428,.745),(.038,.02,.017)))
    for pair,rows in [('Front',[(-.22,.03,.023,.028),(-.217,.083,.022,.024),
        (-.205,.155,.021,.023),(-.185,.236,.027,.033),(-.168,.292,.034,.045),
        (-.189,.354,.047,.065),(-.211,.43,.061,.085),(-.199,.515,.052,.063),(-.19,.552,.033,.04)]),
        ('Rear',[(.237,.033,.021,.024),(.261,.091,.023,.023),(.286,.15,.025,.032),
        (.24,.211,.029,.041),(.195,.27,.042,.062),(.184,.319,.054,.079),
        (.218,.418,.063,.101),(.219,.49,.056,.081),(.218,.535,.025,.046)])]:
        x=s*.083
        parts.append(tube(pair,[(x,y,z,w,d) for y,z,w,d in rows]))
        y=rows[0][0]
        parts.append(egg('Pad',(x,y-.013,.031),(.037,.046,.031)))
        for toe in (-1,0,1):
            parts.append(egg('Toe',(x+toe*.021,y-.052+.006*abs(toe),.021),(.015,.025,.02)))
body=unify(parts)

def blend(a,b,t):
    t=fade(t)
    return {a:1-t,b:t}

def bind(p):
    x,y,z=p
    if z>.567 and y<-.16:
        return blend('Chest','Head',max((z-.579)/.094,(-y-.336)/.061))
    trunk=blend('Chest','Pelvis',(y+.16)/.31)
    if z>.49 or abs(x)<.029 or abs(y)<.063:
        return trunk
    pair='Front' if y<0 else 'Rear'
    prefix=pair+str(int(x>0))
    for k,center in [(3,.049),(2,legs[pair][2][1]),(1,legs[pair][1][1])]:
        band=[0,.052,.032,.016][k]
        if z<center+band:
            return blend(prefix+str(k),prefix+str(k-1),(z-center+band)/(2*band))
    t=fade((.492-z)/.139)*fade((abs(x)-.03)/.026)
    return {**{k:v*(1-t) for k,v in trunk.items()},prefix+'0':t}

def pigment(p):
    x,y,z=p
    mottle=.007*sin(113*x+61*y)+.006*cos(110*y+37*z)+.003*sin(177*z-37*x)
    if z>.597 and y<-.23:
        # Pale mask, tapering white blaze and smoky rims below the eyes.
        t=fade((abs(x)-.011-.21*(.8-z)+mottle*.48)/.038)*fade((z-.659)/.104)
        c=mix(milk,sand,t*.94)
        orbit=exp(-((abs(x)-.052)/.029)**2-((z-.718)/.023)**2-((y+.446)/.036)**2)
        return c.lerp(umber,orbit*.61)
    edge=.409+.026*cos(25*y)+.037*sin(13*y+29*x)+mottle
    patch=fade((z-edge)/.045)*fade((y+.225+.022*sin(36*z)+mottle)/.096)
    return milk.lerp(sand,patch*(.82+.08*cos(y*36)+mottle*4))

# Sparse opaque tapered fibres. Keep the same normals and bone weights as the roots.
strands=[]; tris=[]; hues=[]; normals=[]; skin=[]
def groom(obj,style):
    mesh=obj.data
    colors=[]; weights=[]; flows=[]
    for v in mesh.vertices:
        x,y,z=v.co
        if style=='coat':
            color=pigment(v.co)
            w=bind(v.co)
            length=.012
            flow=V((x*.4,.93,-.6))
            if z<.31: length=.005; flow=V((0,.3,-1))
            if y<-.206 and z>.353: length=.047; flow=V((x+.14*sin(z*117),.28,-1))
            if -.26<y<-.165 and z>.51: length=.031
            if y>.234 and z>.25: length=.039
            if z>.63 and y<-.266: length=.006; flow=V((x*3,1,.22))
            if z<.09: length=.002
            color*=.92+.08*fade((z-.21)/.28)
        elif style=='plume':
            color=milk
            u=min(range(len(plume)),key=lambda j:(y-plume[j][0])**2+(z-plume[j][1])**2)
            w={'Tail'+(str(u) if u else ''):1}
            length=.061 if z>.58 else .037
            flow=V((x,-.25,-1))
        else:
            w={style:1}
            color=mix(V((.048,.036,.034)),sand,(z-.666)/.072)
            color=mix(color,umber,fade((y+.359)/.048)*.55)
            length=.022
            flow=V((x,-.05,-1))
        colors.append(color)
        weights.append(w)
        flows.append((flow,length))
    paint(obj,colors,weights)
    for tri in mesh.loop_triangles:
        ia,ib,ic=tri.vertices
        a,b,c=[mesh.vertices[j] for j in tri.vertices]
        for _ in range(int(tri.area*18800+rng.random())):
            u,v=rng.random(),rng.random()
            if u+v>1:u,v=1-u,1-v
            pos=a.co*(1-u-v)+b.co*u+c.co*v
            n=(a.normal*(1-u-v)+b.normal*u+c.normal*v).normalized()
            flow,length=flows[ia]
            if length<.003:continue
            axis=(flow-n*flow.dot(n)).normalized()
            cross=axis.cross(n)
            width=cross*rng.uniform(.0007,.002)
            tip=pos+(axis+cross*rng.uniform(-.26,.26)+n*rng.uniform(.28,.62))*length*rng.uniform(.48,1.17)
            base=pos-n*.0006
            j=len(strands)
            strands.extend([base-width,base+width,tip])
            tris.append((j,j+1,j+2))
            skin.extend([weights[ia]]*3)
            normals.extend([n]*3)
            hues.extend([colors[ia]*rng.uniform(.89,1.08)]*3)

groom(body,'coat')
for i,s in enumerate((-1,1)):
    ear=tube('Fold',[(s*x,y,z,w,d) for x,y,z,w,d in [
        (.138,-.381,.636,.006,.012),(.133,-.374,.661,.012,.038),
        (.127,-.357,.718,.019,.056),(.111,-.34,.763,.03,.057),
        (.091,-.346,.78,.029,.044),(.076,-.349,.775,.017,.025)]])
    groom(smooth(ear,2),f'Ear{i}')
    eye=f'Eye{i}'
    for name,x,y,z,w,d,h,c in [('Lid',.052,-.442,.72,.021,.012,.013,ink),
        ('Iris',.05,-.451,.72,.014,.008,.011,V((.146,.087,.061))),
        ('Pupil',.049,-.457,.721,.009,.004,.009,ink),
        ('Light',.045,-.46,.726,.0026,.0015,.0026,V((1,1,1)))]:
        fixed(egg(name,(x*s,y,z),(w,d,h)),eye,c,wet)
    fixed(egg('Nostril',(.016*s,-.589,.691),(.009,.003,.0055)),'Head',V((.001,.001,.002)))
    fixed(egg('Canine',(.04*s,-.51,.631),(.004,.005,.012)),'Head',milk)
    for j in range(4):
        fixed(egg('Follicle',(s*(.048+j*.0018),-.541+j*.008,.655+.006*(j%2)),(.0017,.002,.0018)),'Head',umber)
nose=tube('Nose',[(0,-.566,.664,.012,.011),(0,-.571,.681,.035,.02),(0,-.567,.699,.039,.024),(0,-.562,.712,.028,.017)])
fixed(smooth(nose,2),'Head',ink,leather)
fixed(egg('Chin',(0,-.469,.601),(.044,.063,.021)),'Jaw',milk)
fixed(egg('Mouth',(0,-.464,.627),(.054,.072,.035)),'Jaw',ink)
fixed(egg('Lower lip',(0,-.474,.612),(.047,.061,.017)),'Jaw',V((.052,.021,.024)),wet)
tongue=tube('Tongue',[(0,-.536,.594,.014,.007),(0,-.539,.603,.028,.012),
    (0,-.537,.613,.03,.015),(0,-.515,.629,.031,.032),(0,-.49,.63,.029,.033)])
fixed(smooth(tongue,2),'Jaw',V((.72,.286,.323)),wet)
# A curved cross-section along the tail centreline.
points=[]; polygons=[]
for i,(y,z) in enumerate(plume):
    a,b=plume[max(0,i-1)],plume[min(i+1,len(plume)-1)]
    dy,dz=V((b[0]-a[0],b[1]-a[1])).normalized()
    for j in range(20):
        angle=j*pi/10
        r=[.031,.064,.085,.083,.026][i]
        points.append((r*cos(angle),y+r*dz*sin(angle),z-r*dy*sin(angle)))
        if i:
            k=(i-1)*20+j
            l=(i-1)*20+(j+1)%20
            polygons.append((k,l,l+20,k+20))
groom(smooth(surface('Plume',points,polygons),2),'plume')
fur=surface('Guard hairs',strands,tris)
paint(fur,hues,skin)
fur.data.normals_split_custom_set_from_vertices(normals)
sc.render.fps=30
sc.frame_start=0
sc.frame_end=300
for frame in range(0,301,2):
    t=frame*pi/150
    for p in rig.pose.bones:
        p.rotation_mode='XYZ'
        if p.name=='Jaw':
            p.rotation_euler.x=.035+.038*sin(17*t+.61*sin(3*t))
        elif p.name.startswith('Tail'):
            index=int(p.name[-1]) if p.name[-1].isdigit() else 0
            p.rotation_euler.z=(.46 if not index else .09)*sin(10*t-.55*index+.6*sin(3*t))*(.56+.38*cos(3*t))
            p.rotation_euler.x=.032*sin(t*6-index*.4)
        elif p.name.startswith('Eye'):
            p.scale.y=1-.94*max(0,1-min(abs(frame-n) for n in (48,176,260))/4)
        elif p.name.startswith('Ear'):
            peak=108 if p.name=='Ear0' else 114
            p.rotation_euler.y=(1 if p.name=='Ear1' else -1)*(.026*sin(5*t)+.27*max(0,1-abs(frame-peak)/8))
        elif p.name=='Chest':
            p.scale.x=1+.022*sin(4*t)
        else:continue
        p.keyframe_insert('rotation_euler',frame=frame)
        p.keyframe_insert('scale',frame=frame)
rig.animation_data.action.name='Idle'
sc.frame_set(0)
op.wm.save_as_mainfile(filepath=str(root/'tools/dylan.blend'),compress=True)
op.export_scene.gltf(filepath=str(root/'app/assets/dylan.glb'),export_apply=True,export_animation_mode='ACTIVE_ACTIONS',export_nla_strips_merged_animation_name='Idle',export_vertex_color='ACTIVE')
