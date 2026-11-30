from PIL import Image, ImageFilter
INK = (45, 20, 25)
def ink(im, w=3):
    im = im.convert('RGBA')
    a = im.getchannel('A')
    hard = a.point(lambda x: 255 if x > 100 else 0)
    # smooth flat colours a little (removes leftover texture speckle)
    rgb = im.convert('RGB')
    body = Image.merge('RGBA', (*rgb.split(), hard))
    ol = hard.filter(ImageFilter.MaxFilter(w * 2 + 1)).filter(ImageFilter.GaussianBlur(0.8)).point(lambda x: 255 if x > 90 else 0)
    out = Image.new('RGBA', im.size, INK + (0,))
    out.putalpha(ol)
    out.alpha_composite(body)
    return out
