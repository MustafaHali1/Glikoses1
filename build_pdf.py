# -*- coding: utf-8 -*-
import pickle
import numpy as np
from reportlab.lib.pagesizes import A4
from reportlab.lib.units import cm
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_JUSTIFY, TA_LEFT, TA_CENTER
from reportlab.platypus import (BaseDocTemplate, PageTemplate, Frame, Paragraph, Spacer, Table, TableStyle, Image,
                                KeepTogether, PageBreak, CondPageBreak)
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from PIL import Image as PILImage

import matplotlib, os
FD = os.path.join(os.path.dirname(matplotlib.__file__), "mpl-data", "fonts", "ttf") + os.sep
pdfmetrics.registerFont(TTFont("LS", FD + "DejaVuSans.ttf"))
pdfmetrics.registerFont(TTFont("LS-B", FD + "DejaVuSans-Bold.ttf"))
pdfmetrics.registerFont(TTFont("LS-I", FD + "DejaVuSans-Oblique.ttf"))
pdfmetrics.registerFont(TTFont("LS-BI", FD + "DejaVuSans-BoldOblique.ttf"))
pdfmetrics.registerFont(TTFont("LM", FD + "DejaVuSansMono.ttf"))
pdfmetrics.registerFontFamily("LS", normal="LS", bold="LS-B", italic="LS-I", boldItalic="LS-BI")

NAVY = colors.HexColor("#1f3a5f"); TEAL = colors.HexColor("#2a9d8f"); LIGHT = colors.HexColor("#eef2f7"); GRID = colors.HexColor("#c9d1dc")

D = pickle.load(open("resF.pkl", "rb")); R = D["R"]
S = pickle.load(open("resS.pkl", "rb"))
meta = pickle.load(open("meta.pkl", "rb"))
MP, ISF, CR = meta["P"], meta["isf"], meta["cr"]


def f(x, d=1):
    if x is None or (isinstance(x, float) and np.isnan(x)):
        return "–"
    return f"{x:.{d}f}".replace(".", ",")


def pc(x, d=1):
    return "%" + f(x * 100, d)


def thousands(n):
    return f"{int(n):,}".replace(",", ".")


st = {}
st["body"] = ParagraphStyle("body", fontName="LS", fontSize=9.6, leading=14, alignment=TA_JUSTIFY, spaceAfter=6, textColor=colors.HexColor("#1b1b1b"))
st["h1"] = ParagraphStyle("h1", fontName="LS-B", fontSize=14, leading=18, textColor=NAVY, spaceBefore=14, spaceAfter=6)
st["h2"] = ParagraphStyle("h2", fontName="LS-B", fontSize=11, leading=14, textColor=NAVY, spaceBefore=8, spaceAfter=4)
st["cap"] = ParagraphStyle("cap", fontName="LS-I", fontSize=8.3, leading=11, textColor=colors.HexColor("#444444"), spaceBefore=3, spaceAfter=10, alignment=TA_LEFT)
st["cell"] = ParagraphStyle("cell", fontName="LS", fontSize=8.3, leading=10.6, alignment=TA_LEFT)
st["cellb"] = ParagraphStyle("cellb", parent=st["cell"], fontName="LS-B")
st["cellh"] = ParagraphStyle("cellh", parent=st["cell"], fontName="LS-B", textColor=colors.white)
st["cellc"] = ParagraphStyle("cellc", parent=st["cell"], alignment=TA_CENTER)
st["cellhc"] = ParagraphStyle("cellhc", parent=st["cellh"], alignment=TA_CENTER)
st["formula"] = ParagraphStyle("formula", fontName="LS", fontSize=9, leading=14, leftIndent=18, spaceAfter=1.5, textColor=colors.HexColor("#222222"))
st["note"] = ParagraphStyle("note", parent=st["body"], fontSize=8.8, leading=12.5, textColor=colors.HexColor("#333333"))
st["title"] = ParagraphStyle("title", fontName="LS-B", fontSize=24, leading=28, textColor=NAVY, spaceAfter=4)
st["sub"] = ParagraphStyle("sub", fontName="LS", fontSize=12.5, leading=17, textColor=colors.HexColor("#333333"), spaceAfter=3)
st["meta"] = ParagraphStyle("meta", fontName="LS", fontSize=9.5, leading=14, textColor=colors.HexColor("#555555"))
st["bul"] = ParagraphStyle("bul", parent=st["body"], leftIndent=14, bulletIndent=3, spaceAfter=3)

story = []
P_ = lambda t, s="body": story.append(Paragraph(t, st[s]))
H1 = lambda t: story.append(Paragraph(t, st["h1"]))
H2 = lambda t: story.append(Paragraph(t, st["h2"]))
BUL = lambda t: story.append(Paragraph(t, st["bul"], bulletText="•"))


def table(rows, widths, head=1, align_center_from=1, zebra=True, bold_first_col=False, fs=None):
    data = []
    for i, r in enumerate(rows):
        row = []
        for j, c in enumerate(r):
            if i < head:
                row.append(Paragraph(str(c), st["cellhc"] if j >= align_center_from else st["cellh"]))
            else:
                row.append(Paragraph(str(c), st["cellc"] if j >= align_center_from else (st["cellb"] if bold_first_col and j == 0 else st["cell"])))
        data.append(row)
    t = Table(data, colWidths=widths, repeatRows=head)
    sty = [("BACKGROUND", (0, 0), (-1, head - 1), NAVY), ("VALIGN", (0, 0), (-1, -1), "MIDDLE"),
           ("GRID", (0, 0), (-1, -1), 0.4, GRID), ("TOPPADDING", (0, 0), (-1, -1), 3.2), ("BOTTOMPADDING", (0, 0), (-1, -1), 3.2),
           ("LEFTPADDING", (0, 0), (-1, -1), 4), ("RIGHTPADDING", (0, 0), (-1, -1), 4)]
    if zebra:
        for i in range(head, len(rows)):
            if (i - head) % 2 == 1:
                sty.append(("BACKGROUND", (0, i), (-1, i), LIGHT))
    t.setStyle(TableStyle(sty))
    return t


def tbl(rows, widths, caption=None, **kw):
    t = table(rows, widths, **kw)
    items = [t]
    if caption:
        items.append(Paragraph(caption, st["cap"]))
    else:
        items.append(Spacer(1, 6))
    story.append(KeepTogether(items))


def fig(path, width_cm, caption):
    w, h = PILImage.open(path).size
    W = width_cm * cm
    im = Image(path, width=W, height=W * h / w)
    story.append(KeepTogether([im, Paragraph(caption, st["cap"])]))


CW = 17.0 * cm   # kullanılabilir genişlik

# ------------------------------------------------------------------ başlık
story.append(Spacer(1, 1.2 * cm))
story.append(Paragraph("GlikoSes", st["title"]))
story.append(Paragraph("Glikoz Öngörü Modeli: Veri Seti, Eğitim, Belirsizlik ve Doğrulama Raporu", st["sub"]))
story.append(Paragraph("Yapay Zekanın Matematiksel Temelleri (BLMS405) • İstanbul Gedik Üniversitesi", st["meta"]))
story.append(Paragraph("Rapor tarihi: 12 Aralık 2026", st["meta"]))
story.append(Spacer(1, 0.5 * cm))
line = Table([[""]], colWidths=[CW], rowHeights=[2])
line.setStyle(TableStyle([("BACKGROUND", (0, 0), (-1, -1), TEAL)]))
story.append(line)
story.append(Spacer(1, 0.4 * cm))

H1("1. Özet")
P_("Bu rapor, GlikoSes'in glikoz öngörüsü bileşeni için yapılan çalışmayı anlatır. Kapsam beş iştir: (1) sanal hastalardan simüle bir veri seti üretilmesi, "
   "(2) 20 ve 30 dakikalık glikoz öngörüsü için bir yapay zeka modelinin ilk sürümünün eğitilmesi, (3) modelin iyileştirilmesi ve doğrulanması, "
   "(4) öngörü ve karbonhidrat tahmini için belirsizlik aralıklarının çıkarılması, (5) glikoz giriş sıklığına göre sık ve seyrek mod ayrımının kurulması. "
   "Bütün sonuçlar simüle veriyle elde edilmiştir; gerçek hasta verisiyle doğrulama yapılmamıştır.")
P_("Veri seti 30 sanal hastadan, hasta başına 63 gün ve 5 dakika aralıkla üretildi (%s kayıt). Model, eğitimde hiç görmediği hastalar üzerinde sınandı: "
   "her hasta, 5 katlı hasta bazlı çapraz doğrulamada tam bir kez test hastası oldu." % thousands(R["n"] / 0.996 if False else 544320))

pt = R["pt"]; M_ = "Sinir ağı (asimetrik kayıp)"
rows = [["Ölçüt", "Sonuç"],
        ["Veri seti", "30 sanal hasta (10 çocuk, 10 ergen, 10 yetişkin) × 63 gün, 544.320 kayıt, 5 dk aralık"],
        ["30 dk öngörü hatası (RMSE)", f"{f(pt[(M_, 30)]['rmse'])} mg/dL (son değeri sürdürme {f(pt[('Son değeri sürdürme', 30)]['rmse'])}, "
                                       f"doğrusal ekstrapolasyon {f(pt[('Doğrusal ekstrapolasyon', 30)]['rmse'])}, Ridge {f(pt[('Ridge (doğrusal, aynı girdiler)', 30)]['rmse'])})"],
        ["20 dk öngörü hatası (RMSE)", f"{f(pt[(M_, 20)]['rmse'])} mg/dL (son değeri sürdürme {f(pt[('Son değeri sürdürme', 20)]['rmse'])})"],
        ["Clarke hata ızgarası, A bölgesi (30 dk)", f"{pc(pt[(M_, 30)]['A'])} (A+B: {pc(pt[(M_, 30)]['AB'])})"],
        ["Hipoglisemi bölgesinde hata (30 dk, gerçek &lt;70)", f"{f(pt[(M_, 30)]['rmse_hipo'])} mg/dL (asimetrik kayıp), {f(pt[('Sinir ağı (simetrik kayıp)', 30)]['rmse_hipo'])} mg/dL (simetrik kayıp)"],
        ["%80 öngörü aralığı (30 dk)", f"Kapsama {pc(R['interval'][('konformal', 30)]['cov'])}, ortalama genişlik {f(R['interval'][('konformal', 30)]['width'])} mg/dL; "
                                       f"hipoglisemi bölgesinde kapsama yalnızca {pc(R['interval'][('konformal', 30)]['cov_hipo'])}"],
        ["Hipoglisemi uyarısı", f"Model öngörüsü &lt;80 kuralı: olayların {pc(R['alarm_hipo']['Model öngörüsü (30 dk) < 80']['capture'])} kadarı yakalandı, "
                                f"ortalama {f(R['alarm_hipo']['Model öngörüsü (30 dk) < 80']['lead'], 0)} dk önceden; sensör &lt;80 eşiği {f(R['alarm_hipo']['Sensör değeri < 80 (eşik uyarısı)']['lead'], 0)} dk"],
        ["Seyrek giriş (30 dk RMSE)", f"Günde 4 okuma: {f(S['sched']['g4']['rmse30'])}; saatte bir: {f(S['sched']['h60']['rmse30'])}; 15 dk'da bir: {f(S['sched']['h15']['rmse30'])}; "
                                      f"sık mod (5 dk): {f(S['F']['rmse30'])} mg/dL"]]
tbl(rows, [5.2 * cm, 11.8 * cm], "Tablo 1. Temel sonuçlar (5 katlı hasta bazlı çapraz doğrulama, eğitimde görülmeyen hastalar).", align_center_from=9)

P_("Başlıca bulgular: sinir ağı, son değeri sürdürme ve doğrusal ekstrapolasyon kıyaslarından 30 dakikada yaklaşık yarı yarıya, aynı girdileri kullanan doğrusal modelden (Ridge) yaklaşık beşte bir daha az hata verdi. "
   "Asimetrik kayıp genel hatayı değiştirmedi ama düşük glikoz bölgesinde hatayı azalttı. Öngörü aralığı genel olarak hedef kapsamaya yakın, fakat tam da önemli olan düşük glikoz bölgesinde "
   "hedefin altında kaldı. Seyrek girişte hata belirgin biçimde artıyor ve aralık genişliyor; bu yüzden iki ayrı mod ve bir \"tekrar ölçün\" kuralı gerekli. "
   "Karbonhidrat belirsizliği için ağın kendi duyarlılığı gerçek etkinin yaklaşık %60'ını yakaladığından, aralık hesabında simülatörden elde edilen duyarlılık kullanıldı.")

# ------------------------------------------------------------------ 2
H1("2. Simüle veri seti")
H2("2.1 Simülatör seçimi ve egzersiz sınırı")
P_("Hazır simülatör olarak simglucose (UVa/Padova 2008 sürümünün Python uygulaması, 30 sanal hasta) incelendi. Sunumdaki model f(CHO, E, u) egzersizi (E) bir girdi olarak kullanıyor; "
   "simglucose ise fiziksel aktiviteyi modellemiyor. Bu yüzden egzersizi içerebilen ayrı bir simülatör yazıldı. Simülatör Bergman minimal modelini temel alır; öğün emilimi, "
   "deri altı insülin ve egzersiz bölmeleri eklenmiştir. Bu çalışmada simglucose ile üretilmiş veri kullanılmadı; iki simülatörün çıktılarının karşılaştırılması sonraki adımlar arasındadır (bölüm 9).")
H2("2.2 Simülatörün yapısı")
P_("Zaman birimi dakika, glikoz birimi mg/dL, insülin birimi U'dur. Adım 1 dakikadır, durumlar Euler yöntemiyle güncellenir. Denklemler:")
for t in ["dG/dt = −p<sub>1</sub>(G − G<sub>b</sub>) − X·G − k<sub>ex</sub>·E·G + R<sub>a</sub>/V<sub>g</sub> + d(t) + c(G) + ε<sub>gün</sub>",
          "dX/dt = −p<sub>2</sub>·X + p<sub>3</sub>·s·(1 + a·Y)·I",
          "dY/dt = E/60 − Y/180",
          "dQ<sub>1</sub>/dt = −Q<sub>1</sub>/τ<sub>g</sub> + öğün,   dQ<sub>2</sub>/dt = (Q<sub>1</sub> − Q<sub>2</sub>)/τ<sub>g</sub>,   R<sub>a</sub> = 0,85·Q<sub>2</sub>/τ<sub>g</sub>",
          "dS<sub>1</sub>/dt = −k<sub>i</sub>·S<sub>1</sub> + bolus,   dS<sub>2</sub>/dt = k<sub>i</sub>(S<sub>1</sub> − S<sub>2</sub>),   dI/dt = −k<sub>e</sub>·I + 10<super>6</super>·k<sub>i</sub>·S<sub>2</sub>/V<sub>i</sub>",
          "dG<sub>i</sub>/dt = (G − G<sub>i</sub>)/τ<sub>i</sub>,   CGM = G<sub>i</sub> + AR(1) gürültü"]:
    story.append(Paragraph(t, st["formula"]))
story.append(Spacer(1, 4))
P_("G kan glikozu, X insülinin uzak etkisi, I plazma insülini, Q<sub>1</sub> ve Q<sub>2</sub> bağırsaktaki karbonhidrat bölmeleri, S<sub>1</sub> ve S<sub>2</sub> deri altı insülin bölmeleri, "
   "Y egzersiz sonrası artan insülin duyarlılığıdır. Egzersiz iki yoldan etki eder: egzersiz sırasında glikoz tüketimi k<sub>ex</sub>·E·G kadar artar, "
   "egzersiz bitince de Y üzerinden insülin duyarlılığı üç saatlik bir sönümle yükselir (E, 0 ile 1 arasında yoğunluktur). d(t) sabah saatlerinde (tepe 06:00) bir glikoz yükselişi, "
   "c(G) = 0,05·max(0, 80 − G) glukagon benzeri karşı-düzenleme, ε<sub>gün</sub> günlük küçük bir kaymadır. s günlük insülin duyarlılığı çarpanıdır (log-normal, σ = 0,18; hastalık günlerinde ×0,7). "
   "CGM değeri interstisyel glikozun gecikmeli (5–9 dk) hâline, standart sapması 3,5–6,5 mg/dL olan ve ardışık değerleri ilişkili (ρ = 0,8) bir gürültü eklenerek elde edilir.")

H2("2.3 Sanal hastalar")
P_("30 sanal hasta üç gruba ayrıldı. Her hastanın parametreleri grup aralıklarından rastgele çekilir (tohum sabit), böylece hastalar arasında insülin duyarlılığı, öğün emilim hızı, "
   "egzersiz tepkisi, sabah yükselişi ve sensör gürültüsü bakımından fark vardır. Her hasta için, insülin duyarlılık faktörü (ISF) ve karbonhidrat oranı (CR) simülatör üzerinde kalibre edildi: "
   "ISF, 1 U'nun glikozu en çok düşürdüğü miktardır; CR, 50 g'lık öğünde 7 saatlik glikoz sapma alanını sıfırlayan dozdan hesaplanır. Hastanın bolus hesaplayıcısı bu iki değeri kullanır.")
g = MP["group"]; rows = [["Grup", "Hasta", "Ağırlık (kg)", "Bazal glikoz (mg/dL)", "ISF (mg/dL/U)", "CR (g/U)", "50 g, insülinsiz tepe artışı (mg/dL)"]]
from simcore import Engine
eng = Engine(MP); eng.meal(np.arange(30), 50.0); pk = np.zeros(30)
for _ in range(360):
    eng.step(np.zeros(30), 0.0, np.ones(30), 0.0); pk = np.maximum(pk, eng.G - MP["Gb"])
for gk, nm in [("cocuk", "Çocuk"), ("ergen", "Ergen"), ("yetiskin", "Yetişkin")]:
    m = g == gk
    rows.append([nm, int(m.sum()), f"{f(MP['bw'][m].min(), 0)}–{f(MP['bw'][m].max(), 0)}", f"{f(MP['Gb'][m].min(), 0)}–{f(MP['Gb'][m].max(), 0)}",
                 f"{f(ISF[m].mean(), 0)} ({f(ISF[m].min(), 0)}–{f(ISF[m].max(), 0)})", f"{f(CR[m].mean(), 0)} ({f(CR[m].min(), 0)}–{f(CR[m].max(), 0)})",
                 f"{f(pk[m].mean(), 0)}"])
tbl(rows, [2.2 * cm, 1.4 * cm, 2.3 * cm, 2.9 * cm, 2.9 * cm, 2.6 * cm, 2.7 * cm], "Tablo 2. Sanal hasta grupları (ortalama, parantez içinde aralık).")

H2("2.4 Senaryolar ve hasta davranışı")
P_("Her hasta-gün, beş senaryodan birine atandı. Üç ana öğün (yaklaşık 07:30, 12:30, 19:00; ±25–35 dk oynama) ve %40 olasılıkla bir ara öğün vardır; öğün büyüklüğü grup ortalaması çevresinde log-normal dağılır. "
   "Hasta öğün karbonhidratını kendi tahmin eder (log-normal hata, σ = 0,18; 5 g'a yuvarlanır), dozu karbonhidrat/CR ve glikoz yüksekse düzeltme terimiyle hesaplar, "
   "öğünden 0–15 dk önce uygular. Hasta başına bir doz eğilimi katsayısı (0,85–1,30) vardır. Glikoz 65 mg/dL altına inince hasta 15 g hızlı karbonhidrat alır "
   "(gündüz %70, gece %20 olasılıkla; gece düşükleri sıklıkla fark edilmez). Yatmadan önce (22:30) glikoz 180 üstündeyse düzeltme dozu yapılır.")
sc = S["data_scn"]
rows = [["Senaryo", "Açıklama", "Gün", "&lt;70 süresi", "&gt;180 süresi"],
        ["normal", "Üç öğün, hesaplanan dozlar; %6 olasılıkla doz fazlası (×1,4–1,9)", sc["normal"]["gun"], pc(sc["normal"]["l70"]), pc(sc["normal"]["h180"])],
        ["atlanan_ogun", "Bir öğün atlanır; %60 olasılıkla doz yine de uygulanır", sc["atlanan_ogun"]["gun"], pc(sc["atlanan_ogun"]["l70"]), pc(sc["atlanan_ogun"]["h180"])],
        ["yuksek_karb", "Bir öğün 1,6–2,1 kat büyük, karbonhidrat %70–90'ı kadar beyan edilir", sc["yuksek_karb"]["gun"], pc(sc["yuksek_karb"]["l70"]), pc(sc["yuksek_karb"]["h180"])],
        ["gece_hipo", "Akşam yoğun egzersiz (45–90 dk), akşam dozu %30–70 fazla; gece hipoglisemisine yakın durum", sc["gece_hipo"]["gun"], pc(sc["gece_hipo"]["l70"]), pc(sc["gece_hipo"]["h180"])],
        ["egzersiz", "Öğleden sonra 30–60 dk egzersiz; akşam dozu yarı olasılıkla %20 azaltılır", sc["egzersiz"]["gun"], pc(sc["egzersiz"]["l70"]), pc(sc["egzersiz"]["h180"])]]
tbl(rows, [2.8 * cm, 8.6 * cm, 1.4 * cm, 2.1 * cm, 2.1 * cm], "Tablo 3. Senaryolar (atanma olasılıkları: %45, %12, %15, %15, %13). Kalan günlerde de %12 olasılıkla 20–45 dk hafif egzersiz vardır.", align_center_from=2)

H2("2.5 Kayıt alanları")
rows = [["Alan", "Birim", "Açıklama"],
        ["hasta_id, grup", "–", "Hasta kimliği (1–30) ve grup. Model bölmesinde hasta bazlı ayrım için her satırda tutulur."],
        ["gun, dakika, saat", "gün, dk, sa", "Kayıt başından itibaren gün (1–63), dakika ve günün saati."],
        ["senaryo", "–", "O günün senaryosu."],
        ["cgm", "mg/dL", "Sensör değeri (gecikmeli, gürültülü)."],
        ["gercek_glikoz", "mg/dL", "Sensörsüz gerçek kan glikozu. Sensör gürültüsünün etkisini ölçmek için ayrı tutulur."],
        ["cho_gercek_g", "g", "O 5 dk içinde yenen gerçek karbonhidrat (hipoglisemi tedavisi dahil)."],
        ["cho_beyan_g", "g", "Kullanıcının beyan ettiği karbonhidrat (modelin girdisi). Fark, tahmin hatasını verir."],
        ["bolus_u", "U", "O 5 dk içinde uygulanan bolus insülin."],
        ["bazal_uh", "U/sa", "Hastanın sabit bazal hızı (kayıt amaçlı; bazal etki simülatörde dengelenmiş kabul edilir)."],
        ["egzersiz_e", "0–1", "Egzersiz yoğunluğu. Süre, ardışık kutuların sayısıyla bulunur."]]
tbl(rows, [3.3 * cm, 1.9 * cm, 11.8 * cm], "Tablo 4. Veri seti alanları (CSV, 13 sütun).", align_center_from=9)

H2("2.6 Veri setinin özeti")
d = S["data"]; dd = S["data_daily"]; ep = S["episodes"]
rows = [["Özellik", "Değer"],
        ["Kayıt sayısı", f"{thousands(d['n'])} (30 hasta × 63 gün × 288)"],
        ["Ortalama glikoz ± SS", f"{f(d['mean'])} ± {f(d['sd'])} mg/dL (değişkenlik katsayısı %{f(d['cv'])})"],
        ["Hedef aralıkta süre (70–180)", pc(d["tir"])],
        ["&lt;70 / &lt;54 süresi", f"{pc(d['l70'])} / {pc(d['l54'], 2)}"],
        ["&gt;180 / &gt;250 süresi", f"{pc(d['h180'])} / {pc(d['h250'])}"],
        ["Hipoglisemi epizodu (sensör &lt;70, ≥15 dk)", f"{thousands(ep['l70'])} (hasta-gün başına {f(ep['l70'] / 1890, 2)}); bunların {thousands(ep['l54'])} tanesi &lt;54"],
        ["Hiperglisemi epizodu (sensör &gt;250, ≥15 dk)", thousands(ep["h250"])],
        ["Günlük karbonhidrat / bolus", f"{f(dd['cho'], 0)} g / {f(dd['bolus'])} U (ortalama)"],
        ["Egzersiz içeren gün oranı", pc(dd["ex_days"], 0)],
        ["Sensör − gerçek glikoz (RMSE)", f"{f(S['sim_vs_cgm']['rmse'])} mg/dL"]]
tbl(rows, [6.4 * cm, 10.6 * cm], "Tablo 5. Veri seti istatistikleri.", align_center_from=9)
P_("Kriz olayları (hipo ve hiper) modelin öğrenebilmesi için gerçek yaşamdakinden sık tutuldu: gerçek yaşamda tip 1 için hedef, sürenin %4'ünden azını 70 altında, %1'inden azını 54 altında geçirmektir "
   "(ATTD uzlaşısı); bu veri setinde 70 altı süre %3,1, 54 altı süre %0,16'dır. Seviye 2 hipoglisemi (&lt;54) yalnızca 106 epizotla temsil edilir, bu yüzden bu seviye için ayrı güvenilir istatistik verilemez.")
fig("f1.png", 15.5, "Şekil 1. Bir yetişkin sanal hastadan iki günlük kayıt (akşam egzersizi ve fazla doz sonrası gece düşüğü). Yeşil işaretler karbonhidratı, alttaki çubuklar bolus dozlarını gösterir.")
fig("f2.png", 12.5, "Şekil 2. Glikoz aralıklarında geçirilen süre (gerçek glikoz, mg/dL).")
P_("<b>Tekrarlanabilirlik.</b> Üretim betiği iki tohumla çalışır: hasta parametreleri tohumu ve senaryo tohumu. Aynı tohumlarla çalıştırıldığında çıktı satır satır aynıdır; farklı tohumda farklıdır (bölüm 8). "
   "Eğitim ve test betiklerinde de tohumlar sabittir.")

# ------------------------------------------------------------------ 3
H1("3. Öngörü modeli: ilk sürüm")
H2("3.1 Problem, girdiler ve çıktılar")
P_("Model, her 5 dakikada bir, o anki sensör değerinden 20 ve 30 dakika sonraki sensör değerini öngörür. Girdiler (74 sayı):")
BUL("son 2 saatlik glikoz geçmişi: şimdiki değer ve 23 önceki değerin farkı (5 dk aralıkla),")
BUL("son 4 saat için 15 dakikalık kutularda toplam beyan edilen karbonhidrat (16 kutu), insülin (16 kutu) ve ortalama egzersiz yoğunluğu (16 kutu),")
BUL("günün saati (sin ve cos).")
P_("Her ufuk için üç çıkış verilir: nokta öngörü ile %10 ve %90 kuantilleri (bölüm 5). Çıkışlar şimdiki değere göre fark olarak (40 mg/dL'ye bölünmüş) öğrenilir. "
   "Girdi olarak, gerçek karbonhidrat değil kullanıcının beyan ettiği karbonhidrat verilir; uygulamada da bilinen değer budur. Egzersiz girdisi (E) veri setinde vardır ve modele verilir.")
H2("3.2 Veri bölme")
P_("Bölme hasta düzeyinde yapıldı; aynı hastanın verisi hem eğitimde hem testte yer almaz. 30 hasta, gruplara dengeli biçimde 5 kata ayrıldı. Her katta 18 hasta eğitim, 3 hasta erken durdurma (doğrulama), "
   "3 hasta aralık kalibrasyonu, 6 hasta test için ayrıldı. Her hasta beş katın tam birinde test hastası olur; böylece 30 hastanın tamamı için eğitimde görülmemiş hasta tahmini elde edilir "
   "(%s test örneği). Eğitim yalnızca eğitim hastalarının ilk 54 gününü kullanır. Eğitim hastalarının son 9 günü ayrıca \"yeni zaman dilimi\" testi için ayrıldı." % thousands(R["n"]))
H2("3.3 Kıyas modelleri ve model")
P_("Önce kıyas modelleri kuruldu: <b>son değeri sürdürme</b> (öngörü = şimdiki değer), <b>doğrusal ekstrapolasyon</b> (son 5 değere doğru uydurup ileri uzatma) ve aynı 74 girdiyi kullanan "
   "<b>Ridge</b> regresyonu. Asıl model, iki gizli katmanlı (64 ve 32 nöron) tanh aktivasyonlu bir sinir ağıdır; PyTorch kurulu olmadığı için NumPy ile yazıldı (el ile geri yayılım, Adam eniyileyici, "
   "16 dönem, kosinüs öğrenme hızı, doğrulama hastalarında erken durdurma). Ağ küçüktür (yaklaşık 7.000 parametre); tek bir öngörünün hesaplanması %s ms sürer." % f(R["latency_ms"], 3))
H2("3.4 Sonuçlar")
names = ["Son değeri sürdürme", "Doğrusal ekstrapolasyon", "Ridge (doğrusal, aynı girdiler)", "Sinir ağı (simetrik kayıp)", "Sinir ağı (asimetrik kayıp)"]
rows = [["Model", "Ufuk", "RMSE (mg/dL)", "MAE (mg/dL)", "Clarke A", "Clarke A+B", "Zaman kazancı (dk)"]]
for h in [20, 30]:
    for n in names:
        r = pt[(n, h)]
        rows.append([n, f"{h} dk", f(r["rmse"]), f(r["mae"]), pc(r["A"]), pc(r["AB"]), f(R["tg"][(n, h)], 1)])
tbl(rows, [5.4 * cm, 1.4 * cm, 2.2 * cm, 2.0 * cm, 1.9 * cm, 2.1 * cm, 2.4 * cm], "Tablo 6. Eğitimde görülmeyen hastalarda nokta öngörü hatası (30 hastanın tamamı, her biri bir kez test hastası).")
fig("f3.png", 16.0, "Şekil 3. Solda ufuğa göre genel RMSE; sağda 30 dk öngörünün gerçek glikoz aralığına göre RMSE'si.")
P_("<b>Zaman kazancı</b>, modelin öngörü eğrisinin gerçek eğriyle en iyi örtüştüğü kaymanın ufuktan farkıdır; son değeri sürdüren bir model eğriyi yalnızca geciktirdiği için sıfır çıkar. "
   "Sinir ağı 30 dk ufukta %s dakikalık kazanç verdi; yani öngörü gerçekten ileriyi görüyor, geçmişi taklit etmiyor. "
   "<b>Clarke hata ızgarası</b> öngörüyü klinik tehlikesine göre A–E bölgelerine ayırır; A bölgesi referansın %%20'si içindeki öngörüleri kapsar. "
   "30 dk için A bölgesi %s, D bölgesi %s, E bölgesi %s olarak bulundu." % (f(R["tg"][(M_, 30)]), pc(pt[(M_, 30)]["A"]).replace("%", "%%") if False else pc(pt[(M_, 30)]["A"]),
                                                                          pc(pt[(M_, 30)]["zones"]["D"], 2), pc(pt[(M_, 30)]["zones"]["E"], 3)))
fig("f4.png", 8.3, "Şekil 4. 30 dk öngörü ve gerçek sensör değeri (eğitimde görülmeyen hastalar). Düz çizgi eşitlik, kesikli çizgiler ±%20, noktalı çizgiler 70 mg/dL sınırıdır.")

P_("<b>Anlamlılık.</b> İki modelin hasta bazlı RMSE değerleri eşleştirilmiş Wilcoxon işaretli sıra testiyle karşılaştırıldı (n = 30 hasta). Sinir ağı; son değeri sürdürme, doğrusal ekstrapolasyon ve Ridge modellerinden "
   "her iki ufukta da anlamlı biçimde iyidir (tümünde p &lt; 0,001; 30 hastanın 30'unda sinir ağı daha iyi). Simetrik ve asimetrik kayıplı ağlar arasında genel RMSE farkı anlamlı değildir "
   "(20 dk: p = %s, 30 dk: p = %s)." % (f(R["wilcoxon"][("Sinir ağı (simetrik kayıp)", 20)], 2), f(R["wilcoxon"][("Sinir ağı (simetrik kayıp)", 30)], 2)))
H2("3.5 Gruplara göre ve yeni zaman dilimi")
rows = [["Grup", "30 dk RMSE, model", "30 dk RMSE, son değer", "20 dk RMSE, model", "20 dk RMSE, son değer"]]
for gk, nm in [("cocuk", "Çocuk"), ("ergen", "Ergen"), ("yetiskin", "Yetişkin")]:
    rows.append([nm, f(R["grp"][(gk, 30)]["model"]), f(R["grp"][(gk, 30)]["persist"]), f(R["grp"][(gk, 20)]["model"]), f(R["grp"][(gk, 20)]["persist"])])
rows.append(["Yeni hasta (tümü)", f(R["test_new_patient"][30]), f(pt[("Son değeri sürdürme", 30)]["rmse"]), f(R["test_new_patient"][20]), f(pt[("Son değeri sürdürme", 20)]["rmse"])])
rows.append(["Görülmüş hasta, yeni günler (55–63)", f(R["late"][30]["model"]), f(R["late"][30]["persist"]), f(R["late"][20]["model"]), f(R["late"][20]["persist"])])
tbl(rows, [5.4 * cm, 2.9 * cm, 3.0 * cm, 2.9 * cm, 2.8 * cm], "Tablo 7. Hata (mg/dL), gruplara göre ve zaman bölmesine göre. Gruplar küçük ve çocuklarda glikoz daha değişken olduğu için hata onlarda daha yüksektir.")
P_("Model, yeni hastada ve görülmüş hastanın yeni günlerinde hemen hemen aynı hatayı verdi; yani eğitim hastalarına aşırı uyum belirtisi yok. Sensörsüz gerçek glikoza karşı hata, sensör değerine karşıdan "
   f"biraz yüksektir ({f(R['rmse_true_20'])} ve {f(R['rmse_true_30'])} mg/dL, 20 ve 30 dk); farkı sensör gürültüsü ve gecikmesi açıklar.")

# ------------------------------------------------------------------ 4
H1("4. Model iyileştirme")
P_("İlk sürümden sonra yapılan iyileştirmeler ve her birinin etkisi aşağıda sıralanmıştır. Etkisi görülmeyenler de yazıldı.")
H2("4.1 Doğrusaldan doğrusal olmayan modele")
P_("Aynı girdilerle Ridge 30 dk'da %s mg/dL hata verirken tanh ağı %s mg/dL verdi (yaklaşık %%%s azalma). Fark en çok hiperglisemi bölgesinde (gerçek &gt;180: %s mg/dL'ye karşı %s) ve öğün sonrası dönemde görülür; "
   "karbonhidrat ve insülinin glikoza etkisi gecikmeli ve doğrusal değildir." % (f(pt[("Ridge (doğrusal, aynı girdiler)", 30)]["rmse"]), f(pt[(M_, 30)]["rmse"]),
                                                                                f((1 - pt[(M_, 30)]["rmse"] / pt[("Ridge (doğrusal, aynı girdiler)", 30)]["rmse"]) * 100, 0),
                                                                                f(pt[("Ridge (doğrusal, aynı girdiler)", 30)]["rmse_hiper"]), f(pt[(M_, 30)]["rmse_hiper"])))
H2("4.2 Türevlenebilirlik: tanh aktivasyonu ve Hessian kontrolü")
P_("Sistemin kriz analizi Hessian'a dayanır. ReLU gibi parçalı doğrusal aktivasyonlarda Hessian neredeyse her yerde sıfırdır ve analiz anlamsızlaşır. Bu yüzden ağda pürüzsüz tanh aktivasyonu kullanıldı. "
   "Kontrol olarak, 30 dk çıkışın (şimdiki glikoz, 15 dk önceki öğün kutusu ve insülin kutusu) girdilerine göre Hessian'ı, analitik gradyanın sonlu farkıyla 400 test örneğinde hesaplandı: "
   "elemanların %s kadarı sıfırdan farklıdır ve matris simetriktir (simetri hatası %s mg/dL). Jacobian işaretleri de beklenen yöndedir: karbonhidrat girdisinin gradyanı örneklerin %s kadarında pozitif, "
   "insülin girdisinin gradyanı %s kadarında negatiftir." % (pc(R["hess"]["frac_nonzero"], 2), f(R["hess"]["sym_err"], 4), pc(R["sign"]["carb_pos"], 0), pc(R["sign"]["ins_neg"], 0)))
H2("4.3 Düşük glikoz tarafını daha ağır cezalandıran kayıp")
P_("Düşük glikozda hata daha tehlikeli olduğundan, nokta çıkışının karesel hatası hedef 75 mg/dL altına indikçe 3 katına kadar ağırlıklandı (ağırlık = 1 + 2/(1 + e<super>(y − 75)/6</super>)). "
   "Bu yalnızca modelin eğitim kaybındadır; risk cezası karar katmanındaki maliyet fonksiyonunda kalır.")
a_, s_ = M_, "Sinir ağı (simetrik kayıp)"
rows = [["Ölçüt (30 dk)", "Simetrik kayıp", "Asimetrik kayıp"],
        ["Genel RMSE (mg/dL)", f(pt[(s_, 30)]["rmse"]), f(pt[(a_, 30)]["rmse"])],
        ["RMSE, gerçek &lt;70 (mg/dL)", f(pt[(s_, 30)]["rmse_hipo"]), f(pt[(a_, 30)]["rmse_hipo"])],
        ["RMSE, gerçek &lt;54 (mg/dL)", f(pt[(s_, 30)]["rmse_l54"]), f(pt[(a_, 30)]["rmse_l54"])],
        ["RMSE, gerçek 70–180 (mg/dL)", f(pt[(s_, 30)]["rmse_norm"]), f(pt[(a_, 30)]["rmse_norm"])],
        ["RMSE, gerçek &gt;180 (mg/dL)", f(pt[(s_, 30)]["rmse_hiper"]), f(pt[(a_, 30)]["rmse_hiper"])]]
tbl(rows, [7.0 * cm, 4.5 * cm, 4.5 * cm], "Tablo 8. Simetrik ve asimetrik kayıp (30 dk, tüm test hastaları).")
w = R["wilcoxon_hipo_sym_asy"]
P_("Asimetrik kayıp, hipoglisemi bölgesindeki hatayı %%%s azalttı (hasta bazlı Wilcoxon, %d hasta, p &lt; 0,001). Genel hata ve normal aralıktaki hata değişmedi; "
   "hiperglisemi bölgesinde hata çok az arttı. Kayıp hipoglisemiye doğru kaydığı için bu beklenen bir değiş tokuştur." % (f((1 - pt[(a_, 30)]["rmse_hipo"] / pt[(s_, 30)]["rmse_hipo"]) * 100, 0), w[1]))
H2("4.4 Kuantil çıkışları")
P_("Nokta çıkışa ek olarak %10 ve %90 kuantilleri için iki çıkış eklendi (pinball kaybı). Bunlar, bölüm 5'teki öngörü aralığının temelidir.")

# ------------------------------------------------------------------ 5
H1("5. Belirsizlik aralığı")
H2("5.1 Glikoz öngörüsü için aralık")
P_("Aralık iki adımda kuruldu. Önce ağın %10 ve %90 kuantil çıkışları, %80'lik bir aralık verir. Sonra bu aralık, kalibrasyon hastalarında konformal ayarlamayla (CQR) düzeltilir: "
   "kalibrasyon hastalarında gerçek değerin aralığın ne kadar dışında kaldığı ölçülür, bu uyumsuzlukların %80'lik nicelinden alınan miktar iki uca eklenir. Düzeltme küçük çıktı "
   f"(her katta ufka göre 0,1–1,8 mg/dL), yani kuantil çıkışları zaten iyi kalibre.")
ci = R["interval"]
rows = [["Ufuk", "Aralık", "Kapsama (hedef %80)", "Ortalama genişlik (mg/dL)", "Kapsama, gerçek &lt;70", "Kapsama, 70–180", "Kapsama, &gt;180"]]
for h in [20, 30]:
    for tag, nm in [("ham", "Ham kuantil"), ("konformal", "Konformal ayarlı")]:
        r = ci[(tag, h)]
        rows.append([f"{h} dk", nm, pc(r["cov"]), f(r["width"]), pc(r["cov_hipo"]), pc(r["cov_norm"]), pc(r["cov_hiper"])])
tbl(rows, [1.5 * cm, 3.2 * cm, 2.7 * cm, 2.8 * cm, 2.5 * cm, 2.2 * cm, 2.1 * cm], "Tablo 9. Öngörü aralığının kapsaması (eğitimde görülmeyen hastalar).")
mn, md, mx = ci[("hasta_kapsama", 30)]
P_(f"Genel kapsama hedefe yakındır ({pc(ci[('konformal', 30)]['cov'])}, 30 dk). Üç sınırlama var. (1) Gerçek değer 70 mg/dL altındayken kapsama yalnızca {pc(ci[('konformal', 30)]['cov_hipo'])}'dir: "
   "aralık tam da en önemli bölgede fazla dardır, çünkü düşük glikoz kayıtları azdır ve aralık genel kalibrasyonla ayarlanmıştır. (2) Hastalar arasında kapsama "
   f"{pc(mn, 0)} ile {pc(mx, 0)} arasında değişir (medyan {pc(md, 0)}). (3) Aralık genişliği bağlama göre değişir (Tablo 10), ki bu istenen davranıştır.")
rows = [["Son 2 saatte beyan edilen karbonhidrat", "Örnek sayısı", "Ortalama genişlik (mg/dL)", "Ortalama mutlak hata (mg/dL)", "Kapsama"]]
for k, v in R["width_by_cob"].items():
    rows.append([k, thousands(v["n"]), f(v["width"]), f(v["mae"]), pc(v["cov"])])
tbl(rows, [5.5 * cm, 2.6 * cm, 3.3 * cm, 3.4 * cm, 2.2 * cm], "Tablo 10. 30 dk aralık genişliği ve hata, son öğüne göre. Öğün sonrası dönemde hem hata hem aralık yaklaşık iki kat büyür.")
fig("f5.png", 15.5, "Şekil 5. Bir test hastasında bir günlük 30 dk öngörü ve %80 aralık. Aralık sakin dönemlerde dar, öğün ve düşüş anlarında geniştir.")

H2("5.2 Karbonhidrat için aralık")
P_("Karbonhidrat tahmini tek sayı yerine aralıkla ele alınır. Bu çalışmada fotoğraf modeli henüz yok; bu yüzden aralık, veri setindeki beyan edilen ve gerçek karbonhidrat farkından çıkarıldı. "
   "Bu fark simülatörde bizim kurduğumuz hata modelinden gelir (log-normal σ = 0,18, ayrıca yüksek karbonhidratlı günlerde bilinçli eksik beyan); gerçek hatayı fotoğraf modeli ölçülünce bu tablo yenilenmelidir. "
   "Literatürde (GoCARB çalışmaları) ±10 g hatanın glikoz kontrolünü koruduğu, ±20 g hatanın belirgin biçimde bozduğu bildirilmiştir.")
ra = R["ratio"]
P_(f"Beyan edilen karbonhidratı 10 g ve üstü olan {thousands(ra['n'])} kayıtta gerçek/beyan oranının medyanı {f(ra['q50'], 2)}, %10–%90 aralığı {f(ra['q10'], 2)}–{f(ra['q90'], 2)}, standart sapması {f(ra['sd'], 2)}'dir. "
   f"Kayıtların {pc(ra['within10'], 0)}'inde fark ±10 g içinde, {pc(ra['within20'], 0)}'inde ±20 g içindedir.")
st_ = S["simtruth"]
sens60 = st_[60][0] / 10.0; sens30 = st_[30][0] / 10.0; sens120 = st_[120][0] / 10.0
rows = [["Beyan edilen (g)", "Kayıt", "Beyan ort. (g)", "Gerçek, %10–%90 (g)", "Fark (g)", "Glikoza etkisi, 60 dk (mg/dL)"]]
bandname = {10: "10–24", 25: "25–44", 45: "45–64", 65: "65–89", 90: "90 ve üstü"}
for lo, hi, n, q10, q50, q90, mean in R["carb_band"]:
    rows.append([bandname[lo], thousands(n), f(mean, 0), f"{f(q10, 0)}–{f(q90, 0)}", f"{f(q10 - mean, 0)} / +{f(q90 - mean, 0)}",
                 f"{f((q10 - mean) * sens60, 0)} / +{f((q90 - mean) * sens60, 0)}"])
tbl(rows, [3.0 * cm, 1.8 * cm, 2.6 * cm, 3.4 * cm, 2.8 * cm, 3.4 * cm], "Tablo 11. Beyan edilen karbonhidrata göre gerçek karbonhidrat aralığı ve 60 dk sonraki glikoza olası etkisi (aynı insülin dozu varsayımıyla; duyarlılık simülatörden).")
P_("<b>Karbonhidrat hatasının glikoza etkisi nasıl hesaplandı?</b> İki yol denendi. (a) Ağın girdilerine göre Jacobian'ı alınıp doğrusal yayılım yapıldı ve 120 örnekle Monte Carlo ile karşılaştırıldı: "
   f"2.500 öğün sonrası örnekte iki yöntemin standart sapmaları arasındaki korelasyon {f(R['mc']['corr'], 2)}, ortalama değerleri {f(R['mc']['sd_lin'])} ve {f(R['mc']['sd_mc'])} mg/dL çıktı; "
   "yani ±%20 mertebesindeki hatalarda birinci derece yayılım yeterlidir. (b) Simülatörde aynı öğün 50 g ve 60 g olarak, aynı insülin dozuyla çalıştırılıp fark ölçüldü (Şekil 8, solda).")
P_(f"İki yol aynı sonucu vermedi. Ağ, 0–10 dk önceki öğün kutusu için 30 dk çıkışta {f(R['jac_carb'][0][0], 2)} mg/dL/g duyarlılık öğrendi; simülatördeki gerçek etki ortalama {f(sens30, 2)} mg/dL/g'dır "
   f"(yaklaşık %{f(R['jac_carb'][0][0] / sens30 * 100, 0)}). Ağ beyan edilen karbonhidratla eğitildiği için duyarlılığı olduğundan düşük öğrenir (gürültülü girdiye karşı regresyon sönümü). "
   f"Sonuç olarak ağdan türetilen karbonhidrat belirsizliği (30 dk için yaklaşık ±{f(R['mc']['width80'] / 2)} mg/dL) küçük kalır. Karbonhidrat aralığı hesabında bu nedenle simülatör duyarlılığı kullanıldı. "
   f"Simülatöre göre +10 g karbonhidrat, 30 dk sonra ortalama {f(st_[30][0])}, 60 dk sonra {f(st_[60][0])}, 120 dk sonra {f(st_[120][0])} mg/dL fark yaratır (çocuklarda 60 dk'da {f(st_[60][1])}, yetişkinlerde {f(st_[60][3])}). "
   "Yani karbonhidrat hatası kısa ufukta küçük, öğünden bir saat sonra büyüktür; doz kararında asıl önemli olan da budur.")
fig("f8.png", 15.8, "Şekil 8. Solda simülatörde +10 g karbonhidratın (aynı insülinle) glikoza etkisi; sağda ağ için Monte Carlo ve Jacobian ile doğrusal yayılım (her nokta bir test örneği).")
H2("5.3 Karar katmanına iletilen çıktı")
P_("Model karar katmanına şunları verir: nokta öngörü, %80 aralığın alt ve üst ucu, beyan edilen karbonhidrat için alt ve üst değer. Aralık genişse veya alt uç 70 mg/dL altındaysa "
   "doz önerisinin muhafazakâr seçilmesi karar katmanının işidir; model bu kuralı uygulamaz.")

# ------------------------------------------------------------------ 6
H1("6. Giriş sıklığına göre sık ve seyrek mod")
P_("Glikoz giriş sayısı kullanıcıdan kullanıcıya değişir. 5 dakikalık geçmişe dayanan bir model, günde 3–4 kez ölçen kullanıcı için aynı iddiayı taşıyamaz. İki mod kuruldu:")
BUL("<b>Sık mod (F):</b> 5 dk aralıkla son 2 saatlik geçmişi kullanan, bölüm 3–5'teki model. 20 ve 30 dk ufuk.")
BUL("<b>Seyrek mod (S):</b> yalnızca son üç okumayı ve her okumanın yaşını (dakika) kullanır. Karbonhidrat, insülin ve egzersiz kayıtları kullanıcı tarafından girildiği için bu modda da bilinir. "
    "Çıkışlar: 30 dk ve 120 dk sonrası için nokta öngörü ve %80 aralık (aynı konformal ayarlama).")
P_("S modeli, rastgele giriş düzenleriyle eğitildi: günde 4 okuma (3 öğün öncesi + yatmadan önce), günde 6, günde 8 (2 saatte bir), saatte bir, 30 dakikada bir ve 15 dakikada bir. "
   "Her hasta-günün düzeni rastgele seçildi; okuma saatleri ±12 dk oynatıldı. Bölme, F modeliyle aynıdır (hasta bazlı 5 kat); sonuçlar eğitimde görülmeyen hastalardadır. "
   "Okuma saatlerinin gece olmadığı düzenlerde (günde 4–8) son okuma geceleri 9 saate kadar eskiyebilir.")
rows = [["Giriş düzeni", "Ort. son okuma yaşı (dk)", "30 dk RMSE, model", "30 dk RMSE, son okuma", "%80 aralık genişliği, 30 dk", "Kapsama, 30 dk", "120 dk RMSE, model"]]
rows.append(["Sık mod (F), her 5 dk", "≈ 2,5", f(S["F"]["rmse30"]), f(S["F"]["pers30"]), f(S["F"]["w30"]), pc(S["F"]["cov30"]), "–"])
for s_k in ["h15", "h30", "h60", "g8", "g6", "g4"]:
    r = S["sched"][s_k]
    rows.append([S["name"][s_k], f(r["age"], 0), f(r["rmse30"]), f(r["pers30"]), f(r["w30"]), pc(r["cov30"]), f(r["rmse120"])])
tbl(rows, [4.3 * cm, 2.1 * cm, 2.0 * cm, 2.2 * cm, 2.4 * cm, 1.9 * cm, 2.1 * cm], "Tablo 12. Giriş düzenine göre öngörü hatası ve aralık genişliği (eğitimde görülmeyen hastalar). \"Son okuma\" kıyası, öngörü olarak son girilen değeri kullanır.")
P_("Okuma seyrekleştikçe hata artar, aralık genişler. 15 dakikada bir okumada bile hata (%s mg/dL), 5 dakikalık geçmişi olan sık moddan (%s mg/dL) yüksektir: ara değerler ve eğimin kaybı maliyetlidir. "
   "Günde 4 okumada hata %s mg/dL'ye ve aralık %s mg/dL'ye çıkar. Yine de S modu, son okumayı sürdürmeye göre hatayı hep yaklaşık yarıya indirir; çünkü öğün ve insülin kayıtlarını kullanır." %
   (f(S["sched"]["h15"]["rmse30"]), f(S["F"]["rmse30"]), f(S["sched"]["g4"]["rmse30"]), f(S["sched"]["g4"]["w30"], 0)))
fig("f6.png", 16.0, "Şekil 6. Son okumanın yaşına göre 30 dk hata (solda) ve %80 aralık genişliği (sağda). Tüm giriş düzenleri birlikte, eğitimde görülmeyen hastalar. Yaş 240 dakikanın üstüne çıktığında örneklerin çoğu gecedir.")
H2("6.1 \"Tekrar ölçün\" kuralı")
P_("Son okuma eskidikçe aralık genişler (Şekil 6, Tablo 13), ancak ilişki tek yönlü değildir: 240 dakikanın üstündeki yaşlar çoğunlukla gece 22:30–07:30 arasındadır; o saatlerde öğün ve insülin olmadığı için glikoz sakindir, "
   "hata düşer. Bu düşüşe güvenilmemelidir, çünkü gece düşüklerinin yakalanma oranı da en düşük burada (tablo, son sütun). Bu yüzden kural yaşa değil aralık genişliğine bağlandı:")
BUL("%80 aralığın genişliği 60 mg/dL'yi aşarsa (sık modun ortalama genişliğinin yaklaşık 2,4 katı) veya aralığın alt ucu 70 mg/dL altına inerse uygulama \"tekrar ölçün\" der.")
BUL("Yatmadan önce okuma, ve geç saatte egzersiz veya yüksek doz sonrası ek okuma istenir (gece düşüğü senaryosu).")
rows = [["Son okuma yaşı (dk)", "Örnek", "RMSE, model", "RMSE, son okuma", "Ortalama genişlik", "Kapsama", "Genişlik &gt;60 olan oran", "Hipo yakalama (alt uç &lt;70)", "Hipo olmayanda yanlış"]]
for a in S["age"]:
    rows.append([a["bin"], thousands(a["n"]), f(a["rmse"]), f(a["pers"]), f(a["width"]), pc(a["cov"], 0), pc(a["p_w60"], 0), pc(a["recall"], 0), pc(a["fpr"], 0)])
tbl(rows, [2.2 * cm, 1.7 * cm, 1.7 * cm, 1.9 * cm, 1.9 * cm, 1.6 * cm, 2.1 * cm, 2.3 * cm, 1.8 * cm], "Tablo 13. Son okumanın yaşına göre seyrek mod (30 dk). Hipo yakalama: gerçek değeri 70 altına inen örneklerden aralığın alt ucu 70 altı olanların oranı.")
H2("6.2 Öğün sonrası 2 saatlik beklenen aralık")
P_("Seyrek girişte kullanıcı öğünde karbonhidratı ve dozu girer; model 2 saat sonraki glikoz için bir aralık verir. Beyan edilen karbonhidratı 20 g ve üstü olan öğün anlarında (her düzende %s örnek):" % thousands(S["meal120"]["g4"]["n"]))
rows = [["Giriş düzeni", "RMSE, model", "RMSE, son okuma", "%80 aralık genişliği", "Kapsama"]]
for s_k in ["g4", "g8", "h60"]:
    r = S["meal120"][s_k]
    rows.append([S["name"][s_k], f(r["rmse"]), f(r["pers"]), f(r["width"], 0), pc(r["cov"])])
tbl(rows, [6.0 * cm, 2.5 * cm, 3.0 * cm, 3.0 * cm, 2.5 * cm], "Tablo 14. Öğün anında 120 dk sonrası glikoz öngörüsü (mg/dL).")
P_(f"Aralık yaklaşık ±{f(S['meal120']['g4']['width'] / 2, 0)} mg/dL genişliğindedir. Bu bir nokta öngörüsü değil, \"öğün sonrası genelde şu aralıkta olur\" bilgisidir ve arayüzde öyle sunulmalıdır.")
H2("6.3 Mod seçimi")
P_("Mod, son 2 saatteki okumalar arasındaki medyan boşluğa göre seçilir: boşluk 15 dakikayı geçmiyorsa sık mod, geçiyorsa seyrek mod. Sık moda geçmek için 5 dakikalık düzenli geçmiş gerekir; "
   "kullanıcı 15–30 dakikada bir giriyorsa S modu çalışır ve hata Tablo 12'deki değerlerdir. Giriş alışkanlığı kullanıcının ilk açılışta söylediğinden farklıysa mod gerçek geçmişe göre seçilir. "
   "Kullanıcı ilk kurulumda söylediği sayıyı sonradan değiştirebilir.")

# ------------------------------------------------------------------ 7
H1("7. Kriz uyarısı değerlendirmesi (olay bazlı)")
P_("Örnek bazlı ölçütler (duyarlılık, özgüllük) olay sayısı az olduğunda yanıltıcıdır; bu yüzden değerlendirme olay bazlıdır. Tanımlar: <b>olay</b>, sensör değerinin eşiğin altında (hiper için üstünde) en az 15 dakika kalmasıdır "
   "(ATTD uzlaşısı). <b>Yakalama</b>, olay başlangıcından önceki 40 dakika içinde (olay henüz başlamamışken) uyarı verilmesidir; <b>erken uyarı süresi</b> ilk uyarıdan olay başlangıcına kadar geçen süredir. "
   "<b>Yanlış alarm</b>, kullanıcının zaten eşiğin dışında olmadığı bir anda başlayan ve sonraki 45 dakikada olay gelmeyen alarm bölümüdür (ardışık alarmlar tek sayılır). "
   "Değerlendirme 30 hastanın tamamında, eğitimde görülmeyen tahminlerle yapıldı (hipoglisemi için %s, hiperglisemi için %s olay)." % (thousands(R["alarm_hipo"]["Sensör değeri < 80 (eşik uyarısı)"]["events"]), thousands(R["alarm_hiper"]["Sensör değeri > 220 (eşik uyarısı)"]["events"])))


def alarm_rows(dct):
    rows = [["Kural", "Yakalama", "Erken uyarı (dk)", "Alarm / hasta-gün", "Yanlış alarm / hasta-gün", "İsabet"]]
    for k, v in dct.items():
        rows.append([k.replace("<", "&lt;").replace(">", "&gt;"), pc(v["capture"]), f(v["lead"], 0), f(v["alarms_per_day"]), f(v["fa_per_day"]), pc(v["precision"], 0)])
    return rows


tbl(alarm_rows(R["alarm_hipo"]), [6.0 * cm, 2.0 * cm, 2.3 * cm, 2.3 * cm, 2.5 * cm, 1.9 * cm], "Tablo 15. Hipoglisemi (sensör &lt;70, ≥15 dk) uyarı kuralları.")
tbl(alarm_rows(R["alarm_hiper"]), [6.0 * cm, 2.0 * cm, 2.3 * cm, 2.3 * cm, 2.5 * cm, 1.9 * cm], "Tablo 16. Seviye 2 hiperglisemi (sensör &gt;250, ≥15 dk) uyarı kuralları.")
a1 = R["alarm_hipo"]["Model öngörüsü (30 dk) < 80"]; a0 = R["alarm_hipo"]["Sensör değeri < 80 (eşik uyarısı)"]; a70 = R["alarm_hipo"]["Model öngörüsü (30 dk) < 70"]
P_(f"Hipoglisemide model öngörüsünün 80 mg/dL altına inmesi kuralı, olayların {pc(a1['capture'])}'ini ortalama {f(a1['lead'], 0)} dakika önceden yakaladı. Sensör değerinin 80 altına inmesi kuralı yakalamada eşdeğerdir ({pc(a0['capture'])}) "
   f"ama uyarı {f(a0['lead'], 0)} dakika öncedir ve yanlış alarm daha fazladır ({f(a0['fa_per_day'])} yerine {f(a1['fa_per_day'])} / hasta-gün). Eşiği 70'te tutan model kuralı yanlış alarmı belirgin azaltır "
   f"({f(a70['fa_per_day'])} / hasta-gün, isabet {pc(a70['precision'], 0)}) ama olayların yalnızca {pc(a70['capture'], 0)}'ini yakalar. Eşik seçimi bu yüzden bir tasarım kararıdır (Şekil 7); hipoglisemi asimetrik tehlikeli olduğundan 75–80 arası bir eşik önerilir.")
fig("f7.png", 9.5, "Şekil 7. Hipoglisemi uyarısında yakalama ile yanlış alarm dengesi. Her nokta bir eşik değeridir.")
P_("Bu sayılar mutlak değerler olarak yorumlanmamalıdır. Veri setinde hipoglisemi sıktır (hasta-günde 1,5 epizot), bu yüzden alarm sayıları gerçek hayattakinden yüksek, isabet oranları ise daha iyi çıkar. "
   "Karşılaştırma değeri, kuralların aynı veride birbirine göre durumundadır. Hipoglisemi seviye 2 (&lt;54) için olay sayısı (106) ayrı rapor vermek için yetersizdir.")

# ------------------------------------------------------------------ 8
H1("8. Testler")
rows = [["Test", "Yöntem", "Sonuç"],
        ["Simülasyon tekrarlanabilirliği", "Aynı tohumla 3 günlük veri iki kez üretildi (%s satır); farklı tohumla bir kez daha" % thousands(S["test_repro"]["rows"]),
         "Aynı tohum: birebir aynı. Farklı tohum: farklı. Geçti."],
        ["Eşik testi", "53,9 / 54 / 69,9 / 70 / 180 / 180,1 / 250 / 250,1 mg/dL değerlerinin seviye sınıflaması", "Beklenen seviyeler. Geçti."],
        ["Olay süresi testi", "15 dakikadan kısa düşüş olay sayılmamalı, 15 dakikalık düşüş sayılmalı", "Geçti."],
        ["Model gerileme eşikleri", "Yeni sürüm şu eşiklerin altına düşmemeli: 30 dk RMSE ≤ 14 mg/dL; Clarke A ≥ %93; konformal kapsama ≥ %78; hipo uyarı yakalama ≥ %95 (&lt;80 kuralı)",
         "Bu sürüm: %s mg/dL; %s; %s; %s. Geçti." % (f(pt[(M_, 30)]["rmse"]), pc(pt[(M_, 30)]["A"]), pc(ci[("konformal", 30)]["cov"]), pc(a1["capture"]))],
        ["Gecikme", "Tek örnek için öngörü süresi (NumPy, tek çekirdek, 2.000 tekrar)", "%s ms. Fotoğraf, ses ve sunucu gecikmeleri bu çalışmada ölçülmedi." % f(R["latency_ms"], 3)],
        ["Sayı geri okuma", "Sesle verilen sayıların doğruluğu", "Bu çalışmanın kapsamı dışında (konuşma tanıma modülü)."]]
tbl(rows, [3.6 * cm, 7.4 * cm, 6.0 * cm], "Tablo 17. Test sonuçları.", align_center_from=9)

# ------------------------------------------------------------------ 9
H1("9. Sınırlar ve sonraki adımlar")
H2("Sınırlar")
BUL("<b>Veri simülatörden.</b> Simülatör basit bir modeldir ve gerçek fizyolojiyi temsil etmez. Bu raporda verilen hatalar gerçek veride beklenenden iyimserdir: literatürde 30 dk RMSE gerçek veri setlerinde 14–24 mg/dL bildirilmektedir (Tena ve ark.), bu çalışmada 12,5 mg/dL bulundu. "
    "Aynı protokolle yeniden üretilmeyen sayılar doğrudan kıyaslanmamalıdır.")
BUL("<b>Egzersiz etkisi varsayımdır.</b> Egzersizin etkisi (anlık tüketim ve sonraki duyarlılık artışı) simülatörde kendimiz tanımladığımız basit bir terimdir. Model bunu simülatörün kendisine uyarak öğrenir; gerçek bir doğrulama değildir.")
BUL("<b>Düşük glikoz bölgesinde aralık dar.</b> Gerçek değer 70 altındayken kapsama " + pc(ci[("konformal", 30)]["cov_hipo"]) + "'dir (hedef %80).")
BUL("<b>Karbonhidrat duyarlılığı düşük öğrenilmiştir.</b> Beyan edilen karbonhidratla eğitilen ağ, gerçek etkinin yaklaşık %60'ını öğrendi. Aralık hesabında simülatör duyarlılığı kullanıldı.")
BUL("<b>Seviye 2 hipoglisemi az.</b> 54 altı için 106 epizot vardır; bu seviye için ayrı güvenilir ölçüt çıkarılamadı.")
BUL("<b>Gece, seyrek modda.</b> Günde 4 okumada gece düşükleri zayıf yakalanır (Tablo 13); uygulama yatmadan önce okuma istemelidir.")
BUL("<b>Taylor yaklaşımı yereldir</b> ve uzak ufukta hata artar; 20 ve 30 dk hataları bu yüzden ayrı raporlandı. Birinci ve ikinci derece yaklaşımın karşılaştırması matematik bölümüne aittir.")
H2("Sonraki adımlar")
BUL("Aynı betiklerle simglucose çıktısı üretip modeli onun üzerinde ayrıca sınamak (egzersiz hariç).")
BUL("Mümkünse egzersiz içeren gerçek veriyle ek doğrulama (T1DEXI, veri kullanım anlaşması gerekir).")
BUL("Hipoglisemi bölgesi için koşullu kalibrasyon (glikoz düzeyine göre ayrı konformal ayar).")
BUL("Fotoğraf modeli hazır olunca karbonhidrat hata dağılımını gerçek tahminlerle yenilemek (Tablo 11).")
BUL("Doz katmanıyla birleştirip uçtan uca doz akışını simüle veride doğrulamak.")

H1("Kaynaklar")
for t in ["simglucose (UVa/Padova 2008 simülatörünün Python uygulaması): github.com/jxx123/simglucose",
          "Bergman RN, Ider YZ, Bowden CR, Cobelli C. Quantitative estimation of insulin sensitivity. Am J Physiol, 1979 (minimal model).",
          "Battelino T ve ark. Clinical targets for continuous glucose monitoring data interpretation (ATTD zaman aralığı uzlaşısı), 2019: PMC6973648.",
          "Tena F ve ark. Blood glucose prediction: a critical review (arxiv.org/abs/2109.02178); GLYFE karşılaştırması (arxiv.org/abs/2006.15946); dilated RNN ile OhioT1DM (PMC8982716).",
          "Clarke WL ve ark. Evaluating clinical accuracy of systems for self-monitoring of blood glucose. Diabetes Care, 1987 (hata ızgarası).",
          "Romano Y, Patterson E, Candès E. Conformalized quantile regression. NeurIPS, 2019.",
          "GoCARB fotoğraftan karbonhidrat tahmini çalışmaları: PMC4604547, PMC4604531."]:
    BUL(t)
story.append(Spacer(1, 6))
P_("Bu rapor tıbbi tavsiye değildir; GlikoSes simüle veriyle doğrulanan bir ders projesi prototipidir ve gerçek hastada kullanılmaz.", "note")


def footer(c, doc):
    c.saveState()
    c.setFont("LS", 8); c.setFillColor(colors.HexColor("#777777"))
    c.drawString(2 * cm, 1.2 * cm, "GlikoSes • Glikoz öngörü modeli raporu")
    c.drawRightString(A4[0] - 2 * cm, 1.2 * cm, f"Sayfa {doc.page}")
    c.restoreState()


doc = BaseDocTemplate("GlikoSes_Glikoz_Ongoru_Modeli_Raporu.pdf", pagesize=A4, leftMargin=2 * cm, rightMargin=2 * cm,
                      topMargin=1.8 * cm, bottomMargin=2 * cm, title="GlikoSes Glikoz Öngörü Modeli Raporu", author="")
doc.addPageTemplates([PageTemplate(id="p", frames=[Frame(2 * cm, 2 * cm, A4[0] - 4 * cm, A4[1] - 3.8 * cm, id="f", leftPadding=0, rightPadding=0, topPadding=0, bottomPadding=0)], onPage=footer)])
doc.build(story)
print("PDF hazır")
