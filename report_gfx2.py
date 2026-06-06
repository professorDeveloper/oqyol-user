# -*- coding: utf-8 -*-
"""Qo'shimcha diagrammalar Unit 4 hisoboti uchun: app ekran maketlari, BLoC oqimi,
buyurtma so'rovi oqimi, Clean Architecture doiralari, state-management qiyosi.
Chiqish -> report_assets/."""
import os, math
from PIL import Image, ImageDraw, ImageFont

OUT = r"C:\Users\azamo\AndroidStudioProjects\oqyol_user\report_assets"
FONTS = r"C:\Windows\Fonts"
os.makedirs(OUT, exist_ok=True)

def f(name, size): return ImageFont.truetype(os.path.join(FONTS, name), size)
UI  = lambda s: f("segoeui.ttf", s)
UIB = lambda s: f("segoeuib.ttf", s)
MONO= lambda s: f("CascadiaCode.ttf", s)

NAVY=(31,52,90); BLUE=(46,108,196); LBLUE=(225,236,250); GREEN=(33,140,90)
LGREEN=(224,243,233); ORANGE=(214,122,32); LOR=(253,240,224); GREY=(95,103,116)
LGREY=(237,239,243); WHITE=(255,255,255); PURPLE=(120,72,160); LPURP=(238,230,246)
RED=(190,60,60); TEAL=(20,140,150); BRAND=(15,110,95); LBRAND=(224,242,238)

def canvas(W,H,bg=(250,251,253)):
    s=2; im=Image.new("RGB",(W*s,H*s),bg); return im, ImageDraw.Draw(im), s

def arrow(d,s,x1,y1,x2,y2,col=GREY,w=3,head=11,label=None,lf=15,lcol=None):
    d.line([x1*s,y1*s,x2*s,y2*s],fill=col,width=w*s)
    ang=math.atan2(y2-y1,x2-x1)
    for a in (0.45,-0.45):
        d.line([x2*s,y2*s,(x2-head*math.cos(ang-a))*s,(y2-head*math.sin(ang-a))*s],fill=col,width=w*s)
    if label:
        d.text(((x1+x2)//2*s,(y1+y2)//2*s-11*s),label,font=UI(lf),fill=lcol or col,anchor="mm")

def box(d,s,x1,y1,x2,y2,title,sub=None,fill=WHITE,outline=BLUE,tcol=NAVY,r=12,tf=22,sf=15):
    d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=r*s,fill=fill,outline=outline,width=2*s)
    cx=(x1+x2)//2*s
    if sub:
        d.text((cx,(y1+y2)//2*s-9*s),title,font=UIB(tf),fill=tcol,anchor="mm")
        d.text((cx,(y1+y2)//2*s+12*s),sub,font=UI(sf),fill=GREY,anchor="mm")
    else:
        d.text((cx,(y1+y2)//2*s),title,font=UIB(tf),fill=tcol,anchor="mm")

# ============================================================
# 1) APP EKRAN MAKETLARI (6 ta telefon)
# ============================================================
def phone(d,s,x,y,w,h,title,draw_body):
    """Telefon ramkasi + status bar + app bar; draw_body(inner rect) kontentni chizadi."""
    r=26
    d.rounded_rectangle([x*s,y*s,(x+w)*s,(y+h)*s],radius=r*s,fill=(20,22,28),outline=(20,22,28))
    pad=6
    ix1,iy1,ix2,iy2=x+pad,y+pad,x+w-pad,y+h-pad
    d.rounded_rectangle([ix1*s,iy1*s,ix2*s,iy2*s],radius=(r-6)*s,fill=WHITE)
    # notch
    d.rounded_rectangle([(x+w//2-22)*s,(y+3)*s,(x+w//2+22)*s,(y+10)*s],radius=4*s,fill=(20,22,28))
    # app bar
    abh=34
    d.rectangle([ix1*s,iy1*s,ix2*s,(iy1+abh)*s],fill=BRAND)
    d.rounded_rectangle([ix1*s,iy1*s,(ix1+18)*s,(iy1+18)*s],radius=8*s,fill=BRAND)
    d.text(((ix1+ix2)//2*s,(iy1+abh//2)*s),title,font=UIB(15),fill=WHITE,anchor="mm")
    draw_body(d,s,ix1,iy1+abh,ix2,iy2)

def chip(d,s,x1,y1,x2,y2,t,fill=LBRAND,oc=BRAND,tc=BRAND,fs=12):
    d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=8*s,fill=fill,outline=oc,width=1*s)
    d.text(((x1+x2)//2*s,(y1+y2)//2*s),t,font=UI(fs),fill=tc,anchor="mm")

def diagram_screens():
    W,H=1240,900; im,d,s=canvas(W,H)
    d.text((W//2*s,30*s),"Oqyol ilovasining asosiy ekranlari va navigatsiya oqimi",font=UIB(26),fill=NAVY,anchor="mm")
    pw,ph=270,360
    xs=[60, 485, 910]; ys=[70, 490]

    def body_phone(d,s,x1,y1,x2,y2):
        cx=(x1+x2)//2
        d.text((cx*s,(y1+50)*s),"Oqyol",font=UIB(26),fill=BRAND,anchor="mm")
        d.text((cx*s,(y1+78)*s),"Xush kelibsiz",font=UI(13),fill=GREY,anchor="mm")
        d.rounded_rectangle([(x1+22)*s,(y1+115)*s,(x2-22)*s,(y1+150)*s],radius=8*s,fill=LGREY,outline=GREY,width=1*s)
        d.text(((x1+30)*s,(y1+132)*s),"+998  90 123 45 67",font=MONO(14),fill=NAVY,anchor="lm")
        d.rounded_rectangle([(x1+22)*s,(y1+165)*s,(x2-22)*s,(y1+200)*s],radius=8*s,fill=BRAND)
        d.text((cx*s,(y1+182)*s),"Kodni olish",font=UIB(14),fill=WHITE,anchor="mm")
    def body_otp(d,s,x1,y1,x2,y2):
        cx=(x1+x2)//2
        d.text((cx*s,(y1+40)*s),"Tasdiqlash kodi",font=UIB(15),fill=NAVY,anchor="mm")
        d.text((cx*s,(y1+62)*s),"+998 90 *** 45 67",font=UI(12),fill=GREY,anchor="mm")
        bx=x1+26
        for i in range(5):
            d.rounded_rectangle([bx*s,(y1+90)*s,(bx+34)*s,(y1+128)*s],radius=6*s,fill=WHITE,outline=BRAND,width=2*s)
            d.text(((bx+17)*s,(y1+109)*s),str((i*2+3)%10),font=UIB(18),fill=NAVY,anchor="mm"); bx+=42
        d.text((cx*s,(y1+150)*s),"00:24 ichida qayta yuborish",font=UI(11),fill=GREY,anchor="mm")
    def body_home(d,s,x1,y1,x2,y2):
        d.rounded_rectangle([(x1+14)*s,(y1+14)*s,(x2-14)*s,(y1+52)*s],radius=10*s,fill=LGREY,outline=GREY,width=1*s)
        d.text(((x1+26)*s,(y1+33)*s),"Qayerga borasiz?",font=UI(13),fill=GREY,anchor="lm")
        for i,(t,sub) in enumerate([("Toshkent → Andijon","6 soat · 120 000 so'm"),
                                    ("Toshkent → Samarqand","4 soat · 90 000 so'm"),
                                    ("Saqlangan: Uy","Chilonzor 9-kvartal")]):
            yy=y1+66+i*64
            d.rounded_rectangle([(x1+14)*s,yy*s,(x2-14)*s,(yy+54)*s],radius=10*s,fill=WHITE,outline=(220,224,230),width=1*s)
            d.ellipse([(x1+26)*s,(yy+16)*s,(x1+46)*s,(yy+36)*s],fill=LBRAND,outline=BRAND,width=1*s)
            d.text(((x1+58)*s,(yy+18)*s),t,font=UIB(12),fill=NAVY,anchor="lm")
            d.text(((x1+58)*s,(yy+38)*s),sub,font=UI(11),fill=GREY,anchor="lm")
    def body_map(d,s,x1,y1,x2,y2):
        d.rectangle([x1*s,y1*s,x2*s,y2*s],fill=(228,236,228))
        for gx in range(x1+10,x2,28): d.line([gx*s,y1*s,gx*s,y2*s],fill=(214,224,214),width=1*s)
        for gy in range(y1+10,y2,28): d.line([x1*s,gy*s,x2*s,gy*s],fill=(214,224,214),width=1*s)
        d.line([(x1+40)*s,(y2-40)*s,(x2-50)*s,(y1+50)*s],fill=BRAND,width=3*s)
        cx=(x1+x2)//2
        d.ellipse([(x1+34)*s,(y2-50)*s,(x1+50)*s,(y2-34)*s],fill=GREEN,outline=WHITE,width=2*s)
        d.polygon([((x2-50)*s,(y1+38)*s),((x2-60)*s,(y1+58)*s),((x2-40)*s,(y1+58)*s)],fill=RED)
        d.rounded_rectangle([(x1+18)*s,(y2-34)*s,(x2-18)*s,(y2-8)*s],radius=8*s,fill=BRAND)
        d.text((cx*s,(y2-21)*s),"Manzilni tasdiqlash",font=UIB(13),fill=WHITE,anchor="mm")
        chip(d,s,x1+18,y1+12,x1+120,y1+34,"Andijon vil.",fill=WHITE,oc=BRAND)
    def body_routes(d,s,x1,y1,x2,y2):
        d.text(((x1+16)*s,(y1+22)*s),"Topilgan yo'nalishlar",font=UIB(13),fill=NAVY,anchor="lm")
        for i,(t,p,m) in enumerate([("Toshkent → Andijon","120 000","★ 4.9"),
                                    ("Toshkent → Andijon","110 000","★ 4.7"),
                                    ("Toshkent → Andijon","135 000","★ 5.0")]):
            yy=y1+40+i*70
            d.rounded_rectangle([(x1+14)*s,yy*s,(x2-14)*s,(yy+60)*s],radius=10*s,fill=WHITE,outline=(220,224,230),width=1*s)
            d.text(((x1+26)*s,(yy+18)*s),t,font=UIB(12),fill=NAVY,anchor="lm")
            d.text(((x1+26)*s,(yy+40)*s),m+"  ·  Damas",font=UI(11),fill=GREY,anchor="lm")
            chip(d,s,x2-104,yy+18,x2-26,yy+44,p+" so'm",fill=LBRAND,oc=BRAND,fs=11)
    def body_active(d,s,x1,y1,x2,y2):
        cx=(x1+x2)//2
        d.rectangle([x1*s,y1*s,x2*s,(y1+120)*s],fill=(228,236,228))
        d.line([(x1+30)*s,(y1+100)*s,(x2-40)*s,(y1+30)*s],fill=BRAND,width=3*s)
        steps=["Qidirilmoqda","Haydovchi yo'lda","Yetib keldi","Yakunlandi"]
        for i,t in enumerate(steps):
            yy=y1+138+i*42
            cc=GREEN if i==0 else (220,224,230)
            d.ellipse([(x1+24)*s,yy*s,(x1+40)*s,(yy+16)*s],fill=cc,outline=cc)
            if i<3: d.line([(x1+32)*s,(yy+16)*s,(x1+32)*s,(yy+42)*s],fill=(220,224,230),width=2*s)
            d.text(((x1+52)*s,(yy+8)*s),t,font=UIB(12) if i==0 else UI(12),fill=NAVY if i==0 else GREY,anchor="lm")

    titles=["1 — Telefon / Kirish","2 — OTP tasdiqlash","3 — Bosh ekran (yo'nalishlar)",
            "4 — Xaritadan tanlash","5 — Yo'nalish natijalari","6 — Faol buyurtma kuzatuvi"]
    bodies=[body_phone,body_otp,body_home,body_map,body_routes,body_active]
    coords=[(xs[0],ys[0]),(xs[1],ys[0]),(xs[2],ys[0]),(xs[0],ys[1]),(xs[1],ys[1]),(xs[2],ys[1])]
    for (x,y),t,b in zip(coords,titles,bodies):
        phone(d,s,x,y,pw,ph,t,b)
    # flow arrows between phones (top row L->R, then down, bottom L->R)
    midy=ys[0]+ph//2
    arrow(d,s,xs[0]+pw,midy,xs[1],midy,col=BRAND,w=3)
    arrow(d,s,xs[1]+pw,midy,xs[2],midy,col=BRAND,w=3)
    arrow(d,s,xs[2]+pw//2,ys[0]+ph+30,xs[0]+pw//2,ys[1]-8,col=BRAND,w=2)
    midy2=ys[1]+ph//2
    arrow(d,s,xs[0]+pw,midy2,xs[1],midy2,col=BRAND,w=3)
    arrow(d,s,xs[1]+pw,midy2,xs[2],midy2,col=BRAND,w=3)
    im.save(os.path.join(OUT,"diag_screens.png")); print("diag_screens", im.size)

# ============================================================
# 2) BLoC oqimi
# ============================================================
def diagram_bloc():
    W,H=1180,470; im,d,s=canvas(W,H)
    d.text((W//2*s,34*s),"BLoC namunasidagi bir tomonlama ma'lumot oqimi (event → state)",font=UIB(25),fill=NAVY,anchor="mm")
    box(d,s,70,150,330,290,"UI (Widget)","BlocBuilder · onPressed",fill=LBLUE,outline=BLUE,tf=22)
    box(d,s,430,150,690,290,"Bloc / Cubit","on<Event> handler",fill=LPURP,outline=PURPLE,tf=22)
    box(d,s,790,150,1100,290,"UseCase + Repository","Result<Success|Failure>",fill=LGREEN,outline=GREEN,tf=20,sf=14)
    arrow(d,s,330,205,430,205,col=BLUE,label="Event qo'shadi",lcol=BLUE)
    arrow(d,s,690,205,790,205,col=PURPLE,label="chaqiradi",lcol=PURPLE)
    arrow(d,s,790,255,690,255,col=GREEN,label="ma'lumot/xato",lcol=GREEN)
    arrow(d,s,430,255,330,255,col=PURPLE,label="State emit qiladi",lcol=PURPLE)
    d.text((W//2*s,360*s),"Bir manbali haqiqat (single source of truth): holat faqat Bloc ichida o'zgaradi,",font=UI(17),fill=GREY,anchor="mm")
    d.text((W//2*s,388*s),"UI esa faqat yangi state'ga qarab qayta quriladi — Task 2 dagi event-driven tahlil bilan mos.",font=UI(17),fill=GREY,anchor="mm")
    im.save(os.path.join(OUT,"diag_bloc.png")); print("diag_bloc", im.size)

# ============================================================
# 3) Buyurtma so'rovi oqimi (client -> API -> DB)
# ============================================================
def diagram_request():
    W,H=1200,430; im,d,s=canvas(W,H)
    d.text((W//2*s,32*s),"Buyurtma yaratish so'rovining harakati (mijoz → backend → ma'lumotlar bazasi)",font=UIB(23),fill=NAVY,anchor="mm")
    ys=150; yh=120; bw=176
    items=[("Flutter UI","CreateOrderPage",LBLUE,BLUE),
           ("Cubit /\nUseCase","biznes mantiq",LPURP,PURPLE),
           ("Dio klient","interceptor + token",LGREEN,GREEN),
           ("HTTPS","oqyol.sozla.app",LOR,ORANGE),
           ("REST API","Node backend",LBLUE,BLUE),
           ("Ma'lumotlar\nbazasi","buyurtma saqlanadi",LBRAND,BRAND)]
    x=40; gap=(W-80-bw*len(items))//(len(items)-1)
    cxs=[]
    for i,(t,sub,fill,oc) in enumerate(items):
        d.rounded_rectangle([x*s,ys*s,(x+bw)*s,(ys+yh)*s],radius=12*s,fill=fill,outline=oc,width=2*s)
        cx=x+bw//2; cxs.append(cx)
        lines=t.split('\n')
        for j,ln in enumerate(lines):
            d.text((cx*s,(ys+40+ (j-(len(lines)-1)/2)*24)*s),ln,font=UIB(19),fill=NAVY,anchor="mm")
        d.text((cx*s,(ys+yh-22)*s),sub,font=UI(13),fill=GREY,anchor="mm")
        x+=bw+gap
    for i in range(len(cxs)-1):
        arrow(d,s,cxs[i]+bw//2,ys+yh//2,cxs[i+1]-bw//2,ys+yh//2,col=GREY)
    arrow(d,s,cxs[-1],ys+yh,cxs[0],ys+yh+60,col=(170,120,60),w=2)
    d.text((W//2*s,(ys+yh+72)*s),"javob (JSON) qaytadi → Result<Success> → UI yangi holatni ko'rsatadi",font=UI(16),fill=(150,110,60),anchor="mm")
    im.save(os.path.join(OUT,"diag_request.png")); print("diag_request", im.size)

# ============================================================
# 4) Clean Architecture doiralari
# ============================================================
def diagram_circles():
    W,H=820,720; im,d,s=canvas(W,H)
    d.text((W//2*s,34*s),"Clean Architecture — bog'liqlik halqalari (tashqaridan ichkariga)",font=UIB(22),fill=NAVY,anchor="mm")
    cx,cy=410,400
    rings=[(330,LOR,ORANGE,"DATA / Frameworks","Dio · Hive · API · Flutter"),
           (240,LBLUE,BLUE,"PRESENTATION","Pages · Widgets · BLoC"),
           (155,LGREEN,GREEN,"DOMAIN — UseCases","ilova mantig'i"),
           (80,LBRAND,BRAND,"ENTITIES","biznes qoidalar")]
    for r,fill,oc,_,_ in rings:
        d.ellipse([(cx-r)*s,(cy-r)*s,(cx+r)*s,(cy+r)*s],fill=fill,outline=oc,width=2*s)
    for r,fill,oc,t,sub in rings:
        yy=cy-r+ (26 if r>90 else -8)
        d.text((cx*s,yy*s),t,font=UIB(18),fill=oc,anchor="mm")
        if r>90:
            d.text((cx*s,(yy+22)*s),sub,font=UI(13),fill=GREY,anchor="mm")
        else:
            d.text((cx*s,cy*s),sub,font=UI(12),fill=GREY,anchor="mm")
    arrow(d,s,720,400,560,400,col=GREY,w=2)
    d.text((690*s,378*s),"bog'liqlik",font=UI(14),fill=GREY,anchor="mm")
    d.text((W//2*s,705*s),"Bog'liqlik faqat ichkariga yo'naladi — ichki halqa tashqarini bilmaydi (Martin, 2017).",font=UI(16),fill=GREY,anchor="mm")
    im.save(os.path.join(OUT,"diag_circles.png")); print("diag_circles", im.size)

# ============================================================
# 5) State-management qiyosi
# ============================================================
def diagram_state():
    W,H=1100,420; im,d,s=canvas(W,H)
    d.text((W//2*s,32*s),"Holat boshqaruvi: setState va BLoC yondashuvlari",font=UIB(24),fill=NAVY,anchor="mm")
    # left setState
    d.rounded_rectangle([50*s,80*s,520*s,380*s],radius=14*s,fill=(252,244,244),outline=RED,width=2*s)
    d.text((285*s,112*s),"setState (lokal)",font=UIB(21),fill=RED,anchor="mm")
    for i,t in enumerate(["holat widget ichida saqlanadi","ekranlararo ulashish qiyin",
                          "asinxron oqim tarqoq bo'ladi","kichik, mustaqil UI uchun mos"]):
        d.text((80*s,(150+i*46)*s),"•  "+t,font=UI(17),fill=NAVY,anchor="lm")
    # right BLoC
    d.rounded_rectangle([580*s,80*s,1050*s,380*s],radius=14*s,fill=LGREEN,outline=GREEN,width=2*s)
    d.text((815*s,112*s),"BLoC / Cubit (tanlandi)",font=UIB(21),fill=GREEN,anchor="mm")
    for i,t in enumerate(["bir manbali haqiqat (SSOT)","ekranlararo umumiy holat (auth, buyurtma)",
                          "event → state aniq oqim","test va event-driven tahlilga mos"]):
        d.text((610*s,(150+i*46)*s),"•  "+t,font=UI(17),fill=NAVY,anchor="lm")
    im.save(os.path.join(OUT,"diag_state.png")); print("diag_state", im.size)

if __name__ == "__main__":
    diagram_screens(); diagram_bloc(); diagram_request()
    diagram_circles(); diagram_state()
    print("ALL EXTRA DIAGRAMS DONE")
