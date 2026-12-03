import math, sys, os
OUT = sys.argv[1]
os.makedirs(OUT, exist_ok=True)

def strand(cx, A, y0, y1, th0, th1, sign, n=240):
    pts=[]
    for i in range(n+1):
        t=i/n; th=th0+(th1-th0)*t
        pts.append((cx+sign*A*math.cos(th), y0+(y1-y0)*t))
    return pts

def dist_pt_poly(p, poly):
    best=1e9
    for a,b in zip(poly,poly[1:]):
        ax,ay=a; bx,by=b; px,py=p
        dx,dy=bx-ax,by-ay; L=dx*dx+dy*dy
        u=0 if L==0 else max(0,min(1,((px-ax)*dx+(py-ay)*dy)/L))
        qx,qy=ax+u*dx,ay+u*dy
        best=min(best,math.hypot(px-qx,py-qy))
    return best

def outline(pts, w, cap_start=True, cap_end=True):
    h=w/2; L=[];R=[]
    for i,p in enumerate(pts):
        a=pts[max(0,i-1)]; b=pts[min(len(pts)-1,i+1)]
        dx,dy=b[0]-a[0],b[1]-a[1]; d=math.hypot(dx,dy); nx,ny=-dy/d,dx/d
        L.append((p[0]+nx*h,p[1]+ny*h)); R.append((p[0]-nx*h,p[1]-ny*h))
    def cap(p,q,start):
        # semicircle around p, from one side to other, direction away from q
        dx,dy=p[0]-q[0],p[1]-q[1]; d=math.hypot(dx,dy); ux,uy=dx/d,dy/d
        nx,ny=-uy,ux
        out=[]
        for k in range(1,12):
            a=math.pi*k/12
            # rotate from +n through u to -n
            vx=nx*math.cos(a)+ux*math.sin(a); vy=ny*math.cos(a)+uy*math.sin(a)
            out.append((p[0]+vx*h,p[1]+vy*h))
        return out
    poly=list(L)
    if cap_end:
        p,q=pts[-1],pts[-2]
        # L side normal is (-dy,dx) of forward dir; for end cap going from L to R
        dx,dy=p[0]-q[0],p[1]-q[1]; d=math.hypot(dx,dy); ux,uy=dx/d,dy/d; nx,ny=-uy,ux
        for k in range(1,12):
            a=math.pi*k/12
            vx=nx*math.cos(a)+ux*math.sin(a); vy=ny*math.cos(a)+uy*math.sin(a)
            poly.append((p[0]+vx*h,p[1]+vy*h))
    poly+=R[::-1]
    if cap_start:
        p,q=pts[0],pts[1]
        dx,dy=p[0]-q[0],p[1]-q[1]; d=math.hypot(dx,dy); ux,uy=dx/d,dy/d; nx,ny=-uy,ux
        for k in range(1,12):
            a=math.pi*k/12
            vx=nx*math.cos(a)+ux*math.sin(a); vy=ny*math.cos(a)+uy*math.sin(a)
            poly.append((p[0]+vx*h,p[1]+vy*h))
    return poly

def split_under(pts, over, clear):
    segs=[];cur=[]
    for p in pts:
        if dist_pt_poly(p,over)<clear:
            if len(cur)>2: segs.append(cur)
            cur=[]
        else: cur.append(p)
    if len(cur)>2: segs.append(cur)
    return segs

def poly_d(poly):
    s="M"+" L".join(f"{x:.2f} {y:.2f}" for x,y in poly)+" Z"
    return s

def rrect(x0,y0,x1,y1,r):
    # rounded rectangle as path with arcs
    return (f"M{x0+r:.2f} {y0:.2f} H{x1-r:.2f} A{r:.2f} {r:.2f} 0 0 1 {x1:.2f} {y0+r:.2f} V{y1-r:.2f} "
            f"A{r:.2f} {r:.2f} 0 0 1 {x1-r:.2f} {y1:.2f} H{x0+r:.2f} A{r:.2f} {r:.2f} 0 0 1 {x0:.2f} {y1-r:.2f} "
            f"V{y0+r:.2f} A{r:.2f} {r:.2f} 0 0 1 {x0+r:.2f} {y0:.2f} Z")

def ring(cx,cy,ro,ri):
    # even-odd ring
    return (f"M{cx+ro:.2f} {cy:.2f} A{ro} {ro} 0 1 0 {cx-ro:.2f} {cy:.2f} A{ro} {ro} 0 1 0 {cx+ro:.2f} {cy:.2f} Z "
            f"M{cx+ri:.2f} {cy:.2f} A{ri} {ri} 0 1 1 {cx-ri:.2f} {cy:.2f} A{ri} {ri} 0 1 1 {cx+ri:.2f} {cy:.2f} Z")

def helix(cx,A,y0,y1,turns,w,gap,first_over=1,th0=0.0,drop_s2_ends=False):
    """turns: number of half-periods in theta*pi. Returns list of path d strings and strand polylines."""
    s1=strand(cx,A,y0,y1,th0,th0+math.pi*turns,+1)
    s2=strand(cx,A,y0,y1,th0,th0+math.pi*turns,-1)
    # crossings at theta = pi/2 + k*pi
    n=len(s1)-1
    paths=[]
    # find crossing indices
    cross=[i for i in range(3,n-3) if (s1[i][0]-s2[i][0])*(s1[i+1][0]-s2[i+1][0])<=0]
    # alternate who is over: build under-masks per crossing
    over_owner=[(first_over if k%2==0 else 3-first_over) for k in range(len(cross))]
    def cut(strand_pts, other_pts, my_id):
        keep=[True]*len(strand_pts)
        for ci,own in zip(cross,over_owner):
            if own==my_id: continue
            # local over segment
            lo=max(0,ci-40); hi=min(n,ci+40)
            local=other_pts[lo:hi+1]
            for j in range(lo,hi+1):
                if dist_pt_poly(strand_pts[j],local)<w/2+gap: keep[j]=False
        segs=[];cur=[];caps=[]
        for j,p in enumerate(strand_pts):
            if keep[j]: cur.append((j,p))
            else:
                if len(cur)>2: segs.append(cur)
                cur=[]
        if len(cur)>2: segs.append(cur)
        out=[]
        for sg in segs:
            idx=[j for j,_ in sg]; pts=[p for _,p in sg]
            out.append(outline(pts,w,cap_start=(idx[0]==0),cap_end=(idx[-1]==n)))
        return out
    polys=cut(s1,s2,1)
    s2p=cut(s2,s1,2)
    if drop_s2_ends: s2p=s2p[1:-1]
    polys+=s2p
    return [poly_d(p) for p in polys], s1, s2

def svg(paths, name, title, inner=None, tf=""):
    body="\n".join(f'  <path d="{d}"/>' if not isinstance(d,tuple) else f'  <path fill-rule="evenodd" d="{d[0]}"/>' for d in paths)
    inner_s=""
    if inner:
        ib="\n".join(f'    <path d="{d}"/>' for d in inner)
        inner_s=f'\n  <g fill="#000000" transform="{tf}">\n{ib}\n  </g>'
    s=f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" width="24" height="24">
  <title>{title}</title>
  <g fill="#000000">
{body}
  </g>{inner_s}
</svg>
'''
    open(os.path.join(OUT,name),"w").write(s)


def bars(xs, ys, xe, bar):
    return [rrect_left_square(x, y-bar/2, e, y+bar/2, bar/2) for x,y,e in zip(xs,ys,xe)]

def rrect_left_square(x0,y0,x1,y1,r):
    return (f"M{x0:.2f} {y0:.2f} H{x1-r:.2f} A{r:.2f} {r:.2f} 0 0 1 {x1:.2f} {y0+r:.2f} V{y1-r:.2f} "
            f"A{r:.2f} {r:.2f} 0 0 1 {x1-r:.2f} {y1:.2f} H{x0:.2f} Z")

def helix_e(cx,A,y0,y1,w,gap,bar,ends,mid_end, ox=0, oy=0, scale=1.0):
    # tres lóbulos: theta de -pi/2 a 5pi/2; barras en theta=0, pi, 2pi
    P,_,_=helix(cx,A,y0,y1,3,w,gap,first_over=1,th0=-math.pi/2)
    H=y1-y0; yb=[y0+H/6, y0+H/2, y0+5*H/6]
    P+=bars([cx+A-0.01]*3, yb, [ends, mid_end, ends], bar)
    return P


def helix_e_open(w=2.7,gap=0.5,bar=2.9,cx=6.9,A=3.9,y0=3.0,y1=21.0,ends=21.6,mid=19.4):
    P,_,_=helix(cx,A,y0,y1,2,w,gap,first_over=1)
    P+=bars([cx+A-0.01]*3,[y0,(y0+y1)/2,y1],[ends,mid,ends],bar)
    return P

# --- A: hélice-E (recomendada)
svg(helix_e_open(),"propuesta-a-helice-e.svg","Elena: hélice-E")

# --- B: hélice-E dentro del aro del ícono
s=0.66
svg([(ring(12,12,11.5,10.1),)],"propuesta-b-aro.svg","Elena: hélice-E en aro",
    inner=helix_e_open(w=2.9,gap=0.55,bar=3.1), tf=f"translate({12-11.25*s:.2f} {12-12*s:.2f}) scale({s})")

# --- C: hélice-E simplificada (sin las puntas sueltas de la izquierda)
w=2.9; gap=0.45; bar=3.0; cx=6.6; A=3.9; y0=3.0; y1=21.0
P,_,_=helix(cx,A,y0,y1,2,w,gap,first_over=1,drop_s2_ends=True)
P+=bars([cx+A-0.01]*3,[y0,12,y1],[21.6,19.4,21.6],bar)
svg(P,"propuesta-c-simple.svg","Elena: hélice-E simplificada")
print("ok")
