# CLAUDE.md — KARANLIK VARDİYA: TESİS 17

> Bu dosya projenin sürekli bağlamıdır. Her oturumda önce bu dosya, sonra `docs/` okunur.
> Kaynak sözleşme: **Project Bible v1.0 (24 Ağustos 2026)** — `docs/` altına parçalanmış hâli tek doğru kaynaktır.

## 1. Tek cümlelik vizyon

Gece 02:17'de tamamen kapanan akıllı bir endüstriyel tesiste panoları bulup onar, katları yeniden hayata
döndür ve sana yardım ettiğini söyleyen sistemin aslında neden yeniden açılmak istediğini keşfet.

Tür: Godot 4.x hedefli **sinematik 2D bulmaca-keşif** oyunu. Savaş yoktur.

## 2. DEĞİŞMEZ TASARIM KURALLARI (non-negotiable)

1. Oyun savaş odaklı değildir; **keşif + rota planlama + pano bulmacası** ana deneyimdir.
2. Her required level **tüm oynanabilir karakterlerle** bitirilebilir. Karakter yetenekleri shortcut /
   diagnostic sağlar; required puzzle çözümünü asla otomatikleştirmez.
3. **Pano generator'ı, validator PASS olmadan runtime'a puzzle veremez.** `PuzzleService` tek kapıdır.
4. Kritik bug tanımı: çözümsüz puzzle, başlangıçta kısa devre, required gate softlock'u.
5. **Türkçe birincil dildir.** Oyuncuya görünen tüm metin Türkçe ve veri/resource üzerinden gelir.
   **Kod sembolleri (sınıf, değişken, fonksiyon, dosya, sinyal, id) İngilizce'dir.**
6. Placeholder art ile sistem kurulabilir; **gameplay ve collision asla art asset'e gömülmez.**
   Collision ve room graph ayrı authored data'dır; görselden collision türetilmez.
7. Her büyük sistem **test edilebilir** ve mümkün olduğunca **data-driven** olmalıdır.
8. Zorluk = daha fazla sistem kombinasyonu + daha az teşhis yardımı. Asla haksız rastgelelik,
   okunmayan görsel tuzak veya rastgele ölüm değildir.
9. Dünya bulmacanın parçasıdır: her ana pano gerçek bir kapı/asansör/makine/soğutma/güvenlik
   sistemini değiştirir. Pano ayrı bir mini oyun gibi durmaz.

## 3. RESET KURALI — eski HTML prototipleri

Eski HTML/Canvas prototipleri **yalnızca referans ve deney notudur**. Kod, veri modeli veya API
**port edilmez**. Godot sistemleri bu belgelerdeki sözleşmeye göre sıfırdan kurulur.

## 4. Godot sürümü ve komutlar

- Hedef motor: **Godot 4.3** (`gl_compatibility` renderer, headless CI uyumlu).
- Bu ortamda executable: `godot` (`/opt/godot/godot`). Yoksa `tools/install_godot.sh` çalıştır.

```bash
# Headless boot / parse smoke (editör import + proje açılışı)
godot --headless --path . --quit-after 2

# Tüm otomatik testler (tek giriş noktası)
./tests/run_tests.sh

# Tek suite
godot --headless --path . --fixed-fps 60 -s tests/test_runner.gd -- --suite=traversal
```

Test runner çıkış kodu: `0 = PASS`, `1 = FAIL`. CI ve Stop hook bu kodu kullanır.

## 5. Repository yapısı ve klasör rolleri

| Yol | Rol |
| --- | --- |
| `project.godot` | Motor config: autoload, input map, physics layer, çözünürlük. |
| `docs/` | Project Bible'ın parçalanmış hâli. Tasarım kararlarının tek kaynağı. |
| `.claude/` | rules / skills / agents / settings — Claude Code çalışma altyapısı. |
| `assets/` | Sanat, ses, font. Lisans kaydı `assets/manifest.md`. |
| `data/` | `.tres` resource'lar: characters, difficulty, puzzles, levels, rooms, narrative, world. |
| `scenes/` | boot, player, world, rooms, interactables, puzzle, ui, vfx sahneleri. |
| `scripts/` | autoload, player, world, puzzle, progression, narrative, util GDScript'leri. |
| `tests/` | puzzle, save, progression, smoke suite'leri + headless runner. |

**Kural:** `scenes/` içindeki bir sahne yalnızca `scripts/` içindeki bir script'e bağlanır; script gövdesi
`.tscn` içine gömülmez. Veri `.tres` içinde, davranış `.gd` içinde, kompozisyon `.tscn` içinde durur.

## 6. Test politikası (zorunlu kalite kapıları)

1. **Puzzle:** Yeni/değişen tile, generator veya solver kuralı → `verify-puzzle` çalışmadan merge yok.
   Validator olmadan hiçbir puzzle feature "done" değildir.
2. **Softlock:** LevelDefinition değişti → room graph reachability testi. Required panel, kendi açtığı
   kapının arkasında olamaz.
3. **Save:** Şema değişti → migration testi + round-trip testi.
4. Her faz sonunda: headless boot smoke + tüm test suite.
5. **Bir test FAIL ise "tamamlandı" denmez.** Kök neden bulunur, düzeltilir, test yeniden çalışır.

## 7. Faz disiplini

Faz kabul kriterleri (`docs/QA_PLAN.md`) tamamlanmadan sonraki faza geçilmez. Tek promptta tüm
kampanya üretilmeye çalışılmaz. Faz sırası:

`Faz 0 Bootstrap → Faz 1 Player+Room Shell → Faz 2 Puzzle Core → Faz 3 World Reactivation →
Faz 4 Narrative Slice → Faz 5 Art/Animation → Faz 6 Chapter 1 Vertical Slice → Faz 7-9`

## 8. Geliştirme disiplini

- Her milestone başında: mevcut kodu oku → **dosya bazlı implement planı** yaz → scope dışına çıkma.
- Her milestone sonunda: değişen dosyalar, değişen API, test sonucu, bilinen limit, sonraki adım.
- Bir sistem çalışmadan görsel polish'e geçme.
- Büyük refactor öncesi **checkpoint commit**.
- Generated/temp asset ve import cache Git'e girmez (`.gitignore` ilk gün kuruldu).
- Commit mesajı İngilizce, imperative mood, faz etiketli: `phase1: add elevator interaction`.

## 9. Kod stili özeti

Ayrıntı: `.claude/rules/godot-style.md`.

- `class_name` PascalCase, dosya adı snake_case (`player_controller.gd` → `class_name PlayerController`).
- Statik tip zorunlu: `func move(delta: float) -> void:`.
- `@export` ile data-driven; magic number yerine `.tres` alanı.
- Sinyal isimleri geçmiş zaman: `panel_repaired`, `room_entered`.
- Oyuncuya görünen string'ler kod içinde hard-code edilmez → `data/narrative/` veya resource alanı.

## 10. Mevcut durum (güncel tut)

- **Faz 0: TAMAM** — repo, docs, .claude, Godot 4.3 headless doğrulandı.
- **Faz 1: TAMAM** — Player (walk/climb/interact/repair/elevator), RoomBase + room graph,
  5 odalı traversal test level, checkpoint, camera rig, placeholder art.
- **Faz 2: SÜRÜYOR** — Adım 1-2 tamam (`docs/PHASE2_PLAN.md`).
  - `CircuitSimulation` **çok adımlı gerçek enerji simülasyonu** yapar: wire / source / target /
    switch / diode / ground / **relay / fuse / capacitor**. Röle kontrol hattı, kondansatör şarj
    gecikmesi ve sigorta arıza koruması modellenmiştir.
  - Simülasyon bütçe içinde kararlı hale gelmezse `unstable` işaretlenir ve validator panoyu
    **reddeder** — tahmin üretilmez.
  - `PuzzleValidator` gerçek kontroller yapar: topoloji, `starts_solved`, `starts_in_short_circuit`,
    canonical çözümün gerçekten çözdüğü, ve sınırlı BFS ile `minimum_actions`.
  - `PuzzleGenerator` bilinçli **stub**'tır (Faz 2). `PuzzleService` tek kapıdır ve
    doğrulanmamış puzzle yerine `null` döner — asla "belki çözülür" ile geçmez.
  - Plan: `docs/PHASE2_PLAN.md`. Corpus harness hazır: `./tests/run_tests.sh puzzle --corpus=N`.

### Faz 0 + Faz 1 kabul durumu

| Kriter | Durum | Kanıt |
| --- | --- | --- |
| Headless açılış | ✅ | `godot --headless --path . --quit-after 120` — hatasız |
| Parser/script/resource error yok | ✅ | `scene_integrity` (90 kontrol) |
| Walk / Climb / Door / Elevator | ✅ | `traversal` (69 kontrol) |
| 5 oda softlock'suz | ✅ | `room_graph` + `traversal` |
| Gameplay art'a bağımlı değil | ✅ | `traversal` → `art_independence` geçişi |
| Toplam | ✅ | 8 suite, 347 kontrol, 0 hata |
