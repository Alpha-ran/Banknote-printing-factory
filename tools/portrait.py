"""Portrait-space diffuse painting and expression targets, in Blender metres."""
import bpy
import numpy as np

def complexion(mat, color, female, seed):
    n=768
    z,x=np.mgrid[0:n,0:n]/(n-1)
    z=z*.26
    x=(x-.5)*.20
    rng=np.random.default_rng(seed)
    rgb=np.array([int(color[i:i+2],16) for i in (0,2,4)])/255.
    def spot(a,b,w,h):
        return np.exp(-((np.abs(x)-a)/w)**2-((z-b)/h)**2)
    # Warm capillaries across the cheeks, softer transition into the temples.
    shade=1-.153*spot(.031,.124,.024,.014)-.11*spot(.031,.111,.017,.006)
    shade-=.17*spot(0,.079,.018,.004)+.15*spot(.013,.101,.005,.021)
    shade-=.12*spot(0,.045,.019,.005)+.08*spot(.057,.071,.017,.023)
    shade+=.11*spot(0,.108,.006,.028)+.09*spot(.039,.098,.018,.009)
    shade+=.07*spot(0,.152,.037,.017)+.05*spot(0,.032,.014,.006)
    shade-=.062*spot(.022+.28*(.081-z),.071,.003,.012)
    shade-=.13*spot(.063,.153,.018,.062)+.145*spot(0,.187,.069,.012)
    shade+=rng.normal(0,.018,(n,n))
    tint=spot(.042,.09,.022,.016)+.52*spot(0,.086,.013,.011)
    col=rgb*shade[:,:,None]+tint[:,:,None]*np.array([.045,-.039,-.022])
    if female:
        col-=spot(.031,.128,.02,.005)[:,:,None]*np.array([.075,.092,.05])
    for i in range(58):
        a,b=rng.uniform(-.056,.056),rng.uniform(.085,.112)
        col*=1.-rng.uniform(.04,.145)*np.exp(-((x-a)**2+(z-b)**2)/rng.uniform(.00000005,.0000004))[:,:,None]
    im=bpy.data.images.new(mat.name+" portrait",n,n,alpha=False)
    rgba=np.ones((n,n,4),dtype=np.float32)
    rgba[:,:,:3]=np.clip(col,0,1)
    im.pixels.foreach_set(rgba.ravel())
    im.update()
    im.pack()
    nodes=mat.node_tree.nodes
    tex=nodes.new("ShaderNodeTexImage")
    tex.image=im
    mat.node_tree.links.new(tex.outputs["Color"],nodes.get("Principled BSDF").inputs["Base Color"])

def expression(obj):
    v=obj.data.vertices
    base=np.empty(3*len(v),dtype=np.float32)
    v.foreach_get("co",base)
    base=base.reshape((-1,3))
    x,y,z=base.T
    ax=np.abs(x)
    front=np.clip((-y-.034)/.036,0,1)
    def mask(a,b,w,h):
        return front*np.exp(-((ax-a)/w)**2-((z-b)/h)**2)
    def key(name,dx,dy,dz):
        delta=np.column_stack((dx,dy,dz))
        if np.max(np.abs(delta))<.00004:return
        if not obj.data.shape_keys:obj.shape_key_add(name="Basis")
        k=obj.shape_key_add(name=name,from_mix=False)
        k.data.foreach_set("co",np.ascontiguousarray(base+delta,dtype=np.float32).ravel())
    zero=x*0
    center=.118+.0012*(ax-.0165)/.028
    lids=front*np.clip((.013-np.abs(z-center))/.006,0,1)*np.clip((.02-np.abs(ax-.0305))/.005,0,1)
    key("Blink",zero,-.00045*lids,(center-z)*.964*lids)
    if obj.data.materials[0].name.startswith("Gaze"):
        # Horizontal excursion follows the local depth of the corneal surface.
        for direction,label in [(-1,"LookLeft"),(1,"LookRight")]:
            shift=direction*.00235*front
            key(label,shift,.36*np.sign(x)*shift,zero)
        key("LookDown",zero,zero,-.00165*front)
    brow=mask(.021,.136,.016,.007)
    corner=mask(.022,.058,.009,.008)
    key("Worry",-.0013*np.sign(x)*brow,-.0007*brow,.0028*brow-.00148*corner)
    lower=mask(0,.049,.024,.016)*np.clip((.058-z)/.003,0,1)
    key("Speak",zero,.0012*lower,-.0052*lower)
    key("Listen",zero,-.00042*mask(.031,.11,.014,.009),.0012*mask(.032,.114,.019,.004))
    cheek=mask(.038,.093,.021,.019)
    key("Relief",np.sign(x)*.002*corner,-.001*cheek,.0032*corner+.0016*cheek)
