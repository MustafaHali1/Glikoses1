# GlikoSes — Matematiksel Çekirdek (BLMS405 Ara Sunum)

**İstanbul Gedik Üniversitesi — BLMS405 Yapay Zekanın Matematiksel Temelleri** dersi ara sunumu için geliştirilmiş **GlikoSes** projesinin fizyolojik glikoz tahmin çekirdeği, türev doğrulama testleri, interaktif sunum defteri ve rapor dokümantasyonu.

> **Önemli Kapsam ve Etik Kurallar**
> - **Sensör / optik ölçüm yoktur:** Tüm girdiler ($G_0$, $CHO$, $E$, $u$) kullanıcı tarafından elle veya sesli/metinsel ayrıştırma üzerinden girilir.
> - **İnsülin dozu önerisi kesinlikle yoktur:** İnsülin dozu $u$, modele kullanıcının girdiği bir veridir. Sistem yalnızca kısa vadeli glikoz tahmini ve bilgilendirme amaçlı hipoglisemi ($<70\text{ mg/dL}$) / hiperglisemi ($>180\text{ mg/dL}$) risk uyarısı üretir.

---

## Proje Yapısı

```text
mustafa_kod_yeri/
├── README.md                         # Kurulum, test ve çalıştırma rehberi
├── EYLEM_PLANI.md                    # Çalışma ve görev planı
├── pytest.ini                        # Pytest Python yolu ayarları
├── requirements.txt                  # Sabitlenmiş Python bağımlılıkları
├── docs/
│   └── model_varsayimlari.md         # Görev 5 & 17 fizyolojik model ve MET-saat dokümanı
├── glikoses_math/
│   ├── __init__.py                   # Paket arayüzü dışa aktarımları
│   ├── model.py                      # G(t) fizyolojik model, zaman türevleri, egzersiz dönüştürücü
│   ├── turevler.py                   # SymPy sembolik gradyan, zincir kuralı, Jacobian, duyarlılık
│   ├── taylor.py                     # 1. ve 2. derece çok değişkenli ve zamansal Taylor yaklaşımı
│   ├── kriz.py                       # Hessian matrisi, özdeğerler, G''(t) eğrilik ve kriz uyarısı
│   └── belirsizlik.py                # Jacobian kovaryans yayılımı, %95 güven bandı, Monte Carlo
├── tests/
│   └── test_math.py                  # Sembolik=sayısal, zincir, Taylor, Hessian, kriz testleri
├── notebooks/
│   └── demo.ipynb                    # Sunum için çalıştırılmış grafikli interaktif Jupyter Notebook
└── rapor/
    ├── mustafa_bolumu.md             # Ara sunum raporu ve slaytlar için akademik metin
    └── sekiller/                     # Sunum ve rapor için yüksek çözünürlüklü PNG grafikler
```

---

## Kurulum ve Ortam Hazırlığı

Proje Python `3.12` (veya `3.10+`) üzerinde yerel sanal ortam (`.venv`) ile çalışır:

### Windows (PowerShell)

```powershell
# 1. Sanal ortam oluştur (henüz oluşturulmadıysa)
python -m venv .venv

# 2. Bağımlılıkları yükle
.\.venv\Scripts\pip.exe install -r requirements.txt
```

### Linux / macOS

```bash
python3 -m venv .venv
./.venv/bin/pip install -r requirements.txt
```

**Ana Bağımlılıklar:** `numpy`, `sympy`, `matplotlib`, `pytest`, `nbformat`, `nbconvert`, `ipykernel`.

---

## Testleri Çalıştırma

Tüm matematiksel doğrulama testlerini (sembolik-sayısal gradyan uyumu, zincir kuralı, Jacobian, Taylor yakınsaması, Hessian simetrisi, kriz senaryoları ve Monte Carlo belirsizlik kontrolü) çalıştırmak için:

```powershell
.\.venv\Scripts\pytest.exe -v
```

*(Alternatif olarak: `.\.venv\Scripts\python.exe -m pytest -v`)*

---

## Demo Notebook'u Çalıştırma

Sunum grafiklerini ve sayısal çıktıları incelemek veya yeniden üretmek için:

```powershell
# Jupyter Notebook ile açmak için:
.\.venv\Scripts\python.exe -m jupyter notebook notebooks/demo.ipynb
```

Veya komut satırından baştan sona çalıştırıp kaydetmek için:

```powershell
.\.venv\Scripts\python.exe -m jupyter nbconvert --to notebook --execute --inplace notebooks/demo.ipynb
```

---

## Hızlı Python Kullanım Örneği

```python
from glikoses_math import (
    egzersiz_met_saat_hesapla,
    f_ufuk,
    kriz_riski_tespiti,
    duyarlilik_analizi,
)

# 30 dk orta tempolu yürüyüş -> 2.0 MET-saat
e = egzersiz_met_saat_hesapla(30, "orta")

# 60 dk sonra tahmini kan glikozu
g_60 = f_ufuk(cho=60.0, e=e, u=4.0, g0=120.0, t=60.0)
print(f"t=60 dk Tahmini Glikoz: {g_60:.2f} mg/dL")

# Bilgilendirme amaçlı hipo/hiper kriz riski taraması
rapor = kriz_riski_tespiti(g0=90.0, cho=15.0, e=3.5, u=2.0)
print(rapor["durum"], rapor["uyari_mesajlari"][0])
```
