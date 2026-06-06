# -*- coding: utf-8 -*-
"""Generates carbon-style code images, terminal output images and diagrams
for the Unit 4 Programming report. Output -> report_assets/."""
import os, re, math
from PIL import Image, ImageDraw, ImageFont

OUT = r"C:\Users\azamo\AndroidStudioProjects\oqyol_user\report_assets"
FONTS = r"C:\Windows\Fonts"
os.makedirs(OUT, exist_ok=True)

def f(name, size): return ImageFont.truetype(os.path.join(FONTS, name), size)
MONO  = lambda s: f("CascadiaCode.ttf", s)
MONOB = lambda s: f("CascadiaCode.ttf", s)
UI    = lambda s: f("segoeui.ttf", s)
UIB   = lambda s: f("segoeuib.ttf", s)

# ---------- Dracula palette for code ----------
BG=(40,42,54); FG=(248,248,242); COMMENT=(120,134,170); STRING=(241,250,140)
KEYWORD=(255,121,198); TYPE=(139,233,253); NUMBER=(189,147,249); FUNC=(80,250,123)
TITLEBG=(33,34,44)

DART_KW = {'class','extends','implements','with','final','const','var','void','return',
 'if','else','for','while','switch','case','default','break','continue','this','super',
 'static','async','await','Future','new','true','false','null','required','factory',
 'get','set','enum','import','part','of','try','catch','on','throw','in','is','as'}
SHELL_KW = {'cd','flutter','test','analyze','run','pub','get','docker','git','dart','npm'}

tok_re = re.compile(r"(//.*$|#.*$|'(?:[^'\\]|\\.)*'|\"(?:[^\"\\]|\\.)*\"|\b\d+\.?\d*\b|[A-Za-z_]\w*|\s+|.)")

def color_for(t, shell=False):
    if t.startswith('//') or t.startswith('#'): return COMMENT
    if (t.startswith("'") or t.startswith('"')): return STRING
    if re.match(r'^\d', t): return NUMBER
    if re.match(r'^[A-Za-z_]\w*$', t):
        if t in (SHELL_KW if shell else DART_KW): return KEYWORD
        if not shell and t[0].isupper(): return TYPE
        return FG
    return FG

def carbon(code, filename, title='', shell=False, fs=21):
    code = code.rstrip('\n')
    lines = code.split('\n')
    font = MONO(fs)
    pad = 30; lh = int(fs*1.55); titleh = 52
    cw = font.getbbox('M')[2]  # mono char width
    maxlen = max((len(l) for l in lines), default=20)
    gutter = 56
    W = pad*2 + gutter + cw*maxlen + 30
    W = max(W, 560)
    H = titleh + pad*2 + lh*len(lines)
    scale = 2
    im = Image.new("RGB", (W*scale, H*scale), (22,23,30))
    d = ImageDraw.Draw(im)
    def S(v): return v*scale
    # window
    d.rounded_rectangle([S(8),S(8),S(W-8),S(H-8)], radius=S(14), fill=BG)
    # title bar
    d.rounded_rectangle([S(8),S(8),S(W-8),S(8+titleh)], radius=S(14), fill=TITLEBG)
    d.rectangle([S(8),S(8+titleh-14),S(W-8),S(8+titleh)], fill=TITLEBG)
    for i,c in enumerate([(255,95,86),(255,189,46),(39,201,63)]):
        d.ellipse([S(28+i*26),S(26),S(28+i*26+15),S(26+15)], fill=c)
    if title:
        d.text((S(W//2),S(8+titleh//2)), title, font=MONO(int(fs*0.8)), fill=(150,155,170), anchor="mm")
    # code
    y = S(titleh+pad)
    for n,line in enumerate(lines):
        d.text((S(pad+10), y), str(n+1), font=MONO(int(fs*0.8)), fill=(98,104,125), anchor="la")
        x = S(pad+gutter)
        for t in tok_re.findall(line):
            if t.strip()=='' :
                x += d.textlength(t, font=font)
                continue
            d.text((x,y), t, font=font, fill=color_for(t,shell))
            x += d.textlength(t, font=font)
        y += S(lh)
    path = os.path.join(OUT, filename)
    im.save(path)
    print("code:", filename, im.size)

def terminal(text, filename, title='Windows PowerShell', fs=20, highlight_last=True):
    lines = text.rstrip('\n').split('\n')
    font = MONO(fs)
    pad=26; lh=int(fs*1.5); titleh=46
    cw = font.getbbox('M')[2]
    maxlen=max((len(l) for l in lines),default=40)
    W=max(pad*2+cw*maxlen+20, 620); H=titleh+pad*2+lh*len(lines)
    scale=2
    im=Image.new("RGB",(W*scale,H*scale),(12,12,16)); d=ImageDraw.Draw(im)
    def S(v): return v*scale
    d.rounded_rectangle([S(6),S(6),S(W-6),S(H-6)],radius=S(12),fill=(23,23,30))
    d.rounded_rectangle([S(6),S(6),S(W-6),S(6+titleh)],radius=S(12),fill=(45,45,58))
    d.rectangle([S(6),S(6+titleh-12),S(W-6),S(6+titleh)],fill=(45,45,58))
    for i,c in enumerate([(255,95,86),(255,189,46),(39,201,63)]):
        d.ellipse([S(24+i*24),S(20),S(24+i*24+14),S(20+14)],fill=c)
    d.text((S(W//2),S(6+titleh//2)),title,font=UI(int(fs*0.8)),fill=(180,185,195),anchor="mm")
    y=S(titleh+pad)
    for i,line in enumerate(lines):
        col=(210,214,220)
        if 'All tests passed' in line or 'No issues found' in line: col=(80,250,123)
        elif line.strip().startswith('+') or re.match(r'^\d\d:\d\d \+', line): col=(120,200,140)
        elif line.strip().startswith('$') or line.strip().startswith('PS '): col=(139,233,253)
        elif 'Flutter' in line and i==0: col=(139,233,253)
        d.text((S(pad),y),line,font=font,fill=col)
        y+=S(lh)
    im.save(os.path.join(OUT,filename)); print("term:",filename,im.size)

# =====================================================================
# DIAGRAMS
# =====================================================================
NAVY=(31,52,90); BLUE=(46,108,196); LBLUE=(225,236,250); GREEN=(33,140,90)
LGREEN=(224,243,233); ORANGE=(214,122,32); LOR=(253,240,224); GREY=(95,103,116)
LGREY=(237,239,243); WHITE=(255,255,255); PURPLE=(120,72,160); LPURP=(238,230,246)
RED=(190,60,60)

def canvas(W,H,bg=(250,251,253)):
    s=2; im=Image.new("RGB",(W*s,H*s),bg); return im, ImageDraw.Draw(im), s
def box(d,s,x1,y1,x2,y2,title,sub=None,fill=WHITE,outline=BLUE,tcol=NAVY,r=12,tf=22,sf=16,dash=False):
    if dash:
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=r*s,fill=fill)
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=r*s,outline=outline,width=2*s)
    else:
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=r*s,fill=fill,outline=outline,width=2*s)
    cx=(x1+x2)//2*s
    if sub:
        d.text((cx,(y1+y2)//2*s-9*s),title,font=UIB(tf),fill=tcol,anchor="mm")
        d.text((cx,(y1+y2)//2*s+12*s),sub,font=UI(sf),fill=GREY,anchor="mm")
    else:
        d.text((cx,(y1+y2)//2*s),title,font=UIB(tf),fill=tcol,anchor="mm")
def arrow(d,s,x1,y1,x2,y2,col=GREY,w=3,head=11,label=None):
    d.line([x1*s,y1*s,x2*s,y2*s],fill=col,width=w*s)
    ang=math.atan2(y2-y1,x2-x1)
    for a in (0.45,-0.45):
        d.line([x2*s,y2*s,(x2-head*math.cos(ang-a))*s,(y2-head*math.sin(ang-a))*s],fill=col,width=w*s)
    if label:
        d.text(((x1+x2)//2*s,(y1+y2)//2*s-10*s),label,font=UI(15),fill=col,anchor="mm")

def diagram_clean():
    W,H=1180,760; im,d,s=canvas(W,H)
    d.text((W//2*s,34*s),"1.4-rasm. Oqyol — Clean Architecture qatlamlari",font=UIB(26),fill=NAVY,anchor="mm")
    # presentation
    box(d,s,90,90,1090,230,"PRESENTATION (Taqdimot) qatlami","Pages · Widgets · BLoC / Cubit (holat boshqaruvi)",fill=LBLUE,outline=BLUE,tf=24)
    box(d,s,120,300,1060,470,"DOMAIN (Mantiq) qatlami","Entities · Repository interfeyslari · UseCases  —  sof Dart, Flutter/Dio yo'q",fill=LGREEN,outline=GREEN,tf=24)
    box(d,s,90,540,1090,690,"DATA (Ma'lumot) qatlami","Repository impl · Remote DataSource (Dio) · Models (fromJson) · Hive (lokal)",fill=LOR,outline=ORANGE,tf=24)
    arrow(d,s,590,230,590,300,col=BLUE,label="UseCase chaqiradi")
    arrow(d,s,590,540,590,470,col=ORANGE,label="interfeysni amalga oshiradi")
    d.text((W//2*s,720*s),"Bog'liqlik qoidasi: barcha o'qlar DOMAIN tomon yo'naladi — biznes mantiq mustaqil",font=UI(17),fill=GREY,anchor="mm")
    im.save(os.path.join(OUT,"diag_clean.png")); print("diag_clean")

def diagram_sdlc():
    W,H=1240,420; im,d,s=canvas(W,H)
    d.text((W//2*s,34*s),"1.3-rasm. Dasturiy ta'minot hayot sikli (SDLC) — Oqyol",font=UIB(25),fill=NAVY,anchor="mm")
    steps=[("Talablar","docs + API"),("Algoritm &\nDizayn","pseudokod"),("Kodlash","Dart / IDE"),
           ("Build /\nKompilyatsiya","flutter build"),("Test","flutter test"),("Debug","DevTools"),("Ishga tushirish","APK · server")]
    n=len(steps); bw=145; gap=(W-60-bw*n)//(n-1); x=30; y1=150; y2=270
    cols=[LBLUE,LPURP,LGREEN,LOR,LBLUE,LGREEN,LOR]
    outs=[BLUE,PURPLE,GREEN,ORANGE,BLUE,GREEN,ORANGE]
    cx_prev=None
    for i,(t,sub) in enumerate(steps):
        d.rounded_rectangle([x*s,y1*s,(x+bw)*s,y2*s],radius=12*s,fill=cols[i],outline=outs[i],width=2*s)
        cx=(x+bw//2)
        for j,ln in enumerate(t.split('\n')):
            d.text((cx*s,(y1+45+j*26)*s),ln,font=UIB(20),fill=NAVY,anchor="mm")
        d.text((cx*s,(y2-26)*s),sub,font=UI(15),fill=GREY,anchor="mm")
        if cx_prev is not None:
            arrow(d,s,x-gap+2,(y1+y2)//2,x-2,(y1+y2)//2,col=GREY)
        cx_prev=cx; x+=bw+gap
    # feedback arrow
    arrow(d,s,W-90,300,90,300,col=(170,120,60),w=2)
    d.text((W//2*s,320*s),"iteratsiya / qayta ishlash (feedback)",font=UI(16),fill=(170,120,60),anchor="mm")
    im.save(os.path.join(OUT,"diag_sdlc.png")); print("diag_sdlc")

def diagram_paradigms():
    W,H=1080,560; im,d,s=canvas(W,H)
    d.text((W//2*s,34*s),"2.1-rasm. Uch paradigmaning Oqyol'dagi munosabati",font=UIB(25),fill=NAVY,anchor="mm")
    box(d,s,360,90,720,210,"EVENT-DRIVEN","onPressed / BLoC event  —  'nima yuz berdi'",fill=LBLUE,outline=BLUE,tf=23)
    box(d,s,90,330,470,460,"OOP (obyektga yo'naltirilgan)","Entity · Cubit · inheritance · encapsulation",fill=LGREEN,outline=GREEN,tf=21,sf=15)
    box(d,s,610,330,990,460,"PROCEDURAL","_core() · formatlash sikli — sof funksiyalar",fill=LOR,outline=ORANGE,tf=22,sf=15)
    arrow(d,s,470,210,300,330,col=BLUE)
    arrow(d,s,610,210,780,330,col=BLUE)
    arrow(d,s,470,395,610,395,col=GREY,label="metod ichida chaqiradi")
    d.text((W//2*s,510*s),"Event handler (event-driven) → Cubit metodi (OOP) → normalizatsiya funksiyasi (procedural)",font=UI(16),fill=GREY,anchor="mm")
    im.save(os.path.join(OUT,"diag_paradigms.png")); print("diag_paradigms")

def flow_region():
    W,H=720,980; im,d,s=canvas(W,H)
    d.text((W//2*s,30*s),"1.1-rasm. Region moslashtirish algoritmi (blok-sxema)",font=UIB(21),fill=NAVY,anchor="mm")
    def term(x1,y1,x2,y2,t):
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=((y2-y1)//2)*s,fill=LGREY,outline=GREY,width=2*s)
        d.text(((x1+x2)//2*s,(y1+y2)//2*s),t,font=UIB(18),fill=NAVY,anchor="mm")
    def proc(x1,y1,x2,y2,t,fill=LBLUE,oc=BLUE):
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=10*s,fill=fill,outline=oc,width=2*s)
        for j,ln in enumerate(t.split('\n')):
            d.text(((x1+x2)//2*s,((y1+y2)//2+ (j-(t.count(chr(10)))/2)*24)*s),ln,font=UI(17),fill=NAVY,anchor="mm")
    def dec(cx,cy,w,h,t):
        d.polygon([(cx*s,(cy-h//2)*s),((cx+w//2)*s,cy*s),(cx*s,(cy+h//2)*s),((cx-w//2)*s,cy*s)],fill=LOR,outline=ORANGE,width=2*s)
        for j,ln in enumerate(t.split('\n')):
            d.text((cx*s,(cy+(j-(t.count(chr(10)))/2)*22)*s),ln,font=UI(15),fill=NAVY,anchor="mm")
    cx=360
    term(270,70,450,120,"BOSHLASH")
    dec(cx,200,360,120,"address bo'sh\nyoki regions bo'sh?")
    proc(150,300,570,360,"a = CORE(address)  — normalizatsiya",fill=LGREEN,oc=GREEN)
    proc(110,410,610,480,"regions ni CORE(name) uzunligi\nbo'yicha kamayish tartibida saralash")
    proc(150,530,570,590,"navbatdagi region: c = CORE(name)")
    dec(cx,690,360,120,"a ICHIDA c bormi?\n(a.contains(c))")
    term(250,800,470,850,"region QAYTARISH")
    proc(150,890,570,940,"keyingi region / null QAYTARISH",fill=LPURP,oc=PURPLE)
    arrow(d,s,360,120,360,140)
    arrow(d,s,360,260,330,300,label=None); d.text((300*s,285*s),"Yo'q",font=UI(15),fill=GREEN,anchor="mm")
    arrow(d,s,460,200,640,200); d.text((600*s,180*s),"Ha→null",font=UI(14),fill=RED,anchor="mm")
    arrow(d,s,360,360,360,410); arrow(d,s,360,480,360,530); arrow(d,s,360,590,360,630)
    arrow(d,s,360,750,360,800); d.text((330*s,778*s),"Ha",font=UI(15),fill=GREEN,anchor="mm")
    arrow(d,s,460,690,560,690); arrow(d,s,560,690,560,890); d.text((600*s,690*s),"Yo'q",font=UI(14),fill=RED,anchor="mm")
    arrow(d,s,360,940,360,560,col=(180,180,190),w=1)
    im.save(os.path.join(OUT,"flow_region.png")); print("flow_region")

def flow_phone():
    W,H=720,860; im,d,s=canvas(W,H)
    d.text((W//2*s,30*s),"1.2-rasm. Telefon formatlash algoritmi (blok-sxema)",font=UIB(21),fill=NAVY,anchor="mm")
    def term(x1,y1,x2,y2,t):
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=((y2-y1)//2)*s,fill=LGREY,outline=GREY,width=2*s)
        d.text(((x1+x2)//2*s,(y1+y2)//2*s),t,font=UIB(18),fill=NAVY,anchor="mm")
    def proc(x1,y1,x2,y2,t,fill=LBLUE,oc=BLUE):
        d.rounded_rectangle([x1*s,y1*s,x2*s,y2*s],radius=10*s,fill=fill,outline=oc,width=2*s)
        for j,ln in enumerate(t.split('\n')):
            d.text(((x1+x2)//2*s,((y1+y2)//2+(j-(t.count(chr(10)))/2)*23)*s),ln,font=UI(16),fill=NAVY,anchor="mm")
    term(270,70,450,120,"foydalanuvchi yozadi")
    proc(110,160,610,220,"digits = barcha raqam bo'lmaganlarni o'chirish")
    proc(110,255,610,315,"agar '998' bilan boshlansa — 3 belgini olib tashlash",fill=LGREEN,oc=GREEN)
    proc(110,350,610,410,"9 ta raqamdan oshsa — faqat birinchi 9 tasi",fill=LGREEN,oc=GREEN)
    proc(110,445,610,540,"natija = '+998 ' ; har raqamni qo'shish,\ni == 1,4,6 da bo'sh joy qo'yish (90 123 45 67)")
    proc(110,575,610,635,"toE164(): formatlangan → '+998901234567'",fill=LPURP,oc=PURPLE)
    term(250,675,470,725,"TUGADI")
    ys=[120,160,220,255,315,350,410,445,540,575,635,675]
    pairs=[(120,160),(220,255),(315,350),(410,445),(540,575),(635,675)]
    for a,b in pairs: arrow(d,s,360,a,360,b)
    im.save(os.path.join(OUT,"flow_phone.png")); print("flow_phone")

def diagram_folder():
    tree = """lib/
├─ main.dart                 # kirish nuqtasi: DI, lokalizatsiya, runApp
├─ app.dart                  # ildiz widget: MaterialApp.router, mavzu, AuthBloc
├─ core/                     # umumiy, feature'dan mustaqil qismlar
│  ├─ constants/             # API endpointlar, base URL
│  ├─ di/                    # get_it bog'liqlik konteyneri
│  ├─ error/                 # Exception va Failure turlari
│  ├─ network/               # Dio klient + auth/logging interceptor
│  ├─ result/                # Result<Success|Failure> tipi
│  ├─ routing/               # go_router konfiguratsiyasi
│  ├─ storage/               # Hive token saqlash
│  ├─ theme/                 # ranglar, tipografiya, AppTheme
│  └─ utils/                 # validators, telefon formatter
└─ features/                 # har bir feature alohida papka
   └─ <feature>/
      ├─ data/               # datasource, model (fromJson), repo impl
      ├─ domain/             # entity, repository interfeys, usecase
      └─ presentation/       # page, widget, BLoC/Cubit"""
    carbon(tree, "diag_folder.png", title="lib/ — loyiha papka tuzilmasi", shell=True, fs=20)

# =====================================================================
# RUN ALL
# =====================================================================
if __name__ == "__main__":
    # ---- diagrams ----
    diagram_clean(); diagram_sdlc(); diagram_paradigms()
    flow_region(); flow_phone(); diagram_folder()

    # ---- terminal outputs (real) ----
    def rd(p):
        return open(os.path.join(OUT,p),encoding="utf-8",errors="replace").read()
    terminal("PS C:\\...\\oqyol_user> flutter test\n"+rd("out_test.txt"),
             "term_test.png", title="flutter test — natija")
    terminal("PS C:\\...\\oqyol_user> flutter analyze\n"+rd("out_analyze.txt"),
             "term_analyze.png", title="flutter analyze — natija")
    terminal("PS C:\\...> flutter --version\n"+rd("out_version.txt"),"term_version.png",title="flutter --version")

    # ---- code (carbon-style) ----
    carbon(r"""String _core(String s) => s
    .toLowerCase()
    .replaceAll('viloyati', '')
    .replaceAll('shahri', '')
    .replaceAll('tumani', '')
    .replaceAll(RegExp(r"[`'']"), '')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

Region? matchRegionFromAddress(String? address, List<Region> regions) {
  if (address == null || address.isEmpty || regions.isEmpty) return null;
  final a = _core(address);
  if (a.isEmpty) return null;
  final sorted = [...regions]
    ..sort((x, y) => _core(y.name).length.compareTo(_core(x.name).length));
  for (final r in sorted) {
    final c = _core(r.name);
    if (c.isEmpty) continue;
    if (a.contains(c)) return r;   // eng uzun (aniq) moslik g'olib
  }
  return null;
}""", "code_region.png", title="_region_match.dart")

    carbon(r"""var digits = newValue.text.replaceAll(RegExp(r'\D'), '');
if (digits.startsWith('998')) digits = digits.substring(3);
if (digits.length > 9) digits = digits.substring(0, 9);

final buf = StringBuffer(prefix);        // prefix = '+998 '
for (var i = 0; i < digits.length; i++) {
  buf.write(digits[i]);
  if (i == 1 || i == 4 || i == 6) buf.write(' ');
}

static String toE164(String formatted) {
  final digits = formatted.replaceAll(RegExp(r'\D'), '');
  return digits.startsWith('998') ? '+\$digits' : '+998\$digits';
}""", "code_phone.png", title="phone_formatter.dart")

    carbon(r"""class TripRoute extends Equatable {            // domen entity
  const TripRoute({required this.id, required this.fromRegionName,
                   this.basePrice});
  final String id;
  final String fromRegionName;
  final int? basePrice;
  @override
  List<Object?> get props => [id, fromRegionName, basePrice];
}

class TripRouteModel extends TripRoute {       // model entity'dan MEROS oladi
  const TripRouteModel({required super.id, required super.fromRegionName,
                        super.basePrice});
  factory TripRouteModel.fromJson(Map<String, dynamic> json) {
    return TripRouteModel(
      id: (json['id'] ?? '').toString(),
      fromRegionName: (json['fromRegionName'] ?? '').toString(),
      basePrice: _parseInt(json['basePrice'] ?? json['price']),
    );
  }
}""", "code_oop.png", title="trip_route.dart + trip_route_model.dart")

    carbon(r"""class PhoneBloc extends Bloc<PhoneEvent, PhoneState> {
  PhoneBloc({required this.sendOtp}) : super(const PhoneState()) {
    on<PhoneSubmitted>(_onSubmit);          // event handler ro'yxatga olinadi
  }
  Future<void> _onSubmit(PhoneSubmitted event, Emitter<PhoneState> emit) async {
    emit(state.copyWith(status: PhoneStatus.loading, phone: event.phone));
    final result = await sendOtp(SendOtpParams(phone: event.phone));
    result.when(
      success: (_) => emit(state.copyWith(status: PhoneStatus.success)),
      failure: (e) => emit(state.copyWith(
          status: PhoneStatus.failure, errorMessage: e.toString())),
    );
  }
}
// UI da (event manbai):
PrimaryButton(onPressed: () =>
    context.read<PhoneBloc>().add(PhoneSubmitted(phone)));""",
    "code_event.png", title="phone_bloc.dart (event-driven)")

    carbon(r"""final isUnauthorized = err.response?.statusCode == 401;
final alreadyRetried = err.requestOptions.extra['retried'] == true;
final isRefreshCall  = err.requestOptions.path.contains(ApiConstants.refresh);
if (!isUnauthorized || alreadyRetried || isRefreshCall || isSkipAuth) {
  return handler.next(err);                 // cheksiz tsiklning oldini olish
}
// ... token yangilanadi, saqlanadi, so'ng:
final retryOptions = err.requestOptions
  ..headers['Authorization'] = 'Bearer \$newAccess'
  ..extra['retried'] = true;
return handler.resolve(await refreshDio.fetch(retryOptions));""",
    "code_auth.png", title="auth_interceptor.dart (Bug 1 yechimi)")

    carbon(r"""group('UzPhoneFormatter.toE164', () {
  test('9 ta lokal raqamga +998 kodini qo'shadi', () {
    expect(UzPhoneFormatter.toE164('90 123 45 67'), '+998901234567');
  });
  test('998 mavjud raqamni saqlaydi', () {
    expect(UzPhoneFormatter.toE164('+998 90 123 45 67'), '+998901234567');
  });
});
group('UzPhoneFormatter.pretty', () {
  test('E.164 raqamni guruhlangan ko'rinishga keltiradi', () {
    expect(UzPhoneFormatter.pretty('+998901234567'), '+998 90 123 45 67');
  });
});""", "code_test_phone.png", title="test/phone_formatter_test.dart")

    carbon(r"""test('manzilda admin qo'shimcha bo'lsa moslaydi', () {
  final r = matchRegionFromAddress('Andijon, Andijon viloyati', regions);
  expect(r?.id, '1');
});
test('manzilda region yo'q bo'lsa null qaytaradi', () {
  expect(matchRegionFromAddress('Samarqand, Registon', regions), isNull);
});""", "code_test_region.png", title="test/region_match_test.dart")

    carbon(r"""testWidgets('open buyurtma uchun "Looking for driver" ko'rsatadi',
    (tester) async {
  await tester.pumpWidget(wrap(const StatusChip(status: OrderStatus.open)));
  expect(find.text('Looking for driver'), findsOneWidget);
});""", "code_test_widget.png", title="test/status_chip_test.dart")

    print("ALL DONE")
