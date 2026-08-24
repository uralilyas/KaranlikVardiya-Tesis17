# Asset Manifest

Bu dosya projedeki her sanat/ses/font asset'inin kaynağını ve lisansını kayıt altına alır.
**Kural:** kaynağı ve lisansı burada kayıtlı olmayan asset repository'ye eklenmez
(`.claude/rules/asset-policy.md`).

| Asset | Yol | Tip | Kaynak | Lisans | Faz |
| --- | --- | --- | --- | --- | --- |
| (yok) | — | — | — | — | — |

## Placeholder politikası

Faz 1-4 boyunca tüm görseller **runtime'da çizilen primitive placeholder**'lardır
(`scripts/util/placeholder_visual.gd`). Diskte asset dosyası tutulmaz, dolayısıyla bu tabloda
kayıt gerektirmezler. Placeholder'lar yalnızca `VisualRoot` altında yaşar; collision, room graph ve
etkileşim alanları placeholder'dan **bağımsız** authored data'dan üretilir.

Faz 5'te gerçek sprite-sheet ve environment asset'leri geldiğinde:

1. Asset bu tabloya kaydedilir (kaynak + lisans + üretim yöntemi).
2. `VisualRoot` içeriği değiştirilir.
3. Collision / gameplay data'ya **dokunulmaz**; regression suite tekrar PASS vermelidir.
