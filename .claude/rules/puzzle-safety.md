# Rule — Puzzle Safety (devredışı bırakılamaz)

> Bu kural Project Bible'ın en kritik teknik şartıdır. İhlali **kritik bug**'dır.

## 1. Tek kapı

Runtime'ın puzzle almasının **tek** yolu:

```gdscript
var puzzle := PuzzleService.request_puzzle(request)
```

`PuzzleService` dışında hiçbir yer `PuzzleGenerator` veya `CircuitPuzzleDefinition.new()` sonucunu
doğrudan sahneye veremez. Bu kural test ile korunur: `tests/puzzle/test_puzzle_service_gate.gd`.

## 2. Zincir

```
generate → scramble → validate → score difficulty → expose
```

- Generator **çözülmüş** durumdan üretir, sonra scramble eder.
- Scrambler yalnız **state** değiştirir; topology'yi bozmaz.
- Validator PASS vermeden puzzle sahneye çıkmaz.
- Validator FAIL ederse **seed discard edilir**, yeni seed denenir.
- `max_attempts` tükenirse `null` döner, yüksek sesle hata loglanır ve **sahne puzzle'sız açılmaz**.

> "Runtime'da belki çözülür" yaklaşımı yasaktır.

## 3. Validator'ın kontrol etmek zorunda olduğu şeyler

| Kontrol | Fail = |
| --- | --- |
| En az bir valid solution var | Çözümsüz puzzle — **kritik bug** |
| Başlangıç state'i çözülmüş değil | Otomatik win |
| Başlangıç state'i kısa devre değil | Başlangıçta kısa devre — **kritik bug** |
| Tüm target'lar topolojik olarak ulaşılabilir | Ulaşılamaz hedef |
| `minimum_actions` zorluk bandı içinde | Yanlış zorluk |

## 4. Kritik bug tanımı

1. Çözümsüz puzzle
2. Başlangıçta kısa devre
3. Required gate softlock'u

Bu üçünden biri varsa release yoktur, "done" yoktur, sonraki faza geçiş yoktur.

## 5. Merge şartı

Yeni veya değişen tile / generator kuralı / solver kuralı → `/verify-puzzle` çalıştırılmadan merge yok.
Faz 2 kabul kriteri: **≥10.000 seeded puzzle, fail = 0.**

## 6. Zorluk ≠ haksızlık

Zorluk artışı şu demektir: daha fazla sistem kombinasyonu, daha az teşhis yardımı, daha karmaşık rota.
Şu **değildir**: çözümsüz puzzle, okunmayan görsel tuzak, rastgele ölüm, gizli kural.
