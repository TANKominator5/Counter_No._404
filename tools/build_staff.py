"""Rebuild the shared Y-up staff rig, clips and uniforms (numpy, scipy, Pillow)."""
import json
import struct
from pathlib import Path
from math import pi, sin, cos, sqrt, acos, atan2, degrees

import numpy as np
from PIL import Image, ImageDraw
from scipy.spatial.transform import Rotation

OUT = Path(__file__).resolve().parents[1] / "assets/models/characters"
V = np.array


def texture(name, skin, hair, cotton, pants, tie, style):
    image = Image.new("RGB", (1024, 1024))
    draw = ImageDraw.Draw(image)
    colors = [skin, hair, cotton, pants, tie, "#302624", "#eeeeea", "#312c30",
              "#c89a50", "#63757a"]
    for i, color in enumerate(colors):
        x, y = (i % 4) * 256, (i // 4) * 256
        draw.rectangle((x, y, x + 255, y + 255), color)
    draw = ImageDraw.Draw(image, "RGBA")
    for x in range(512, 768, (22, 14, 25, 10)[style]):
        draw.line((x, 0, x, 255), (30, 45, 55, 32), 2)
        draw.line((x + 2, 0, x + 2, 255), (255, 255, 255, 42))
    for i in range(0, 512, 24):
        draw.line((max(0,i-255), min(511,i+256), min(i,255), max(256,i+1)),
                  (255, 235, 202, 80), 4)
    for y in range(0, 256, 5):
        draw.line((512, y, 767, y), (30, 20, 20, 12))
    if style == 1:
        for y in range(0, 256, 14):
            draw.line((512, y, 767, y), (20, 30, 40, 36), 2)
    # Head unwrap: front at u=.5, chin to crown from row 990 to 530.
    draw.rectangle((512, 512, 1023, 1023), skin)
    for side in (-1, 1):
        x = 768 + side * 30
        draw.ellipse((x - 19, 746, x + 19, 774), (71, 32, 22, 56))
        draw.arc((x - 17, 751, x + 17, 781), 25, 155, (70, 30, 25, 80), 2)
        draw.ellipse((x - 16, 751, x + 16, 770), "#ede3d7")
        draw.ellipse((x - 8, 750, x + 8, 770), "#342322")
        draw.ellipse((x - 4, 753, x + 4, 766), "#151419")
        draw.ellipse((x - 4, 753, x, 757), "#ffffff")
        draw.arc((x - 17, 749, x + 17, 775), 180, 360, "#38211c", 4)
        draw.line([(x - side * 16, 731), (x + side * 5, 723 + style * 2),
                   (x + side * 18, 731)], hair, 6 + style, joint="curve")
        if style in (1, 3):
            draw.rounded_rectangle((x - 25, 738, x + 25, 787), 12, outline="#302a29", width=4)
            draw.line((x + side * 23, 746, x + side * 93, 737), "#302a29", 4)
            draw.line((763, 751, 773, 751), "#302a29", 4)
    draw.ellipse((746, 862, 790, 878), "#914c41")
    draw.line((745, 867, 791, 867), "#532927", 3)
    if style in (1, 3):
        draw.polygon([(737, 861), (747, 836), (787, 836), (799, 861), (768, 851)], hair)
    if style == 0:
        draw.ellipse((764, 704, 772, 716), "#a32423")
    if style == 3:
        draw.arc((739, 884, 797, 905), 195, 345, (80, 30, 20, 80), 3)
    image.save(OUT / (name + "_uniform.png"))


texture("receptionist", "#b67150", "#281f23", "#99c2af", "#293f43", "#943e39", 0)
texture("records_clerk", "#965737", "#392d28", "#d5ba8b", "#594436", "#394e40", 1)
texture("verification_officer", "#c2825b", "#1f2026", "#8cb4d0", "#28364d", "#273e67", 2)
texture("senior_officer", "#a96848", "#777470", "#e5e1d2", "#35363d", "#722e40", 3)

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
            positions.append((x + w*sin(angle), y, z + d*cos(angle)))
            joints.append([names.index(b), names.index(blend[0]) if blend else 0, 0, 0])
            weights.append([1-mix, mix, 0, 0])
            t = (y - rings[0][0]) / (rings[-1][0] - rings[0][0])
            if tile == "face":
                uv.append(((530 + 476*k/n)/1024, (990 - 460*t)/1024))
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
loft("Neck", 2, [(1.463,.092,.098),(1.514,.079,.084)])
for s in (-1,1):
    loft("Chest", 2, [(1.396,.003,.004,.118,s*.059),(1.462,.045,.023,.086,s*.054),
                      (1.499,.026,.022,.062,s*.052)], 8)
loft("Chest", 4, [(1.048,.003,.008,.132),(1.09,.039,.01,.13),(1.19,.032,.01,.121),
                  (1.33,.025,.01,.14),(1.436,.016,.01,.115)], 8, ("Spine",1.34,1.1))
loft("Chest", 4, [(1.423,.014,.015,.116),(1.46,.032,.022,.104)], 8)
loft("Chest", 6, [(1.281,.046,.009,.122,.099),(1.347,.046,.009,.122,.099)], 8)
loft("Chest", 4, [(1.332,.046,.009,.125,.099),(1.348,.046,.009,.125,.099)], 8)
oval("Chest",9,.078,1.308,.132,.012,.016,.003)
for y in [1.302,1.314]:
    oval("Chest",7,.115,y,.132,.018,.002,.003)

loft("Head", "face", [(1.532,.034,.042,.055),(1.554,.067,.077,.034),
                      (1.59,.087,.096,.018),(1.65,.101,.112,.006),
                      (1.71,.101,.113,.003),(1.754,.083,.091),(1.78,.04,.06)], 40)
loft("Head",0,[(1.61,.016,.009,.116),(1.622,.02,.019,.125),
               (1.64,.012,.014,.119),(1.684,.007,.006,.111)], 12)
loft("Head",1,[(1.586,.075,.049,-.053),(1.667,.108,.087,-.036),
               (1.715,.109,.12,.002),(1.759,.094,.112,.004),
               (1.79,.057,.077,.009),(1.797,.022,.034,.011)], 28)
oval("Head",1,-.027,1.745,.079,.079,.043,.054,20)
for s, side in [(-1,"R"), (1,"L")]:
    oval("Head",0,.1*s,1.632,.001,.018,.035,.023)
    oval("Head",1,.094*s,1.693,.028,.012,.043,.031)
    x = s*.203
    a, f, h = "Arm"+side, "Forearm"+side, "Hand"+side
    loft(a,2,[(1.123,.055,.056,0,x),(1.25,.068,.072,0,x),(1.395,.078,.082,0,x),
              (1.448,.061,.066,0,x),(1.47,.03,.04,0,x)],16,(f,1.17,1.093))
    oval(f,2,x,1.13,0,.057,.059,.056)
    loft(f,2,[(.911,.053,.054,0,x),(1.06,.064,.064,0,x),(1.145,.055,.056,0,x)])
    loft(f,2,[(.89,.052,.05,0,x),(.93,.06,.061,0,x),(.945,.056,.056,0,x)])
    oval(f,0,x,.88,0,.038,.054,.038)
    oval(h,0,x,.826,0,.043,.068,.032)
    for i in range(4):
        oval(h,0,x+(i-1.5)*.019,.766+abs(i-1)*.004,-.009,.011,.036,.016,8)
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


def rot(x=0, y=0, z=0):
    return Rotation.from_euler("xyz", [x,y,z], degrees=True)


def aim(direction):
    axis = np.cross([0,-1,0], direction)
    return Rotation.from_quat([*axis, np.linalg.norm(direction)-direction[1]])


def pose(clip, t):
    phase = 2*pi*t
    r = {name: rot() for name in names}
    hips = V([0,.94,0])
    seated = clip == "Writing"
    fast = clip == "HastyWalk"
    walking = fast or clip == "Walk"
    if seated:
        hips[1] = .55
        r["Spine"] = rot(12 + sin(phase))
        r["Head"] = rot(22, 5*cos(phase))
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
                stroke = min(t/.8,1)
                reset = max(0,(t-.8)/.2)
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
points = V(positions)
normals = np.zeros_like(points)
tri = V(faces)
a,b,c = points[tri].transpose(1,0,2)
cross = np.cross(b-a,c-a)
for col in tri.T:
    np.add.at(normals,col,cross)
normals /= np.linalg.norm(normals,axis=1)[:,None]
attrs = dict(POSITION=accessor(points,"VEC3"),NORMAL=accessor(normals,"VEC3"),
             TEXCOORD_0=accessor(uv,"VEC2"),JOINTS_0=accessor(joints,"VEC4",True),
             WEIGHTS_0=accessor(weights,"VEC4"))
g["meshes"].append(dict(primitives=[dict(attributes=attrs,indices=accessor(tri.flatten(),"SCALAR",True))]))
for clip,duration,count in [("Writing",3.2,192),("Idle",4,80),("Walk",1.08,54),("HastyWalk",.72,36)]:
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
