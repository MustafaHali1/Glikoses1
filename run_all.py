"""Tüm hattı sırayla çalıştırır. Kullanım:  python run_all.py   (bu klasörden)"""
import subprocess, sys, time
adimlar = [["uret.py"], ["train_F.py", "0", "1", "2", "3", "4"], ["train_S.py", "0", "1", "2", "3", "4"],
           ["analyze_F.py"], ["analyze_S.py"], ["figs.py"], ["build_pdf.py"]]
for a in adimlar:
    t = time.time(); print(">>", " ".join(a), flush=True)
    subprocess.run([sys.executable, *a], check=True)
    print(f"   bitti ({time.time() - t:.0f} sn)", flush=True)
print("Tamam: GlikoSes_Glikoz_Ongoru_Modeli_Raporu.pdf oluştu.")
