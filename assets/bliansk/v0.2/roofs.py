"""Add chimneys, roof hatches, ventilation and attic windows once per shared mesh."""
import bpy, bmesh, math
from mathutils import Euler,Vector
specs = {
 'chata':(8,8,10,5.6,2.4),'chata_d':(9,8,10,5.6,2.4),
 'sklad':(12,18,40,9,0),'hala':(13,36,110,12,0),'logistika':(14,40,90,8,0),
 'dom_b':(1,16,14,17.4,3.2),'dom_p':(2,16,14,17.4,3.2),
 'dom_g':(3,16,14,17.4,3.2),'dom_dark':(4,14,12,11.2,2.6),
 'dom_nizky':(5,12,12,11.2,2.6),'dom_uzky':(6,9,14,17.4,3),
 'dom_vysoky':(7,16,14,23.6,2.4),'panel_dlhy':(15,14,60,31,0),
 'panel_dvor':(16,12,36,25,0),'panel_bod':(17,18,18,45,0),
 'stred':(20,20,28,22,0)}
def install(scene):
    done=set()
    for o in scene.objects:
        if o.name.startswith('INST_'):
            key=o.name[5:].rsplit('_',1)[0]
        elif o.name.startswith('SM_Bld_'):
            key=next((k for k,v in specs.items() if int(o.name[7:9])==v[0]),None)
        else:
            continue
        if key not in specs or o.data in done or o.data.get('roof02'):continue
        me=o.data;done.add(me)
        bm=bmesh.new();bm.from_mesh(me)
        uv=bm.loops.layers.uv.verify()
        def slot(name):
            return next((i for i,m in enumerate(me.materials) if name in m.name),0)
        metal=slot('DarkSteel');glass=slot('WindowGlass');trim=slot('Sandstone')
        def block(x,y,z,w,d,h,m,angle=0):
            vs=bmesh.ops.create_cube(bm,size=1)['verts']
            transform=Euler((angle,0,0)).to_matrix()
            for v in vs:
                v.co=transform@Vector((w*v.co.x,d*v.co.y,h*v.co.z))+Vector((x,y,z))
            for f in {f for v in vs for f in v.link_faces}:
                f.material_index=m;f.normal_update()
                axes=sorted(range(3),key=lambda j:abs(f.normal[j]))[:2]
                for loop in f.loops:loop[uv].uv=[loop.vert.co[j]*.25 for j in axes]
        number,w,d,h,r=specs[key]
        if r:
            for k in [-1,1]:
                x=k*w*.331 if w>=d else 0
                if w<d and k>0:continue
                top=h+r+.95
                block(x,.32,top-1.11,.84,.57,2.22,0)
                block(x,.32,top,.97,.72,.16,trim)
                for side in [-1,1]:
                    block(x+side*.224,.32,top+.25,.241,.254,.344,metal)
                    block(x+side*.224,.32,top+.43,.29,.31,.05,metal)
            if w>=d:
                for i in [-1,0,1]:
                    x=i*w*.28;y=-d*.32;z=h+.2+r*(1+y/(d*.5+.12))
                    block(x,y,z+.38,1.42,1.54,1.58,0)
                    block(x,y-.8,z+.55,1.05,.11,1.02,trim)
                    block(x,y-.86,z+.55,.89,.036,.89,glass)
                    block(x,y-.89,z+.55,.048,.045,.92,metal)
                    block(x,y,z+1.178,1.63,1.95,.126,metal,.109)
                block(0,0,h+r+.2,w+.31,.22,.141,metal)
        else:
            z=h+.36
            block(0,1,z+1.1,3.8,4,2.2,0)
            block(0,1,z+2.25,4,4.2,.122,metal)
            block(0,-1.03,z+1.02,.92,.097,2.04,metal)
            for k in [-1,1]:
                block(k*(w/2-.17),0,z+.17,.16,d,.34,trim)
                block(0,k*(d/2-.17),z+.17,w-.5,.16,.34,trim)
                for j in range(max(1,int(d//16))):
                    y=k*(5+j*7)
                    block(1,y,z+.54,1.88,1.8,1.08,metal)
                    for t in range(7):block(1,y-.92,z+.17+.115*t,1.74,.06,.044,trim)
        bm.to_mesh(me);bm.free();me.update();me['roof02']=True
    return len(done)
