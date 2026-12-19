"""Rebuild the shared staff rig and shaded portraits (numpy, scipy, Pillow, embreex)."""
import json
import struct
from pathlib import Path
from math import pi, sin, cos, sqrt, acos, atan2, degrees

import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial.transform import Rotation
from embreex import mesh_construction, rtcore_scene

OUT = Path(__file__).resolve().parents[1] / "assets/models/characters"
V = np.array


def texture(name, skin, hair, cotton, pants, tie, style):
    image = Image.new("RGB", (1024, 1024))
    draw = ImageDraw.Draw(image)
    colors = [skin, hair, cotton, pants, tie, "#302624", "#eeeeea", "#312c30",
              "#c89a50", "#63757a", "#1e1919", "#743d36", "#51312b",
              ["#754439", "#343c38", "#344e5c", "#363e41"][style]]
    for i, color in enumerate(colors):
        x, y = (i % 4) * 256, (i // 4) * 256
        draw.rectangle((x, y, x + 255, y + 255), color)
    draw = ImageDraw.Draw(image, "RGBA")
    for x in range(512, 768, (22, 14, 25, 10)[style]):
        draw.line((x, 0, x, 255), (30, 45, 55, 32), 2)
        draw.line((x + 2, 0, x + 2, 255), (255, 255, 255, 42))
    for i in range(-256, 256, 16):
        draw.line((max(0,i), 256+max(0,-i), min(i+255,255), 256+min(255-i,255)),
                  (255, 235, 202, 55), 2)
    for y in range(0, 256, 5):
        draw.line((512, y, 767, y), (30, 20, 20, 12))
    if style == 1:
        for y in range(0, 256, 14):
            draw.line((512, y, 767, y), (20, 30, 40, 36), 2)
    # Head unwrap: front at u=.5, chin to crown from row 990 to 530.
    draw.rectangle((512, 512, 1023, 1023), skin)
    # The face occupies four atlas cells. Reserve two small swatches below the belt.
    draw.rectangle((0, 768, 60, 828), "#181516")
    draw.rectangle((64, 768, 124, 828), "#8a4d40" if style else "#984b45")
    # Broad variations in the weave, hair strands and soft facial coloration.
    rng = np.random.default_rng(style)
    for x in range(256, 512, 2):
        draw.line((x, 0, x, 255), (222, 196, 156, int(rng.integers(4, 33))), 1)
    pixels = np.asarray(image).astype(float)
    y, x = np.mgrid[512:1024, 512:1024]
    face = pixels[512:, 512:]
    for side in (-1, 1):
        for cx, cy, w, h, tint in [(29,750,21,22,[-26,-22,-17]), (41,806,24,31,[10,-7,-6]),
                                    (15,873,30,14,[-9,-9,-7]), (68,762,26,85,[-12,-12,-10])]:
            face += np.exp(-((x-768-side*cx)/w)**2-((y-cy)/h)**2)[...,None]*tint
    pixels += rng.normal(0, 3.3, (1024,1024,1))
    Image.fromarray(pixels.clip(0,255).astype("uint8")).save(OUT / (name + "_uniform.png"))


texture("receptionist", "#b97758", "#261c1c", "#81a69c", "#293f43", "#764037", 0)
texture("records_clerk", "#985e47", "#342925", "#b29f7f", "#594436", "#394e40", 1)
texture("verification_officer", "#bf805e", "#211d1e", "#839aab", "#28364d", "#273e67", 2)
texture("senior_officer", "#ac7254", "#625c54", "#c7c2b3", "#35363d", "#673540", 3)

names, parents, rest = [], [], []


def bone(name, parent, point):
    names.append(name)
    parents.append(parent)
    rest.append(V(point, float))


bone("Hips", None, (0, .94, 0))
bone("Spine", "Hips", (0, .99, 0))
bone("Chest", "Spine", (0, 1.22, 0))
bone("Neck", "Chest", (0, 1.48, 0))
bone("Head", "Neck", (0, 1.535, .008))
for s, side in [(-1, "R"), (1, "L")]:
    bone("Arm" + side, "Chest", (.203*s, 1.43, 0))
    bone("Forearm" + side, "Arm" + side, (.203*s, 1.13, 0))
    bone("Hand" + side, "Forearm" + side, (.203*s, .86, 0))
    bone("Thigh" + side, "Hips", (.101*s, .94, 0))
    bone("Shin" + side, "Thigh" + side, (.101*s, .505, 0))
    bone("Foot" + side, "Shin" + side, (.101*s, .09, 0))

positions, uv, joints, weights, faces = [], [], [], [], []


def loft(b, tile, rings, n=16, blend=None):
    """Horizontal elliptical loops: y, x radius, depth, optional z and x offsets."""
    start = len(positions)
    for j, row in enumerate(rings):
        y, w, d, z, x = (*row, 0, 0)[:5]
        mix = 0 if not blend else np.clip((y - blend[1]) / (blend[2] - blend[1]), 0, 1)
        for k in range(n + 1):
            angle = 2*pi*(k/n - .5)
            depth = cos(angle)
            if tile == "face" and depth > 0:
                depth = depth**.68
            positions.append((x + w*sin(angle), y, z + d*depth))
            joints.append([names.index(b), names.index(blend[0]) if blend else 0, 0, 0])
            weights.append([1-mix, mix, 0, 0])
            t = (y - rings[0][0]) / (rings[-1][0] - rings[0][0])
            if tile == "face":
                uv.append(((530 + 476*k/n)/1024, (990 - 460*t)/1024))
            elif tile in (10,11):
                uv.append((((tile-10)*64+12+32*k/n)/1024,(782+32*t)/1024))
            elif tile == 12:
                uv.append((.14+.07*k/n,.95-.08*t))
            else:
                uv.append(((tile % 4 + .08 + .84*k/n)/4, (tile//4 + .92 - .84*t)/4))
            if k < n and j:
                a = start + (j-1)*(n+1) + k
                faces.extend([(a, a+1, a+n+1), (a+1, a+n+2, a+n+1)])
    top = start + (len(rings)-1)*(n+1)
    for i in range(1, n-1):
        faces.extend([(start, start+i+1, start+i), (top, top+i, top+i+1)])


def oval(b, tile, x, y, z, w, h, d, n=12):
    loft(b, tile, [(y+h*sin(a), w*cos(a), d*cos(a), z, x)
                   for a in np.linspace(-1.5, 1.5, 9)], n)


loft("Hips", 3, [(.852,.145,.089),(.91,.187,.129),(1.01,.165,.113)], 24)
loft("Spine", 2, [(.982,.163,.115),(1.06,.172,.129),(1.09,.168,.126),
                  (1.18,.162,.116),(1.33,.199,.136),(1.42,.21,.115),
                  (1.46,.175,.099),(1.5,.079,.079)], 32, ("Chest",1.09,1.34))
loft("Hips", 5, [(.978,.175,.125),(1.02,.174,.126)], 24)
loft("Hips", 8, [(.979,.035,.009,.125),(1.019,.035,.009,.125)], 8)
loft("Neck", 0, [(1.45,.063,.07),(1.59,.059,.061)])
loft("Neck", 2, [(1.46,.083,.089),(1.485,.076,.078),(1.497,.069,.071)])
for s in (-1,1):
    loft("Chest", 2, [(1.396,.003,.004,.118,s*.059),(1.462,.045,.023,.086,s*.054),
                      (1.499,.026,.022,.062,s*.052)], 8)
uniform_start = len(faces)
loft("Chest", 4, [(1.048,.003,.008,.132),(1.09,.039,.01,.13),(1.19,.032,.01,.121),
                  (1.33,.025,.01,.14),(1.436,.016,.01,.115)], 8, ("Spine",1.34,1.1))
loft("Chest", 4, [(1.423,.014,.015,.116),(1.468,.027,.021,.102),(1.478,.025,.015,.088)], 8)
loft("Chest", 6, [(1.281,.046,.009,.135,.099),(1.347,.046,.009,.135,.099)], 8)
loft("Chest", 4, [(1.332,.046,.009,.138,.099),(1.348,.046,.009,.138,.099)], 8)
oval("Chest",9,.078,1.308,.145,.012,.016,.003)
for y in [1.302,1.314]:
    oval("Chest",7,.115,y,.145,.018,.002,.003)
uniform_end = len(faces)

for s, side in [(-1,"R"), (1,"L")]:
    x = s*.203
    a, f, h = "Arm"+side, "Forearm"+side, "Hand"+side
    loft(a,2,[(1.123,.052,.054,0,x),(1.18,.059,.062,0,x),(1.193,.055,.058,0,x),
              (1.21,.062,.065,0,x),(1.32,.065,.071,0,x),(1.395,.069,.078,0,x),
              (1.44,.058,.065,0,x-s*.008),(1.47,.025,.042,0,x-s*.022)],20,(f,1.17,1.093))
    oval(f,2,x,1.13,0,.057,.059,.056)
    loft(f,2,[(.911,.044,.045,0,x),(.946,.052,.054,0,x),(.954,.048,.05,0,x),
              (.97,.054,.053,0,x),(1.06,.059,.059,0,x),(1.145,.055,.056,0,x)])
    loft(f,2,[(.89,.044,.045,0,x),(.895,.048,.049,0,x),(.93,.048,.049,0,x),(.934,.045,.046,0,x)])
    oval(f,6,x+s*.046,.913,0,.003,.006,.006)
    oval(f,0,x,.88,0,.038,.054,.038)
    loft(h,0,[(.782,.036,.018,-.004,x),(.799,.043,.024,0,x),(.839,.039,.025,0,x),(.87,.031,.025,0,x)])
    for i in range(4):
        fx = x+s*(i-1.5)*.019
        tip = .726 + [0.008,0,.004,.017][i]
        loft(h,0,[(tip,.005,.006,-.015,fx),(tip+.008,.008,.009,-.013,fx),
                  (.768,.009,.011,-.009,fx),(.796,.010,.013,-.005,fx)],10)
    oval(h,0,x-s*.038,.797,-.021,.016,.039,.018)
    x = .101*s
    thigh, shin, foot = "Thigh"+side,"Shin"+side,"Foot"+side
    loft(thigh,3,[(.098,.073,.077,0,x),(.135,.077,.083,0,x),(.18,.068,.069,0,x),
                  (.37,.073,.082,-.008,x),(.45,.072,.077,0,x),(.505,.075,.082,0,x),
                  (.56,.076,.083,0,x),(.67,.081,.092,0,x),(.869,.094,.114,0,x),
                  (.957,.087,.104,0,x)],16,(shin,.56,.45))
    loft(foot,7,[(0,.071,.139,.053,x),(.026,.074,.142,.053,x)])
    loft(foot,5,[(.025,.073,.14,.053,x),(.058,.071,.137,.052,x),
                 (.083,.065,.114,.034,x),(.133,.061,.071,0,x)])


def strand(tile, path, radius, bone_name="Head", n=6):
    """Sweep small curved details such as spectacle frames and hair along a path."""
    path = V(path)
    base = len(positions)
    for j, point in enumerate(path):
        axis = path[min(j+1,len(path)-1)] - path[max(0,j-1)]
        axis /= np.linalg.norm(axis)
        u = np.cross(axis, [0,0,1] if abs(axis[2]) < .95 else [0,1,0])
        u /= np.linalg.norm(u)
        v = np.cross(axis, u)
        r = radius[j] if isinstance(radius,list) else radius
        for k in range(n):
            a = 2*pi*k/n
            positions.append(point + r*(u*cos(a)+v*sin(a)))
            joints.append([names.index(bone_name),0,0,0])
            weights.append([1,0,0,0])
            uv.append(((tile%4+.5)/4,(tile//4+.5)/4))
            if j:
                p = base + (j-1)*n
                l, m = p+k, p+(k+1)%n
                faces.extend([(l,m,l+n),(m,m+n,l+n)])


def portrait(style):
    # Different jaw widths, cheekbones, hairlines and grooming on the shared rig.
    w = [.091,.102,.095,.099][style]
    jaw = [.058,.081,.069,.077][style]
    loft("Head","face",[(1.532,.028,.031,.056),(1.544,.047,.058,.047),
         (1.566,jaw,.078,.029),(1.585,jaw+.006,.087,.023),
         (1.607,w-.01,.099,.012),(1.63,w,.106,.007),(1.645,w,.105,.005),
         (1.656,w-.002,.102,.005),(1.67,w-.002,.109,.004),
         (1.69,w,.109,.003),(1.714,w,.108,.001),(1.747,w-.013,.092),
         (1.771,.058,.062),(1.78,.023,.03)],48)
    loft("Head",0,[(1.609,.007,.006,.111),(1.615,.015,.011,.119),
         (1.622,.014,.016,.121),(1.631,.01,.012,.119),
         (1.659,.008,.009,.109),(1.68,.011,.009,.104)],16)
    for s in (-1,1):
        oval("Head",0,.012*s,1.617,.118,.008,.006,.008)
        oval("Head",12,.01*s,1.614,.125,.004,.002,.002)
        oval("Head",0,w*s,1.633,.001,.014,.031,.021)
        oval("Head",11,(w+.006)*s,1.633,.016,.006,.016,.004)
        if style == 0:
            oval("Head",8,(w+.006)*s,1.61,.021,.005,.007,.005)
        # Lids follow the curve of the cheek; small highlights keep eyes readable.
        x = .036*s
        oval("Head",6,x,1.651,.101,.017,.006,.006,16)
        oval("Head",12,x,1.652,.106,.0075,.007,.003)
        oval("Head",10,x,1.652,.109,.005,.005,.001)
        oval("Head",6,x-.002,1.654,.11,.0015,.0015,.001)
        strand(5,[(s*.017,1.65,.107),(s*.028,1.657,.109),(s*.041,1.658,.108),
                  (s*.055,1.653,.102)], [.0006,.0018,.002,.0006])
        strand(5,[(s*.014,1.671,.113),(s*.035,1.675+.002*(style==0),.109),
                  (s*.05,1.675,.104),(s*.063,1.669,.094)], [.002,.004,.0035,.0008])
        if style in (1,3):
            frame = 7 if style == 1 else 8
            exponent = .58 if style == 1 else .86
            def curve(t):
                return np.sign(t)*abs(t)**exponent
            strand(frame,[(s*(.039+.029*curve(cos(a))),1.649+.019*curve(sin(a)),
                           .12-.006*cos(a)) for a in np.linspace(0,2*pi,29)], .0022)
            strand(frame,[(s*.068,1.655,.114),(s*.089,1.658,.072),(s*(w+.007),1.657,.003)],.002)
            strand(1,[(s*.001,1.605,.119),(s*.016,1.603,.115),
                      (s*.027,1.599,.111),(s*.035,1.592,.105)],[.004,.008,.006,.001])
    if style in (1,3):
        strand(frame,[(-.01,1.653,.125),(0.,1.657,.128),(.01,1.653,.125)],.002)
    if style == 0:
        oval("Head",4,0,1.683,.113,.0035,.004,.002)
    oval("Head",11,0,1.585,.109,.023,.005,.004)
    strand(12,[(-.024,1.589,.106),(-.012,1.587,.113),(0.,1.587,.114),
               (.012,1.587,.113),(.024,1.589,.106)],[.0006,.0013,.0013,.0013,.0006])
    # Cut each hair cap to the temples, leaving a higher forehead for the senior.
    start = len(positions)
    loft("Head",1,[(1.585,w+.004,.114,-.004),(1.703,w+.007,.121,-.001),
                  (1.748,w-.002,.112),(1.778,.072,.084),(1.791,.041,.051),
                  (1.795,.008,.013)],48)
    for i in range(start,len(positions)):
        x,y,z = positions[i]
        front = np.clip((z+.04)/.15,0,1)
        edge = 1.581 + front*.134 + (.026 if style==3 else .002)*front + .008*sin(55*x+style)
        y += max(0, (1.78-y)/.195)*(edge-1.585)
        positions[i] = (x,y,z)
    if style == 0:
        oval("Head",1,0,1.681,-.119,.077,.082,.062,24)
        oval("Head",8,0,1.678,-.102,.083,.011,.027)
    if style == 2:
        for i in range(11):
            x = (i-5)*.014
            oval("Head",1,x,1.753-.035*(x/.075)**2,.072,.031,.041,.042)
    for s in (-1,1):
        oval("Head",1,s*(w-.004),1.688,.032,.012,.042,.036)
        for i in range(9):
            t = i/8
            x = s*(.005+.077*t)
            y = [1.726,1.727,1.735,1.758][style]-.034*t*t
            if style != 3:
                strand(1,[(x,y,.112-.046*t*t),(x+.011,y+.03,.109-.044*t*t),
                          (x+.012,1.778-.044*t*t,.062),(x,1.782-.04*t*t,-.022)],
                       [.002,.012,.01,.002],n=8)
    if style == 3:
        # Sleeveless wool waistcoat over the senior officer's striped shirt.
        rows = [(1.021,.185,.15,0),(1.09,.18,.15,0),(1.18,.174,.14,0),
                (1.23,.185,.141,0),(1.33,.209,.145,.25),(1.42,.217,.124,.41),
                (1.46,.181,.108,.55),(1.48,.138,.097,.8)]
        n = 48
        for j,(y,width,depth,gap) in enumerate(rows):
            start = len(positions)
            mix = np.clip((y-1.09)/.25,0,1)
            for k in range(n+1):
                angle = gap+(2*pi-2*gap)*k/n
                positions.append((width*sin(angle),y,depth*cos(angle)))
                joints.append([names.index("Spine"),names.index("Chest"),0,0])
                weights.append([1-mix,mix,0,0])
                uv.append((.33+.13*k/n,.95-.14*j/len(rows)))
                if j and k<n:
                    a = start+k-n-1
                    faces.extend([(a,a+1,a+n+1),(a+1,a+n+2,a+n+1)])
        for y in [1.08,1.14,1.2]:
            oval("Spine",8,0,y,.151,.005,.005,.004)


def rot(x=0, y=0, z=0):
    return Rotation.from_euler("xyz", [x,y,z], degrees=True)


def aim(direction):
    axis = np.cross([0,-1,0], direction)
    return Rotation.from_quat([*axis, np.linalg.norm(direction)-direction[1]])


def pose(clip, t):
    phase = 2*pi*t
    r = {name: rot() for name in names}
    hips = V([0,.94,0])
    seated = clip in ("Writing", "Listening")
    fast = clip == "HastyWalk"
    walking = fast or clip == "Walk"
    if seated:
        hips[1] = .55
        r["Spine"] = rot(12 + sin(phase))
        r["Head"] = rot(16, 5*cos(phase)) if clip == "Writing" else rot(-25+2*sin(phase),3*cos(phase))
    elif walking:
        hips[1] -= (.112 if fast else .058)*cos(phase)**2 + .012
        r["Spine"] = rot(12 if fast else 4, (10 if fast else 6)*cos(phase))
        r["Head"] = rot(-7 if fast else -3, -5*cos(phase))
    else:
        r["Spine"] = rot(1+sin(phase), 2*sin(phase), 1.4*cos(phase))
        r["Head"] = rot(2*cos(phase), 7*sin(phase), -cos(phase))
    for s, side in [(-1,"R"), (1,"L")]:
        a,f,h = "Arm"+side,"Forearm"+side,"Hand"+side
        thigh,shin,foot = "Thigh"+side,"Shin"+side,"Foot"+side
        if seated:
            r[thigh], r[shin] = rot(-83.5), rot(75.5)
            r[foot] = rot(8)
            shoulder = hips + [0,.05,0] + r["Spine"].apply([s*.203,.44,0])
            if s < 0:
                stroke = min(t/.8,1) if clip == "Writing" else .5
                reset = max(0,(t-.8)/.2) if clip == "Writing" else 0
                wrist = V([-.184+.092*(stroke-reset)+.004*sin(phase*16),
                           .82+.023*sin(pi*reset), .405+.009*sin(phase*12)+.003*cos(phase*24)])
            else:
                wrist = V([.099,.8,.408])
            # Solve a two-link arm with the elbow pointed out and down.
            delta = wrist - shoulder
            length = np.linalg.norm(delta)
            axis = delta/length
            pole = V([s*.88,-1,0])
            pole -= axis*np.dot(pole,axis)
            along = (length**2+.30**2-.27**2)/(2*length)
            elbow = axis*along + pole/np.linalg.norm(pole)*sqrt(.3**2-along**2)
            upper, lower = aim(elbow), aim(delta-elbow)
            r[a] = r["Spine"].inv()*upper
            r[f] = upper.inv()*lower
            r[h] = lower.inv()*rot(-90)
        elif walking:
            p = phase + (pi if s < 0 else 0)
            swing = cos(p)
            # Linear stance travel for constant-speed motion, lifted return step.
            u = (p/pi)%2
            stride = .42 if fast else .315
            z = stride*(2*u-1 if u < 1 else cos(pi*(u-1)))
            lift = max(0,-sin(p))**2
            height = hips[1]-.09-lift*(.16 if fast else .095)
            length = min(.85, sqrt(z*z+height*height))
            bend = degrees(acos((length**2-.435**2-.415**2)/(2*.435*.415)))
            angle = -degrees(atan2(z,height)+acos(min(1,(length**2+.435**2-.415**2)/(2*length*.435))))
            r[thigh] = rot(angle)
            r[shin] = rot(bend)
            r[foot] = rot(-angle-bend+22*lift)
            r[a] = rot((24 if fast else 10)-(34 if fast else 22)*swing,0,s*9)
            r[f] = rot(-56 if fast else -20)
        else:
            r[a] = rot(6+s*2*sin(phase),0,s*(10+cos(phase)))
            r[f] = rot(-13+2*cos(phase))
    return hips, r


data = bytearray()
g = dict(asset={"version":"2.0"}, scene=0, scenes=[{"nodes":[0,len(names)]}],
         nodes=[], meshes=[], skins=[], animations=[], accessors=[], bufferViews=[])


def accessor(values, kind, integer=False):
    arr = np.array(values, dtype="<u2" if integer else "<f4")
    view = dict(buffer=0,byteOffset=len(data),byteLength=arr.nbytes)
    data.extend(arr.tobytes())
    data.extend(bytes(-len(data)%4))
    info = dict(bufferView=len(g["bufferViews"]), count=len(arr),
                componentType=5123 if integer else 5126, type=kind)
    if kind in ("VEC3","SCALAR"):
        info.update(min=np.atleast_1d(arr.min(axis=0)).tolist(),max=np.atleast_1d(arr.max(axis=0)).tolist())
    g["bufferViews"].append(view)
    g["accessors"].append(info)
    return len(g["accessors"])-1


binds = []
for i, name in enumerate(names):
    local = rest[i] - (rest[names.index(parents[i])] if parents[i] else 0)
    node = dict(name=name,translation=local.tolist())
    children = [j for j, parent in enumerate(parents) if parent == name]
    if children:
        node["children"] = children
    g["nodes"].append(node)
    bind = np.eye(4)
    bind[3,:3] = -rest[i]
    binds.append(bind.flatten())
g["nodes"].append(dict(name="Staff",mesh=0,skin=0))
g["skins"].append(dict(joints=list(range(len(names))),inverseBindMatrices=accessor(binds,"MAT4")))
def emit_mesh():
    points = V(positions)
    normals = np.zeros_like(points)
    tri = V(faces)
    a,b,c = points[tri].transpose(1,0,2)
    cross = np.cross(b-a,c-a)
    for col in tri.T:
        np.add.at(normals,col,cross)
    normals /= np.maximum(np.linalg.norm(normals,axis=1)[:,None],1e-12)
    # Bake local contact shading into the skin, cuffs and hair. No runtime rays.
    scene = rtcore_scene.EmbreeScene()
    mesh = mesh_construction.TriangleMesh(scene,points[tri].astype("f"))
    origins = (points+normals*.0015).astype("f")
    occlusion = np.zeros(len(points))
    for i in range(48):
        y = (i+.5)/24-1
        r = sqrt(1-y*y)
        rays = np.tile([r*cos(i*2.4),y,r*sin(i*2.4)],(len(points),1)).astype("f")
        rays[(rays*normals).sum(1)<0] *= -1
        hits = scene.run(origins,rays,dists=np.full(len(points),.075,"f"),output=1)
        occlusion += np.where(hits["primID"]<0,0,1-hits["tfar"]/.075)/48
    colors = np.repeat((1-.72*occlusion)[:,None],3,axis=1)
    attrs = dict(POSITION=accessor(points,"VEC3"),NORMAL=accessor(normals,"VEC3"),
                 COLOR_0=accessor(colors,"VEC3"),TEXCOORD_0=accessor(uv,"VEC2"),
                 JOINTS_0=accessor(joints,"VEC4",True),WEIGHTS_0=accessor(weights,"VEC4"))
    g["meshes"].append(dict(primitives=[dict(attributes=attrs,indices=accessor(tri.flatten(),"SCALAR",True))]))


emit_mesh()
# Civilian shirts share the skeleton but have buttons instead of ties and badges.
del faces[uniform_start:uniform_end]
for y,z in [(1.44,.111),(1.38,.127),(1.33,.136)]:
    oval("Chest",6,0,y,z,.004,.004,.003)
g["scenes"][0]["nodes"].append(len(g["nodes"]))
g["nodes"].append(dict(name="Civilian",mesh=len(g["meshes"]),skin=0))
emit_mesh()
for style in range(4):
    positions, uv, joints, weights, faces = [], [], [], [], []
    portrait(style)
    g["scenes"][0]["nodes"].append(len(g["nodes"]))
    g["nodes"].append(dict(name=f"Portrait{style}",mesh=len(g["meshes"]),skin=0))
    emit_mesh()
for clip,duration,count in [("Writing",3.2,192),("Listening",4,80),("Idle",4,80),("Walk",1.08,54),("HastyWalk",.72,36)]:
    anim = dict(name=clip,channels=[],samplers=[])
    times = accessor(np.linspace(0,duration,count+1),"SCALAR")
    frames = [pose(clip,t) for t in np.linspace(0,1,count+1)]
    for i,name in enumerate(names+["translation"]):
        moving = name == "translation"
        keys = [v if moving else r[name].as_quat() for v,r in frames]
        output = accessor(keys,"VEC3" if moving else "VEC4")
        target = dict(node=0 if moving else i,path="translation" if moving else "rotation")
        anim["channels"].append(dict(sampler=i,target=target))
        anim["samplers"].append(dict(input=times,output=output))
    g["animations"].append(anim)
g["buffers"] = [dict(byteLength=len(data))]
header = json.dumps(g, separators=(",",":")).encode()
header += b" "*(-len(header)%4)
with (OUT/"staff.glb").open("wb") as stream:
    stream.write(struct.pack("<4sIII4s",b"glTF",2,28+len(header)+len(data),len(header),b"JSON"))
    stream.write(header)
    stream.write(struct.pack("<I4s",len(data),b"BIN\0"))
    stream.write(data)
