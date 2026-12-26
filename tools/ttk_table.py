#!/usr/bin/env python3
"""Shots to kill, gun by gun and foe by foe, at a few ranges and dangers (code review part 3, docs/review/3-combat-and-foes.md).

A model of what the game does, not the game: body shots, every pellet landing, no skills, parts, head shots or
poise breaks. Health is the kind's x HP_K 1.25 x TIER_HP; plate x TIER_HP soaks all but 35% of a bullet; damage
follows the round's energy as Arms does (the near reach's straight-line slowing, then the flown round).
Numbers copied from scripts/calibres.gd, arms_db.gd and enemy.gd at main 8e1bd85: update them here if those change.
Usage: python3 tools/ttk_table.py [ranges, e.g. 10,30,80]
"""
import sys
G1=[[0.0,0.2629],[0.5,0.2032],[0.7,0.1974],[0.8,0.2032],[0.9,0.2546],[0.95,0.3010],[1.0,0.4805],[1.05,0.5427],[1.1,0.5883],[1.2,0.6036],[1.3,0.5951],[1.5,0.5714],[1.75,0.5302],[2.0,0.5006],[2.5,0.4528],[3.0,0.4240],[4.0,0.4050]]
G7=[[0.0,0.1198],[0.5,0.1197],[0.7,0.1196],[0.8,0.1209],[0.9,0.1300],[0.95,0.1556],[1.0,0.3803],[1.05,0.4038],[1.1,0.4015],[1.2,0.3884],[1.3,0.3732],[1.5,0.3449],[1.75,0.3133],[2.0,0.2885],[2.5,0.2557],[3.0,0.2355],[4.0,0.2100]]
CAL={"pistol":(360,.15,None),"pistol9":(360,.15,None),"smg":(400,.15,None),"revolver":(470,.18,None),"shotgun":(400,.04,None),"autoshotgun":(400,.04,None),"hand_cannon":(360,.04,None),"machine_gun":(885,.304,.151),"carbine":(850,.4,.2),"lmg":(850,.4,.2),"minigun":(850,.4,.2),"sniper":(860,.411,.191)}
def cd(t,m):
    for i in range(len(t)-1):
        if t[i+1][0]>=m:
            a,b=t[i],t[i+1]; return a[1]+(b[1]-a[1])*(m-a[0])/(b[0]-a[0])
    return t[-1][1]
def drag(g,v):
    v0,b1,b7=CAL[g]; seven=b7 is not None; bc=(b7 if seven else b1)*703.07
    return 1.225*v*v*cd(G7 if seven else G1, v/343.0)/(2*bc)
def v_at(g,d):
    v0=CAL[g][0]
    if d<=25: return v0-drag(g,v0)*d/v0       # hitscan approximation in weapon.gd
    # slug: first 25 m counted at once, then integrated
    t0=25/v0; v=max(v0-drag(g,v0)*t0,1); x=25; dt=1/60
    while x<d and v>40:
        v2=v-min(v,drag(g,v)*dt); x+=(v+v2)/2*dt; v=v2
    return v if x>=d else 0
def ek(g,v): return min(max((v/CAL[g][0])**2,0),1.5)
GUNS={"shotgun":(12,8,.7,6,"shell",.45,45),"autoshotgun":(9,8,.32,7,"shell",.42,40),"smg":(14,1,.075,30,"mag",2.6,85),"machine_gun":(17,1,.095,30,"mag",2.1,140),"lmg":(21,1,.11,100,"mag",5,160),"sniper":(135,1,1.25,5,"mag",2.6,400),"minigun":(10,1,.042,200,"mag",4.2,110),"pistol":(18,1,.16,12,"mag",1.3,90),"pistol9":(13,1,.05,18,"mag",1.5,70),"revolver":(60,1,.45,6,"mag",2.0,110),"carbine":(50,1,.2,15,"mag",2.0,240),"hand_cannon":(17,7,.3,2,"mag",1.7,40)}
# foes: hp, weak, tough, plate
F={"rusher":(90,{"blade":1.3},{},0),"spitter":(55,{"bullet":1.4},{"shot":.7},0),"swarm":(18,{"shot":1.5},{},0),"elite":(320,{},{"shot":.75},0),"brute":(210,{},{"shot":.6,"bullet":.8},0),"howler":(105,{"bullet":1.5},{},0),"spider":(66,{},{"bullet":.8},0),"lurker":(80,{"shot":1.4},{"bullet":.7},0),"unlit_gun":(60,{"bullet":1.2},{},30),"unlit_blade":(85,{},{},50),"unlit_brute":(200,{},{"shot":.8},120),"hollow":(55,{"shot":1.2},{},0),"saltbone":(40,{"shot":1.3},{"bullet":.6},0),"warden":(260,{},{"bullet":.8},0),"deacon":(110,{},{"bullet":.8},0),"colossus":(480,{},{"bullet":.7},0),"knight":(240,{},{"shot":.7},160),"unlit_mark":(55,{"bullet":1.2},{},0),"draugr":(190,{},{"bullet":.6},0),"herald_frost":(700,{},{"bullet":.75},0)}
TIER_HP=[1.0,1.5,2.2,3.0,3.6]
def shots(g,foe,d,tier,gtier=0,head=False,pierce=1.0):
    dmg,pel,rate,mag,rl,rlt,rng=GUNS[g]
    if d>rng: return None
    hp,weak,tough,plate=F[foe]; hp*=1.25*TIER_HP[tier-1]; plate*=TIER_HP[tier-1]
    kind="shot" if pel>1 else "bullet"
    per=dmg*pel*ek(g,v_at(g,d))*(1+.15*gtier)*weak.get(kind,1)*tough.get(kind,1)
    if head: per*=1.6
    n=0; thru=min(max(.35*pierce*pierce,.1),1)
    while hp>0 and n<400:
        a=per
        if plate>0 and not head:
            soak=min(plate,a*(1-thru)); plate-=soak; a-=soak
        hp-=a; n+=1
    return n
def ttk(g,n):
    dmg,pel,rate,mag,rl,rlt,rng=GUNS[g]
    reloads=(n-1)//mag
    t=(n-1)*rate + (reloads*(rlt*mag if rl=="shell" else rlt))
    return t
if __name__=="__main__":
    ds=[int(x) for x in sys.argv[1].split(",")] if len(sys.argv)>1 else [10,30,80]
    foes=["swarm","rusher","saltbone","unlit_gun","howler","deacon","brute","elite","knight","unlit_brute","colossus","herald_frost"]
    for d in ds:
        print(f"\n**{d} m**: body shots to kill at danger 1 with Worn arms / danger 3 Tempered / danger 5 Far-forged (- out of range)\n")
        print("| gun | "+" | ".join(foes)+" |")
        print("|"+"---|"*(len(foes)+1))
        for g in GUNS:
            row=[]
            for f in foes:
                c=[]
                for t,gt in [(1,0),(3,2),(5,4)]:
                    n=shots(g,f,d,t,gt)
                    c.append("-" if n is None else str(n))
                row.append(" / ".join(c))
            print(f"| {g} | "+" | ".join(row)+" |")
