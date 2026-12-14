# HISTORICAL WAR – TARİHÎ ASKERLER (Prototip 0.1)

Godot Engine 4.7.2 · GDScript · Android hedefli · Osmanlı demosu

## Bilgisayarda açıp oynamak
1. godotengine.org adresinden **Godot 4.7.2 (Standard)** sürümünü indir, zip'i aç.
2. Bu klasörü (HistoricalWar) masaüstüne çıkar.
3. Godot'u aç → **Import (İçe Aktar)** → bu klasördeki `project.godot` dosyasını seç → **Import & Edit**.
4. İlk açılışta Godot sesleri ve dosyaları içe aktarır (birkaç saniye).
5. Sağ üstteki **▶ (F5)** düğmesine bas. Ana menü açılır → **SAVAŞA BAŞLA**.

## Kontroller
| Telefon | Bilgisayar |
|---|---|
| Ekranın sol yarısında parmağı sağa-sola kaydır | A / D veya ok tuşları (fareyle sürüklemek de olur) |
| ATEŞ düğmesi (basılı tutunca seri) | Boşluk / F |
| DOLDUR | R |
| SİLAH (tüfek ↔ kubur tabanca) | Tab / 1 |
| TOP ATIŞI (gösterge dolunca) | Q / E |
| II (duraklat) | Esc / P |

## Bu prototipte ÇALIŞANLAR (test edildi)
- Birinci şahıs kamera, sürekli ileri koşu, koşu sallanması, ayak sesleri, kamera sarsıntısı
- Sağa-sola kaçma (dokunmatik kaydırma + klavye)
- Yeniçeri tüfeği ve kubur tabanca: fişek sayısı, dolum animasyonu, geri tepme, namlu alevi, barut dumanı, mermi izi, silah değiştirme
- Into the Dead tarzı nişan yardımı (ortaya yakın düşmana kayar), kafadan vuruş (miğfer fırlar, 2,6 kat hasar)
- 5 düşman türü: Piyade, Hafif asker, Kıdemli asker, Ağır zırhlı (zırhtan kıvılcım sekmesi), Kumandan
- Düşmanlar her seferinde farklı renk/kıyafet/miğfer/silah/boy ile üretilir
- Vurulunca sarsılma ve yavaşlama, ölünce geriye/yana düşme
- Osmanlı TOP ATIŞI: arkadaki batarya ateş eder, gülleler ıslıkla düşer, patlar, öndeki bütün düşmanları temizler
- Sonsuz savaş alanı: toprak yol, çimen, ağaçlar, ordugâh çadırları, toplar, kırık arabalar, kazıklar, sancaklar, kamp ateşleri, duman sütunları, uzak top atışları
- Gün batımı ışığı, sis, gölgeler, közler ve kül
- Zorluk ilerledikçe artar (daha sık ve daha güçlü düşmanlar)
- Akçe kazanma, silah geliştirme, rekor, kayıt (user://save.json)
- Ayarlar: grafik kalitesi (Düşük/Orta/Yüksek), performans modu, ses, kaydırma hassasiyeti

## HENÜZ OLMAYANLAR (dürüst liste)
- Asker ve silah modelleri koddan oluşturulmuş **yer tutucu** modellerdir; gerçekçi taranmış/çizilmiş 3D modeller değildir. Gerçekçi model gelince sadece `scripts/characters/humanoid.gd` ve `weapon_model_builder.gd` değişecek, oyunun geri kalanı aynen çalışır.
- Sesler bilgisayarla sentezlendi (tüfek, top, patlama, mehter davulu, savaş ortamı). Asker naraları/insan sesleri yok.
- Roma, Mısır, Orta Asya Türkleri, Arap orduları ve Dünya Savaşları menüde "Yakında" görünür, oynanamaz.
- APK henüz derlenmedi (Aşama 10).

## Klasör yapısı
```
scripts/autoload/   GameState (kayıt, ayarlar), EraDatabase (dönemler, düşman türleri), AudioManager (sesler)
scripts/data/       WeaponDatabase (silah değerleri)
scripts/player/     Player (koşu, kamera, can, nişan yardımı)
scripts/weapons/    Weapon (ateş, dolum, efektler), WeaponModelBuilder (silah + eller)
scripts/enemies/    Enemy (yapay zekâ, hasar, ölüm), EnemySpawner (zorluk, düşman üretimi)
scripts/characters/ Humanoid (asker modeli + animasyonlar)
scripts/world/      WorldGenerator (sonsuz harita), PropLibrary (nesneler), EnvironmentBuilder (ışık/sis), Mats, MeshMerger
scripts/effects/    Effects (duman, kan, patlama, toz, kıvılcım)
scripts/specials/   SpecialAttack (temel), OttomanCannon (top atışı)
scripts/ui/         HUD (oyun arayüzü, dokunmatik düğmeler), main_menu
scripts/game/       game.gd (her şeyi bir araya getiren yönetici)
shaders/            zemin ve çimen shader'ları
assets/audio/       ses dosyaları (aynı isimli .wav koyarak değiştirilebilir)
tests/              otomatik test ve önizleme (oyunda kullanılmaz)
```
