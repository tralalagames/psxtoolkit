"""Blender authoring source for the SIU street floor. Run after bake_textures.py."""
import bpy
import bmesh
import math
import random
from pathlib import Path
from mathutils import Vector

ROOT = Path.cwd()
WORK = ROOT / ".godot/hq-work"
DEST = ROOT / "examples/action_rpg/headquarters/models"
SOURCE = ROOT / "design/glass-ward/headquarters"
DEST.mkdir(exist_ok=True, parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = random.Random(12)
materials = {}
groups = {}
projection = None
current = None

def material(name, color=(1,1,1), texture=None, glow=0, metal=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    shader=m.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value=(*color,1)
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=.69 if not metal else .39
    if texture:
        tex=m.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image=bpy.data.images.load(str(WORK/(texture+".png")),check_existing=True)
        tex.interpolation="Closest"
        m.node_tree.links.new(tex.outputs["Color"],shader.inputs["Base Color"])
    if glow:
        shader.inputs["Emission Color"].default_value=(*color,1)
        shader.inputs["Emission Strength"].default_value=glow
    materials[name]=m
    return m

def rgb(h):
    s=bytes.fromhex(h)
    return tuple(((v/255+.055)/1.055)**2.4 if v>10 else v/3294.6 for v in s)
for name,col in dict(iron="394448",brass="b89a63",ivory="dfc8a5",teal="355e5d",maroon="884740",rubber="24292a",gold="d49445",skin="a97860",hair="332a2d",coat="4e4549",denim="39424d",linen="aba598",red="ae4330",blue="526e7d",moss="657057",night="354853",lightstone="8e8e83").items():
    material(name,rgb(col),metal=.25 if name in ("iron","brass") else 0)
for name,col in [("lamp","ffd788"),("exitlight","a9e8dd"),("redlamp","ff5943"),("window","accdd6")]:
    material(name,rgb(col),glow=1)
for name in ("enamel","patina","terrazzo","service-floor","directory","timetable","notice","poster","glass","partner","street","threshold","workshop","egress","commuter","night-clerk"):
    material(name,texture=name)
def group(name):
    global current
    current=bpy.data.collections.new(name);bpy.context.scene.collection.children.link(current);groups[name]=current

def bcoord(p): return (p[0],-p[2],p[1])
def mesh(name,verts,faces,mat,uv="tile",tile=1.0):
    data=bpy.data.meshes.new(name)
    data.from_pydata([bcoord(v) for v in verts],[],faces)
    data.update()
    bm=bmesh.new();bm.from_mesh(data);bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:]);bm.to_mesh(data);bm.free()
    obj=bpy.data.objects.new(name,data);current.objects.link(obj);data.materials.append(materials[mat])
    uvs=data.uv_layers.new()
    for f in data.polygons:
        nx,ny,nz=f.normal.x,f.normal.z,-f.normal.y
        for li in f.loop_indices:
            x,y,z=verts[data.loops[li].vertex_index]
            if uv=="prop":
                w,h,d=projection
                if abs(nx)>max(abs(nz),.45):
                    k=1 if nx>0 else 3; u=.5+(-z if nx>0 else z)/d;v=y/h
                elif abs(ny)>.87 and abs(nz)<.45:
                    k=2;u=.46+.08*x/w;v=.8+.08*z/d
                else:
                    k=0 if nz>=0 else 2;u=.5+(x if nz>=0 else -x)/w;v=y/h
                u=(k%2+min(.995,max(.005,u)))/2
                v=(1-k//2+min(.995,max(.005,v)))/2
            elif uv=="visitor":
                center,unit=visitor_projection
                dx=(x if nz>=0 else -x)/unit
                u=(.5+dx/342+(0 if nz>=0 else 1))/2
                v=1-(1010-y/unit)/1024
            elif uv=="partner":
                u=.5+x/1.23;v=(y+.017)/1.845
                if nz<-.32:
                    if y>1.62: u,v=.49,.95
                    elif y>0.48: u,v=.63+x*.08,.49+y*.08
                    else: u,v=.61+x*.05,.13+y*.12
            elif uv=="face":
                xs=[p[0] for p in verts];ys=[p[1] for p in verts]
                u=(x-min(xs))/max(.001,max(xs)-min(xs));v=(y-min(ys))/max(.001,max(ys)-min(ys))
            else:
                if abs(ny)>.65:u,v=x/tile,-z/tile
                elif abs(nx)>.65:u,v=z/tile,y/tile
                else:u,v=x/tile,y/tile
            uvs.data[li].uv=(u,v)
    return obj
def box(name,center,size,mat,uv="tile",tile=1):
    x,y,z=center;w,h,d=(v*.5 for v in size)
    verts=[(x+i*w,y+j*h,z+k*d) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    return mesh(name,verts,[(0,1,3,2),(4,6,7,5),(0,4,5,1),(2,3,7,6),(0,2,6,4),(1,5,7,3)],mat,uv,tile)
def extrusion(name,poly,a,b,axis,mat,uv="tile"):
    verts=[(x,y,t) if axis=="z" else (t,y,x) for t in [a,b] for x,y in poly]
    n=len(poly)
    faces=[list(range(n)),list(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    return mesh(name,verts,faces,mat,uv)
def bar(name,a,b,r,mat,r2=None,segments=8,uv="tile"):
    a,b=Vector(a),Vector(b);n=(b-a).normalized()
    ref=Vector((0,0,1)) if abs(n.z)<.85 else Vector((0,1,0))
    s=n.cross(ref).normalized();t=n.cross(s)
    pts=[tuple(c+rad*(math.cos(i*math.tau/segments)*s+math.sin(i*math.tau/segments)*t)) for c,rad in [(a,r),(b,r if r2 is None else r2)] for i in range(segments)]
    return mesh(name,pts,[list(range(segments)),list(range(segments,2*segments))]+[(i,(i+1)%segments,(i+1)%segments+segments,i+segments) for i in range(segments)],mat,uv)
def plate(name,x,y,z,w,h,d,corner,mat,uv="tile"):
    outline=[(-w/2+corner,0),(w/2-corner,0),(w/2,corner),(w/2,h-corner),(w/2-corner,h),(-w/2+corner,h),(-w/2,h-corner),(-w/2,corner)]
    return extrusion(name,[(x+a,y+b) for a,b in outline],z-d/2,z+d/2,"z",mat,uv)
def join(objects,name,origin=None):
    bpy.ops.object.select_all(action="DESELECT")
    for ob in objects:ob.select_set(True)
    ob=objects[0];bpy.context.view_layer.objects.active=ob
    if len(objects)>1:bpy.ops.object.join()
    ob.name=name
    if origin:
        bpy.context.scene.cursor.location=bcoord(origin)
        bpy.ops.object.origin_set(type="ORIGIN_CURSOR")
    return ob
def consolidate(static_name="Housing",exclude=()):
    group_objects=[o for o in current.objects if o.name not in exclude]
    if group_objects:join(group_objects,static_name)
def prop(name,w,h,d):
    global projection
    group(name);projection=(w,h,d);material(name,texture=name)
def P(n,c,s):return box(n,c,s,current.name,"prop")
def E(n,outline,a,b,axis="z"):return extrusion(n,outline,a,b,axis,current.name,"prop")
def C(n,x,y,z,w,h,d,r):return plate(n,x,y,z,w,h,d,r,current.name,"prop")
def B(n,a,b,r,r2=None):return bar(n,a,b,r,current.name,r2,10,"prop")

prop("lift-door",2.2,2.5,.4)
for sign in [-1,1]:
    outline=[(.82,0),(1.10,0),(1.10,2.28),(.88,2.5),(.78,2.19),(.82,2.12)]
    E("Jamb",[(sign*x,y) for x,y in outline],-.18,.18)
    P("LeafL" if sign==-1 else "LeafR",(sign*.41,1.08,.03),(.817,2.16,.10))
E("Lintel",[(-1.10,2.27),(-.88,2.5),(.88,2.5),(1.10,2.27),(.82,2.12),(-.82,2.12)],-.2,.2)
consolidate("LiftFrame",("LeafL","LeafR"))
prop("badge-reader",.43,1.12,.40)
P("Foot",(0,.033,0),(.43,.066,.40))
P("Post",(0,.49,-.017),(.282,.86,.245))
E("SlantHead",[(-.17,.85),(.15,.85),(.15,.91),(-.12,1.12),(-.17,1.12)],-.172,.172,"x")
consolidate("Reader")
prop("pa-speaker",.72,.46,.16)
C("Cabinet",0,0,-.012,.70,.455,.13,.022)
C("Grille",0,.015,.071,.72,.44,.02,.018)
P("Pilot",(.27,.135,.086),(.067,.079,.012))
consolidate("Speaker",("Pilot",))
prop("wall-cassette",1,1,.14)
C("Shell",0,0,0,1,1,.13,.085)
C("AccessCover",0,.023,.068,.95,.952,.014,.075)
consolidate("Cassette")
prop("waiting-bench",1.65,.88,.57)
for x in [-.55,0,.55]:
    E("Seat",[(-.28,.85),(-.22,.875),(-.105,.51),(-.06,.49),(.25,.48),(.28,.448),(.264,.403),(-.11,.406),(-.16,.45)],x-.263,x+.263,"x")
P("Beam",(0,.39,-.045),(1.54,.10,.11))
for x in [-.65,.65]:
    P("Post",(x,.198,-.035),(.1,.33,.105));P("Shoe",(x,.037,-.03),(.17,.074,.53))
consolidate("Seating")
prop("street-shutter",4.2,3,.45)
P("Curtain",(0,1.37,-.03),(3.97,2.74,.055))
P("SafetyEdge",(0,.068,.017),(4.02,.134,.11))
join([current.objects["Curtain"],current.objects["SafetyEdge"]],"Curtain")
for x in [-2.04,2.04]:P("Guide",(x,1.40,-.01),(.10,2.8,.15))
P("Headbox",(0,2.79,.015),(4.2,.42,.42))
consolidate("ShutterFrame",("Curtain",))
prop("shutter-winch",.78,1.35,.55)
P("Base",(0,.026,-.02),(.78,.052,.5))
C("Plinth",0,.046,-.05,.65,.21,.42,.022)
C("Case",0,.22,-.056,.57,1.06,.34,.052)
P("Coupling",(0,1.306,-.08),(.155,.088,.15))
# An independent wheel leaves a clean ochre panel under the spokes.
box("Mount plate",(0,.74,.12),(.486,.57,.015),"gold")
objs=[];cx,cy,cz=0,.744,.245;radius=.221
for i in range(24):
    a,b=math.tau*i/24,math.tau*(i+1)/24
    objs.append(bar("Rim",(cx+radius*math.cos(a),cy+radius*math.sin(a),cz),(cx+radius*math.cos(b),cy+radius*math.sin(b),cz),.019,"red"))
for i in range(5):
    a=math.tau*i/5+.35
    objs.append(bar("Spoke",(0,cy,cz),(radius*math.cos(a),cy+radius*math.sin(a),cz),.014,"red"))
objs.append(bar("Hub",(0,cy,.122),(0,cy,.275),.042,"brass"))
join(objs,"Handwheel",(0,cy,cz));consolidate("WinchBody",("Handwheel",))

def sign(name,x,y,z,w,h,texture):
    box(name+" rim",(x,y,z),(w+.065,h+.065,.075),"brass")
    box(name,(x,y,z+.046),(w,h,.018),texture,"face")
def portal(x,z,w,h,inside="rubber"):
    box("Recess",(x,h*.5,z-.19),(w+.15,h,.12),inside)
    for dx in [-1,1]:
        box("Portal jamb",(x+dx*(w/2+.09),h*.5,z),(.18,h,.28),"patina",tile=.6)
        box("Brass reveal",(x+dx*(w/2+.02),h*.5,z+.148),(.025,h,.018),"brass")
    box("Portal lintel",(x,h+.1,z),(w+.36,.24,.28),"teal")
def room_shell(w,d,sections,service=False):
    z=-d/2
    box("Tile floor",(0,-.13,0),(w+.3,.26,d+.2),"service-floor" if service else "terrazzo",tile=.86)
    for x1,x2 in sections:
        x=(x1+x2)/2;length=x2-x1
        box("Ceramic panels",(x,1.95,z),(length,3.9,.22),"enamel",tile=1.7)
        box("Enamel dado",(x,.57,z+.122),(length,1.14,.045),"patina",tile=.85)
        box("Skirting",(x,.076,z+.153),(length,.152,.06),"iron")
        box("Midrail",(x,1.16,z+.154),(length,.045,.045),"brass")
        for j in range(1,math.ceil(length/1.4)):
            box("Panel joint",(x1+j*1.4,2,z+.116),(.014,3.64,.02),"iron")
    for x in [-w/2+.05,w/2-.05]:
        box("Return wall",(x,1.61,z+.72),(.2,3.22,1.44),"patina",tile=1)
        box("Cutaway base",(x,.12,0),(.18,.24,d),"iron")
    box("Header",(0,3.86,z+.13),(w,.25,.36),"teal")
    for y in [3.52,3.64]:
        bar("Exposed conduit",(-w/2+.16,y,z+.19),(w/2-.16,y,z+.19),.036,"iron")
    for x in range(-int(w/2)+1,int(w/2),2):
        box("Conduit strap",(x,3.58,z+.22),(.048,.24,.05),"brass")
    for x in [-w/2+.38,w/2-.38]:
        box("Inlaid floor line",(x,.006,0),(.035,.012,d),"brass")
def sconce(x,y,z):
    box("Lamp pan",(x,y,z),(.22,.48,.16),"iron")
    box("Frosted lens",(x,y,z+.085),(.17,.40,.08),"lamp")
    for dy in [-.15,0,.15]:
        box("Lamp cage",(x,y+dy,z+.132),(.19,.025,.018),"brass")
def plant(x,z):
    bar("Planter",(x,0,z),(x,.44,z),.25,"lightstone",.30,8)
    for i in range(10):
        a=i*2.4; h=rng.uniform(.68,1.1);r=rng.uniform(.19,.37)
        tx=x+math.cos(a)*r;tz=z+math.sin(a)*r
        bar("Stalk",(x,.39,z),(tx,h,tz),.012,"moss",.006)
        sx,sz=.08*math.sin(a),-.08*math.cos(a)
        mesh("Blade",[(x,.50,z),(tx+sx,h,tz+sz),(tx+math.cos(a)*.13,h-.09,tz+math.sin(a)*.13),(tx-sx,h,tz-sz),(tx,h+.025,tz)],[(0,1,4),(1,2,4),(2,3,4),(3,0,4)],"moss")
def glasswall(x,y,z,w,h):
    box("Wired glazing",(x,y,z),(w,h,.06),"glass",tile=.9)
    for i in range(5):
        box("Mullion",(x-w/2+w*i/4,y,z+.055),(.045,h,.07),"iron")
    for yy in [y-h/2,y+h/2]:
        box("Window rail",(x,yy,z+.05),(w,.065,.09),"iron")
def architecture(key):
    group(key)
    if key=="vestibule-shell":
        room_shell(8,6,[(-4,-2.5),(-.2,1.67),(3.5,4)])
        portal(-1.35,-2.93,2.2,2.52)
        box("Lift cabin",(-1.35,1.14,-3.02),(1.67,2.28,.05),"patina",tile=.9)
        box("Cabin handrail",(-1.35,.94,-2.96),(1.44,.04,.05),"brass")
        box("Cabin light",(-1.35,2.05,-2.94),(.8,.09,.02),"lamp")
        portal(2.58,-2.93,1.64,2.65)
        box("Public door glass",(2.58,1.22,-3.03),(1.53,2.42,.04),"threshold","face")
        box("Passage lamp",(2.58,2.54,-2.78),(.69,.10,.05),"exitlight")
        sign("Station map",.68,1.87,-2.85,.71,.83,"notice")
        sconce(-2.8,2.13,-2.8);sconce(1.44,2.24,-2.79)
        glasswall(-3.21,1.95,-2.78,1.25,1.95)
        plant(-3.10,-2.08)
        for i in range(9):
            a=i*math.pi/18
            x=.52+1.46*math.cos(a);z=-.80+1.46*math.sin(a)
            bar("Brass threshold",(x,.008,z),(.52+1.46*math.cos(a+math.pi/18),.008,-.80+1.46*math.sin(a+math.pi/18)),.023,"brass")
    elif key=="lobby-shell":
        room_shell(14,9,[(-7,-6.18),(-4.68,-2.14),(2.14,4.83),(6.34,7)])
        portal(-5.43,-4.48,1.45,2.6)
        box("Lift passage",(-5.43,1.26,-4.55),(1.40,2.52,.04),"threshold","face")
        portal(5.59,-4.48,1.46,2.62,"blue")
        box("Service door",(5.59,1.28,-4.53),(1.41,2.56,.08),"teal")
        box("Service window",(5.59,1.6,-4.47),(.76,.75,.045),"glass","face")
        box("Panic bar",(5.59,.97,-4.41),(1.03,.065,.07),"brass")
        box("Egress light",(5.59,2.71,-4.29),(.63,.16,.07),"exitlight")
        for x in [-1.98,0,1.98]:
            box("Street door stile",(x,1.32,-4.65),(.053,2.64,.066),"iron")
        for x in [-.13,.13]:
            box("Street door handle",(x,1.02,-4.58),(.048,.35,.08),"brass")
        box("Transom",(0,3.44,-4.48),(4.35,.96,.22),"enamel")
        sign("Floor directory",-3.32,1.97,-4.32,1.05,1.40,"directory")
        sign("City timetable",3.34,2.04,-4.32,1.86,1.15,"timetable")
        sconce(-6.53,2.06,-4.25);sconce(4.45,2.17,-4.28)
        for x in [-4.15,4.05]:
            plant(x,-3.70)
        # The exterior is a real shallow streetscape behind the operable shutter.
        box("Wet pavement",(0,-.12,-7.7),(17,.2,6.5),"terrazzo",tile=1.3)
        for i in range(-6,7):
            box("Crossing stripe",(i*.67,.003,-6.23),(.31,.014,1.12),"linen")
        box("Opposite shops",(0,2.47,-8.9),(14,5.85,.08),"street","face")
        for x in [-5.21,-2.65,1.5,5.4]:
            box("Awning bracket",(x,2.32,-8.65),(.05,.1,.42),"iron")
        for x in [-2.8,1.83]:
            bar("Crossing pole",(x,0,-7.18),(x,3.35,-7.18),.047,"iron")
            box("Crossing signal",(x,2.78,-7.09),(.32,.44,.15),"iron")
            box("Red crossing lamp",(x,2.84,-6.997),(.16,.16,.027),"redlamp")
    else:
        room_shell(7,6,[(-3.5,1.53),(3.06,3.5)],True)
        portal(2.3,-2.99,1.51,2.57,"window")
        box("Outside landing",(2.30,1.34,-3.10),(1.46,2.55,.03),"egress","face")
        for i in range(5):
            box("Street step",(2.3,.025+i*.10,-2.90-i*.22),(1.43,.10,.26),"lightstone")
        sign("Service bulletin",-2.43,2.04,-2.82,.76,1,"notice")
        for x in [-2.96,-.26]:
            box("Worktop leg",(x,.42,-2.25),(.085,.84,.64),"iron")
        box("Worktop",(-1.61,.88,-2.25),(2.90,.12,.75),"patina")
        for i in range(6):
            box("Ledger",(-2.83+i*.108,1.11,-2.42),(.085,.35+(i%2)*.07,.29),"maroon" if i%3==0 else "linen")
        bar("Forgotten cup",(-.62,.95,-2.09),(-.62,1.10,-2.09),.049,"ivory",.062,10)
        for x in [-3.19,-3.01,.99,1.13]:
            bar("Riser",(x,.11,-2.69),(x,3.74,-2.69),.054,"iron")
            for y in [.32,1.3,2.67]:
                box("Pipe clamp",(x,y,-2.67),(.153,.048,.12),"brass")
        sconce(-1.42,2.93,-2.77);sconce(2.30,2.78,-2.72)
    w,d = {"vestibule-shell":(8,6),"lobby-shell":(14,9),"service-shell":(7,6)}[key]
    # Side returns enclose the playable floor while the near wall is cut away.
    for sign_side in [-1,1]:
        sx=sign_side*w/2
        box("Side dado",(sx,.54,0),(.16,1.08,d),"patina",tile=.75)
        box("Side rail",(sx,1.09,0),(.19,.045,d),"brass")
        box("Glazing sill",(sx,1.19,0),(.24,.13,d),"iron")
        wallmat="workshop" if key=="service-shell" else "glass"
        box("Side glazing",(sx,2.28,0),(.085,2.10,d),wallmat,tile=2.8)
        for zz in range(-int(d/2),int(d/2)+1):
            box("Window upright",(sx,2.28,zz),(.125,2.2,.038),"iron")
        box("Window cornice",(sx,3.41,0),(.25,.15,d),"teal")
    for z in [-d/2+.38,-d/2+1.2]:
        box("Lintel beam",(0,3.80,z),(w,.17,.13),"iron")
    consolidate("Architecture")
for shell in ["vestibule-shell","lobby-shell","service-shell"]:architecture(shell)


group("former-partner")
def actor_ring(name,rows,mat="partner"):
    pts=[];n=12
    for px,py,r,depth,dz in rows:
        for i in range(n):
            a=math.tau*i/n
            pts.append(((px+r*math.sin(a)-512)*1.23/1024,(1536-py)*1.845/1536-.017,dz+depth*math.cos(a)))
    faces=[list(range(n)),list(range(len(pts)-n,len(pts)))]+[(j+i,j+(i+1)%n,j+n+(i+1)%n,j+n+i) for j in range(0,len(pts)-n,n) for i in range(n)]
    return mesh(name,pts,faces,mat,"partner")
head=actor_ring("Head",[(511,21,25,.043,-.012),(511,55,73,.092,-.012),(511,99,84,.11,-.012),(511,150,76,.105,-.003),(511,188,54,.079,.018),(511,213,28,.042,.038)])
hair=actor_ring("HairCap",[(511,15,14,.035,-.033),(507,33,58,.076,-.032),(508,63,90,.099,-.038)],"hair")
tufts=[]
for s in [-1,1]:
    for j in range(3):
        x=s*(.049+j*.011)
        tufts.append(mesh("Fringe",[(x,1.77,.071-j*.01),(x+s*.021,1.774,.043-j*.013),(x+s*.009,1.78,-.058),(x+s*.02,1.73-j*.014,.062-j*.014)],[(0,1,2),(0,3,1),(1,3,2),(2,3,0)],"hair"))
join([head,hair]+tufts,"Head",(0,1.55,0))
actor_ring("Collar",[(512,180,35,.055,0),(512,251,45,.066,0)])
actor_ring("Coat",[(512,216,61,.077,0),(512,273,167,.125,-.012),(512,365,175,.14,-.006),(512,578,150,.127,0),(512,741,180,.144,-.003),(512,980,212,.17,-.004),(512,1062,219,.174,-.008)])
for s in [-1,1]:
    def row(dx,y,r,d,z=0):return (512+s*dx,y,r,d,z)
    arm=actor_ring("Sleeve",[row(159,285,29,.07),row(177,308,50,.087),row(226,432,49,.067),row(282,537,48,.066),row(355,662,45,.056),row(361,691,41,.055)])
    hand=actor_ring("Hand",[row(373,686,25,.043),row(397,737,22,.036),row(414,786,16,.029),row(421,824,8,.017)])
    limb=join([arm,hand],"OfferArm" if s==-1 else "Arm",(s*.19,1.46,0))
    if s==-1:
        grip=bpy.data.objects.new("UmbrellaGrip",None)
        current.objects.link(grip)
        grip.parent=limb
        grip.location=Vector(bcoord((-.475,.905,.025)))-limb.location
    limb.rotation_euler.y=s*.34
    actor_ring("Trouser",[row(85,995,64,.087),row(88,1144,62,.09),row(111,1304,51,.073),row(108,1440,41,.071)])
    actor_ring("Shoe",[row(109,1416,36,.07),row(117,1460,42,.103,.028),row(120,1507,48,.119,.047),row(120,1516,47,.118,.047)])
consolidate("Clothing",("Head","OfferArm","UmbrellaGrip"))

def civilian(name, woman):
    global visitor_projection
    group(name)
    unit=.00172
    visitor_projection=(0,unit)
    def volume(n, rows):
        vs=[];count=12
        for dx,py,r,depth,z in rows:
            for j in range(count):
                a=j*math.tau/count
                vs.append(((dx+r*math.sin(a))*unit,(1010-py)*unit,z+depth*math.cos(a)))
        faces=[list(range(count)),list(range(len(vs)-count,len(vs)))]+[(k+i,k+(i+1)%count,k+count+(i+1)%count,k+count+i) for k in range(0,len(vs)-count,count) for i in range(count)]
        return mesh(n,vs,faces,name,"visitor")
    def centered(rows):return [(0,y,r,d,0) for y,r,d in rows]
    if woman:
        volume("Bob",centered([(78,18,.05),(106,49,.087),(145,60,.11),(185,62,.097),(205,40,.076),(221,20,.047)]))
        volume("Cardigan",centered([(214,24,.053),(255,98,.12),(337,90,.14),(457,82,.124),(542,95,.144)]))
        volume("Skirt",centered([(527,87,.135),(647,95,.14),(833,102,.15)]))
    else:
        volume("Head",centered([(17,22,.053),(39,47,.087),(83,53,.106),(119,47,.092),(147,31,.064),(166,22,.052)]))
        volume("Jacket",centered([(153,31,.07),(201,117,.146),(267,104,.153),(367,93,.132),(475,93,.138)]))
    for sign in [-1,1]:
        def flank(rows):return [(sign*x,y,r,d,z) for x,y,r,d,z in rows]
        leg=volume("Leg",flank([(42,819 if woman else 458,30 if woman else 46,.07,0),(44,910 if woman else 685,20 if woman else 36,.065,0),(43,962,17 if woman else 34,.057,.002),(44,991,26 if woman else 36,.095,.025),(44,1008,28 if woman else 37,.095,.025)]))
        join([leg],"LegL" if sign>0 else "LegR",(sign*.072,.86,0))
        volume("Arm",flank([(95 if woman else 107,258 if woman else 212,14,.065,0),(108,281 if woman else 247,23,.065,0),(126,412 if woman else 360,23,.056,0),(128,542 if woman else 513,17,.044,0),(129,579 if woman else 556,14,.036,.002),(116,626 if woman else 597,7,.023,.01)]))
    consolidate("Body",("LegL","LegR","LegL.001","LegR.001"))
civilian("commuter",False)
civilian("night-clerk",True)
group("umbrella")
bar("Folded cloth",(0,.04,0),(0,.61,0),.013,"denim",.063,8)
bar("Ferrule",(0,0,0),(0,.09,0),.009,"iron")
bar("Umbrella grip",(0,.59,0),(0,.73,0),.015,"brass")
for i in range(8):
    a=i*math.pi/8;b=(i+1)*math.pi/8
    bar("Hook",(.04-.04*math.cos(a),.73+.04*math.sin(a),0),(.04-.04*math.cos(b),.73+.04*math.sin(b),0),.014,"brass")
consolidate("Umbrella")
# Grouped source collections and self-contained game exports share the same meshes.
for key,collection in groups.items():
    bpy.ops.object.select_all(action="DESELECT")
    for obj in collection.objects:obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(DEST/(key+".glb")),export_format="GLB",use_selection=True,export_yup=True,export_animations=False,export_cameras=False,export_lights=False,export_image_format="AUTO")
bpy.ops.file.pack_all()
# The Godot rooms are authoritative for placement. Instance the same collections
# in a three-room Blender layout without duplicating the reusable meshes.
import re
layout = bpy.data.collections.new("Headquarters | assembled rooms")
bpy.context.scene.collection.children.link(layout)
for asset in groups.values():
    asset.hide_viewport=False
    bpy.context.scene.collection.children.unlink(asset)
for scene_name,offset in [("vestibule",-13),("street_lobby",0),("service_bay",13)]:
    room_collection=bpy.data.collections.new(scene_name)
    layout.children.link(room_collection)
    text=(DEST.parent/(scene_name+".tscn")).read_text(encoding="utf-8-sig")
    resources={key:name for name,key in re.findall(r'/models/([^"/]+)\.glb" id="([^"]+)"',text)}
    for name,resource,fields in re.findall(r'\[node name="([^"]+)" parent="\." instance=ExtResource\("([^"]+)"\)\]\s*([^\[]*)',text):
        if resource not in resources:continue
        def coords(field):
            vals=re.search(field+r' = Vector3\(([^)]+)\)',fields)
            return [float(v) for v in vals[1].split(",")] if vals else [0,0,0]
        x,y,z=coords("position")
        instance=bpy.data.objects.new(name,None)
        room_collection.objects.link(instance)
        instance.instance_type="COLLECTION"
        instance.instance_collection=groups[resources[resource]]
        instance.empty_display_size=.12
        instance.location=(x+offset,-z,y)
        instance.rotation_euler.z=coords("rotation")[1]
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=="VIEW_3D":
            area.spaces.active.region_3d.view_distance=18
            area.spaces.active.shading.color_type="TEXTURE"

bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(SOURCE/"SIU Headquarters.blend"),compress=True)
