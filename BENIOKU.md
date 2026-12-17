# HISTORICAL WAR – TARİHÎ ASKERLER (Sürüm 0.4)

Godot Engine 4.7.2 · GDScript · Android ve iPhone

## Sürüm 0.4'te neler değişti?
- Atlı ve piyade hücumları (Yeniçeri hücumu, piyade hücumu, toplu atlı hücumu, hilal, ani baskın) belirgin şekilde yavaşlatıldı.
- Şahi top / topçu / mancınık küçük ekranı artık sağ altta, ATEŞ düğmesinin hemen solunda; açıkken taktik göstergesi gizlenir.
- Dil seçimi yalnızca Ayarlar'da. Varsayılan dil Türkçe; Türkçe seçilince oyun tamamen Türkçe olur (0.3'teki hata düzeltildi).
- Silah sesleri gerçek kayıtlardan yapıldı: ABD Milli Park Servisi'nin tarihî tüfek ve top gösterisi kayıtları (kamu malı) ve OpenGameArt "Gunshots" kara barut kayıtları (CC0). Fitil/çakmak ateşleme tıkırtısı ve açık arazi yankısı eklendi. Üretici: tools/real_guns.py
- Asker sesleri yeniden üretildi: sertleştirme kaldırıldı, her dilde birkaç farklı ses kullanılıyor.

## Sürüm 0.3'te neler değişti?
- Kamera yeniden **birinci şahıs** (varsayılan). Arkadan görünüm Ayarlar'da hâlâ seçilebilir.
- Atlı hücum taktiklerinde atlar daha yavaş ve görünür ilerliyor.
- Silah sesleri silaha göre ayrıldı: fitilli tüfek, çakmaklı tüfek, yivli tüfek, tabanca, şahi top.
- Her milletin askerleri kendi dilinde konuşuyor (Gemini anahtarı yoksa Microsoft sinir ağı sesleriyle üretilir).
- Yatay ekranda taşan menüler düzeltildi (karakter ekranı, bölüm listesi, ayarlar).
- **İngilizce dil desteği**: ana menüde ENGLISH/TÜRKÇE düğmesi ve Ayarlar'da "Dil / Language". Telefon dili Türkçe değilse oyun ilk açılışta İngilizce başlar.
- Şahi top, top bataryası ve mancınık atışları artık ana ekranda görünmez; sağ altta açılan küçük ekranda izlenir.

## Sürüm 0.2'de neler var?

### Medeniyetler ve çağlar (6 × 3 = 18 dönem)
| Medeniyet | İlk Çağ | Orta Çağ | Yeni Çağ |
|---|---|---|---|
| Türkler | Orta Asya Türkleri | Selçuklular | Osmanlılar (eski demo, aynen korundu) |
| Araplar | Eski Arap Kabileleri | Emevî ve Abbâsî Orduları | Sa'dî Fas Ordusu |
| Fransızlar | Galyalılar | Fransa Krallığı | Fransız Ordusu |
| İngilizler | Britonlar | İngiltere Krallığı | Britanya Ordusu |
| İtalyanlar | Roma | İtalyan Şehir Devletleri | İtalyan Orduları |
| Almanlar | Cermen Kabileleri | Kutsal Roma-Cermen İmp. | Alman Devletleri ve Prusya |

- Her dönemin 4 kademeli birliği var (ör. Çeri → Alp → Tarkan → Bey; Türkmen Atlısı → Uç Akıncısı → Gulam → Emir; Osmanlı: Sipahi → Yeniçeri → Çorbacı → Ağa). Bazı birlikler atlıdır.
- Her dönemin kendi kıyafetleri, miğferleri, kalkanları ve silahları var (toplam 116 silah).
- Normal oyunda Türklerin üç çağı açık. Diğer medeniyetlerde İlk Çağ açık; bir sonraki çağ, önceki çağın ilk bölümü kazanılınca açılır.

### Tarihsel savaş bölümleri (44 bölüm)
Her bölümün kendi haritası (bozkır, çöl, kızıl kayalık, orman, dağ geçidi, karlı ova…), kendi düşman ordusu ve zafer hedefi (metre) var. Örnekler: Baideng, Herat, Talas, Dandanakan, Malazgirt, Miryokefalon, Mohaç, Niğbolu, Çaldıran, Yermük, Kadisiye, Hıttîn, Gergovia, Alesia, Hastings, Crécy, Agincourt, Zama, Teutoburg, Lechfeld, Grunwald, Austerlitz, Waterloo, Leuthen…
Hedef geçilince "ZAFER!" yazar, bonus akçe verilir, sonraki bölüm açılır; oyun sonsuz koşu olarak devam eder.

### Düşmanlar
26 farklı ordu. Yeni düşman türleri: okçu / arbaletçi / tüfekçi / ciritçi (uzaktan durup atar, yana kaçarak kurtulabilirsin) ve atlı düşmanlar. Düşmanlar konuşmaz.

### Özel savaş taktikleri (60 taktik)
Gösterge dolunca kullanılır, TAKTİK ► düğmesiyle değiştirilir. Normal oyunda rütbe yükseldikçe yeni taktik açılır.
- Hilal taktiği, toplu atlı hücumu, ani süvari saldırısı, sahte geri çekilme, ok yağmuru (Türkler)
- ŞAHİ TOP (artık toplar ve topçular görünür), Yeniçeri hücumu, Piyade hücumu (Osmanlı)
- Kerr ve ferr, çifte kuşatma, fâris hücumu, kalkan duvarı, tüfek salvosu… (Araplar)
- Testudo, pilum yağmuru, lejyon hücumu, onager; uzun yay yağmuru; şövalye hücumu; arbalet salvosu; mancınık; kolon hücumu; kare düzeni; eğik düzen…

### Kamera
Varsayılan: **arkadan (üçüncü şahıs)** – askerin zırhı, kıyafeti ve elindeki silah görünür. Oyunda KAMERA düğmesiyle veya Ayarlar'dan birinci şahsa geçilebilir.

### Animasyonlar ve sesler
- Tüfek: namlu kalkar, harbi (şiş) sokulup çıkarılır. Arbalet: kol çevrilir, okluk yerleşir. Yay: kiriş gerilir, ok bırakılır, yeni ok takılır. Cirit/balta: fırlatma hareketi. Top: topçu doldurur, top ateşlenip geri teper. Mancınık kolu savrulur.
- Yeni sesler: at nalı, süvari hücumu, arbalet, cirit, yay germe, harbi, ok yağmuru, tüfek salvosu, savaş borusu, hücum borazanı, trampet, ordu narası, kalkan duvarı, mancınık (hepsi koddan üretildi, telifsiz – `tools/sfx_synth.py`).
- Her dönemin kendi savaş müziği (17 parça, telifsiz, `tools/music_synth.py` ile bestelendi).
- Asker seslendirmesi: Osmanlı nidaları aynen. Diğer medeniyetlerin askerleri kendi dillerinde (Türkçe, Arapça, Fransızca, İngilizce, Latince/İtalyanca, Almanca) konuşur – sesler **Gemini TTS** ile üretilir (aşağıya bakın).

### Deneme modu
Ana menüde DENEME MODU düğmesi: bütün medeniyetler, çağlar, birlikler (KARAKTER ekranında ◄ ► ile seçilir), silahlar ve taktikler açık; gösterge hızlı dolar. Deneme modunda akçe ve rekor kaydedilmez.

### Performans düzeltmeleri
- Asker modelleri önbelleğe alınır (yeni düşman doğarken model yeniden kurulmaz).
- Düşmanlar her karede en fazla bir tane doğar (grup gelirken takılma olmaz).
- Sesler oyun başında yüklenir (ilk atışta/ilk okta diskten okuma takılması olmaz).
- Efektler, oklar ve dost asker modelleri oyun başında bir kez hazırlanır.
- Toplu ok yağmuru tek bir MultiMesh ile çizilir.

### Kayıt
Eski kayıt (sürüm 1) aynen okunur: akçe, rekor, Osmanlı rütbesi, silahlar ve ayarlar korunur.

## Asker seslerini üretmek (bir kez)
1. aistudio.google.com/apikey adresinden Gemini API anahtarı al.
2. GitHub → bu depo → Settings → Secrets and variables → Actions → New repository secret → İsim: `GEMINI_API_KEY`.
3. "Asker sesleri (Gemini)" iş akışı saatte bir kontrol eder; eksik sesleri üretir, depoya ekler ve iPhone/Android derlemelerini yeniden başlatır.
Satırlar `tools/voice_lines.json` içindedir. Ses dosyası olmayan satırlar oyunda sessizce atlanır.

## HENÜZ OLMAYANLAR (dürüst liste)
- Asker, at ve silah modelleri koddan oluşturulmuş parçalı modellerdir; taranmış/çizilmiş gerçekçi 3D modeller değildir.
- Efekt sesleri ve müzikler bilgisayarla sentezlendi; stüdyo kaydı değildir.
- Telefonda gerçek FPS ölçümü yapılamadı (geliştirme bilgisayarında grafik kartı yok); performans iyileştirmeleri kod tarafında yapıldı.

## Klasör yapısı
```
scripts/autoload/   EraDatabase (medeniyet, çağ, bölüm, ordu, harita, taktik), GameState (kayıt, ayarlar, deneme modu), AudioManager
scripts/data/       WeaponDatabase (silahlar), RankDatabase (Osmanlı rütbeleri), StyleDatabase (kıyafet kitleri)
scripts/characters/ Humanoid (asker modeli + animasyonlar), Horse (at)
scripts/player/     Player (koşu, kamera, atlı, nişan yardımı)
scripts/weapons/    Weapon (ateş, dolum animasyonları), WeaponModelBuilder (birinci şahıs silah + eller)
scripts/enemies/    Enemy (yakın/uzak/atlı yapay zekâ), EnemySpawner
scripts/specials/   SpecialAttack + OttomanCannon, BarrageTactic, VolleyTactic, ChargeTactic, AmbushTactic, ShieldWallTactic, AllyFactory
scripts/world/      WorldGenerator (biyomlu sonsuz harita), PropLibrary, EnvironmentBuilder
scripts/effects/    Effects, Projectiles
scripts/ui/         HUD, main_menu, character_screen
tools/              ses/müzik üreticileri, Gemini ses üretici (oyuna dahil değil)
tests/              otomatik test ve önizleme (oyunda kullanılmaz)
```
