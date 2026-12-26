"""Błiańsk • Główna. Run in Blender 5.3 with Hlavna.blend open."""
import bpy as b, bmesh, math, random, os
from math import sin, cos, pi, tau
from mathutils import Vector, Euler
rng=random.Random(4702)
s=b.context.scene
objects=b.data.objects
root=b.data.collections.new("COL_Glowna_02")
s.collection.children.link(root)
def color(h):
    return tuple(((int(h[i:i+2],16)/255+.055)/1.055)**2.4 for i in [0,2,4])+(1,)
materials=[]
def material(key,h,r=.55,metal=0,emit=0):
    m=b.data.materials.new('MAT_02_'+key)
    p=m.node_tree.nodes.get('Principled BSDF').inputs
    m.diffuse_color=p['Base Color'].default_value=color(h)
    p['Metallic'].default_value=metal
    p['Roughness'].default_value=r
    if emit:
        p['Emission Color'].default_value=color(h)
        p['Emission Strength'].default_value=emit
    materials.append(m)
    return len(materials)-1
iron=material('Iron','223035',.35,.76)
gold=material('Brass','c7985d',.25,.78)
teal=material('Enamel','154843',.29,.21)
milk=material('Paint','eadbbd')
red=material('Clay','b45936')
oak=material('Oak','895035')
ink=material('Chalkboard','152628')
white=material('China','fff3df',.31)
lit=material('Opal','ffbf6a',.26,0,4)
blue=material('Cobalt','164375',.32)
nickel=material('Zinc','7c8481',.5,.7)
soil=material('Earth','362617')
leaves=[material('Leaf'+str(i),c) for i,c in enumerate(['38512b','6a863a','1f492e','85954b'])]
petals=[material('Bloom'+str(i),c) for i,c in enumerate(['faac33','c6213c','ef7996','fff0d9','bd6baf'])]
bm=bmesh.new()
def mesh(name,bevel=.004):
    global bm
    bm.normal_update()
    uv=bm.loops.layers.uv.new()
    for f in bm.faces:
        axes=sorted(range(3),key=lambda i:abs(f.normal[i]))[:2]
        for l in f.loops:l[uv].uv=[l.vert.co[i] for i in axes]
    used=sorted(set(f.material_index for f in bm.faces))
    for f in bm.faces:f.material_index=used.index(f.material_index)
    data=b.data.meshes.new(name)
    bm.to_mesh(data);bm.free();bm=bmesh.new()
    for i in used:data.materials.append(materials[i])
    o=objects.new('SM_02_'+name,data);root.objects.link(o)
    if bevel:
        m=o.modifiers.new('Edges','BEVEL');m.width=bevel;m.segments=2;m.harden_normals=True
    return o
def primitive(vs,pt,m,rot=None):
    if rot:rot=Euler(rot).to_matrix()
    for v in vs:
        if rot:v.co=rot@v.co
        v.co+=Vector(pt)
        for f in v.link_faces:f.material_index=m
def box(x,y,z,w,d,h,m,rot=None):
    vs=bmesh.ops.create_cube(bm,size=1)['verts']
    for v in vs:v.co.x*=w;v.co.y*=d;v.co.z*=h
    primitive(vs,(x,y,z),m,rot)
def cyl(x,y,z,r,h,m,n=16,rt=None,rot=None):
    vs=bmesh.ops.create_cone(bm,cap_ends=True,segments=n,radius1=r,radius2=r if rt==None else rt,depth=h)['verts']
    primitive(vs,(x,y,z),m,rot)
def label(body,x,y,z,size,m,angle=0):
    d=b.data.curves.new(body,'FONT');d.body=body;d.align_x='CENTER';d.align_y='CENTER';d.size=size;d.extrude=.002;d.bevel_depth=.0006;d.materials.append(materials[m])
    o=objects.new('TXT_02_'+body,d);root.objects.link(o);o.rotation_euler=(pi/2,0,angle);o.location=(x,y,z)
def planter(x,y,z,r,flowers,kind):
    cyl(x,y,z+r*.56,r*.67,r*1.12,kind,18,r)
    cyl(x,y,z+1.08*r,r*1.04,r*.14,kind)
    cyl(x,y,z+1.16*r,r*.94,.012,soil)
    for i in range(flowers):
        a=i*2.39996;u=cos(a);v=sin(a);d=r*rng.uniform(.15,.94)
        X=x+u*d;Y=y+v*d;H=r*rng.uniform(1,2.1);Z=z+1.16*r+H
        cyl(X,Y,Z-H/2,.004,H,leaves[2],5)
        for j in range(5):
            t=a+j*2.4;U=cos(t);V=sin(t);k=Z-H*(.22+.14*j)
            vs=[(X,Y,k),(X-.022*V+U*r*.35,Y+.022*U+V*r*.35,k+.055),(X+U*r*.84,Y+V*r*.84,k+.09),(X+.022*V+U*r*.35,Y-.022*U+V*r*.35,k+.035)]
            bm.faces.new([bm.verts.new(p) for p in vs]).material_index=rng.choice(leaves)
        c=petals[flowers%5]
        for j in range(6):
            t=j*tau/6
            vs=bmesh.ops.create_icosphere(bm,subdivisions=1,radius=.022)['verts']
            primitive(vs,(X+.026*cos(t),Y+.026*sin(t),Z),c)
        cyl(X,Y,Z+.012,.021,.022,petals[0],8)
for x in [-32,-16,0,16,32]:
    for k in [-1,1]:
        X=x+k*7.52
        cyl(X,-7.16,8.7,.067,17,iron,14)
        for z in [1.1,3.8,6.1,9.3,12.6,15.9]:
            cyl(X,-7.16,z,.079,.095,nickel)
            box(X,-7.06,z,.05,.13,.06,iron)
        for j in range(10):box(x+k*7.83,-7.044,.34+j*.39,.3,.088,.36,milk)
        X=x+k*.91
        box(X,-7.08,2.46,.14,.12,.37,iron)
        box(X,-7.27,2.59,.05,.45,.065,iron)
        cyl(X,-7.46,2.46,.114,.24,lit,8,.139)
        cyl(X,-7.46,2.64,.18,.13,iron,8,.047)
        cyl(X,-7.46,2.32,.124,.055,gold,8)
        for j in range(4):
            t=j*pi/2
            cyl(X+.126*cos(t),-7.46+.126*sin(t),2.46,.009,.25,iron,8)
    box(x+1.38,-7.038,1.97,.46,.076,.42,blue)
    label(str(24+x//8),x+1.38,-7.084,1.973,.293,white)
    box(x-.91,-7.045,1.53,.145,.09,.28,gold)
    for j in range(4):box(x-.91,-7.095,1.6-.046*j,.096,.014,.017,ink)
    for k in [-1,1]:
        box(x+k*.51,-7.018,1.22,.087,.11,2.12,oak)
        box(x+k*.455,-7.08,1.15,.023,.06,.34,gold)
    box(x,-7.02,2.29,1.1,.12,.13,oak)
    mesh('Front_'+str(x))
for i,X in enumerate([-6.45,-3.22]):
    for tier in range(3):
        Y=-8.08+.24*tier;Z=.27+.275*tier
        box(X,Y,Z,1.65,.335,.06,oak)
        for side in (-1,1):
            box(X+.74*side,Y,(Z+.14)/2,.055,.11,Z-.14,iron)
        for j in range(5):planter(X+(j-2)*.31,Y,Z+.03,.133,10+(tier*2+j+i)%5,[red,teal,milk][tier])
    mesh('Flora_'+str(i),0)
for i,x in enumerate([3.32,5.75,7.26,-12.1]):
    y=-7.87
    cyl(x,y,.172,.252,.064,iron,28,.212)
    cyl(x,y,.539,.045,.69,iron)
    cyl(x,y,.875,.367,.054,oak,32)
    cyl(x,y,.911,.371,.018,gold,32)
    for k in [-1,1]:
        X=x+.58*k
        for a in [-1,1]:
            cyl(X+a*.146,y-.14,.355,.018,.43,iron,8)
            box(X+a*.146,y,.552,.043,.346,.044,iron)
            cyl(X+.146*a,y+.157,.574,.019,.868,iron,8)
        for j in range(4):box(X,y-.14+j*.093,.592,.39,.082,.038,oak)
        for j in range(2):box(X,y+.157,.884+j*.093,.395,.034,.075,oak)
        X=x+.186*k
        cyl(X,y,.928,.094,.018,white,22)
        cyl(X,y,.99,.047,.108,white,22,.066)
        cyl(X,y,1.044,.057,.003,soil,22)
    cyl(x,y+.16,1.028,.051,.217,teal,12,.028)
    mesh('Kawa_'+str(i),0)
for i,(x,name,price) in enumerate([(-1.64,'FLORA','BUKIETY'),(2.04,'KAWA','12 zl')]):
    y=-8.89
    box(x,y,.653,.556,.08,.844,oak)
    box(x,y-.05,.65,.49,.023,.761,ink)
    for a in [-1,1]:
        for j in [-1,1]:box(x+.257*a,y+.16*j,.61,.037,.044,.956,oak,(-j*.28,0,0))
    label(name,x,y-.066,.869,.118,white);label(price,x,y-.066,.51,.084,milk)
    for j in [-1,1]:box(x,y-.069,.69+.043*j,.35,.01,.009,gold)
mesh('Menus')
for x in [-7.1,1.95,9.1,23]:
    box(x,-7.56,3.22,.047,1.15,.06,iron)
    for j in [-1,1]:cyl(x,-7.73+.16*j,3.03,.013,.37,gold)
    cyl(x,-7.73,2.685,.341,.118,gold,40,rot=(0,pi/2,0))
    cyl(x,-7.73,2.685,.303,.127,teal,40,rot=(0,pi/2,0))
    for k in [-1,1]:label('47' if x>0 else 'F',x+k*.067,-7.73,2.685,.305,milk,k*pi/2)
mesh('Medallions')
for x in [-7.2,1.2,8.3,15.6,22.4]:
    box(x,-10.51,.005,.69,.4,.01,iron)
    for j in range(12):box(x-.315+j*.057,-10.51,.011,.019,.394,.012,nickel)
for x in [-7.64,6.92,21]:
    y=-12.06
    cyl(x,y,.004,.385,.008,iron,48)
    cyl(x,y,.009,.347,.006,nickel,48)
    for j in range(-6,7):
        box(x,y+j*.046,.014,2*math.sqrt(.328**2-(.046*j)**2),.023,.005,iron)
mesh('Drainage',0)
for x in [-8,6,20,34]:
    for z,r,h in [(.87,.158,.08),(1.02,.108,.26),(1.24,.094,.18),(4.33,.092,.17)]:
        cyl(x,-9.75,z,r,h,iron)
    cyl(x,-9.75,1.35,.09,.05,gold)
    box(x,-9.83,2.665,.66,.046,.66,blue)
    for j in [-1,1]:box(x+j*.327,-9.858,2.665,.018,.012,.664,white)
    label('P',x,-9.867,2.665,.56,white)
mesh('Parking')
# Framed entrance, brass mail slot, shop displays and lamps.
for x in [-32,-16,0,16,32]:
    box(x,-6.956,1.21,.954,.071,2.1,teal)
    for k in [-1,1]:
        box(x+k*.222,-7.008,1.592,.376,.052,1.169,ink)
        for t in [-1,1]:
            box(x+k*.222+t*.19,-7.042,1.592,.024,.021,1.199,gold)
        for z in [1.01,1.72,2.18]:box(x+k*.222,-7.042,z,.4,.021,.022,gold)
        box(x+k*.222,-7.007,.59,.372,.042,.604,oak)
    box(x,-7.058,.882,.351,.034,.057,gold)
    box(x,-7.081,.882,.295,.016,.018,ink)
    cyl(x+.39,-7.084,1.12,.025,.227,gold)
    mesh('Door_'+str(x),.002)
for side in [-1,1]:
    for j in [3.2,6.4]:
        x=j*side
        for z in [.72,1.23,1.74]:
            box(x,-6.54,z,2.1,.38,.043,oak)
            for i in range(7):
                X=x+(i-3)*.258
                c=[gold,teal,milk,red][rng.randrange(4)]
                cyl(X,-6.53,z+.165,.081,.29,c,12,.069)
                cyl(X,-6.53,z+.313,.074,.021,gold,12)
        for k in [-1,1]:box(x+k*1.03,-6.54,1.19,.041,.33,1.99,iron)
        cyl(x,-6.55,2.75,.194,.19,lit,24,.087)
        cyl(x,-6.55,3.35,.014,1.06,iron)
        lamp=b.data.lights.new('LGT_02_Shop','POINT')
        lamp.energy=96;lamp.color=(1,.62,.27);lamp.shadow_soft_size=.38
        obj=objects.new(lamp.name,lamp);obj.location=(x,-6.23,2.42);root.objects.link(obj)
    mesh('Display_'+str(side),.003)
for m in b.data.materials:
    if 'ShopGlass' in m.name:
        bs=m.node_tree.nodes.get('Principled BSDF')
        if bs:
            bs.inputs['Base Color'].default_value=(.82,.91,.92,1)
            bs.inputs['Roughness'].default_value=.045
            bs.inputs['Transmission Weight'].default_value=.98
for name,x,y,angle in [('ARM_01_Chodec_StareMesto',-6.94,-8.99,1.08),('ARM_02_Obyvatelka_Nabrezie',-2.37,-8.94,-1.69),('ARM_04_Policajt_Bliansk',1.17,-9.21,.98)]:
    o=objects.get(name)
    if o:
        o.location.x=x;o.location.y=y;o.rotation_euler.z=angle

# Store the reusable street dressing separately from the packed city.
b.data.libraries.write(os.path.abspath('Glowna-kit.blend'),{root},compress=True)
