"""Generate a tileable 4096² packed warp/weft micro-normal shared across suits."""
from PIL import Image
import numpy as np
from pathlib import Path
rng=np.random.default_rng(27)
size=4096
tile=np.empty((size,size,3),dtype=np.uint8)
for row in range(0,size,128):
    y,x=np.mgrid[row:row+128,:size].astype(np.float32)
    a=x*np.pi/4+.32*np.sin(y*np.pi/32)
    b=y*np.pi/4+.3*np.sin(x*np.pi/32)
    cross=(1+np.cos((x+y)*np.pi/8))*.5
    fleck=rng.normal(0,.025,x.shape)
    dx=.21*cross*np.sin(a)+fleck
    dy=.21*(1-cross)*np.cos(b)-fleck
    tile[row:row+128]=(np.stack((dx,dy,np.sqrt(1-dx*dx-dy*dy)),axis=2)*127.5+127.5).astype(np.uint8)
Image.fromarray(tile).save(Path('integration/cast/weave.png'))
