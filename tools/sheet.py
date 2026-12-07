# 把几张截图拼成一张（开发用）：python tools/sheet.py 输出名 列数 图1 图2 …
import sys
from PIL import Image
o,n,*f=sys.argv[1:]; n=int(n)
ims=[Image.open(f'shots/{x}.png').convert('RGB') for x in f]
w,h=ims[0].size; k=1800/n/w; w,h=int(w*k),int(h*k)
W=Image.new('RGB',(w*n,h*((len(ims)+n-1)//n)))
for i,m in enumerate(ims): W.paste(m.resize((w,h)),(i%n*w,i//n*h))
W.save(f'shots/{o}.png')
