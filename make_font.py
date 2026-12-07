# 生成手机用的字体 assets/font/NotoSansSC.ttf（从 Windows 11 自带的 Noto Sans SC 精简）。
# 车身上喷了新字、手机测试报「Convex decomposing failed」时重新跑一次：python tools/make_font.py，然后重新导入
import glob, re
import cv2, numpy as np
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
from fontTools import subset
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.ttGlyphPen import TTGlyphPen

f = TTFont('C:/Windows/Fonts/NotoSansSC-VF.ttf')
chars = set()
for a, b in ((32, 127), (0xA0, 0x100), (0x2010, 0x2040), (0x2190, 0x219a), (0x2460, 0x2474), (0x25a0, 0x2700), (0x3000, 0x3020), (0xff00, 0xfff0)):
    chars |= set(range(a, b))
for a in range(0xA1, 0xF8):
    for b in range(0xA1, 0xFF):
        try: chars.add(ord(bytes([a, b]).decode('gb2312')))
        except Exception: pass
for p in glob.glob('scripts/*.gd') + glob.glob('data/*.json'):
    chars |= set(map(ord, open(p, encoding='utf8').read()))
o = subset.Options(); o.layout_features = ['kern', 'liga', 'locl', 'ccmp', 'mark']; o.name_IDs = ['*']; o.hinting = False
s = subset.Subsetter(o); s.populate(unicodes=chars); s.subset(f)
f = instancer.instantiateVariableFont(f, {'wght': 500})

# 车身喷漆字要变成 3D 模型，笔画不能互相叠着：把这些字的笔画合并成一整块轮廓
paint = set()
for p in ('scripts/veh_art.gd', 'scripts/veh_paths.gd', 'scripts/vehicles.gd'):
    for t in re.findall(r'"([^"\n]*)"', open(p, encoding='utf8').read()):
        paint |= set(t)
K, PAD, N = 4, 400, 6000
gs, cm, n = f.getGlyphSet(), f.getBestCmap(), 0
for c in sorted(paint):
    g = cm.get(ord(c))
    if g is None or c == ' ': continue
    pen = DecomposingRecordingPen(gs); gs[g].draw(pen)
    cons = []
    for op, a in pen.value:
        if op == 'moveTo': cons.append([a[0]])
        elif op == 'lineTo': cons[-1].append(a[0])
        elif op == 'qCurveTo':
            p0, q = cons[-1][-1], list(a)
            for i in range(len(q) - 1):
                c1 = q[i]; e = q[-1] if i == len(q) - 2 else ((q[i][0] + q[i + 1][0]) / 2, (q[i][1] + q[i + 1][1]) / 2)
                for j in range(1, 9):
                    t = j / 8; cons[-1].append(tuple((1 - t) ** 2 * p0[k] + 2 * t * (1 - t) * c1[k] + t * t * e[k] for k in (0, 1)))
                p0 = e
    W = np.zeros((N, N), np.int16)   # 绕数：外圈 +1，洞 -1
    for q in cons:
        a = np.array(q); area = np.sum(a[:, 0] * np.roll(a[:, 1], -1) - np.roll(a[:, 0], -1) * a[:, 1])
        m = np.zeros((N, N), np.uint8); cv2.fillPoly(m, [np.round((a + PAD) * K).astype(np.int32)], 1)
        W += m.astype(np.int16) * (1 if area < 0 else -1)
    img = (W > 0).astype(np.uint8)
    cs, h = cv2.findContours(img, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
    tp = TTGlyphPen(None)
    for q, hh in zip(cs, h[0]):
        if cv2.contourArea(q) < 60 * K: continue
        q = cv2.approxPolyDP(q, 1.6 * K, True)[:, 0, :]
        a = np.round(q / K - PAD).astype(int)
        if len(a) < 3: continue
        area = np.sum(a[:, 0] * np.roll(a[:, 1], -1) - np.roll(a[:, 0], -1) * a[:, 1])
        if (area < 0) != (hh[3] < 0): a = a[::-1]
        tp.moveTo(tuple(map(int, a[0])))
        for p in a[1:]: tp.lineTo(tuple(map(int, p)))
        tp.closePath()
    f['glyf'][g] = tp.glyph(); n += 1
for g in f.getGlyphOrder():
    gl = f['glyf'][g]; gl.recalcBounds(f['glyf'])
    aw, _ = f['hmtx'][g]; f['hmtx'][g] = (aw, getattr(gl, 'xMin', 0))
f.save('assets/font/NotoSansSC.ttf')
print('喷漆字', n)
