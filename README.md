# knobcontrol

Klavyendeki ses düğmesine (knob) modlar ekler. Düğmeye basınca köşede yuvarlak bir menü açılır, düğmeyi çevirerek mod seçersin.

| Mod | Düğmeyi çevirince |
|---|---|
| **Ses** | Bilgisayarın sesini açar/kısar |
| **Spotify** | Spotify'ın kendi ses çubuğunu değiştirir (Spotify arka plandayken de) |
| **Şarkı** | Sonraki / önceki şarkı (Spotify arka plandayken de) |
| **Sekme** | Tarayıcıda sekmeler arasında sırayla gezer |

- **Tek bas:** mod menüsü. Çevir: seç, bas: onayla. 4 saniye dokunmazsan kapanır.
- **Çift bas:** ayarlar menüsü (menünün konumu, boyutu, rengi, mod değiştirme sesi).

Menü sadece açıkken çizilir, odağı almaz ve tıklamaları engellemez. Oyunlarda giriş gecikmesi yapmaz.

## Gereksinimler

- Windows 10 / 11
- [AutoHotkey v2](https://www.autohotkey.com)
- Düğmesi standart **ses aç / ses kıs / sessiz** tuşlarını gönderen bir klavye. Knob'lu klavyelerin çoğu varsayılan olarak böyle çalışır.

## Kurulum

1. AutoHotkey v2'yi kur.
2. Bu repoyu indir (**Code → Download ZIP**) ve bir klasöre çıkar.
3. `knob.ahk` dosyasına çift tıkla. Sağ altta yeşil **H** simgesi çıkar.
4. Bilgisayar açılınca otomatik başlasın istersen: `Win + R` → `shell:startup` yaz → açılan klasöre `knob.ahk` için bir kısayol koy.

## Ses ayarı (çoğu kişi için gerekmez)

Ses modu Windows'un normal ses tuşunu gönderir, çoğu bilgisayarda başka bir şey yapman gerekmez.

**SteelSeries Sonar, Voicemeeter, VB-Cable gibi sanal ses cihazı kullanıyorsan**, Windows sesi gerçek kulaklığının sesini değiştirmeyebilir. O zaman:

1. `cihazlari-listele.ahk` dosyasına çift tıkla. Ses cihazlarının adlarını gösterir ve panoya kopyalar. Hiçbir ayarı değiştirmez.
2. `ayarlar.ornek.ini` dosyasını kopyala, kopyanın adını `ayarlar.ini` yap.
3. `ayarlar.ini`'yi Not Defteri ile aç. `cihazlar=` satırına gerçek kulaklık ve hoparlör adlarını `|` ile ayırarak yaz:
   ```ini
   cihazlar=Kulaklıklar (Örnek Kulaklık)|Hoparlör (Örnek Ses Kartı)
   ```
   Mikrofonları ve sanal cihazları (Sonar, CABLE...) yazma. Varsayılan Windows cihazını da yazma: sesi iki kat hızlı değişir.
4. Sağ alttaki **H** simgesine sağ tıkla → **Reload Script**.

## Spotify kurulumu (Spotify modu için, Spotify Premium gerekir)

Spotify modu, Spotify Web API ile çalışır. Her kişi kendi Spotify uygulamasını oluşturur:

1. [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard) → **Create app**.
   - **Redirect URI:** `http://127.0.0.1:8888/callback`
   - **Which API/SDKs:** **Web API**
2. Uygulamanın **Settings** sayfasından **Client ID** ve **Client Secret**'ı al.
3. `spotify-kurulum.ps1` dosyasına sağ tıkla → **PowerShell ile çalıştır**. ID ve Secret'ı yapıştır, tarayıcıda **Agree** de.
4. Kurulum bittiğinde klasörde `spotify.ini` oluşur.

> ⚠️ `spotify.ini` senin Spotify giriş anahtarını içerir. **Kimseyle paylaşma**, GitHub'a yükleme (`.gitignore` bunu zaten engelliyor).

Spotify kurulumu yapmazsan diğer modlar normal çalışır. Spotify moduna geçersen köşede "Önce Spotify kurulumunu yap" yazar.

## Ayarlar

`knob.ahk` başındaki değerler:

| Ayar | Ne işe yarar |
|---|---|
| `delay` | Her modun bir sinyalden sonra ne kadar bekleyeceği (ms). Şarkı çok atlıyorsa büyüt. |
| `volStep` / `spotifyStep` | Her sinyalde ses kaç % değişsin |
| `menuStep` (menu.ahk) | Menüde bir sonraki öğeye geçmek için gereken süre. Düğmen bir tıkta çok sinyal gönderiyorsa büyüt. |

## Bilinen durumlar

- Betik standart ses tuşlarını yakalar. Yani knob'suz bir klavyedeki ya da laptoptaki **Fn + ses tuşları da** menüyü ve modları tetikler.
- Düğmen basınca "sessiz" yerine başka bir tuş gönderiyorsa (ör. oynat/duraklat), `knob.ahk` içindeki `$Volume_Mute::` satırını o tuşa göre değiştir.
- Oyun **özel tam ekran** modundaysa menü oyunun üstünde görünmeyebilir. Seçim yine çalışır. Kenarlıksız pencere modunda görünür.
- Sekme modu `Ctrl+PgDn / Ctrl+PgUp` gönderir. Vivaldi, Chrome, Edge ve Firefox'ta sekmeler arasında sırayla gezer.
