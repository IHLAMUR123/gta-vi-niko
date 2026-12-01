<p align="center">
  <a href="README.md">English</a> · <b>Türkçe</b>
</p>

<p align="center">
  <img src="assets/logo.svg" alt="GTA VI Niko Bellic Face Swapper" width="480">
</p>

# GTA VI Niko Bellic Face Swapper

### GTA VI (Xbox v1.0.2.1 PC) içinde Niko'nun kafa, yüz ve saçını Windows yükleyicisiyle değiştirin

[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11%20x64-0078D4)](#gereksinimler)
[![Installer](https://img.shields.io/badge/installer-Batch%20%2B%20PowerShell-5391FE)](#kurulum)
[![Status](https://img.shields.io/badge/status-deneysel-orange)](#sınırlamalar)
[![Sürüm](https://img.shields.io/badge/s%C3%BCr%C3%BCm-1.0.0-2dd4bf)](https://github.com/IHLAMUR123/gta-vi-niko/releases)
[![Lisans](https://img.shields.io/badge/lisans-MIT-2dd4bf)](LICENSE)
[![Diller](https://img.shields.io/badge/diller-8-2dd4bf)](#diller)

Oyunun `packs.rpf` dosyasına küçük ve doğrulanmış bir yama uygular. Böylece Niko'nun kafa, yüz, saç, sakal, kaş, kirpik, göz ve dişleri değişir. Kıyafetler, kıyafet kombinleri ve kayıt dosyaları değiştirilmez.

## Ekran görüntüleri

<p align="center">
  <img src="assets/screenshot-front.jpg" alt="GTA VI içinde verandada duran Niko Bellic" width="820">
</p>

<p align="center">
  <img src="assets/screenshot-close.jpg" alt="GTA VI içinde Niko Bellic'in yüzünün yakın görüntüsü" width="820">
</p>

<p align="center"><i>Yama kuruluyken oyun içinde alındı. Kıyafet oyunun kendi kıyafeti; sadece kafa, yüz ve saç değiştirildi.</i></p>

<p align="center">
  <a href="assets/niko-demo.mp4"><img src="assets/preview.gif" alt="GTA VI içinde başını çeviren Niko Bellic" width="520"></a>
</p>

<p align="center"><i>Aynı oturumdan birkaç saniye. 12 saniyelik klibe gitmek için resme tıklayın.</i></p>

## Neyi değiştirir

| Değişen | Değişmeyen |
| --- | --- |
| Kafa ve yüz | Kıyafet ve kıyafet slotları |
| Yüz cildi | Kıyafet kombini kimlikleri |
| Saç, sakal, kaş, kirpik | Aksesuarlar |
| Göz ve diş | Kayıt dosyaları |
| | `victory.ini`, başlatıcı, önbellek ve grafik ayarları |

Vücut derisi ve vücut ağı sürüm 1.0.0'a dahil değildir.

## Diller

Yükleyici İngilizce, Türkçe, İspanyolca, Almanca, Fransızca, Portekizce (Brezilya), İtalyanca ve Rusça çalışır. İlk çalıştırmada hangi dili kullanacağınızı sorar ve seçimi hatırlar. Tekrar seçmek için `%LOCALAPPDATA%\gta-vi-niko` klasöründeki `language.txt` dosyasını silin.

Çeviriler ana dili konuşan biri tarafından gözden geçirilmedi. Mesajlardan biri dilinizde yanlış ya da garip geliyorsa lütfen bir issue açın.

## Gereksinimler

- 64 bit Windows 10 veya Windows 11
- Windows PowerShell 5.1 (Windows ile birlikte gelir)
- SHA-256'sı [SUPPORTED.md](SUPPORTED.md) dosyasındaki temiz GTA VI Xbox v1.0.2.1 sürümü `packs.rpf`
- Hem `packs.rpf` hem `game_scarlett_master.exe` dosyasını içeren oyun klasörü
- Oyun diskinde en az 64 MB boş alan
- Yükleyici çalışırken oyun kapalı olmalı

Yükleyici, oyunu hangi başlatıcıyla açtığınızdan bağımsızdır. Başlatıcınızı, VIctory ayarlarınızı, önbelleğinizi ya da kayıt verilerinizi okumaz veya değiştirmez.

## Kurulum

1. Bu depoyu indirin (**Code** > **Download ZIP**) ve istediğiniz bir yere çıkarın.
2. Oyunu kapatın.
3. `install.bat` dosyasına çift tıklayın.
4. Açılan pencerede oyun klasörünü seçin. Klasörde `packs.rpf` olmalı.
5. Ekranda çıkan dört adımı izleyin. Her adım `OK` veya `FAIL` ile biter.
6. `Installed.` mesajını görünce bir tuşa basın ve oyunu her zamanki başlatıcınızla açın.

Oyun klasörünü doğrudan `install.bat` dosyasının üzerine sürükleyip bırakarak da çalıştırabilirsiniz.

Yükleyicinin yaptığı işler:

1. Oyun klasörünü bulur.
2. `packs.rpf` dosyasının temiz v1.0.2.1 sürümü olduğunu kontrol eder.
3. 9 yama bloğunu yazar (toplam 415.460 bayt).
4. Son arşivin SHA-256 değerinin kurulu sürümle eşleştiğini doğrular.

Son kontrol başarısız olursa yükleyici orijinal baytları otomatik geri yükler.

## Kontrol

`check.bat` dosyasına çift tıklayın ve oyun klasörünü seçin. Arşivi okur, durumunu (`Clean`, `Installed` veya `Unknown`) ve eşleşen yama bloklarının sayısını gösterir. Oyun dosyalarına hiçbir zaman yazmaz.

## Kaldırma

1. Oyunu kapatın.
2. `uninstall.bat` dosyasına çift tıklayın.
3. Aynı oyun klasörünü seçin.
4. `Uninstalled.` mesajını bekleyin.

Yükleyici 9 bloğun orijinal baytlarını geri yazar ve arşivin temiz sürümle eşleştiğini yeniden doğrular.

## Görebileceğiniz mesajlar

| Mesaj | Anlamı | Ne yapmalı |
| --- | --- | --- |
| `packs.rpf was not found in this folder.` | Arşivi içermeyen bir klasör seçtiniz. | `packs.rpf` dosyasını içeren klasörü seçin. |
| `packs.rpf size does not match the supported build.` | Arşiv v1.0.2.1 sürümü değil. | Oyun sürümünüzü kontrol edin. |
| `packs.rpf is locked. Close the game and try again.` | Oyun ya da başka bir program dosyayı açık tutuyor. | Oyunu ve arşivi kullanan programları kapatın. |
| `Unsupported archive. Expected clean SHA ...` | Boyut doğru ama içerik farklı; başka bir mod ya da güncelleme değiştirmiş olabilir. | Oyun dosyalarınızı doğrulayın ve tekrar deneyin. Yükleyici tanımadığı bir arşive asla yazmaz. |
| `Not enough free disk space.` | Oyun diskinde yaklaşık 33 MB'dan az boş alan var. | Biraz yer açıp tekrar deneyin. |
| `Archive contains unknown changes. No changes were made.` | `uninstall.bat` tanımadığı baytlar buldu. | Hiçbir şey değişmedi. Oyun dosyalarınızı doğrulayın. |

Kurulum yarıda kalırsa `install.bat` ya da `uninstall.bat` dosyasını tekrar çalıştırın. Yükleyici önce bilinen bir duruma geri döner, sonra devam eder.

Kayıt dosyaları ve son bilinen durum `%LOCALAPPDATA%\gta-vi-niko` klasöründe tutulur:

- `install.log`
- `state.json`

## Sınırlamalar

- Bu deneysel bir moddur. Geliştirme sırasında kafa, yüz, saç, sakal, kaş, kirpik ve göz oyunda kontrol edildi. Dişler henüz kontrol edilmedi. Yanlış görünen her şeyi bildirin.
- Yalnızca tam v1.0.2.1 sürümü desteklenir. Diğer sürümler bilerek reddedilir.
- Kıyafetler değişmez; kıyafetler orijinal görünümünü korur.
- Başka bir modun değiştirdiği bir dosyanın üzerine yazılmaz. Önce temiz oyun dosyalarını geri yükleyin.

## Depo yapısı

```text
install.bat          Kurulum giriş noktası
uninstall.bat        Kaldırma giriş noktası
check.bat            Salt okunur durum kontrolü
SUPPORTED.md         Desteklenen sürüm, hash'ler ve kapsam
README.md            İngilizce dokümantasyon
README.tr.md         Türkçe dokümantasyon
assets/
  logo.svg           Proje logosu (CC0)
  LICENSE            Logonun lisansı
  social-preview.png GitHub sosyal önizleme görseli
  screenshot-front.jpg  Oyun içi ekran görüntüsü, geniş açı
  screenshot-close.jpg  Oyun içi ekran görüntüsü, yakın plan
  preview.gif        README'de kullanılan hareketli önizleme
  niko-demo.mp4      Yama kuruluyken çekilmiş 12 saniyelik klip
payload/
  manifest.json      Arşiv hash'leri, yama sınırları ve blok hash'leri
  ranges.bin         9 yamalı blok; orijinal ve yamalı baytlar
tools/
  apply.ps1          Kurulum, kaldırma ve kontrol mantığı
  detect.ps1         Oyun klasörü, arşiv ve disk kontrolleri
  verify.ps1         Manifest ve yama verisi doğrulaması
  ui.ps1             Konsol çıktısı
  build_payload.py   İki arşivden yama verisini yeniden üretir (geliştiriciler için)
```

## Geliştiriciler

`tools/build_payload.py`, temiz bir arşiv ile yamalı bir arşivden `payload/manifest.json` ve `payload/ranges.bin` dosyalarını yeniden üretir. Python 3 ve NumPy gerektirir.

```text
python tools/build_payload.py --original <temiz packs.rpf> --patched <yamalı packs.rpf> --out payload --gap 4096
```

Yama verisi her değiştiğinde kurulum ve kaldırma testini temiz arşivin bir kopyası üzerinde yapın.

## İletişim

Discord: `IHLAMUR_123`

Hata ve öneriler için GitHub'da issue açabilirsiniz.

## Teşekkürler

Geliştirme sırasında başvurulan kaynaklar:

- [rorodev6/Mod-Characters](https://github.com/rorodev6/Mod-Characters) karakter modu çalışmaları için.
- [Ahmet-Dedeler/awesome-gta6-reverse-engineering](https://github.com/Ahmet-Dedeler/awesome-gta6-reverse-engineering) GTA VI tersine mühendislik notları için.

Bu projeler yükleyicinin parçası değildir ve kurulum için gerekli değildir.

## Lisans

- Betikler, araçlar ve dokümantasyon [MIT Lisansı](LICENSE) ile yayınlanır.
- `assets/` klasöründeki logo bu proje için sıfırdan oluşturuldu ve [CC0 1.0](assets/LICENSE) ile kamu malıdır.
- `payload/ranges.bin` oyunun arşivinden alınmış baytlar içerir. MIT lisansı bunları kapsamaz; oyun sahiplerinin haklarına tabidir.

## Yasal uyarı

Bu depoda oyun, orijinal arşiv ya da çıkarılmış oyun varlıkları bulunmaz. Yama verisi, oyunun arşivinden değiştirilmiş baytlar içerir; bu yüzden yalnızca yasal olarak sahip olduğunuz bir oyun kopyasıyla kullanın. Çevrimiçi modda kullanmayın.

Bu proje Rockstar Games veya Take-Two Interactive ile bağlantılı değildir ve bu şirketler tarafından onaylanmamıştır.

## Bağış

Projeyi desteklemek isterseniz aşağıdaki adreslerden birine kripto gönderebilirsiniz. Yalnızca belirtilen ağ üzerinden gönderin; farklı bir ağdan yapılan transfer kaybolabilir. Onaylamadan önce adresi cüzdanınızda kontrol edin.

**BNB Smart Chain (BEP-20)**

```text
0xA5e287d11ba5677606e0Ab9251efDc48C5D67e05
```

**Solana**

```text
CBwx1bpGdbvPNrCm25Jg46jv7SEJb9MDHNoqNEKj4jBu
```

**Bitcoin**

```text
bc1qhk85agcl5h3j84dxmqgyhx7067ppzhz99r834u
```
