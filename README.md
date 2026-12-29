# Iaido

**Calm until you draw.** A red samurai desktop for KDE Plasma with a one-click game mode.

*Iaido, kılıcı sakince bekleyip tek hamlede çekme sanatıdır. Bu masaüstü de öyle: günlük işte sade ve sessiz,
tek düğmeyle oyun modunda.*

![Masaüstü](docs/masaustu.jpg)

| Bildirim merkezi | Kapatma geri sayımı |
|---|---|
| ![Bildirim merkezi](docs/panel.gif) | ![Geri sayım](docs/geri-sayim.gif) |

| Terminal | Kilit ekranı |
|---|---|
| ![Terminal](docs/terminal.jpg) | ![Kilit](docs/kilit.jpg) |

## İçinde ne var?

- Üstte üç panel, altta dock ve birbirine bağlı widget'lar: müzik, hava durumu, saat, sıcaklık/CPU/GPU/RAM, ağ, bildirim merkezi
- Koyu gri renkler, solda renkli pencere düğmeleri, yuvarlak köşeler, animasyonlar, simgeler ve sesler
- Aynı görünümde kilit, oturum açma, kapatma ve açılış ekranları
- Alt+Tab pencere geçişi, Alt+Space arama
- **Oyun modu**

## Kurulum

Gerekenler: **CachyOS** (ya da Arch Linux) ve **KDE Plasma 6.8**.

1. CachyOS'u kurarken masaüstü olarak **KDE Plasma** seç.
2. Sistemi güncelle ve yeniden başlat:
   ```
   sudo pacman -Syu
   ```
3. Paketi indir ve kur (`KULLANICI` yerine deponun sahibini yaz):
   ```
   git clone https://github.com/KULLANICI/iaido.git
   cd iaido
   ./install.sh
   ```
   Betik sudo ile değil, kendi kullanıcınla çalıştırılır. Gerektiğinde şifreni sorar. Oturum açma ve açılış
   ekranını değiştirmeden önce ayrıca sorar.
4. Bilgisayarı yeniden başlat.
5. Duvar kağıdını seç: masaüstüne sağ tık > **Masaüstü ve Duvar Kağıdı**. Paketin kendi resmi:
   `~/.local/share/wallpapers/iaido.jpg`
6. Hava durumuna sağ tık > **Yapılandır**, şehrini yaz.

Seçenekler: `./install.sh --help`

## Oyun modu

Sağ üstteki bildirim merkezinden ya da uygulama menüsünden (**Oyun Modu**) açılır. Açıkken:

- performans profili seçilir, süsleme efektleri ve animasyonlar kapanır, bildirimler susar
- arka plan programlarının işlemci payı azalır
- oyun öndeyken tarayıcı dondurulur, oyundan çıkınca kaldığı yerden devam eder
- Steam, Discord ve Spotify pencereleri küçülür; ses ve sohbet sürer

Kapatınca hepsi eski hâline döner.

Ölçüm (CS2, i7-7700HQ + GTX 1050, her ayarda tek test):

| | Ortalama FPS | En kötü anlar (P1) |
|---|---|---|
| Mod kapalı, FSR kapalı | 89,6 | 41,5 |
| Mod açık, FSR kapalı | 91,7 | 47,6 |
| Mod açık, FSR Ultra Kalite | 102,5 | 55,8 |

Kazanç bilgisayara göre değişir. CS2'nin ayar dosyası oyun ilk kez açıldıktan sonra oluşur.
Steam'de önerilen başlatma seçeneği: `gamemoderun %command%`. Intel + NVIDIA laptoplarda: `prime-run gamemoderun %command%`

## Kısayollar

| Tuş | İş |
|---|---|
| Alt+Space | Arama |
| Alt+Tab, ok tuşları | Pencere değiştir |
| Meta+N / Meta+Shift+N | Yeni çalışma alanı / pencereyi oraya taşı |
| Meta+S / Meta+M | Ses çıkışını değiştir / mikrofonu aç-kapat |

## Geri alma

```
./uninstall.sh
```
Kurulumdan önceki masaüstü ayarların geri gelir (yedek: `~/.local/state/iaido`). Kurulan paketler kalır.

## Bilinmesi gerekenler

- Farklı ekran çözünürlüğünde panel genişlikleri ufak düzeltme isteyebilir.
- Yeni Plasma sürümlerinde bazı widget'lar güncelleme isteyebilir.
- GPU göstergesi ve sıcaklık, bilgisayarın algılayıcılarına bağlıdır.
- Arayüz dili Türkçedir.

## Kendi değişikliklerini pakete alma

`./update.sh` çalışan masaüstünü pakete kopyalar ve kişisel bilgi taraması yapar. Hiçbir şey yüklemez.

## Lisans

GPL-3.0-or-later. Başkalarının eserleri: [THIRD-PARTY.md](THIRD-PARTY.md)
# iaido
