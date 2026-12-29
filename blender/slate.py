"""Generate seamless original slate textures. Requires numpy, scipy and Pillow."""
from PIL import Image
import numpy as np
from scipy.ndimage import zoom, gaussian_filter
rng=np.random.default_rng(42)
n=1024
def noise(k):
    return zoom(rng.normal(size=(k,k)),n/k,grid_mode=True,mode='grid-wrap')
def save(name,pixels):
    Image.fromarray(np.clip(pixels,0,255).astype(np.uint8)).save('integration/rain/'+name+'.png')
y,x=np.indices((n,n))
grain=noise(512)*.6+noise(256)*.5+noise(1024)*.55
rock=noise(16)*.3+noise(48)*.23+noise(128)*.23+grain*.23
macro=noise(5)
u=x+noise(16)*2+rock*1.8
v=y+noise(24)*1.8+grain*.75
row=np.floor(v/128)
u+=128*(row%2)
d=np.minimum(128-abs(u%256-128),64-abs(v%128-64))
t=np.clip((d-1)/7,0,1)
stone=rng.normal(size=(8,4))[(row%8).astype(int),(np.floor(u/256)%4).astype(int)]
veins=np.exp(-abs(macro+.35*rock)*15)
pores=np.maximum(0,-grain-1.15)
height=gaussian_filter(t*.6+rock*.10+macro*.035+veins*.02-pores*.10,.85,mode='wrap')
luma=(.5+.5*t)*(124+macro*9+stone*10+rock*25+grain*9+veins*17-pores*22)
save('Slate',np.stack([luma*1.015+stone*3,luma,luma*.965-stone*4],2))
dx,dy=[(np.roll(height,1,i)-np.roll(height,-1,i))*1.42 for i in [1,0]]
normal=np.stack([dx,dy,np.ones_like(x)],2)
normal/=np.linalg.norm(normal,axis=2,keepdims=True)
save('Relief',127.5+127.5*normal)
save('Surface',np.stack([(.4+.6*t),(.72+.105*grain+.09*rock),(.51+macro*.16+rock*.06+stone*.045)],2)*255)
