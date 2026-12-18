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
wet=finish('Cornea and lip',.37)
wet.node_tree.nodes.get("Principled BSDF").inputs["Specular IOR Level"].default_value=.16
leather=finish('Rhinarium',.51)
milk=V((.845,.848,.825))
sand=V((.649,.461,.28))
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
    (-.327,.462,.038,.063),(-.292,.448,.103,.144),(-.221,.445,.133,.169),
    (-.132,.441,.141,.164),(-.045,.452,.135,.153),(.056,.469,.12,.131),
    (.123,.476,.115,.122),(.201,.461,.132,.144),(.266,.458,.112,.118),(.32,.459,.048,.068)]],'y'),
    tube('Ruff',[(0,y,z,w,h) for y,z,w,h in [
    (-.211,.384,.103,.088),(-.234,.479,.134,.119),(-.253,.531,.132,.127),
    (-.284,.595,.117,.115),(-.311,.661,.096,.094),(-.328,.734,.069,.056)]]),
    tube('Cranium',[(0,y,z,w,h) for y,z,w,h in [
    (-.378,.607,.045,.055),(-.369,.642,.1,.096),(-.358,.683,.113,.105),
    (-.355,.724,.111,.102),(-.352,.764,.103,.096),(-.35,.791,.071,.066),(-.35,.8,.023,.025)]]),
    tube('Nasal bridge',[(0,y,z,w,h) for y,z,w,h in [
    (-.575,.664,.036,.028),(-.536,.667,.052,.042),(-.483,.675,.057,.046),
    (-.449,.687,.057,.047),(-.427,.701,.069,.055),(-.39,.703,.081,.056)]],'y')]
for s in (-1,1):
    parts.append(egg('Flew',(s*.026,-.514,.651),(.035,.053,.033)))
    parts.append(egg('Brow',(s*.052,-.424,.74),(.039,.022,.017)))
    for pair,rows in [('Front',[(-.22,.03,.023,.028),(-.217,.083,.024,.027),
        (-.205,.155,.024,.025),(-.185,.236,.03,.035),(-.168,.292,.034,.045),
        (-.189,.354,.047,.065),(-.211,.43,.061,.085),(-.199,.515,.052,.063),(-.19,.552,.033,.04)]),
        ('Rear',[(.237,.033,.021,.024),(.261,.091,.026,.026),(.286,.15,.029,.035),
        (.24,.211,.033,.046),(.195,.27,.045,.066),(.184,.319,.059,.082),
        (.218,.418,.063,.101),(.219,.49,.056,.081),(.218,.535,.025,.046)])]:
        x=s*.083
        parts.append(tube(pair,[(x,y,z,w,d) for y,z,w,d in rows]))
        y=rows[0][0]
        parts.append(egg('Pad',(x,y-.013,.031),(.041,.049,.031)))
        for toe in (-1,0,1):
            parts.append(egg('Toe',(x+toe*.021,y-.052+.006*abs(toe),.021),(.017,.027,.022)))
body=unify(parts)
# Carve a shallow orbital recess so the fur does not cover the inner canthus.
for vertex in body.data.vertices:
    x,y,z=vertex.co
    if y<-.404 and z>.69:
        orbit=exp(-((abs(x)-.051)/.022)**2-((z-.719)/.014)**2)
        vertex.co.y+=.004*orbit
body.data.update()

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
        t=fade((abs(x)-.013-.19*(.8-z)+mottle*.78)/.045)*fade((z-.659)/.107)
        c=mix(milk,sand,t*.86)
        orbit=exp(-((abs(x)-.051)/.027)**2-((z-.719)/.021)**2-((y+.446)/.036)**2)
        # Soft smoky eye rim and cooler freckling around the lip line.
        fleck=fade((-y-.465)/.059)*fade((.691-z)/.035)
        c=c.lerp(V((.44,.397,.37)),fleck*(.42+.19*sin(622*x+193*z)))
        return c.lerp(V((.134,.081,.059)),orbit*.86)
    edge=.405+.025*cos(25*y)+.031*sin(13*y+29*x)+mottle
    patch=fade((z-edge)/.045)*fade((y+.225+.022*sin(36*z)+mottle)/.096)
    return milk.lerp(sand,patch*(.9+.056*cos(y*36)+mottle*3))

# Guide fields are evaluated in bind space. Neighbouring hairs share a
# low-frequency wave, with independent lengths and a darker undercoat.
def guide(p,style):
    x,y,z=p
    side=1 if x>=0 else -1
    wave=sin(53*y+35*z+15*abs(x))+.43*cos(89*z-17*y)
    if style=='plume':
        # Sweep the crown toward the spine and feather down the outer curve.
        crown=fade((z-.664)/.091)
        fall=fade((y-.25)/.16)
        return .048+.054*fade((z-.533)/.122),V((side*.09,-.88+.98*fall-.7*crown+.13*wave,-1+.81*crown)),.36
    if style=='chin':return .011,V((x*4,.94,-.52)),.45
    if style!='coat':
        return .014+.012*fade((.75-z)/.08), V((side*.23,.32+.29*wave,-1)),.32
    if y<-.398 or (z>.602 and y<-.289):
        cheek=fade((abs(x)-.055)/.034)*fade((.747-z)/.073)
        crown=fade((z-.737)/.058)
        return .006+.021*cheek+.008*crown, V((x*4,.93,.26-cheek)),.29
    if z>.63:
        return .016,V((x,.85,-.6)),.32
    if z<.075:
        return .002,V((0,-1,-1)),.23
    if z<.319:
        feather=fade((y-(.219 if y>0 else -.191))/.052)*fade((z-.094)/.17)
        return .006+.052*feather,V((.06*side,.3+feather,-1)),.38
    ruff=fade((-y-.11)/.11)*fade((z-.306)/.107)
    mane=fade((z-.511)/.119)*fade((-y-.13)/.09)
    breeches=fade((y-.136)/.135)*fade((.576-z)/.12)
    length=.021+.043*ruff+.024*mane+.041*breeches
    # Chest parts either side of the sternum. The saddle follows the spine.
    direction=V((side*(.18+.07*wave),1.03-.94*ruff-.53*breeches,-.58-.46*ruff))
    if y<-.274:
        direction=V((side*.23+.31*wave,.09,-1))
    return length,direction,.36+.16*ruff+.09*breeches

def fibre(p,n,style,shade,weights):
    length,flow,loft=guide(p,style)
    if length<.0045:
        return
    axis=(flow-n*flow.dot(n)).normalized()
    if axis.length_squared<.1:
        return
    side=axis.cross(n)
    x,y,z=p
    ripple=sin(140*x+54*z+10*sin(y*11))+cos(94*y-39*z)
    arch=rng.uniform(.73,1.14)*loft
    length*=rng.uniform(.61,1.18)*(.96+.095*ripple)
    fine=length<.023
    width=rng.uniform(.00042,.00095) if fine else rng.uniform(.00115,.00228)
    strand_color=shade*(rng.uniform(.93,1.065)+.033*ripple)
    twist=rng.uniform(-.17,.17)
    axis=(axis+side*(.135*ripple+twist)).normalized()
    base=p-n*(.00012 if fine else .00065)
    j=len(strands)
    if fine:
        tip=p+(axis+n*arch)*length
        strands.extend([base-side*width,base+side*width,tip])
        normals.extend([n,n,n])
        hues.extend([strand_color]*3)
        skin.extend([weights]*3)
        tris.append((j,j+1,j+2))
        return
    # A bent lock with a lifted crown, drooping tip and softly shaded ridge.
    for t,radius in [(0,1),(.42,.86),(.77,.43),(1,0)]:
        drift=.059*ripple*sin(2*pi*t)
        center=base+length*(axis*t+n*arch*(1.42*t-.74*t*t)+side*drift)
        center.z-=length*.19*t*t
        for sign in ((-1,1) if radius else (0,)):
            strands.append(center+side*(radius*width*sign))
            normals.append((n+side*(.11*sign+.067*ripple)-axis*.09*t).normalized())
            hues.append(strand_color*(.87+.16*t+.045*sin(pi*t)))
            skin.append(weights)
    tris.extend([(j,j+1,j+2),(j+1,j+3,j+2),(j+2,j+3,j+4),(j+3,j+5,j+4),(j+4,j+5,j+6)])

strands=[]; tris=[]; hues=[]; normals=[]; skin=[]
def groom(obj,style):
    mesh=obj.data
    colors=[]; weights=[]
    for v in mesh.vertices:
        x,y,z=v.co
        if style=='coat':
            color=pigment(v.co)
            w=bind(v.co)
            color*=.955+.045*fade((z-.22)/.29)
        elif style=='plume':
            color=milk
            u=min(range(len(plume)),key=lambda j:(y-plume[j][0])**2+(z-plume[j][1])**2)
            w={'Tail'+(str(u) if u else ''):1}
        else:
            w={style:1}
            color=mix(V((.086,.065,.055)),sand,(z-.647-.23*(y+.35))/.065)
            color=mix(color,umber,fade((y+.36)/.05)*.72)
        colors.append(color)
        weights.append(w)
    paint(obj,colors,weights)
    for tri in mesh.loop_triangles:
        ia,ib,ic=tri.vertices
        a,b,c=[mesh.vertices[j] for j in tri.vertices]
        density=30000 if style=='coat' else 42000
        if style=='coat' and a.co.z>.63: density=103000
        for _ in range(int(tri.area*density+rng.random())):
            u,v=rng.random(),rng.random()
            if u+v>1:u,v=1-u,1-v
            pos=a.co*(1-u-v)+b.co*u+c.co*v
            n=(a.normal*(1-u-v)+b.normal*u+c.normal*v).normalized()
            shade=colors[ia]*(1-u-v)+colors[ib]*u+colors[ic]*v
            fibre(pos,n,style,shade,weights[ia])

groom(body,'coat')
for i,s in enumerate((-1,1)):
    ear=tube('Fold',[(s*x,y,z,w,d) for x,y,z,w,d in [
        (.126,-.373,.629+.006*s,.006,.012),(.132,-.36,.658+.006*s,.014,.036),
        (.126,-.353,.715,.024,.059),(.114,-.336,.752,.029,.059),
        (.091,-.346,.772,.029,.044),(.076,-.349,.775,.017,.025)]])
    smooth(ear,2)
    for point in ear.data.vertices:
        x,y,z=point.co
        fold=exp(-((y+.361-.25*(z-.727))/.016)**2)
        point.co.x-=s*(.012*fold+.004*fade((.742-z)/.086))
        point.co.y+=.006*s*fade((.743-z)/.093)
    ear.data.update()
    groom(ear,f'Ear{i}')
    # A continuous convex eye surface under an almond-shaped lid. Paint the
    # iris in the same surface so it cannot protrude through the eyelid.
    eye=f'Eye{i}'
    verts=[]; faces=[]; palette=[]
    for col in range(49):
        u=col/24-1
        for row in range(29):
            v=row/14-1
            span=(max(0,1-u*u)**.71)
            dx=.0186*u
            dz=(.0117 if v>0 else .0097)*v*span+.0023*u
            bulge=span*(1-v*v)
            verts.append((s*(.052+dx),-.45+.007*u-.0034*bulge,.72+dz))
            r=((dx+.0009)**2+(dz-.001)**2)**.5
            iris=mix(V((.153,.09,.046)),V((.377,.211,.107)),(.006-dz)/.011)
            iris=mix(iris,ink,(r-.0087)/.0023)
            iris=mix(V((.004,.003,.005)),iris,(r-.0057)/.0016)
            iris=mix(iris,ink,(abs(v)-.69)/.20)
            if row in (0,28):iris=umber*.35
            catch=exp(-((dx+.0042*s)**2+(dz-.0048)**2)/.0000022)
            palette.append(iris.lerp(V((1,1,.99)),min(1,catch*1.12)))
            if row and col:
                k=len(verts)-1
                quad=(k-30,k-1,k,k-29)
                faces.append(quad if s>0 else quad[::-1])
    lens=surface('Chestnut eye',verts,faces)
    paint(lens,palette,[{eye:1}]*len(verts),wet)
    # Upper lid shadow and lower waterline, integrated into the blink.
    for top in (False,True):
        contour=[]; bands=[]; shade=[]
        for col in range(33):
            u=col/16-1
            h=max(0,1-u*u)**.71
            for row in range(4):
                v=row/3
                dz=(.0117 if top else -.0097)*h+.0023*u
                dz+=(1 if top else -1)*v*.0052*h
                contour.append((s*(.052+.0186*u),-.45+.007*u-.0016*sin(pi*v)+.003*v*v,.72+dz))
                shade.append(mix(ink,V((.39,.305,.241)),v))
                if col and row:
                    k=len(contour)-1
                    f=(k-5,k-1,k,k-4)
                    bands.append(f if (s>0)==top else f[::-1])
        lid=surface('Eyelid',contour,bands)
        paint(lid,shade,[{eye:1}]*len(shade))
    for k in range(3):
        x=.083*s+.019*(k-1)
        fixed(egg('Claw',(x,-.289+abs(k-1)*.005,.013),(.004,.008,.004)),'Front'+str(i)+'3',V((.43,.35,.26)))
    naris=egg('Nostril',(.017*s,-.592,.68),(.009,.0028,.0068))
    for vertex in naris.data.vertices:
        vertex.co.z+=.21*(s*vertex.co.x-.017)
        vertex.co.y+=.17*(s*vertex.co.x-.017)
    fixed(naris,'Head',V((.001,.001,.002)))
    fixed(egg('Canine',(.039*s,-.514,.625),(.003,.003,.007)),'Head',milk)
    # Muzzle follicles, whiskers and short sensory hairs above the eyes.
    for j in range(6):
        y=-.547+.008*j
        z=.651+.005*(j%2)+.002*sin(6*j)
        x=s*(.026+.035*max(0,1-((y+.514)/.053)**2-((z-.651)/.033)**2)**.5)
        fixed(egg('Follicle',(x,y,z),(.00092,.00092,.00092)),'Head',V((.32,.25,.20)))
        start=V((x,y,z))
        index=len(strands)
        for t in (0,.47,1):
            center=start+V((s*(.034+.007*(j%3))*t,(.014+.007*j)*t,(.002+.004*j)*t-.027*t*t))
            for sign in ((-1,1) if t<1 else (0,)):
                strands.append(center+V((0,0,sign*.00027*(1-t))))
                normals.append(V((0,-1,0)))
                skin.append({'Head':1})
                hues.append(V((.51,.44,.365)))
        tris.extend([(index,index+1,index+2),(index+1,index+3,index+2),(index+2,index+3,index+4)])
nose=tube('Nose',[(0,-.57,.65,.012,.011),(0,-.574,.667,.033,.023),(0,-.57,.688,.038,.025),(0,-.565,.702,.029,.017)])
smooth(nose,3)
for v in nose.data.vertices:
    x,y,z=v.co
    hollow=exp(-((abs(x)-.016)/.009)**2-((z-.68)/.006)**2)
    v.co.y+=.004*hollow+.0012*exp(-(x/.002)**2)+.00028*cos(1490*x)*sin(1350*z)
paint(nose,[V((.05,.045,.05))*rng.uniform(.6,1.29) for v in nose.data.vertices],
      [{'Head':1}]*len(nose.data.vertices),leather)
# Jaw and lip taper into the cheek rather than ending at the mouth corner.
chin=tube('Chin',[(0,y,z,w,h) for y,z,w,h in [
    (-.54,.611,.017,.006),(-.513,.6,.034,.013),(-.471,.602,.041,.016),
    (-.435,.61,.049,.021),(-.409,.631,.055,.023),(-.386,.645,.05,.019)]],'y')
smooth(chin,2)
paint(chin,[milk*(.69+.18*fade((v.co.z-.593)/.02)) for v in chin.data.vertices],[{'Jaw':1}]*len(chin.data.vertices))
for face in chin.data.loop_triangles:
    a,b,c=[chin.data.vertices[j] for j in face.vertices]
    for _ in range(int(face.area*59000+rng.random())):
        u,v=rng.random(),rng.random()
        if u+v>1:u,v=1-u,1-v
        point=a.co*(1-u-v)+b.co*u+c.co*v
        n=(a.normal*(1-u-v)+b.normal*u+c.normal*v).normalized()
        if n.z<.2:
            fibre(point,n,'chin',milk*.79,{'Jaw':1})
mouth=tube('Mouth',[(0,y,z,w,h) for y,z,w,h in [
    (-.535,.623,.02,.012),(-.518,.625,.041,.018),(-.486,.627,.049,.025),
    (-.452,.628,.048,.021),(-.427,.632,.05,.016),(-.405,.641,.055,.006),
    (-.399,.655,.052,.003)]],'y')
smooth(mouth,2)
paint(mouth,[mix(V((.11,.038,.053)),ink,(v.co.z-.609)/.033) for v in mouth.data.vertices],
      [{'Jaw':1}]*len(mouth.data.vertices))
lip=tube('Lower lip',[(0,y,z,w,h) for y,z,w,h in [
    (-.537,.61,.021,.004),(-.518,.606,.04,.006),(-.471,.61,.045,.007),
    (-.438,.621,.051,.008),(-.413,.638,.057,.009),(-.401,.647,.051,.005)]],'y')
fixed(smooth(lip,2),'Jaw',V((.057,.037,.042)),wet)
tongue=tube('Tongue',[(0,-.535,.588,.011,.005),(0,-.541,.596,.026,.011),
    (0,-.537,.613,.027,.015),(0,-.515,.629,.031,.032),(0,-.49,.63,.029,.033)])
smooth(tongue,2)
for v in tongue.data.vertices:
    v.co.y+=.0028*exp(-(v.co.x/.003)**2)
paint(tongue,[V((.76,.36,.424))*(.82+.16*fade(abs(v.co.x)/.006)) for v in tongue.data.vertices],
      [{'Jaw':1}]*len(tongue.data.vertices))
# A curved cross-section along the tail centreline.
points=[]; polygons=[]
for i,(y,z) in enumerate(plume):
    a,b=plume[max(0,i-1)],plume[min(i+1,len(plume)-1)]
    dy,dz=V((b[0]-a[0],b[1]-a[1])).normalized()
    for j in range(20):
        angle=j*pi/10
        r=[.03,.061,.073,.069,.024][i]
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
