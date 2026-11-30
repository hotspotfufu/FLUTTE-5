# Packs baked frames (/tmp/bake) into sprite-sheet pages + JSON (dev tool).
import json, glob, os, sys
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from ink import ink   # flat 2D cartoon finish: clean ink outline
SRC = '/tmp/bake2'; DST = '/home/claude/flutte2d/art/sprites'
meta = json.load(open(SRC + '/meta.json'))
PAGE = 2048
OUT = 0.7          # 2x render -> 1.4x of game size: sharp on big screens
def shrink(im):
    return im.resize((round(im.width * OUT), round(im.height * OUT)), Image.LANCZOS)
for name, m in meta.items():
    ax, ay = m['anchor'][0] * OUT, m['anchor'][1] * OUT
    out = {'ppu': m['ppu'] * OUT, 'base': m.get('base', m['ppu']), 'anims': {}}
    pages = []; page = None; x = y = rowh = 0
    def new_page():
        global page, x, y, rowh
        page = Image.new('RGBA', (PAGE, PAGE), (0, 0, 0, 0)); pages.append(page); x = y = rowh = 0
    new_page()
    for anim, a in m['anims'].items():
        files = sorted(glob.glob('%s/%s/%s_*.png' % (SRC, name, anim)))
        ims = [ink(shrink(Image.open(f))) for f in files]
        bb = None
        for im in ims:
            b = im.getchannel('A').getbbox()
            if b: bb = b if bb is None else (min(bb[0], b[0]), min(bb[1], b[1]), max(bb[2], b[2]), max(bb[3], b[3]))
        bb = (bb[0] - 2, bb[1] - 2, bb[2] + 2, bb[3] + 2)
        w, h = bb[2] - bb[0], bb[3] - bb[1]
        frames = []
        for im in ims:
            if x + w > PAGE:
                x = 0; y += rowh; rowh = 0
            if y + h > PAGE:
                new_page()
            page.paste(im.crop(bb), (x, y))
            frames.append([len(pages) - 1, x, y, w, h])
            x += w; rowh = max(rowh, h)
        # anchor (feet point) measured from the crop's top-left
        out['anims'][anim] = {'frames': frames, 'fps': a['fps'], 'loop': a['loop'], 'anchor': [ax - bb[0], ay - bb[1]]}
    # trim the last page to what's used
    used = []
    for i, p in enumerate(pages):
        b = p.getbbox() or (0, 0, 1, 1)
        p = p.crop((0, 0, max(b[2], 4), max(b[3], 4)))
        fn = '%s_%d.png' % (name, i); p.save(os.path.join(DST, fn), optimize=True); used.append(fn)
    out['pages'] = used
    json.dump(out, open(os.path.join(DST, name + '.json'), 'w'))
    print(name, 'pages', [Image.open(os.path.join(DST, u)).size for u in used])
