"""Dylan, a metric study sculpted from the standing, sit and field portraits.
Blender 4.5. X lateral, -Y towards nose, Z height. No photo files are embedded.
"""
import bpy
from math import pi, sin, cos, exp, atan2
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
cornea=finish('Cornea',.32)
cornea.node_tree.nodes.get("Principled BSDF").inputs["Specular IOR Level"].default_value=.05
leather=finish('Rhinarium',.62)
milk=V((.845,.848,.825))
sand=V((.654,.466,.294))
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
    obj.data.remesh_voxel_size=.0041
    op.object.voxel_remesh()
    m=obj.modifiers.new('Relax','SMOOTH')
    m.factor=.82
    m.iterations=4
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
    (-.382,.612,.053,.062),(-.369,.642,.085,.09),(-.358,.683,.1,.097),
    (-.355,.724,.105,.100),(-.352,.756,.096,.092),(-.349,.775,.063,.068),(-.347,.781,.022,.028)]]),
    tube('Nasal bridge',[(0,y,z,w,h) for y,z,w,h in [
    (-.572,.665,.035,.032),(-.536,.668,.048,.041),(-.483,.674,.052,.045),
    (-.449,.687,.057,.047),(-.427,.701,.069,.055),(-.39,.703,.081,.056)]],'y')]
for s in (-1,1):
    parts.append(egg('Flew',(s*.023,-.513,.648),(.0305,.053,.040+.001*s)))
    parts.append(egg('Brow',(s*.049,-.418,.741),(.034,.018,.015)))
    # The elbow is behind the wrist. The metacarpus runs nearly vertically
    # before a short forward slope to the paw. Rear hocks sit behind the knee.
    for pair,rows in [('Front',[
        (-.232,.027,.024,.026),(-.224,.052,.021,.024),(-.216,.079,.020,.021),
        (-.213,.096,.023,.026),(-.210,.113,.023,.024),(-.206,.145,.020,.023),
        (-.196,.202,.022,.029),(-.188,.241,.026,.035),(-.181,.273,.032,.041),
        (-.175,.297,.036,.048),(-.183,.326,.04,.053),(-.198,.36,.047,.063),
        (-.211,.43,.059,.084),(-.199,.515,.052,.063),(-.19,.552,.033,.04)]),
        ('Rear',[
        (.233,.028,.023,.024),(.243,.055,.02,.024),(.259,.097,.020,.022),
        (.276,.135,.021,.025),(.281,.153,.025,.031),(.275,.166,.027,.034),
        (.259,.188,.029,.041),(.239,.211,.034,.053),(.215,.245,.038,.059),
        (.192,.279,.045,.073),(.188,.308,.053,.08),(.202,.351,.059,.088),
        (.218,.418,.065,.102),(.219,.49,.056,.081),(.218,.535,.025,.046)])]:
        x=s*.083
        parts.append(tube(pair,[(x+s*.004*sin(z*14),y,z,
            w+.0035*exp(-((z-.193)/.106)**2),d+.003*exp(-((z-.215)/.081)**2)) for y,z,w,d in rows]))
        y=-.22 if pair=='Front' else .237
        parts.append(egg('Carpal pad',(x,y-.014,.028),(.036,.043,.027)))
        # Paired central digits project past the outer toes.
        for j in (-1.5,-.5,.5,1.5):
            distance=abs(j)-.5
            xx=x+j*.0185
            yy=y-.048+.009*distance+.0015*j*s
            parts.append(egg('Digit',(xx,yy,.018),(.012,.022,.020-.002*distance)))
            claw=tube('Nail',[(xx,yy-.023,.006,.001,.001),
                (xx,yy-.021,.011,.0027,.0035),(xx,yy-.019,.016,.0038,.006),
                (xx,yy-.015,.019,.002,.004)])
            fixed(smooth(claw),pair+str(int(s>0))+'3',V((.314,.288,.241)),leather)

body=unify(parts)
# Carve a shallow orbital recess so the fur does not cover the inner canthus.
for vertex in body.data.vertices:
    x,y,z=vertex.co
    if .055<z<.315:
        # Taper from the extensor ridge into the wrist and hock.
        shaft=fade((z-.055)/.052)*fade((.315-z)/.088)
        ridge=exp(-((abs(x)-.088)/.011)**2)
        vertex.co.y-=shaft*ridge*(.0026 if y<0 else .0015)
        vertex.co.x+=shaft*(.0018*sin(31*z+14*y))
    if z<.042:
        # Keep the four toe valleys visible after voxel relaxation.
        d=abs(x)-.083
        forward=(-.22 if y<0 else .237)-y
        gap=min(abs(d-center) for center in (-.018,0,.018))
        vertex.co.z=max(.001,z-.004*exp(-(gap/.0035)**2)*fade((forward-.034)/.03))
    if y<-.404 and z>.69:
        orbit=exp(-((abs(x)-.051)/.022)**2-((z-.719)/.014)**2)
        vertex.co.y+=.0032*orbit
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
        c=mix(milk,sand,t*.77)
        orbit=exp(-((abs(x)-.051)/.027)**2-((z-.719)/.021)**2-((y+.446)/.036)**2)
        # Soft smoky eye rim and cooler freckling around the lip line.
        fleck=fade((-y-.465)/.059)*fade((.691-z)/.035)
        c=c.lerp(V((.44,.397,.37)),fleck*(.42+.19*sin(622*x+193*z)))
        # The white bridge widens over the whisker pads. Pale brows sit
        # above a smoky border, darker at the two tear ducts.
        brow=exp(-((abs(x)-.045)/.023)**2-((z-.747)/.014)**2)
        tear=exp(-((abs(x)-.035)/.012)**2-((z-.714)/.012)**2)
        c=c.lerp(milk,.66*brow)
        c=c.lerp(V((.12,.093,.079)),sat(.75*orbit+.25*tear))
        under=fade((-y-.516)/.046)*fade((.667-z)/.021)
        return c.lerp(V((.09,.071,.073)),under*(.3+.67*exp(-(x/.018)**2)))
    if z<.088:
        d=abs(x)-.083
        forward=(-.22 if y<0 else .237)-y
        gap=min(abs(d-center) for center in (-.018,0,.018))
        cleft=exp(-(gap/.004)**2)*fade((forward-.037)/.022)*fade((.038-z)/.013)
        return milk*(.69+.25*fade(z/.052)-.44*cleft)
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
    if z<.056:
        return .009,V(((abs(x)-.083)*9*side,-1,-.8)),.28
    if z<.319:
        feather=fade((y-(.219 if y>0 else -.191))/.052)*fade((z-.094)/.17)
        return .018+.045*feather,V((.08*side,.08+feather,-1)),.36
    ruff=fade((-y-.11)/.11)*fade((z-.306)/.107)
    mane=fade((z-.511)/.119)*fade((-y-.13)/.09)
    breeches=fade((y-.136)/.135)*fade((.576-z)/.12)
    length=.021+.043*ruff+.024*mane+.041*breeches
    # Chest parts either side of the sternum. The saddle follows the spine.
    direction=V((side*(.18+.07*wave),1.03-.94*ruff-.53*breeches,-.58-.46*ruff))
    if y<-.274:
        direction=V((side*.27+.52*wave,.09,-1))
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
    if style!='plume':
        # Small locks break up the hard polygonal silhouette around the ruff.
        ripple+=.6*sin(236*z+42*sin(33*x)+78*y)
        arch*=.92+.19*sin(119*z+90*x)
        if style=='coat' and .31<z<.63:
            # Low-frequency locks turn together over the brisket and shoulder.
            axis=(axis+side*.27*sin(93*x+77*y+57*z+2*sin(58*z+42*y))).normalized()
    fine=length<.023
    width=rng.uniform(.00042,.00095) if fine else rng.uniform(.00115,.00228)
    if style!='plume':
        width*=.28 if not fine else .31
    strand_color=shade*(rng.uniform(.93,1.065)+.033*ripple)
    if style!='plume':
        strand_color*=.985+.049*sin(106*x+94*y+58*z+2*ripple)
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
    if style!='plume':
        locks.append(j)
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

locks=[]; strands=[]; tris=[]; hues=[]; normals=[]; skin=[]
def groom(obj,style):
    mesh=obj.data
    colors=[]; weights=[]
    for v in mesh.vertices:
        x,y,z=v.co
        if style=='coat':
            color=pigment(v.co)
            w=bind(v.co)
            # Darken recessed surfaces, the throat and inner legs.
            occlusion=.12*fade((-v.normal.z-.1)/.8)
            if z<.34:occlusion+=.17*fade((.082-abs(x))/.045)
            if -.388<y<-.25:occlusion+=.15*exp(-((z-.587)/.047)**2)
            color*=1-occlusion
        elif style=='plume':
            color=milk
            u=min(range(len(plume)),key=lambda j:(y-plume[j][0])**2+(z-plume[j][1])**2)
            w={'Tail'+(str(u) if u else ''):1}
        else:
            w={style:1}
            color=mix(V((.062,.043,.035)),V((.68,.565,.455)),(z-.629-.17*(y+.35))/.138)
            color=mix(color,umber,fade((y+.36)/.05)*.72)
        colors.append(color)
        weights.append(w)
    paint(obj,colors,weights)
    for tri in mesh.loop_triangles:
        ia,ib,ic=tri.vertices
        a,b,c=[mesh.vertices[j] for j in tri.vertices]
        density=42000 if style=='plume' else (54000 if style=='coat' else 63000)
        if style=='coat' and a.co.z<.319: density=110000
        if style=='coat' and a.co.z>.63: density=41000 if a.co.y<-.397 else 99000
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
        (.147,-.384,.614+.009*s,.005,.011),(.144,-.368,.629+.007*s,.012,.029),
        (.137,-.352,.657+.006*s,.019,.051),
        (.128,-.341,.706,.035,.069),(.107,-.333,.747,.033,.064),
        (.091,-.346,.761,.029,.044),(.076,-.349,.765,.017,.025)]])
    smooth(ear,2)
    for point in ear.data.vertices:
        x,y,z=point.co
        fold=exp(-((y+.361-.25*(z-.727))/.016)**2)
        point.co.x-=s*(.014*fold+.005*fade((.742-z)/.086))
        point.co.x+=s*.005*sin(62*z+2*s)
        point.co.y+=.013*s*fade((.743-z)/.093)
    ear.data.update()
    groom(ear,f'Ear{i}')
    # A dark limbal ring, offset tear duct, upper-lid occlusion and warm
    # inferior iris. The same outline drives both the cornea and the lids.
    eye=f'Eye{i}'
    def orbit_point(u,v):
        arc=max(0,1-u*u)**.65
        x=.052+.0162*u
        z=.72+(.0107 if v>0 else .0094)*v*arc-.0021*u+.0007*(1-u*u)
        y=-.4484+.0084*u+.0022*u*u-.0028*arc*(1-v*v)
        return V((s*x,y,z))
    verts=[]; faces=[]; palette=[]
    for col in range(65):
        u=col/32-1
        for row in range(41):
            v=row/20-1
            point=orbit_point(u,v)
            verts.append(point)
            dx=point.x*s-.0504
            dz=point.z-.721
            radius=(dx*dx+dz*dz)**.5
            angle=atan2(dz,dx)
            striae=.88+.105*sin(79*angle)+.068*cos(133*angle+310*radius)
            brown=mix(V((.063,.037,.023)),V((.222,.122,.071)),(.006-dz)/.014)*striae
            color=mix(V((.006,.005,.007)),brown,(radius-.006)/.0014)
            color=mix(color,V((.016,.011,.016)),(radius-.0099)/.0024)
            color=mix(color,V((.117,.077,.065)),(abs(u)-.69)/.28)
            color*=1-.58*fade((v-.23)/.67)
            # Broad sky reflection and a small off-axis highlight.
            sky=exp(-((dz-.0046+dx*dx*22)/.0026)**2)*fade((.012-abs(dx))/.006)
            color+=V((.043,.056,.077))*sky
            glint=exp(-((dx+.004*s)/.0021)**2-((dz-.0042)/.001)**2)
            palette.append(color.lerp(V((.68,.78,.85)),.76*glint))
            if row and col:
                k=len(verts)-1
                face=(k-42,k-1,k,k-41)
                faces.append(face if s>0 else face[::-1])
    paint(surface('Brown eye',verts,faces),palette,[{eye:1}]*len(verts),cornea)
    for top in (-1,1):
        contour=[]; bands=[]; shade=[]
        for col in range(65):
            u=col/32-1
            arc=max(0,1-u*u)**.55
            for row in range(9):
                t=row/8
                v=orbit_point(u,top)
                v.z+=top*(.0006+(.0036 if top>0 else .0026)*arc)*t
                v.y+=.006*t*t-.0006*sin(t*pi)
                v.x+=s*.003*u*t
                contour.append(v)
                rim=mix(V((.021,.013,.016)),V((.106,.073,.058)),t)
                if top<0:rim+=V((.09,.07,.066))*exp(-((t-.16)/.12)**2)
                shade.append(mix(rim,pigment(v),t*t))
                if col and row:
                    k=len(contour)-1
                    f=(k-10,k-1,k,k-9)
                    bands.append(f if s==top else f[::-1])
        paint(surface('Lid margin',contour,bands),shade,[{eye:1}]*len(shade))


    # Muzzle follicles, whiskers and short sensory hairs above the eyes.
    for j in range(6):
        y=-.545+.008*j
        z=.651+.005*(j%2)+.002*sin(6*j)
        x=s*(.023+.033*max(0,1-((y+.514)/.053)**2-((z-.651)/.033)**2)**.5)
        fixed(egg('Follicle',(x,y,z),(.00046,.00046,.00046)),'Head',V((.32,.25,.20)))
        start=V((x,y,z))
        index=len(strands)
        for t in (0,.47,1):
            center=start+V((s*(.034+.007*(j%3))*t,(.014+.007*j)*t,(.002+.004*j)*t-.027*t*t))
            for sign in ((-1,1) if t<1 else (0,)):
                strands.append(center+V((0,0,sign*.00016*(1-t))))
                normals.append(V((0,-1,0)))
                skin.append({'Head':1})
                hues.append(V((.75,.71,.65)))
        tris.extend([(index,index+1,index+2),(index+1,index+3,index+2),(index+2,index+3,index+4)])
# Dense nasal leather with recessed, swept nares and a central cleft.
nose=tube('Nose',[(0,y,z,w,d) for y,z,w,d in [
    (-.568,.647,.009,.009),(-.571,.654,.023,.018),
    (-.573,.666,.032,.023),(-.572,.678,.037,.024),
    (-.569,.692,.034,.023),(-.563,.7,.024,.017),
    (-.56,.702,.012,.009)]],count=40)
smooth(nose,3)
nap=Random(128)
pigments=[]
for v in nose.data.vertices:
    x,y,z=v.co
    # Broader nares with a slight outward sweep under the bridge.
    v.co.x*=.92
    v.co.z=.675+(z-.675)*.91
    v.co.y+=.002
    u=abs(x)-.017
    h=z-.675-.22*u
    r=((u/.011)**2+(h/.008)**2)**.5
    nares=(1-fade((r-.62)/.52))*fade((-y-.564)/.016)
    cleft=exp(-(x/.0014)**2)*fade((.688-z)/.024)
    grain=nap.uniform(-1,1)
    v.co.y+=.0078*nares+.0016*cleft+.000085*grain
    rim=exp(-((r-1.24)/.18)**2)
    pigments.append(V((.071,.064,.071))*(1+.28*grain+.26*rim-.42*cleft)*(1-.956*nares))
nose.data.update()
paint(nose,pigments,[{'Head':1}]*len(pigments),leather)
# Jaw and lip taper into the cheek rather than ending at the mouth corner.
chin=tube('Chin',[(0,y,z,w,h) for y,z,w,h in [
    (-.546,.601,.021,.009),(-.518,.589,.034,.016),(-.471,.602,.041,.016),
    (-.435,.61,.049,.021),(-.409,.631,.055,.023),(-.386,.645,.05,.019)]],'y')
smooth(chin,2)
paint(chin,[mix(ink,milk,fade((v.co.y+.54)/.088))*(.69+.18*fade((v.co.z-.593)/.02)) for v in chin.data.vertices],[{'Jaw':1}]*len(chin.data.vertices))
for face in chin.data.loop_triangles:
    a,b,c=[chin.data.vertices[j] for j in face.vertices]
    for _ in range(int(face.area*59000+rng.random())):
        u,v=rng.random(),rng.random()
        if u+v>1:u,v=1-u,1-v
        point=a.co*(1-u-v)+b.co*u+c.co*v
        n=(a.normal*(1-u-v)+b.normal*u+c.normal*v).normalized()
        if n.z<.2:
            fibre(point,n,'chin',mix(ink,milk,fade((point.y+.54)/.088))*.79,{'Jaw':1})
mouth=tube('Mouth',[(0,y,z,w,h) for y,z,w,h in [
    (-.531,.619,.018,.018),(-.514,.623,.034,.026),(-.486,.627,.049,.028),
    (-.452,.626,.045,.017),(-.427,.631,.046,.011),(-.405,.639,.05,.005),
    (-.399,.645,.049,.003)]],'y')
smooth(mouth,2)
paint(mouth,[mix(V((.075,.021,.029)),ink,(v.co.z-.609)/.033) for v in mouth.data.vertices],
      [{'Jaw':1}]*len(mouth.data.vertices))
lip=tube('Lower lip',[(0,y,z,w,h) for y,z,w,h in [
    (-.548,.600,.021,.0045),(-.529,.598,.033,.006),(-.471,.609,.046,.007),
    (-.438,.621,.048,.007),(-.413,.638,.052,.008),(-.401,.647,.047,.005)]],'y')
fixed(smooth(lip,2),'Jaw',V((.057,.037,.042)),wet)
# Lower dental arch sits inside the lip. The gum line follows the moving jaw.
enamel=V((.46,.399,.339))
gum=V((.145,.045,.049))
for s in (-1,1):
    for j in range(3):
        x=(.0035+j*.0068)*s
        y=-.541+.005*(x/.02)**2
        fixed(egg('Incisor',(x,y,.605+.0008*j+.0006*sin(j*4+s)),(.0036,.0036,.0043)),'Jaw',enamel)
    canine=tube('Canine',[(s*x,y,z,w,d) for x,y,z,w,d in [
        (.022,-.533,.601,.004,.005),(.023,-.535,.608,.0042,.005),
        (.025,-.533,.615,.0032,.004),(.027,-.531,.620,.001,.001)]])
    fixed(smooth(canine,2),'Jaw',enamel)
    fixed(egg('Gingiva',(s*.011,-.539,.602),(.014,.006,.0045)),'Jaw',gum,wet)
    fixed(egg('Gingiva',(s*.024,-.528,.605),(.006,.012,.006)),'Jaw',gum,wet)
fixed(egg('Tongue base',(0,-.523,.615),(.020,.012,.008)),'Jaw',V((.17,.046,.062)),matte)
tongue=tube('Tongue',[(0,-.555,.588,.011,.005),(0,-.556,.596,.026,.011),
    (0,-.551,.613,.027,.015),(0,-.515,.629,.031,.032),(0,-.49,.63,.029,.033)])
smooth(tongue,2)
for v in tongue.data.vertices:
    v.co.y+=.0028*exp(-(v.co.x/.003)**2)
paint(tongue,[V((.65,.30,.37))*(.82+.16*fade(abs(v.co.x)/.006)) for v in tongue.data.vertices],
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
# Isolate the approved tail's original random stream from all body edits.
rng=Random(92)
for _ in range(482880):
    rng.random()
groom(smooth(surface('Plume',points,polygons),2),'plume')
fur=surface('Guard hairs',strands,tris)
paint(fur,hues,skin)
fur.data.normals_split_custom_set_from_vertices(normals)

# Give each bent tuft its own root-to-tip coordinates. The plume, whiskers
# and short filaments keep zero UV and the original vertex shading.
import numpy as np
coords=np.zeros((len(strands),2),dtype=np.float32)
for j in locks:
    coords[j:j+7]=[(0,0),(1,0),(0,.42),(1,.42),(0,.77),(1,.77),(.5,1)]
indices=np.empty(len(fur.data.loops),dtype=np.int32)
fur.data.loops.foreach_get('vertex_index',indices)
uv=fur.data.uv_layers.new(name='Fibres')
uv.data.foreach_set('uv',coords[indices].ravel())
# Bind coordinates for seamless fur detail across the solid coat and its locks.
# A negative sentinel leaves the original plume shading untouched.
grain=np.array([(x+.5-.56*y,z) if not any(k.startswith('Tail') for k in w)
                else (-1,0) for (x,y,z),w in zip(strands,skin)],dtype=np.float32)
grain_uv=fur.data.uv_layers.new(name='FurDetail')
grain_uv.data.foreach_set('uv',grain[indices].ravel())
fur.data.update()
# Store bind-space coordinates in metre units, independent of pose.
# This keeps the projection attached to each moving surface as it deforms.
for item in sc.objects:
    if item.type!='MESH' or not item.name.startswith(('Dylan coat','Brown eye','Lid margin','Nose','Fold')):
        continue
    mesh=item.data
    count=len(mesh.vertices)
    rest=np.empty(count*3,dtype=np.float32)
    mesh.vertices.foreach_get('co',rest)
    rest=rest.reshape(-1,3)
    indices=np.empty(len(mesh.loops),dtype=np.int32)
    mesh.loops.foreach_get('vertex_index',indices)
    for name,values in [('FacialXZ',np.column_stack((rest[:,0]+.5,rest[:,2]))),
                        ('FacialDepth',np.column_stack((-rest[:,1],np.full(count,.5))))]:
        uv=mesh.uv_layers.new(name=name)
        uv.data.foreach_set('uv',values[indices].astype(np.float32).ravel())
    mesh.update()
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
