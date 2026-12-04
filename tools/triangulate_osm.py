import json, numpy as np, mapbox_earcut as ec, sys
src=sys.argv[1]; out=sys.argv[2]
d=json.load(open(src))
def dec(a,o):
  x,y=a[o],a[o+1];pts=[(x,y)];k=o+2
  while k+1<len(a): x+=a[k];y+=a[k+1];pts.append((x,y));k+=2
  return pts
res={}
for key,o in (('water',1),('parks',1)):
  tris=[]
  bad=0
  for a in d[key]:
    p=dec(a,o)
    if len(p)>2 and p[0]==p[-1]: p=p[:-1]
    if len(p)<3: tris.append([]);continue
    v=np.array(p,dtype=np.float64)
    t=ec.triangulate_float64(v,np.array([len(p)],dtype=np.uint32))
    area=abs(sum(v[i-1][0]*v[i][1]-v[i][0]*v[i-1][1] for i in range(len(v))))/2
    ta=0
    for i in range(0,len(t),3):
      A,B,C=v[t[i]],v[t[i+1]],v[t[i+2]]
      ta+=abs((B[0]-A[0])*(C[1]-A[1])-(C[0]-A[0])*(B[1]-A[1]))/2
    if area>0 and abs(ta-area)/area>0.02: bad+=1; print(key,len(tris),'area mismatch',area,ta)
    tris.append([int(x) for x in t])
  res[key]=tris
  print(key,len(tris),'bad',bad)
json.dump(res,open(out,'w'),separators=(',',':'))
