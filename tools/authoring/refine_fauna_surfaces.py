#!/usr/bin/env python3
"""Fit retouched paint to existing sprite coverage without changing joints.

This is asset packing/registration, not a character generator. Supply the eight
reviewed, transparent atlas images made in the game project (five per world).
The old alpha bytes and dimensions are restored exactly to retain rig layout.
"""
from pathlib import Path
import argparse, json
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
import numpy as np
from scipy import ndimage
import cv2

cv2.setNumThreads(1)

GROUPS=[
['lenguin','bananeco','velaluz','avellanin','trompiz'],
['pinzamarea','brincamar','rayaleta','erifaro','tintapop'],
['arcilon','tablizo','dunizco','pilastron','solrueda'],
['patifilo','copalud','balumba','estalino','venton'],
['geodin','pulsarra','prismaleta','resonajo','esquirlin'],
['lodolapo','raizanco','nenuflig','turbiona','cascarisco'],
['cometin','nubalto','giravela','trompaviento','paracaidita'],
['carbonujo','forjillo','obsidionte','magmalandra','cenizal'],
['pinzote','chispero','briznon']]
LIGHT_STRENGTH=(0.11,0.12,0.09,0.085,0.085,0.11,0.09,0.075,0.10)
COLOR_FACTOR=(0.92,0.90,0.95,0.96,0.93,0.88,0.94,0.95,0.92)
LUMA=np.array([.2126,.7152,.0722],np.float32)

def bounds(alpha,threshold=100):
    yy,xx=np.nonzero(alpha>threshold)
    if not len(xx): raise ValueError("empty sprite")
    return int(xx.min()),int(yy.min()),int(xx.max()+1),int(yy.max()+1)

def cell(im,i):
    cols=3 if im.width<im.height*2.7 else 5
    rows=2 if cols==3 else 1
    x=i%cols;y=i//cols
    return im.crop((round(im.width*x/cols),round(im.height*y/rows),
                    round(im.width*(x+1)/cols),round(im.height*(y+1)/rows)))

def primary_crop(im):
    ar=np.array(im.convert('RGBA'))
    ids,_=ndimage.label(ar[...,3]>154)
    size=np.bincount(ids.ravel());size[0]=0
    if not size[1:].size: raise ValueError('no painted pixels')
    main=size.max()
    keep=np.logical_and(ids>0,size[ids]>=main*.011)
    keep=ndimage.binary_dilation(keep,iterations=3)
    ar[~keep]=0
    return Image.fromarray(ar).crop(bounds(ar[...,3]))

def linear_grade(old,level,seed):
    # Compress only the glossy end of the range; do not lower mean scene exposure.
    height,width=old.shape[:2]
    lum=np.einsum('ijk,k->ij',old,LUMA)
    peak=np.max(old,axis=-1); chroma=peak-np.min(old,axis=-1)
    clip=np.maximum(0,(peak-.73)/.27)*np.maximum(0,(chroma-.34)/.66)
    sat=1.0-(1.0-COLOR_FACTOR[level])*(.25+.75*np.clip(lum,0,1))
    new=lum[...,None]+(old-lum[...,None])*sat[...,None]
    new-=clip[...,None]*.036
    # Reflected cool light in shade, warm peaking only around the painted values.
    ny,nx=np.mgrid[0:height,0:width]
    scatter=np.clip(.54-.29*nx/max(1,width-1)-.49*ny/max(1,height-1),-.25,.54)
    warm=np.maximum(0,scatter)*np.clip(lum,.05,.80)*LIGHT_STRENGTH[level]
    cool=np.maximum(0,-scatter)*(1.0-lum)*.035
    new=new+warm[...,None]*np.array([.38,.16,-.28])+cool[...,None]*np.array([-.09,.21,.65])
    return np.clip(new,0,1)

def align_overlay(old,candidate):
    h,w=old.shape[:2]
    # Fit by alpha bounds, then estimate bounded flow on softly lit grayscale
    # and on the cutout together. This transfers paint, not new anatomy.
    dim=(min(280,w),min(280,h))
    orig=cv2.resize(old,dim,interpolation=cv2.INTER_AREA)
    goal=cv2.resize(np.array(candidate.convert('RGBA')),dim,interpolation=cv2.INTER_AREA)
    if min(dim)<16: raise ValueError("tiny sprite")
    def mono(ar):
        y=np.einsum('ijk,k->ij',ar[...,:3].astype(np.float32),LUMA)
        a=ar[...,3].astype(np.float32)/255
        return np.uint8(np.clip((44+(.80*y))*a,0,255))
    flow=cv2.calcOpticalFlowFarneback(mono(orig),mono(goal),None,.5,3,17,4,7,1.35,0)
    flow=np.clip(flow,[-dim[0]*.115,-dim[1]*.115],[dim[0]*.115,dim[1]*.115])
    flow=cv2.resize(flow.astype(np.float32),(w,h),interpolation=cv2.INTER_LINEAR)*np.array([w/dim[0],h/dim[1]],np.float32)
    wave=cv2.resize(np.array(candidate.convert('RGBA')),(w,h),interpolation=cv2.INTER_CUBIC)
    vy,vx=np.mgrid[:h,:w].astype(np.float32)
    warped=cv2.remap(wave, vx+flow[...,0], vy+flow[...,1], cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
    oldmask=old[...,3]>108; newmask=warped[...,3]>102
    same=oldmask&newmask
    iou=float(same.sum()/max(1,(oldmask|newmask).sum()))
    if same.sum()<30:return warped,iou,0
    y0=np.einsum('ijk,k->ij',old[...,:3],LUMA)
    y1=np.einsum('ijk,k->ij',warped[...,:3],LUMA)
    corr=float(np.corrcoef(y0[same],y1[same])[0,1])
    return warped,iou,corr

def emit(root,sheets,level,i,key):
    source=root/'game/assets/textures/characters'/key/'idle_v001.png'
    out=source.with_name('idle_v002.webp')
    orig=np.array(Image.open(source).convert('RGBA'))
    x0,y0,x1,y1=bounds(orig[...,3],40); frame=orig[y0:y1,x0:x1,:]
    old=frame[...,:3].astype(np.float32)/255; shaded=linear_grade(old,level,i)
    note={'source':key,'world_sheet':level+1,'uses_registered_paint':False}
    if (sheets/f'fauna-{level+1:02}.png').is_file():
        sheet=Image.open(sheets/f'fauna-{level+1:02}.png')
        gen=primary_crop(cell(sheet,i))
        candidate,iou,corr=align_overlay(frame,gen)
        note|={'coverage_overlap':round(iou,3),'value_correlation':round(corr,3)}
        # Do not let a visually different pose/face leak into a texture. Keep
        # only matching paint lanes, without touching the old eyes or outline.
        if iou>.63 and corr>.24:
            target=candidate[...,:3].astype(np.float32)/255
            alpha=np.clip((candidate[...,3].astype(np.float32)-120)/115,0,1)
            trust=np.clip((iou-.58)*1.6,.08,.54)*np.clip((corr-.06)*1.15,.16,.86)
            y_src=np.einsum('ijk,k->ij',old,LUMA)
            y_dst=np.einsum('ijk,k->ij',target,LUMA)
            similar=np.clip((.55-np.abs(y_src-y_dst))/.32,0,1)
            gate=alpha*trust*similar
            detail=target-cv2.GaussianBlur(target,(0,0),1.2)
            blend=.88*gate[...,None]
            shaded=shaded*(1-blend)+target*blend + detail*(2.3*gate[...,None])
            note['uses_registered_paint']=True
    result=orig.copy();result[y0:y1,x0:x1,:3]=np.uint8(np.clip(shaded*255+.5,0,255))
    # Exactly preserves the existing cutout even where candidate alpha changed.
    Image.fromarray(result).save(out,quality=95,method=6,exact=True)
    rt=np.array(Image.open(out).convert('RGBA'))
    assert np.array_equal(rt[...,3],orig[...,3]) and rt.shape==orig.shape, key
    note|={'width':int(orig.shape[1]),'height':int(orig.shape[0]),'alpha_equal':True}
    return note

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('project',type=Path);parser.add_argument('sheets',type=Path)
    parser.add_argument('--report',type=Path,required=True)
    args=parser.parse_args()
    jobs=[(level,i,k) for level,g in enumerate(GROUPS) for i,k in enumerate(g)]
    with ThreadPoolExecutor(max_workers=6) as pool:
        result=list(pool.map(lambda j: emit(args.project,args.sheets,*j),jobs))
    args.report.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':main()
