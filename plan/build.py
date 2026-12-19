"""从仓库内的矢量图层、R 结果和公式生成第 5 版中文研究方案。"""
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
import math, csv, re
from itertools import groupby
from reportlab.pdfgen import canvas
from reportlab.lib.colors import HexColor as color, Color, white
from reportlab.lib.pagesizes import A4
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from pypdf import PdfReader, PdfWriter, Transformation
from pypdf.annotations import Link
from pypdf.generic import Fit

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
BUILD = ROOT / "build"
BUILD.mkdir(exist_ok=True)
tmp = TemporaryDirectory(prefix="nba-plan-")
work = Path(tmp.name)
subprocess.run(
    ["pdflatex", "-halt-on-error", "-interaction=nonstopmode", str(HERE / "cond_math.tex")],
    cwd=work, check=True,
)
base = PdfReader(HERE / "base-pages.pdf")
assert len(base.pages) == 5

# 矢量图标采用 PDF 绘制指令，保持与基础图层相同的线宽和配色。
HEADER_ICON = """.92549 .392157 .176471 rg
.6 w
.078431 .172549 .258824 RG
n
58.85 808.8898 m
58.85 812.2863 56.09655 815.0398 52.7 815.0398 c
49.30345 815.0398 46.55 812.2863 46.55 808.8898 c
46.55 805.4932 49.30345 802.7398 52.7 802.7398 c
56.09655 802.7398 58.85 805.4932 58.85 808.8898 c
B*
q
.898794 -0.438371 .438371 .898794 52.7 808.8898 cm
.6 w
.078431 .172549 .258824 RG
n 0 6.15 m 0 -6.15 l S
n -6.15 0 m 6.15 0 l S
n 4.428 4.2435 m 1.23 2.091 1.23 -2.091 4.428 -4.2435 c S
n -4.428 4.2435 m -1.23 2.091 -1.23 -2.091 -4.428 -4.2435 c S
Q
"""

MISS_ICON = """.078431 .172549 .258824 rg
1.25 w
.568627 .666667 .741176 RG
n
106.9 516.8898 m
106.9 524.0142 101.1245 529.7898 94 529.7898 c
86.87553 529.7898 81.1 524.0142 81.1 516.8898 c
81.1 509.7653 86.87553 503.9898 94 503.9898 c
101.1245 503.9898 106.9 509.7653 106.9 516.8898 c
B*
q
.721569 .803922 .85098 RG
1.35 w
n 89.6 521.2898 m 98.4 512.4898 l S
Q
q
.721569 .803922 .85098 RG
1.35 w
n 98.4 521.2898 m 89.6 512.4898 l S
Q"""

HIT_ICON = """1 .533333 .333333 rg
1.05 w
.078431 .172549 .258824 RG
n
190.0551 516.8898 m
190.0551 524.9531 183.5185 531.4898 175.4551 531.4898 c
167.3918 531.4898 160.8551 524.9531 160.8551 516.8898 c
160.8551 508.8264 167.3918 502.2898 175.4551 502.2898 c
183.5185 502.2898 190.0551 508.8264 190.0551 516.8898 c
B*
q
.898794 -0.438371 .438371 .898794 175.4551 516.8898 cm
1.05 w
.078431 .172549 .258824 RG
n 0 14.6 m 0 -14.6 l S
n -14.6 0 m 14.6 0 l S
n 10.512 10.074 m 2.92 4.964 2.92 -4.964 10.512 -10.074 c S
n -10.512 10.074 m -2.92 4.964 -2.92 -4.964 -10.512 -10.074 c S
Q"""

for k,n,i in [('c','STHeiti Light.ttc',1),('b','STHeiti Medium.ttc',1),('h','Supplemental/Songti.ttc',1),('r','Avenir Next.ttc',5),('s','Avenir Next.ttc',2),('a','Avenir Next.ttc',0),('m','Menlo.ttc',0),('num','Supplemental/DIN Alternate Bold.ttf',0)]:
    pdfmetrics.registerFont(TTFont(k,'/System/Library/Fonts/'+n,subfontIndex=i))
W,H=A4
L=46.;R=W-L;TW=R-L
ink='#142C42';body='#263F55';blue='#106889';red='#B8411F';orange='#F37238';soft='#4A6174';grey='#CCD9DF';pale='#ECF2F4';tint='#E5F2F5';cream='#FEF1E7'
cv=canvas.Canvas(str(work / 'extra.pdf'),pagesize=A4,pageCompression=1)
nav=[];ext=[];page=0
def chfont(c,f):
    if f=='m' or f=='num':return f
    if ord(c)<128 or c in '×±–·÷−≥≤−':return {'b':'s','h':'a','c':'r'}.get(f,f)
    return 'b' if f in ('s','a','b') else 'h' if f=='h' else 'c'
def spans(s,fs,f):
    for ff,chars in groupby(s,lambda x:chfont(x,f)):
        part=''.join(chars)
        yield ff,part,pdfmetrics.stringWidth(part,ff,fs)
def wid(s,fs,f='c'): return sum(w for _,_,w in spans(s,fs,f))
def txt(x,y,s,fs=11,f='c',col=body,align='l',mx=None):
    w=wid(s,fs,f)
    if mx is not None and w>mx+.2:print('WIDE',page,round(w,1),mx,s[:40])
    x-= w if align=='r' else w/2 if align=='c' else 0
    if x<15 or x+w>W-14: print('EDGE',page,x,x+w,s[:36])
    cv.setFillColor(color(col))
    for ff,part,z in spans(s,fs,f):
        cv.setFont(ff,fs)
        cv.drawString(x,H-y,part)
        x+=z
    return w
def wrap(s,mx=TW,fs=11,f='c'):
    groups=re.findall(r"[A-Za-z0-9_,./%<>=+-]+|.",s)
    out=[];current=''
    for t in groups:
        if wid(current+t,fs,f)>mx+.01 and current:
            nextstart=''
            if t in '，。、；）”》！？：)]%’' or current[-1:] in '“（《':
                nextstart=current[-1:];current=current[:-1]
            out.append(current.rstrip());current=nextstart+t.lstrip()
        else:current+=t
    if current:out.append(current)
    return out
def para(x,y,s,mx=TW,fs=11.05,lead=18.5,col=body,f='c',lim=None):
    lines=wrap(s,mx,fs,f)
    for j,t in enumerate(lines):
        txt(x,y+j*lead,t,fs,f,col,mx=mx+.5)
    end=y+(len(lines)-1)*lead
    if lim is not None and end>lim+.5:print('TALL',page,end,lim,s[:26])
    return end
def rect(x,y,w,h,c):
    cv.setFillColor(color(c) if isinstance(c,str) else c)
    cv.rect(x,H-y-h,w,h,fill=1,stroke=0)
def line(x,y,xx,yy,col=grey,lw=.65):
    cv.setStrokeColor(color(col));cv.setLineWidth(lw);cv.line(x,H-y,xx,H-yy)
def dot(x,y,k,c):
    cv.setFillColor(color(c));cv.circle(x,H-y,k,stroke=0,fill=1)
def head(y,s):txt(L,y,s,13.5,'b',ink,mx=TW)
def foot(j):
    if j>=6:line(L,791,R,791)
    txt(L,813,'NBA 三连中    /    条件置换检验',9.3,'c',soft)
    if j!=1:
        txt(W/2,813,'返回概览',9.4,'c',blue,'c')
        nav.append((j,1,(W/2-31,20,W/2+31,44)))
    txt(R,813,f'{j:02d}    /    14',10.2,'s',ink,'r')
def new(j,section='',title='',sub=''):
    global page
    page=j
    foot(j)
    if j<6:return
    cv.addLiteral('q\n'+HEADER_ICON+'Q')
    txt(69,37,'数理统计   /   NBA 三连中研究方案',10.2,'b',ink)
    txt(R,37,section,10.2,'b',blue,'r')
    line(L,53,R,53,ink,.88)
    txt(L,94,title,23.7,'h',ink,mx=TW)
    para(L,121,sub,TW,11.05,18.3,soft,lim=140)
def link(x,y,t,url,fs=10.2):
    w=txt(x,y,t,fs,'b',blue)
    line(x,y+2.4,x+w,y+2.4,blue,.45)
    ext.append((page,url,(x,H-y-5,x+w,H-y+fs+2)))
def note(y,title,s,height=64):
    rect(L,y,TW,height,tint);rect(L,y,2.8,height,blue)
    txt(L+13,y+21,title,11.7,'b',blue)
    para(L+13,y+41,s,TW-25,10.45,16.1,body,lim=y+height-7)
def tab(y,dx,rows,rh=28,heads=26,fs=10.6,align=None,accent=(),selected=()):
    if not align:align='l'+'r'*(len(dx)-1)
    assert abs(sum(dx)-TW)<1.
    for j,row in enumerate(rows):
        ht=heads if j==0 else rh
        if j==0:rect(L,y,TW,ht,pale);line(L,y,R,y,ink,.9)
        if j in selected:rect(L,y,TW,ht,tint)
        x=L
        for i,(s,w) in enumerate(zip(row,dx)):
            fl=align[i];pos=x+(w-7 if fl=='r' else w/2 if fl=='c' else 7)
            txt(pos,y+ht*.5+3.6,s,(fs-.45 if j==0 else fs),('b' if j==0 or i in accent or j in selected else 'c'),(soft if j==0 else blue if j in selected or i in accent else body),fl,w-13)
            x+=w
        y+=ht
        line(L,y,R,y,grey,.58)
    return y
tr = ROOT / 'analysis/tracking/reference'
def read(f):return list(csv.DictReader((tr/(f+'.csv')).open()))
ov=read('overall');grid=read('grid');ts=read('track_tests');bm=read('benchmarks')
url='https://github.com/chineseballer06/NBA-Shot-Analysis/blob/36ddc1d4c7ff4019e53a10752fb852ec0adae5ca/shot_logs_Height.csv'
archive='https://huggingface.co/datasets/cdechoch/nba-data-archive'
def pct(f):return f'{float(f)*100:.1f}%'
def fnum(f):return f'{int(f):,}'
# 直接从 R 输出读取开场比赛与全部等可能排列的频数。
ref = ROOT / 'analysis/reference'
def case_read(name):return list(csv.DictReader((ref/(name+'.csv')).open()))
ex=case_read('example')
distr=case_read('curry_distribution')
summary=case_read('curry_summary')[0]
assert len(ex)==10 and all(r['player']=='201939' and r['game']=='22400258' for r in ex)
hit=[int(r['hit']) for r in ex]
begins=[j+1 for j in range(len(ex)-2) if sum(hit[j:j+3])==3]
assert begins==[2,3,8] and [int(r['arrangements']) for r in distr]==[4,24,40,36,12,4]
rate=float(summary['p_upper'])
assert int(summary['ge'])==52 and int(summary['total'])==120 and abs(rate-13/30)<1e-12
# 原底稿的矢量投篮图例随时间位置平移、缩放，复用既有字体与图形。
def shot(x,y,made):
    icon, x0 = (HIT_ICON, 175.4551) if made else (MISS_ICON, 94.)
    cv.saveState()
    cv.translate(x,H-y)
    cv.scale(.87,.87)
    cv.translate(-x0,-516.8898)
    cv.addLiteral(icon)
    cv.restoreState()
def case_cover():
    rect(L,226,TW,189,ink)
    txt(L+15,250,'斯蒂芬·库里    Stephen Curry',11.6,'b','#FFFFFF')
    txt(R-15,250,'2024.11.20    老鹰客场对勇士',10.4,'c','#D4E4EC','r')
    xs=[L+33+(TW-66)*j/9 for j in range(10)]
    line(xs[0],324,xs[-1],324,'#41627D',1.2)
    for j,(x,h) in enumerate(zip(xs,hit)):
        shot(x,324,h)
        txt(x,397,f'{j+1}   '+('中' if h else '失'),10.2,'b','#FFFFFF' if h else '#BCD4DF','c')
    for j in begins:
        top=j!=3
        y=293 if top else 354
        left=xs[j-1]-10;right=xs[j+1]+10
        cc='#FFA976' if top else '#A8E0F5'
        line(left,y,right,y,cc,.9)
        for x in [left,right]:line(x,y,x,y+(6 if top else -6),cc,.9)
        txt((left+right)/2,y+(-8 if top else 16),f'第 {j} 至 {j+2} 投',10.5,'b',cc,'c')
    txt(L,437,'图 1    库里 10 投 7 中。第 2 至 5 投全部命中，形成两个重叠窗口。最后三投也全中，全场共 3 次三连中。',10.2,'c',soft,mx=TW)
def case_dist():
    txt(L,121,'固定库里当场 10 投 7 中的成绩，只改变命中顺序。选定 3 次未中的位置，就确定了一种排列。',11.05,'c',soft,mx=TW)
    head(156,'120 种等可能的排列中，有多少种至少出现 3 次三连中？')
    x0=L+26;right=L+298;baseline=331
    txt(x0,181,'排列数（种）',9.6,'b',soft)
    unit=3.20
    for num in range(0,41,10):
        py=baseline-num*unit
        line(x0,py,right,py,grey if num else soft,.55 if num else .78)
        txt(x0-7,py+3,str(num),9.75,'r',soft,'r')
    for row in distr:
        j=int(row['triples']);n=int(row['arrangements'])
        x=x0+(j+.5)*(right-x0)/6
        col=red if j>=int(summary['observed']) else blue
        ht=unit*n
        rect(x-13,baseline-ht,26,ht,col)
        txt(x,baseline-ht-6,str(n),11.3,'a',col,'c')
        txt(x,baseline+16,str(j),10,'s',ink,'c')
    txt((x0+right)/2,364,'三连中次数',10.1,'b',ink,'c')
    xx=L+323
    txt(xx,203,'至少 3 次三连中的概率',11.9,'b',ink)
    txt(xx,234,f"{100*rate:.2f}%",26,'num',red)
    txt(xx,257,'(36 + 12 + 4) / 120 = 52 / 120',11.4,'s',ink,mx=R-xx)
    para(xx,283,'恰好 3 次的排列有 36 种。上尾还要计入 4 次和 5 次的排列，所以取三根橙色柱的总和。',R-xx,10.6,17.1,body,lim=336)
    txt(xx,357,'单场随机期望为 7/3，约 2.33 次。',10.4,'b',blue,mx=R-xx)
    para(L,386,'图 2    即使顺序随机，出现至少 3 个三连中窗口也很常见。这场比赛用于演示计数方法。全季检验保留每位球员每场的投篮成绩，比较所有球员场次的三连中总数。',TW,10.45,17.2,soft,lim=405)
def theory_case():
    txt(L,378,'库里这场 10 投 7 中，期望为 7 × 6 × 5 / (10 × 9) = 7/3，约 2.33 次，与第 3 页的枚举结果一致。',10.7,'c',body,mx=TW)
    txt(L,396,'全季各组期望之和为 18,263.68 次。用命中率的三次方会忽略固定命中数后各位置之间的依赖。',10.7,'c',body,mx=TW)

new(1)
cv.drawImage(str(ROOT / "assets/curry.png"),R-122,H-214,120,120,mask="auto",preserveAspectRatio=True)
case_cover()
txt(R,83,'2026.12.18     /     第 5 版',10.1,'b',soft,'r')
txt(L,204,'从条件置换检验到马尔可夫模型与出手选择',12.45,'b',blue,mx=TW)
para(L,663,'全季三连中比随机期望少约 411 次。固定两连中机会和首尾出手后，实测仍比新期望少约 172 次。另一赛季的追踪样本中，两连中后的出手比两连失后更远。仅凭连中次数很难判断个人手感。',TW,11,18.5,body,lim=702)
txt(L,724,'点击章节跳转',10.6,'b',blue)
for j,label in enumerate(['样本','方法','理论','结果','尾部','转移','估计','建模','验证','差异','复现','写作','汇报']):
    x=L+j*(TW-37)/12
    txt(x,753,f'{j+2:02d}',9.15,'a',red)
    txt(x+13.3,753,label,9.5,'b',ink)
    nav.append((1,j+2,(x-2,H-760,x+35,H-740)))
cv.showPage()
for j in range(2,6):
    new(j)
    if j==3:case_dist()
    if j==4:theory_case()
    cv.showPage()
# 06 概率质量。全部曲线和区间直接来自 R 输出。
tail={k:float(v) for k,v in case_read('tails')[0].items()}
curve=case_read('tail_curve')
assert len(curve)==1131 and tail['right_cut']==18675 and abs(tail['two_exploratory']-0.00013855248)<1e-9
new(6,'分布尾部','同一次观测，为什么有两个 p 值？','图中每一点都表示随机重排后恰好出现某个次数的概率。检验方向决定了要累加哪些点。')
head(165,'从 9,999 次模拟到全季的组合分布')
para(L,188,'对每个球员场次，按第 4 页的连续命中段公式求出各个次数的概率。各组独立重排，用离散卷积求全季总数的分布。R 用快速傅里叶变换计算，均值和方差与理论式相符。',TW,10.95,17.6,lim=225)
txt(L,246,'单个总次数的概率（对数刻度）',10,'b',soft)
xx=lambda t:L+50+(t-17700)/1130*(TW-60)
yy=lambda u:423-(math.log10(u)+9)*22
for i0 in [3,5,7,9]:
    y0=yy(10**(-i0))
    line(xx(17700),y0,xx(18830),y0,grey,.5)
    txt(L+40,y0+3.3,'1e−0'+str(i0),9.5,'s',soft,'r')
def dash(x,t,b,col=soft):
    cv.setDash(2.6,2.4);line(x,t,x,b,col,.84);cv.setDash()
for pos,label,col in [(17853,'实测 17,853',red),(tail['expected'],'期望 18,263.68',ink),(18675,'对侧 18,675',red)]:
    x=xx(pos)
    y=254 if col==ink else 302
    dash(x,y+5,423,col)
    txt(x,y,label,10.2,'b',col,'c')
for a,b,cc,lw in [(17700,17853,red,2.65),(17853,18675,blue,1.9),(18675,18830,red,2.65)]:
    path=cv.beginPath()
    for t0 in range(a,b+1):
        r=curve[t0-17700]
        assert int(r['total'])==t0
        (path.moveTo if t0==a else path.lineTo)(xx(t0),H-yy(float(r['mass'])))
    cv.setStrokeColor(color(cc));cv.setLineWidth(lw);cv.drawPath(path,stroke=1,fill=0)
for v in [17700,17853,18050,18264,18470,18675,18830]:
    x=xx(v)
    line(x,423,x,427,soft,.55)
    txt(x,440,f'{v:,}',9.15,'s',red if v in (17853,18675) else soft,'c')
txt((xx(17700)+xx(18830))/2,459,'全季三连中总数（次）',10,'b',soft,'c')
para(L,483,'图 4    纵轴每格相差 100 倍。橙线标出双侧探索计入的取值，概率按原始数值求和。图仅展示分布的一部分，计算覆盖全部取值。',TW,10,15.5,soft,lim=505)
head(533,'相差约 3.81 个标准差，先问偏向哪一边')
tab(548,[101,228,174],[
['问题','应累加的次数','零假设下的概率'],
['更多，原定','至少 17,853 次，包含实测值','0.99993552'],
['偏离，事后','至多 17,853 次或至少 18,675 次','0.00006698 + 0.00007158']],27,24,10.3,'llr',(0,))
para(L,651,'实测比均值低 410.6815 次。用均值加上这个差距，向上取整得 18,675。左右两端的概率略有差别，按未舍入值相加约为 0.000139。主检验仍看上尾，p 约为 0.99994。',TW,10.8,17.6,lim=687)
note(689,'按距离分层或剔除同秒记录，结论会变吗？','两分球按不足 4、4 至不足 10、至少 10 英尺分组，三分球单列。同人同场同类内重排，期望为 18,252.62 次。另从主样本整组剔除同秒出手的球员场次，余下 170,029 个窗口实测 17,732 次，未分层期望为 18,131.15 次。两次复核都未见偏多。',84)
cv.showPage()

# 07 首末各两投和转移总数固定以后，同人同场内的条件样本空间
mk=case_read("markov_results")
mka,mkn=mk
raw=case_read("markov_raw")
case5=case_read("markov_curry")
odds_curve=case_read('markov_likelihood')
assert len(case5)==5 and sum(int(r['t']) for r in case5)==16
assert int(mka["active"])==8145 and int(mka['hh_chances'])==38268
assert abs(float(mka['odds'])-.93941806)<1e-7 and abs(float(mkn['odds'])-.938303)<1e-6
markref='https://doi.org/10.1111/biom.12009'
new(7,'马尔可夫条件检验','上一投都进了，再往前一投还重要吗？','仍用 2024–25 常规赛。H 表示命中，M 表示未中。两组都刚刚命中，区别在于之前那一投。')
tab(146,[147,126,112,118],[['前两投','后续出手数','其中命中','直接汇总的命中率']]+[
    [s,fnum(d0['chances']),fnum(d0['made']),f"{float(d0['rate']):.2%}"] for s,d0 in zip(['HH   两连中','MH   先失后中'],raw)],25,23,10.4,'lrrr',(0,))
para(L,242,'两组仅差 0.07 个百分点，但球员和比赛的构成不同，窗口也会重叠。全季有 42,606 对相邻命中，其中 4,338 对出现在个人最后两投，只有 38,268 对还有下一投可观察。',TW,10.8,17.4,lim=277)
head(292,'把每个球员场次的两连中机会固定下来')
para(L,315,'假设同一球员在同一场内的转移概率不随时间变化，下一投只依赖上一投。固定 HH、HM、MH、MM 的次数和首末各两投，记作条件 C。各允许序列的转移概率乘积相同，因此在一阶模型下等可能。',TW,10.8,17.4,lim=352)
txt(L,373,'库里这场有 5 种符合条件的排列',11.2,'b',blue)
txt(L+229,373,'三连中',9.6,'b',soft,'c')
for k0 in (0,8):
    rect(L+24+19*k0,381,37,113,pale)
for rn,row in enumerate(case5):
    y0=393+22.4*rn
    cc=red if row['actual']=='TRUE' else blue
    if row['actual']=='TRUE':txt(L,y0+3.3,'实测',9.5,'b',cc)
    for k0,bit in enumerate(row['sequence']):
        x=L+33+19*k0
        if bit=='1':dot(x,y0,4.5,cc)
        else:
            line(x-3.5,y0-3.5,x+3.5,y0+3.5,soft,1.1)
            line(x-3.5,y0+3.5,x+3.5,y0-3.5,soft,1.1)
    txt(L+229,y0+3.7,row['t'],10.8,'a',cc,'c')
txt(L+274,373,'同一份成绩，两个不同的基准',11.2,'b',ink)
para(L+274,399,'120 种排列中，仅左侧 5 种符合新条件。圆点为命中，叉为未中。实测顺序标为橙色。',TW-274,10.5,16.7,lim=437)
para(L+274,460,'每行都有 5 对 HH，最后一对没有后续出手。新期望为 (4 × 3 + 4) / 5 = 3.20 次。只固定 10 投 7 中时，期望为 2.33 次。',TW-274,10.35,16.7,lim=496)
line(L,511,R,511)
head(538,'把三连中转换成一个超几何计数')
para(L,562,'在 m 个命中之间写下 m − 1 个标记。两个进球相邻记 1，中间有未中记 0。标记中有 b 个 1，即 HH 的对数。相邻两个 1 对应一次三连中。若首投或末投命中，对应端的标记就固定。共固定 a 个，其中 f 个为 1。',TW,10.7,17,lim=599)
para(L,607,'若 b 个 1 分成 h 段，就有 t = b − h 个三连中。把 1 分段，再把各段放进 0 隔出的空位中。两步计数相乘得到分子。分母是符合限制的标记序列数。',TW,10.7,17,lim=642)
# 矢量公式 1 在下方合并，中心 y=664。
para(L,709,'代入库里的 m = 7、b = 5、a = 1、f = 1，期望为 4 × 4 / 5 = 3.20。若次数固定，直接取常数。假设各组独立，用离散卷积合并各组分布。推导与特殊情形见 markov.R。',TW,10.3,16.5,soft,lim=745)
txt(L,763,'方法背景',10.1,'b',ink)
link(L+73,763,'Besag & Mondal (2013)   Exact Goodness-of-Fit Tests for Markov Chains',markref,9.95)
cv.showPage()

# 08 条件似然、等尾区间与稳健性
new(8,'效应量与区间估计','固定两连中机会后，仍少约 172 次','事后探索仍以全季三连中总数 T 为统计量。新条件期望为 18,024.51 次，实测 17,853 次。')
tab(146,[137,87,88,110,81],[
['比较基准','条件期望','标准差','中间 95% 范围','探索双侧 p'],
['只固定出手与命中','18,263.68','107.72','18,053 至 18,475','0.000139'],
['再固定转移与首尾','18,024.51','52.46','17,922 至 18,127','0.00108']],26,24,10.15,'lrrrr',(0,),selected=(2,))
para(L,247,'新基准下，实测值低于期望 3.27 个标准差，上尾概率为 0.99948。两行双侧概率都按离各自期望的绝对距离计算。两次检验共用同一批球，不能视作两次独立验证。',TW,10.8,17.1,lim=283)
head(296,'用条件似然估计两连中与下一投的关联')
para(L,320,'令 Y 为命中指示。组 g 有自己的截距与上一投系数。所有组共用参数 θ，刻画上一投命中时，再前一投也命中与下一球之间的关联。θ 为 0 时，模型退回一阶。',TW,10.7,17.1,lim=357)
# 矢量公式 2 中心 y=360。
para(L,389,'固定第 7 页的条件后，两种历史的机会数及相邻转移次数都固定。随排列改变的对数似然只剩 θT。令 p 表示给定相应历史的下一投命中概率，条件优势比 R 及其似然可写为',TW,10.7,17,lim=422)
# 矢量公式 3 中心 y=437。
def gx(v):return L+27+(v-.87)/.17*234
def gy(v):return 593-91*v
txt(L,478,'相对似然',9.65,'b',soft)
for v in [0,.5,1]:
    line(gx(.87),gy(v),gx(1.04),gy(v),grey,.55)
    txt(gx(.87)-6,gy(v)+3,f'{v:g}',9.25,'s',soft,'r')
line(gx(.87),gy(1),gx(.87),gy(0),soft)
dash(gx(1),497,gy(0))
txt(gx(1)+4,517,'无差异',9.5,'b',soft)
path=cv.beginPath()
for ix,r0 in enumerate(odds_curve):
    (path.moveTo if ix==0 else path.lineTo)(gx(float(r0['odds'])),H-gy(float(r0['relative'])))
cv.setStrokeColor(color(blue));cv.setLineWidth(1.85);cv.drawPath(path,stroke=1,fill=0)
dot(gx(float(mka['odds'])),gy(1),3.9,red)
txt(gx(float(mka['odds'])),489,'估计值 0.939',10.3,'b',red,'c')
for v in [.88,.92,.96,1,1.04]:txt(gx(v),608,f'{v:.2f}',9.5,'s',soft,'c')
x1,x2=gx(float(mka['lo'])),gx(float(mka['hi']))
line(x1,623,x2,623,red,1.45)
for x in (x1,x2):line(x,619,x,627,red,1.1)
dot(gx(float(mka['odds'])),623,3.45,red)
txt((x1+x2)/2,643,'95% 置信区间 [0.905, 0.975]',9.8,'b',red,'c')
txt(L+143,664,'两连中相对先失后中的命中优势比 R',9.95,'b',soft,'c')
xx=L+284
txt(xx,478,'如何读这个区间？',11.1,'b',ink)
para(xx,501,'使似然最大的 R 为 0.939。固定模型后，分别反演包含观测值的两端检验，每端取 0.025。所得等尾区间整体低于 1。',TW-284,10.5,16.2,lim=550)
para(xx,571,'命中优势为 p / (1 − p)。优势相对低约 6.1%，不能读成命中率低 6.1 个百分点。',TW-284,10.5,16.2,lim=612)
para(xx,633,'剔除同秒出手的完整球员场次后，估计为 0.938，区间为 [0.903, 0.974]。',TW-284,10.5,16.2,lim=672)
note(688,'哪些场次真正提供了信息？','21,659 个球员场次中，8,145 个仍有变化，涉及 455 人。模型假设各组独立、组内转移概率稳定、额外关联相同，未控制逐投难度。此区间未校正事后选择问题的影响。',84)
cv.showPage()

# 09 历史追踪样本与样本外预测
heat='https://carolynstein.github.io/files/papers/hot_hand.pdf'
cluster='https://doi.org/10.1198/jbes.2010.07136'
metric={k:float(v) for k,v in read('next_metrics')[0].items()}
assert metric['train_shots']==67942 and metric['test_shots']==58825
cal=read('next_calibration')
assert sum(int(r['n']) for r in cal)==58825
new(9,'出手难度模型','两连中后，下一投会更难吗？','改用 2014–15 赛季部分追踪记录。此处比较两连中和两连失，上一节的对照则是先失后中。')
head(160,'先划分时间，后估计模型')
para(L,184,'追踪表含 128,069 投。按球员和比赛分组，用出手编号确定顺序，再用节次和比赛时钟复核。整组排除编号不全的 92 组，再排除时间倒退的 20 组，共删去 1,302 投。同秒时保留编号顺序。',TW,11,18,lim=221)
tab(234,[104,203,90,106],[
['用途','比赛日期','场数','出手数'],
['估计模型','2014.10.28 至 2014.12.31','479','67,942'],
['检验预测','2015.01.01 至 2015.03.04','424','58,825'],
['合计','281 名球员，14,231 个球员场次','903','126,767']],27,25,10.5,'llrr',(0,),selected=(2,))
para(L,364,'每场比赛只进入一个时期。模型使用训练期全部出手，包括不足三投的球员场次。先锁定模型，再预测留出期的每一投。两季相隔十年，不能用这批比赛解释前面那个赛季为什么偏少。',TW,10.85,17.8,lim=401)
head(423,'只给出手条件打分，模型看不到之前进了几球')
para(L,447,'令 q 表示在这些出手条件下的预测命中概率。用分段线性逻辑回归估计命中概率的对数几率。每过一个折点，就允许斜率改变。下式中的 h(x, k) 表示超出折点 k 的部分。',TW,10.9,17.8,lim=483)
rect(L,490,TW,38,pale)
txt(W/2,514,'log [q / (1 − q)] = 截距 + 各项系数与变量乘积之和       h(x, k) = max(x − k, 0)',12,'s',blue,'c',mx=TW-16)
for j,(label,desc) in enumerate([
('距筐与分值','距筐距离及其 4、10、23、27 英尺折点，另加三分球指示变量。'),
('最近防守人','距离最多取 10 英尺，折点为 2、4、6 英尺。再加入距离与三分指示的乘积。'),
('时间与身高','进攻剩余时间、4 秒折点和零秒标记。身高仅比较防守者是否更高。')]):
    y=556+32*j
    txt(L,y,label,10.7,'b',blue)
    txt(L+92,y,desc,10.4,'c',body,mx=TW-92)
    line(L,y+11,R,y+11)
para(L,654,'共 15 个预测变量和 1 个截距。模型不输入投手身份、此前命中结果或本次得分。防守距离只记录最近一人，无法覆盖战术和全部干扰。进攻时钟的零值可能含有填补记录。',TW,10.7,17.4,lim=691)
txt(L,719,'数据与思路',11,'b',ink)
link(L+92,719,'追踪数据  shot_logs_Height.csv  ·  版本 36ddc1d',url,10)
link(L+92,744,'Bocskocsky, Ezekowitz & Stein (2014)   Heat Check',heat,10)
txt(L,768,'该文提供了考察出手难度的思路。本项目的样本、模型与估计结果由所附 R 代码给出。',9.9,'c',soft,mx=TW)
cv.showPage()
# 10 模型评估和球员固定效应
new(10,'模型验证与比较','预测够准吗？谁和谁比？','先用留出期所有出手检查预测。再看同一名球员在两连中和两连失两种情况下的下一投。')
head(161,'把留出期的 58,825 投按预测概率从低到高分成十组')
def cx(v):return L+35+204*(v-.2)/.6
def cy(v):return 373-158*(v-.2)/.6
txt(L,191,'各组实际命中率',9.7,'b',soft)
for tick in [.2,.4,.6,.8]:
    y=cy(tick);x=cx(tick)
    line(cx(.2),y,cx(.8),y,grey,.55)
    txt(cx(.2)-7,y+3,f'{tick:.0%}',9.55,'s',soft,'r')
    txt(x,391,f'{tick:.0%}',9.55,'s',soft,'c')
line(cx(.2),cy(.8),cx(.2),cy(.2),soft)
cv.setDash(3.3,2.5);line(cx(.2),cy(.2),cx(.8),cy(.8),red,1.3);cv.setDash()
for row in cal:
    x=cx(float(row['predicted']));y=cy(float(row['actual']))
    dot(x,y,4.25,'#FFFFFF');dot(x,y,3.6,blue)
txt(cx(.2)+8,237,'虚线上预测与实际相等',9.45,'b',red)
txt(cx(.5),411,'各组平均预测命中率',9.8,'b',soft,'c')
xx=L+273
for j,(lab,val,s) in enumerate([
('平均高估','1.25 个百分点','预测平均 46.00%，实际 44.75%。图中若干点落在虚线下方。'),
('区分能力','AUC  0.638','随机配对一中一失，模型给命中球更高分的比例约为 64%，同分计半。'),
('概率误差','Brier  0.2308','预测概率与结果的均方误差，越低越好。每投都预测训练期均值时为 0.2473。')]):
    y=201+78*j
    txt(xx,y,lab,10.7,'b',soft)
    txt(R,y,val,12.4,'b',blue,'r')
    para(xx,y+21,s,TW-273,10.65,16.5,body,lim=y+55)
    if j<2:line(xx,y+60,R,y+60)
para(L,440,'图 5    每组约 5,882 投。模型能区分部分难易，但预测并不完全准确。下页的“剩余差”还可能包含未观测的难度、战术和模型偏差。',TW,10.05,16,soft,lim=460)
head(493,'先在同一名球员内比较，再把差值加权平均')
para(L,516,'留出期有 45,931 个连续三投窗口。去掉前两投一中一失的 23,096 个窗口，再去掉球员缺少对照状态的 6 个窗口。剩下 279 名球员的 22,829 个窗口，前两投全中 9,431 个，全失 13,398 个。',TW,10.85,17.5,lim=552)
rect(L,562,TW,41,pale)
txt(W/2,587,'结果  =  球员固定效应  +  β × 前两投全中指示  +  误差',12.35,'b',blue,'c',TW-20)
para(L,627,'若某人有 a 次两连中和 b 次两连失，权重为 ab / (a + b)。回归系数 β 是各球员差值的加权平均，两组的球员构成相同。每个窗口都来自同一场比赛，但同一人的不同窗口可以跨场比较。',TW,10.8,17.5,lim=664)
para(L,686,'窗口可能重叠，同一球员或同一场比赛的误差也可能相关。方差按球员与比赛双向聚类，两项相加后减去球员和比赛交叉组的贡献。采用未作小样本修正的标准误，区间按估计值 ± 1.96 倍标准误计算。',TW,10.7,17.3,lim=727)
txt(L,752,'方差估计',10.4,'b',ink)
link(L+73,752,'Cameron, Gelbach & Miller (2011)   Robust Inference With Multiway Clustering',cluster,9.95)
cv.showPage()

# 11 描述关联与阈值敏感性
eff=read('next_effects')
def get_effect(var,key='all'):
    return next(r for r in eff if r['exclusion']==key and r['outcome']==var)
def signed(x):
    return f'{float(x)*100:+.2f}'.replace('-','−')
def interval(r):return '['+signed(r['lo'])+',  '+signed(r['hi'])+']'
assert all(int(r['n'])==22829 for r in eff if r['exclusion']=='all')
new(11,'出手选择与敏感性','两连中后，下一投平均远了 1.72 英尺','比较方向统一为“两连中后减两连失后”。各项均按相同的球员权重计算，命中率之差以百分点表示。')
head(163,'命中率相差 3.07 个百分点，模型预测相差多少？')
para(L,187,'同一批球员在两种情况下的平均出手距离为 14.41 和 12.69 英尺，差值的 95% 区间为 [1.46, 1.98] 英尺。三分球占比高 4.59 个百分点，最近防守人反而远 0.17 英尺。单看防守距离容易漏掉出手位置的变化。',TW,10.8,17.5,lim=227)
txt(L,254,'比较量',9.95,'b',soft)
for x,l in [(L+130,'两连中后'),(L+197,'两连失后')]:txt(x,254,l,9.95,'b',soft,'r')
txt(L+289,254,'差值（百分点）',9.95,'b',soft,'c')
txt(R-1,254,'估计值与 95% 区间',9.95,'b',soft,'r')
line(L,264,R,264,ink,.75)
xp=lambda v:L+222+(v+4.8)*22.0
for i0 in [-4,-2,0,1]:
    x=xp(i0)
    if i0==0:dash(x,269,376)
    else:line(x,269,x,376,grey,.42)
    txt(x,392,str(i0).replace('-','−'),9.4,'s',soft,'c')
for k,(lab,key,c) in enumerate([('实际命中率','actual',ink),('预测命中率','predicted',blue),('实际减预测','residual',red)]):
    row=get_effect(key)
    y=286+k*38
    txt(L,y+3,lab,10.5,'b',c)
    for x,name in [(L+130,'mean_HH'),(L+197,'mean_MM')]:
        txt(x,y+3,signed(row[name]) if k==2 else f'{float(row[name]):.2%}',10.4,'s',c,'r')
    left,mid,right=(xp(100*float(row[t])) for t in ['lo','beta','hi'])
    line(left,y,right,y,c,1.35)
    for x in [left,right]:line(x,y-3.6,x,y+3.6,c,1.15)
    dot(mid,y,3.6,c)
    txt(R-1,y+3,signed(row['beta'])+'    '+interval(row),9.85,'s',c,'r',mx=141)
para(L,416,'图 6    以已拟合模型为条件的近似 95% 置信区间。末行两组均值也用百分点表示。实际差等于预测差加剩余差，这是同权重下的算术关系，不能据此计算因果贡献。',TW,10.1,16,soft,lim=436)
head(470,'如果剔除快速再出手，区间还跨过零吗？')
rows=[['排除条件','保留窗口','剩余差','近似 95% 区间','是否跨零']]
for t,label in [('all','不排除'),('drop_le_3s','同节间隔 ≤ 3 秒'),('drop_le_5s','同节间隔 ≤ 5 秒'),('drop_le_8s','同节间隔 ≤ 8 秒')]:
    row=get_effect('residual',t)
    rows.append([label,fnum(row['n']),signed(row['beta']),interval(row),'是' if float(row['hi'])>=0 else '否'])
tab(485,[128,85,80,132,78],rows,25.5,24.5,10.25,'lrrrc',(0,),selected=(1,))
para(L,639,'间隔指第 2 投到第 3 投的比赛时钟差。以 5 秒为例，排除的 479 个窗口中有 474 个来自两连失后。快速再出手可能含有补篮，现有记录无法逐次确认。只剔除整个窗口，不把前后出手重新拼接。',TW,10.65,17,lim=680)
note(701,'能下什么结论？','两连中后观察到更远的出手，模型也预测更低的命中率。剩余差的方向一致，但区间是否跨零会随筛选规则改变。各阈值使用同一批数据，不能当作多次独立验证，更不能把剩余差解释为手感。',70)
cv.showPage()
new(12,'R 复现','怎样用 R 复现三部分分析？','复现包包含两套数据、脚本、图形和核对用的输出。完整解压后运行，只需 R 自带包，无须联网。')
head(159,'选择单个模型或完整分析')
para(L,183,'在 R 或 RStudio 中，将工作目录设为解压后的 NBA_Triples。若只有这份 PDF，可从支持附件的阅读器中提取内嵌的 NBA_Triples_v5.zip 后解压。',TW,10.92,18.25,lim=206)
rect(L,216,TW,83,ink)
txt(L+12,236,'条件检验',10.2,'b','#ADDCEC')
txt(L+95,236,'source("markov.R", encoding="UTF-8")',10.1,'m','#FFFFFF')
txt(L+12,261,'完整分析',10.2,'b','#ADDCEC')
txt(L+95,261,'source("run_all.R", encoding="UTF-8")',10.1,'m','#FFFFFF')
txt(L+12,286,'下一投',10.2,'b','#ADDCEC')
txt(L+95,286,'source("tracking/next_shot.R", chdir=TRUE, encoding="UTF-8")',9.64,'m','#FFFFFF')
para(L,319,'只看库里原始例子可运行 source("curry.R", encoding="UTF-8")。新结果写至脚本目录，reference 保留核对用的文件。完整分析只需 R 自带包。',TW,10.85,18.25,lim=344)
head(364,'核对案例、主检验与追踪结果')
tab(380,[163,174,166],[
['文件名','核对内容','预期结果'],
['curry_summary.csv','库里实测 3 次，随机期望 2.33 次','至少 3 次占 52/120，约 43.33%'],
['audit.csv / results.csv','主样本窗口数与实测总数','171,434 个窗口，17,853 次'],
['tails.csv / tail_curve.csv','置换上尾和探索性双侧概率','0.99994 和 0.000139'],
['markov_curry.csv','5 种排列的三连中次数','4 行为 3 次，1 行为 4 次'],
['markov_groups.csv','可变场次与下一投机会','8,145 个场次，38,268 次机会'],
['markov_results.csv','条件优势比与 95% 区间','0.939 和 [0.905, 0.975]'],
['next_metrics.csv','留出期 AUC 和 Brier 分数','0.638 和 0.2308'],

['next_effects.csv','同一球员内的平均出手距离差','1.72 英尺'],
['next_figures.pdf','实际差、预测差、剩余差','−3.07、−2.03、−1.04 个百分点']],26,25,9.95,'lll',(0,))
para(L,657,'前六行在主目录的 reference，其余在 tracking/reference。markov_curve.csv 是全季条件分布的绘图区间，markov_likelihood.csv 是相对似然。两图见 markov_figures.pdf。具体口径见 README.txt。',TW,10.55,16,soft,lim=691)
note(704,'复现时要固定哪些设置？','主样本使用种子 20261213 和 20261214。更换种子可能改变模拟值。组合分布与下一投模型不依赖随机分组。日期切分、变量折点、权重和排除阈值见 tracking/next_shot.R。',67)
cv.showPage()

new(13,'报告写作','课程报告的八个部分','前两列依据 Project Guideline。篇幅是建议上限。第三列说明两批数据在本课题中的分工。')
para(L,158,'每组由一位成员提交一份报告，首页顶部写明组号和全体组员姓名。课程允许使用其他真实数据。先交代主检验，再解释加入历史追踪样本的理由。',TW,11,18.5,lim=182)
sect=[
('引言','Introduction','1 至 3 段','从库里 10 投 7 中的比赛提问。连中次数是否超过随机期望？两连中后，下一投的出手条件有何变化？'),
('方法','Methods','2 页','先定上尾方向，列出马尔可夫模型固定的条件。再交代历史样本时间切分、固定效应和聚类区间。'),
('理论性质','Theoretical properties','1 页','保留重叠窗口的期望和方差，给出一阶条件分布与优势比似然，推导细节可放入附录。'),
('结果','Results','2 页','展示置换分布、条件期望和优势比区间。追踪数据集中报告校准结果、剩余差及其敏感性。'),
('讨论','Discussion','1 页','解释模型误差、窗口选择和跨季限制。说明偏少为事后探索，剩余差不能代表心理变化。'),
('参考文献','References','1 页','标明原始档案、追踪数据版本和方法文献。引用或转述他人作品时，在正文标注来源。'),
('R 代码','Appendix A','未指定','收录库里案例、主检验和追踪分析的脚本。保留筛选、图表、检验和诊断步骤，说明运行顺序。'),
('R 输出','Appendix B','未指定','选择能支持各项分析决策的 R 输出。表格或原始截图都要注明样本、分母、分析方法和对应章节。')]
yy=203
rect(L,yy,TW,26,pale);line(L,yy,R,yy,ink,.8)
for x,s in [(L+6,'章节'),(L+122,'建议篇幅'),(L+199,'本课题的写法')]:txt(x,yy+17,s,10.2,'b',soft)
yy+=26
for cn,en,sz,s in sect:
    txt(L+6,yy+18,cn,10.9,'b',ink)
    txt(L+6,yy+34,en,8.65,'s',soft)
    txt(L+122,yy+19,sz,10.2,'b',blue)
    para(L+199,yy+17,s,TW-201,10.12,15.7,body,lim=yy+48)
    yy+=50
    line(L,yy,R,yy)
head(663,'提交前核对')
for n,(key,tag,s) in enumerate([
('wording','措辞','明确区分“没有证据表明更多”和“事后观察到偏少”，避免因果推断。'),
('replication','复现','复核尾部概率、8,145 个可变场次、22,829 个历史窗口及筛选阈值。'),
('submission','提交','补齐报告与幻灯片首页的组号、全体组员姓名，并按课程通知提交。')]):
    y=696+n*31
    cv.acroForm.checkbox(name=key,tooltip=key,x=L,y=H-y-1,size=11,borderWidth=.8,borderColor=color(blue),fillColor=white,textColor=color(blue),checked=False,buttonStyle="check",forceBorder=True)
    txt(L+22,y,tag,10.65,'b',ink)
    txt(L+69,y,s,10.5,'c',body,mx=TW-69)
cv.showPage()

new(14,'课堂汇报','11 张幻灯片，8 分钟汇报','按课程要求由一名组员主讲，另留 2 分钟答疑。由一名成员提交幻灯片，首页列出组号和全体组员。')
tab(149,[42,108,62,291],[
['页','主题','时长','这一页要讲清的内容'],
['01','真实案例','00:25','库里 10 投 7 中，出现这么多次三连中常见吗？'],
['02','统计口径','00:35','可同步播放 18 秒演示。四连中贡献 2 个窗口。'],
['03','随机对照','00:40','120 种排列中有 52 种至少出现 3 次，约占 43.33%。'],
['04','理论基准','00:45','从库里单场期望 2.33 次推到全季 18,263.68 次。'],
['05','主检验','00:55','橙线在左侧，解释上尾模拟 p 值为什么等于 1。'],
['06','分布尾部','00:45','上尾约 0.99994，事后双侧约 0.000139。'],
['07','条件检验','00:50','比较两连中和先失后中。库里只剩 5 种可能排列。'],
['08','优势比','01:05','固定相邻组合后，仍少约 172 次，优势比为 0.939。'],
['09','出手预测','00:45','先训练后预测。用十组校准图检查预测偏差。'],
['10','同人比较','00:50','出手更远。说明剩余差和 5 秒内再出手的影响。'],
['11','结论','00:25','回到库里。全季三连中未见偏多，个人手感仍难判断。']],22.1,24,10.05,'llcl',(0,2),selected=(7,8))
head(443,'课堂答疑准备')
for j,(q,a) in enumerate([
('43.33% 能说明库里有多大概率处于“热手”状态吗？','它指固定 10 投 7 中后，随机重排至少产生 3 次三连中的概率。单凭这场比赛无法判断个人状态。'),
('为什么不用两倍的左尾概率？','次数是整数，两端不一定对称。按同样的绝对偏差找出所有符合的整数，再分别累加两端的概率。'),
('直接汇总的两组命中率接近，为什么条件优势比却小于 1？','汇总比例混合了不同球员和场次。条件模型在每个球员场次内比较，只有三连中次数可变的组提供信息。'),
('去掉快速再出手后，能否断定球员手感变差？','不能。排掉的多为两连失之后的出手，实际比较对象变了。模型误差和未记录的战术也可能影响差值。')]):
    y=466+39.5*j
    txt(L,y,q,10.95,'b',ink,mx=TW)
    para(L,y+18,a,TW,10.35,15.3,soft,lim=y+33.4)
head(629,'数据与方法来源')
refs=[
('常规赛出手','NBA Data Archive，V. Shufinskiy 整理，cdechoch 镜像',archive),
('追踪样本','chineseballer06，NBA-Shot-Analysis，版本 36ddc1d，shot_logs_Height.csv',url),
('真实案例','NBA，Atlanta Hawks at Golden State Warriors，2024 年 11 月 20 日','https://www.nba.com/game/0022400258/box-score'),
('连续命中','Miller & Sanjurjo (2018), Econometrica, 86, 2019–2047','https://doi.org/10.3982/ECTA14943'),
('序列置换','Ritzwoller & Romano (2022), Review of Economic Studies, 89, 976–1007','https://doi.org/10.1093/restud/rdab020'),
('模拟检验','Phipson & Smyth (2010), Statistical Applications in Genetics and Molecular Biology, 9','https://doi.org/10.2202/1544-6115.1585'),
('条件检验','Besag & Mondal (2013), Exact Goodness-of-Fit Tests for Markov Chains',markref),
('出手难度','Bocskocsky, Ezekowitz & Stein (2014), Heat Check',heat),
('双向聚类','Cameron, Gelbach & Miller (2011), Journal of Business & Economic Statistics, 29, 238–249',cluster)]
for j,(col,lab,u) in enumerate(refs):
    y=646+j*15.8;txt(L,y,col,9.9,'b',ink);link(L+92,y,lab,u,9.05)
cv.showPage()
cv.save()

# 将前五页固定的公式、表格和图形叠放在动态内容下方，恢复第二页来源链接。
over = PdfReader(work / 'extra.pdf')
doc = PdfWriter()
doc.clone_document_from_reader(over)
ext.extend([
    (2, 'https://huggingface.co/datasets/cdechoch/nba-data-archive', [46.0, 611.8898, 107.8, 627.7898]),
    (2, 'https://huggingface.co/datasets/cdechoch/nba-data-archive/resolve/main/per_season/shotdetail/2024.parquet', [148.0, 611.8898, 231.9656, 627.7898]),
    (2, 'https://github.com/shufinskiy/nba_data', [284.0, 611.8898, 345.8, 627.7898]),
    (2, 'https://www.nba.com/game/0022400258/box-score', [397.0, 611.8898, 510.3, 627.7898])
])
for idx, pg in enumerate(base.pages):
    doc.pages[idx].merge_page(pg, over=False)
    doc.pages[idx].compress_content_streams()
# 将 TeX 原生公式合并为矢量图层。
mathdoc=PdfReader(work / 'cond_math.pdf')
assert len(mathdoc.pages)==3
for mpg,dest,cy0 in zip(mathdoc.pages,[6,7,7],[664,360,437]):
    ww=float(mpg.mediabox.width)
    hh=float(mpg.mediabox.height)
    assert ww<495
    doc.pages[dest].merge_transformed_page(mpg, Transformation().translate((W-ww)/2,H-cy0-hh/2))
for j,k,box in nav:
    doc.add_annotation(page_number=j-1,annotation=Link(rect=box,target_page_index=k-1,fit=Fit.fit()))
for j,url0,box in ext:
    doc.add_annotation(page_number=j-1,annotation=Link(rect=box,url=url0))
for j,title in enumerate(['研究概览','样本与顺序','随机对照','理论推导','主检验结果','分布尾部与 p 值','马尔可夫条件检验','优势比与置信区间','下一投的难度模型','样本外预测与同人比较','差值分解与敏感性','R 复现','报告八个部分','8 分钟汇报与文献']):
    doc.add_outline_item(f'{j+1:02d}  {title}',j)
doc.add_metadata({'/Title':'NBA 球员的三连中比随机情况下更多吗？第 5 版','/Author':'数理统计课程项目','/Subject':'从斯蒂芬·库里的 10 投 7 中到条件置换、马尔可夫检验与出手选择'})
doc.add_attachment('NBA_Triples_v5.zip',(ROOT / 'docs/NBA_Triples_v5.zip').read_bytes())
doc.page_mode='/UseOutlines'
assert len(doc.pages) == 14
doc.write(str(BUILD / 'research-plan.pdf'))
tmp.cleanup()
print(BUILD / 'research-plan.pdf')
print('done',len(doc.pages),'pages',len(nav),len(ext))
