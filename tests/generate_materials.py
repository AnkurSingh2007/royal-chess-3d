"""Original seamless procedural stone maps, no third-party texture assets."""
from pathlib import Path
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parents[1]/'assets/materials';root.mkdir(exist_ok=True)
n=384
x,y=np.meshgrid(np.arange(n)*2*np.pi/n,np.arange(n)*2*np.pi/n)
def save(name,arr):Image.fromarray(np.uint8(np.clip(arr,0,1)*255)).save(root/name,optimize=True)
for name,base,vein,phase,rough in [('ivory',[.82,.74,.57],[.40,.26,.15],.2,.24),('jade',[.10,.28,.20],[.52,.64,.43],1.7,.22),('sandstone',[.64,.43,.25],[.30,.19,.10],3.1,.80)]:
 n1=(np.sin(3*x+2*y+phase)+np.cos(5*x-3*y)+.5*np.sin(11*x+7*y)+.25*np.cos(29*x-23*y))/2.75
 n2=(np.sin(17*x-13*y+phase)+np.cos(31*x+17*y)+.4*np.sin(47*x+49*y))/2.4
 wave=np.abs(np.sin(x+2*y+1.4*n1+.15*np.sin(11*y)))
 veins=np.exp(-wave*wave*70)*(.7+.3*n2)
 fine=np.exp(-np.abs(np.sin(4*x+5*y+2*n1))**2*210)*.18
 v=np.clip(veins*.55+fine,0,.65)
 a=np.array(base)[None,None,:]*(1+.14*n1[...,None]+.025*n2[...,None]);a=a*(1-v[...,None])+np.array(vein)*v[...,None]
 save(name+'_albedo.png',a)
 h=(n1*.17+n2*.028+veins*.12) if name!='sandstone' else n1*.1+n2*.19
 dx=(np.roll(h,-1,1)-np.roll(h,1,1))*1.5;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*1.5
 normal=np.stack([-dx,-dy,np.ones_like(dx)],-1);normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
 save(name+'_normal.png',normal*.5+.5)
 save(name+'_roughness.png',np.clip(rough+.09*n1+.045*n2+veins*.04,.10,.95))
