# Rule — Asset Policy

## 1. Gameplay asset'ten bağımsızdır (değişmez)

- **Collision ve room graph ayrı authored data'dır** (`data/rooms/*.tres`). Görselden collision
  türetilmez, çıkarılmaz, tahmin edilmez.
- Görsel katman yalnız `VisualRoot` / `Visual` node'ları altında yaşar.
- Bir sahnenin tüm `VisualRoot` node'ları silinse bile traversal testleri PASS vermelidir.
  Bu iddia `tests/smoke/test_traversal.gd` içindeki `art_independence` adımıyla **çalışma anında**
  kanıtlanır.

## 2. Placeholder politikası

Faz 1-4: tüm görseller runtime'da çizilen primitive'ler (`scripts/util/placeholder_visual.gd`).
Diskte asset dosyası yok → `assets/manifest.md`'de kayıt gerektirmez.

Placeholder renk kodu **bilgi taşır**, dekor değildir:

| Renk | Anlam |
| --- | --- |
| Koyu grafit | Solid / collision |
| Amber `#f0a53c` | Etkileşilebilir servis öğesi |
| Cyan `#3cc8f0` | Dikey bağlantı |
| Yeşil `#5ad07a` | Açık / restored |
| Kırmızı `#d0503c` | Kilitli / offline |

## 3. Lisans kaydı

Repository'ye giren **her** sanat/ses/font dosyası `assets/manifest.md` içine kaydedilir:
yol, tip, kaynak, lisans, üretildiği faz. **Kaydı olmayan asset merge edilmez.**

## 4. Git'e girmeyecekler

- `.godot/`, `.import/` — import cache
- Generated/temp asset, export çıktısı, build klasörü
- Kaynak dosyası olmayan (PSD/Aseprite kaynağı kayıp) final asset

## 5. Faz 5 geçiş kuralı

Gerçek sprite/environment asset'leri geldiğinde:

1. Asset `assets/manifest.md`'ye kaydedilir.
2. Yalnız `VisualRoot` içeriği değişir.
3. Collision / gameplay / room graph data'sına **dokunulmaz**.
4. Tüm regression suite tekrar PASS vermelidir. Vermezse art entegrasyonu geri alınır.

## 6. Stil kuralı

Başka bir oyunun sanat stili kopyalanmaz. Referanslardan yalnız **kompozisyon ilkeleri** alınır:
ölçek oranı, katman derinliği, odak hiyerarşisi.
