---
name: implement-slice
description: Bir milestone'u disiplinli şekilde uygula — plan, dosya listesi, implement, test, change report. Karanlık Vardiya'da yeni bir sistem/level/feature dilimine başlarken kullan.
---

# /implement-slice — Ana geliştirme döngüsü

Bu proje tek promptta tüm kampanyayı üretmez. Her dilim aynı beş adımdan geçer.

## Adım 1 — Oku, varsayma

1. `CLAUDE.md` ve ilgili `docs/` dosyalarını oku.
2. Dokunacağın alandaki **mevcut kodu** oku.
3. `./tests/run_tests.sh` çalıştır — başlangıç durumunu ölç. Kırık bir şey varsa önce onu raporla.

Mevcut kodun ne kadarının gerçekten çalıştığını **test ederek** öğren; varsayma.

## Adım 2 — Dosya bazlı implement planı

Kod yazmadan önce şu formatta plan çıkar:

```
## Kapsam
<tek paragraf: bu dilim ne yapıyor, ne YAPMIYOR>

## Yeni dosyalar
- path — sorumluluk

## Değişecek dosyalar
- path — ne değişecek, hangi API kırılacak

## Veri (.tres)
- path — hangi alanlar

## Testler
- path — hangi kriteri kanıtlıyor

## Riskler
- <risk> → <azaltma>
```

Plan dışına çıkma. Kapsam büyüyorsa dur, yeni dilim aç.

## Adım 3 — Uygula

- Yeni framework ekleme; mevcut sözleşmeleri kullan.
- `.claude/rules/godot-style.md` kurallarına uy.
- Büyük/riskli refactor öncesi **checkpoint commit**.
- Oyuncuya görünen metni koda gömme.

## Adım 4 — Test et

Her alt sistemden sonra ilgili suite:

| Değişen alan | Çalıştır |
| --- | --- |
| Puzzle | `/verify-puzzle` |
| Level / room graph | `./tests/run_tests.sh room_graph` + `traversal` |
| Save şeması | `./tests/run_tests.sh save` |
| Progression / unlock | `./tests/run_tests.sh progression` |
| Herhangi bir şey | `./tests/run_tests.sh` (tamamı) |

**Bir test FAIL ise "tamamlandı" deme.** Kök nedeni bul, düzelt, testi yeniden çalıştır.

## Adım 5 — Change report

```
## Tamamlanan
## Eklenen dosyalar
## Değişen dosyalar / API
## Test sonucu (suite adı → PASS/FAIL, sayı)
## Bilinen limitler
## Teknik borç
## Sonraki adım
```
