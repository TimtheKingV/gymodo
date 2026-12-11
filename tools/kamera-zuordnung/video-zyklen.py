import subprocess,sys
W=48
def grau(p):
    r=subprocess.run(["ffmpeg","-v","error","-i",p,"-vf",f"scale={W}:{W},format=gray","-f","rawvideo","-"],capture_output=True,check=True).stdout
    n=W*W; return [r[i:i+n] for i in range(0,len(r),n)]
for key in sys.argv[2:]:
    f=grau(f"{sys.argv[1]}/{key}.mp4")
    d=[sum(abs(a-b) for a,b in zip(x,f[0]))/len(x) for x in f]
    d=[sum(d[max(0,i-1):i+2])/len(d[max(0,i-1):i+2]) for i in range(len(d))]
    mx=max(d) or 1
    z=0;oben=False;s=''
    for v in d:
        h=v>0.5*mx;t=v<0.2*mx
        if h and not oben: z+=1;oben=True
        elif t and oben: oben=False
        s+='#' if h else ('.' if t else '-')
    print(key,len(f),round(mx,1),z,s[::2])
