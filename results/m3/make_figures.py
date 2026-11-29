"""Rebuild the result tables and figures from m3_all_runs.csv.
Usage (from the repository root): python3 results/m3/make_figures.py
Writes results/m3/m3_reported.csv and figure/fig1-3*.png."""
import csv, matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import os
HERE=os.path.dirname(os.path.abspath(__file__)); FIG=os.path.join(HERE,"..","..","figure")
runs=[]
with open(os.path.join(HERE,"m3_all_runs.csv")) as f:
    for r in csv.DictReader(f):
        runs.append((int(r["workers"]),int(r["data_gb"]),int(r["run"]),float(r["hsgen_s"]),float(r["hssort_s"]),float(r["hsvalidate_s"]),int(r["total_s"]),float(r["hsph_sf"])))
# TPCx-HS reports the slower of the two runs
rep={}
for r in runs:
    k=(r[0],r[1])
    if k not in rep or r[6]>rep[k][6]: rep[k]=r
with open(os.path.join(HERE,"m3_reported.csv"),"w",newline="") as f:
    w=csv.writer(f); w.writerow(["workers","data_gb","reported_run","hsgen_s","hssort_s","hsvalidate_s","total_s","hsph_sf","speedup_vs_3w","efficiency"])
    for k in sorted(rep):
        r=rep[k]; base=rep.get((3,k[1]))
        sp=base[6]/r[6] if base else ""; ef=sp/(k[0]/3) if base else ""
        w.writerow(list(r)+[round(sp,3) if sp else "",round(ef,3) if ef else ""])
BLUE,ORANGE,AQUA,GRAY,INK,INK2="#257de0","#f47230","#00b894","#9a9a9a","#191919","#666666"
plt.rcParams.update({"font.size":11,"axes.edgecolor":"#cccccc","axes.labelcolor":INK2,"xtick.color":INK2,"ytick.color":INK2,"axes.spines.top":False,"axes.spines.right":False})
def style(ax):
    ax.grid(axis="y",color="#ececec",lw=1); ax.set_axisbelow(True)
# fig1 speedup
fig,ax=plt.subplots(figsize=(7,4.6),dpi=200)
W=[3,4,5]
ax.plot(W,[w/3 for w in W],ls="--",lw=1.5,color=GRAY,label="Ideal (linear)")
for size,c,name in [(10,ORANGE,"10 GB"),(1,BLUE,"1 GB")]:
    sp=[rep[(3,size)][6]/rep[(w,size)][6] for w in W]
    ax.plot(W,sp,lw=2,marker="o",ms=8,color=c,mec="white",mew=2,label=name)
    ax.annotate(f"{name}  {sp[-1]:.2f}x ({sp[-1]/(5/3)*100:.0f}%)",(5,sp[-1]),xytext=(8,0),textcoords="offset points",va="center",color=INK,fontsize=10)
ax.annotate("Ideal 1.67x",(5,5/3),xytext=(8,0),textcoords="offset points",va="center",color=INK2,fontsize=10)
ax.set_xticks(W); ax.set_xlim(2.8,6.0); ax.set_ylim(0.9,1.8)
ax.set_xlabel("Worker nodes"); ax.set_ylabel("Speedup vs 3 workers (total time)")
ax.set_title("10 GB scales almost linearly; 1 GB flattens at 5 workers",loc="left",fontsize=12,color=INK)
style(ax); ax.legend(frameon=False,loc="upper left"); fig.tight_layout(); fig.savefig(os.path.join(FIG,"fig1_speedup.png"))
# fig2 throughput vs size
fig,ax=plt.subplots(figsize=(7,4.6),dpi=200)
for wk,c,name in [(5,ORANGE,"5 workers"),(3,BLUE,"3 workers")]:
    S=[s for s in (1,10,100) if (wk,s) in rep]; H=[rep[(wk,s)][7] for s in S]
    ax.plot(S,H,lw=2,marker="o",ms=8,color=c,mec="white",mew=2,label=name)
    dy=9 if wk==5 else -16
    for s,h in zip(S,H): ax.annotate(f"{h:.4f}",(s,h),xytext=(0,dy),textcoords="offset points",ha="center",color=INK,fontsize=9)
ax.set_xscale("log"); ax.set_xticks([1,10,100]); ax.set_xticklabels(["1 GB","10 GB","100 GB"])
ax.set_xlim(0.7,150); ax.set_ylim(0,0.068)
ax.set_xlabel("Data size (log scale)"); ax.set_ylabel("HSph@SF (higher is better)")
ax.set_title("Throughput rises from 1 GB to 10 GB, then levels off",loc="left",fontsize=12,color=INK)
style(ax); ax.legend(frameon=False,loc="lower right"); fig.tight_layout(); fig.savefig(os.path.join(FIG,"fig2_throughput_vs_size.png"))
# fig3 phase breakdown 10GB
fig,ax=plt.subplots(figsize=(7,4.6),dpi=200)
labels=["3 workers","4 workers","5 workers"]; x=range(3)
g=[rep[(w,10)][3] for w in W]; s=[rep[(w,10)][4] for w in W]; v=[rep[(w,10)][5] for w in W]
b1=ax.bar(x,g,0.55,color=BLUE,ec="white",lw=2,label="HSGen")
b2=ax.bar(x,s,0.55,bottom=g,color=ORANGE,ec="white",lw=2,label="HSSort")
b3=ax.bar(x,v,0.55,bottom=[a+b for a,b in zip(g,s)],color=AQUA,ec="white",lw=2,label="HSValidate")
for i in x:
    tot=rep[(W[i],10)][6]; ax.text(i,g[i]+s[i]+v[i]+15,f"{tot} s",ha="center",color=INK,fontsize=10)
    ax.text(i,g[i]+s[i]/2,f"{s[i]:.0f}",ha="center",va="center",color="white",fontsize=9)
ax.set_xticks(list(x)); ax.set_xticklabels(labels); ax.set_ylim(0,1150)
ax.set_ylabel("Seconds (reported run, 10 GB)")
ax.text(1,-0.13,"Totals include the kit's data checks between phases",transform=ax.transAxes,ha="right",fontsize=8,color=INK2)
ax.set_title("HSSort is two-thirds of the time and shrinks the most",loc="left",fontsize=12,color=INK)
style(ax); ax.legend(frameon=False,ncol=3,loc="upper right"); fig.tight_layout(); fig.savefig(os.path.join(FIG,"fig3_phase_breakdown_10gb.png"))
for k in sorted(rep): print(k, rep[k])
