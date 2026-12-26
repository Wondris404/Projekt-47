"""Rest pose adjustments in armature space, for the seven street rigs."""
import bpy
from mathutils import Vector
def relax():
    for o in bpy.context.scene.objects:
        if o.name.startswith('LGT_02_Shop'):
            o.visible_transmission=False
            o.visible_glossy=False
            o.data.shadow_soft_size=.09
            o.data.energy=42
        if o.type!='ARMATURE' or 'upperarm_l' not in o.pose.bones:continue
        for sign,side in [(1,'l'),(-1,'r')]:
            bend=.44 if ('Chodec' in o.name and sign==1) else .19
            for key,aim in [('upperarm',(.17*sign,.1,-1)),('lowerarm',(-.045*sign,-bend,-1)),('hand',(-.08*sign,-.15,-1))]:
                p=o.pose.bones[key+'_'+side]
                t=p.matrix.copy()
                q=(p.tail-p.head).rotation_difference(Vector(aim))
                new=q.to_matrix().to_4x4()@t
                new.translation=t.translation
                p.matrix=new
                bpy.context.view_layer.update()
relax()
