"""Prepare projection textures for build_models.py. Run from the Godot project root."""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).resolve().parent
OUT = Path(".godot/hq-work")
OUT.mkdir(exist_ok=True, parents=True)
rng = np.random.default_rng(763)

def padded_art(image):
    data = np.array(image.convert("RGB"))
    mask = data.min(axis=2) < 205
    rows, cols = np.nonzero(mask)
    data = data[rows.min():rows.max()+1, cols.min():cols.max()+1].copy()
    mask = data.min(axis=2) < 224
    # Bleed the painted edge into the unused UV area to keep white off bevels.
    for _ in range(20):
        before = mask.copy()
        for axis, step in [(0,1),(1,1),(0,-1),(1,-1)]:
            take = ~mask & np.roll(before,step,axis)
            data[take] = np.roll(data,step,axis)[take]
            mask[take] = True
    data[~mask] = [57,61,58]
    return Image.fromarray(data)

for part in (HERE/"tripo").iterdir():
    if not part.is_dir(): continue
    atlas = Image.new("RGB",(1024,1024))
    for i,p in enumerate(sorted(part.glob("*.png"))):
        art = padded_art(Image.open(p)).resize((512,512),Image.Resampling.LANCZOS)
        atlas.paste(art,(512*(i%2),512*(i//2)))
    atlas.save(OUT/(part.name+".png"))

partner = Image.open(HERE/"partner-front.png").convert("RGB")
data = np.array(partner.resize((512,768)))
# Make unpainted margins around the fitted limbs sample a dark textile.
mask = data.min(axis=2)>218
data[mask]=[52,43,43]
Image.fromarray(data).save(OUT/"partner.png")
lobby = Image.open(HERE/"rooms/street-lobby.png").resize((1672,941))
lift = Image.open(HERE/"rooms/lift-vestibule.png").resize((1672,941))
service = Image.open(HERE/"rooms/shutter-service.png").resize((1672,941))
def crop(name, im, box, size):
    im.crop(box).resize(size, Image.Resampling.LANCZOS).save(OUT/(name+".png"))
crop("directory",lobby,(400,202,567,427),(128,192))
crop("timetable",lobby,(1186,207,1467,406),(192,128))
crop("notice",lift,(991,339,1135,492),(128,144))
crop("poster",service,(12,135,180,535),(96,192))
crop("enamel",lift,(856,180,974,255),(128,96))
crop("patina",lift,(811,572,855,627),(64,64))
crop("glass",lift,(30,130,160,345),(96,160))
# Seamless low-resolution aggregate tile with grout, stone chips and brass flecks.
for name,base in [("terrazzo",(84,79,72)),("service-floor",(61,64,60))]:
    a=np.uint8(np.clip(np.array(base)+rng.normal(0,6,(128,128,1)),0,255))
    im=Image.fromarray(a); d=ImageDraw.Draw(im)
    for _ in range(1850):
        x,y=rng.integers(1,126,2); n=int(rng.normal(0,26)); sz=int(rng.choice([1,1,2,3]))
        col=tuple(int(np.clip(v+n,12,196)) for v in base)
        d.polygon([(x,y),(x+sz,y),(x+1,y+sz)],fill=col)
    d.line([(0,127),(0,0),(127,0)],fill=(46,46,44))
    d.line([(1,127),(127,127),(127,1)],fill=(100,96,84))
    im.save(OUT/(name+".png"))

# Street-facing sightlines and four independently centered visitor UV fields.
Image.open(HERE/"street-backing.png").convert("RGB").resize((768,384),Image.Resampling.LANCZOS).save(OUT/"street.png")
visitors=Image.open(HERE/"lobby-visitors.png").convert("RGB").resize((1536,1024))
for name,centers in [("commuter",(215,576)),("night-clerk",(952,1319))]:
    sheet=Image.new("RGB",(512,512))
    for i,x in enumerate(centers):
        im=visitors.crop((x-171,0,x+171,1024)).resize((256,512),Image.Resampling.LANCZOS)
        a=np.array(im);a[a.min(axis=2)>219]=[61,49,47]
        sheet.paste(Image.fromarray(a),(256*i,0))
    sheet.save(OUT/(name+".png"))
# Use small material swatches; large lighting gradients would repeat across each wall.
crop("enamel",lift,(780,78,829,119),(64,64))
crop("patina",lift,(206,667,237,692),(64,64))
crop("threshold",lift,(1273,280,1653,640),(256,256))
crop("workshop",service,(16,150,501,599),(256,256))
crop("egress",service,(1305,333,1490,610),(128,192))


# Satin municipal enamel. The art swatches establish color; keep lighting in the scene.
for name,base in [("enamel",(150,143,121)),("patina",(50,77,74))]:
    noise=rng.normal(0,3,(128,128,1))
    tile=Image.fromarray(np.uint8(np.clip(np.array(base)+noise,0,255)))
    draw=ImageDraw.Draw(tile)
    for _ in range(150):
        x,y=map(int,rng.integers(0,128,2));r=int(rng.choice([0,1,1,2]))
        tone=tuple(max(0,v-12) for v in base)
        draw.line((x,y,x+r,y+1),fill=tone,width=1)
    tile.save(OUT/(name+".png"))
