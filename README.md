# Iaido

**Calm until you draw.** A red samurai desktop for KDE Plasma with a one-click game mode.

**[Türkçe](#türkçe)** | **[English](#english)**

![Masaüstü / Desktop](docs/masaustu.jpg)

| Bildirim merkezi / Notification center | Kapatma geri sayımı / Shutdown countdown |
|---|---|
| ![Bildirim merkezi / Notification center](docs/panel.gif) | ![Geri sayım / Countdown](docs/geri-sayim.gif) |

| Bluetooth cihazı ekleme / Adding a Bluetooth device | Uyanık tutma süresi / Keep-awake timer |
|---|---|
| ![Bluetooth](docs/bluetooth.jpg) | ![Uyanık tut / Keep awake](docs/uyanik-tut.jpg) |

| Oturum açma ekranı / Login screen | Kilit ekranı / Lock screen |
|---|---|
| ![Oturum açma ekranı / Login screen](docs/oturum-acma.jpg) | ![Kilit ekranı / Lock screen](docs/kilit.jpg) |

| Terminal |
|---|
| ![Terminal](docs/terminal.jpg) |

## Türkçe

*Iaido, kılıcı sakince bekleyip tek hamlede çekme sanatıdır. Bu masaüstü de öyle: günlük işte sade ve sessiz,
tek düğmeyle oyun modunda.*

### İçinde ne var?

- Üstte üç panel, altta dock ve birbirine bağlı widget'lar: müzik, hava durumu, saat, sıcaklık/CPU/GPU/RAM, ağ, bildirim merkezi
- Koyu gri renkler, solda renkli pencere düğmeleri, yuvarlak köşeler, animasyonlar, simgeler ve sesler
- Aynı görünümde kilit, oturum açma, kapatma ve açılış ekranları
- Alt+Tab pencere geçişi, Alt+Space arama
- **Oyun modu**

### Kurulum

Gerekenler: **CachyOS** (ya da Arch Linux) ve **KDE Plasma 6.8**.

1. CachyOS'u kurarken masaüstü olarak **KDE Plasma** seç.
2. Sistemi güncelle ve yeniden başlat:
   ```
   sudo pacman -Syu
   ```
3. Paketi indir ve kur:
   ```
   git clone https://github.com/meroluhif/iaido.git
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

### Bildirim merkezi

Sağ üstteki simgelerden açılır:

- **Ses:** monitör, laptop, kulaklık ya da Bluetooth hoparlör arasında geçiş; uygulamaların sesini ayrı ayrı ayarlama. Monitör hangi ekran kartına takılı olursa olsun bulunur.
- **Bluetooth:** düğmeye tıklayınca cihaz listesi açılır. Yeni cihazı eşleştirme moduna al, listede görününce tıkla. Kayıtlı cihazlar buradan bağlanır, kesilir ve silinir. Sağ tık Bluetooth'u açıp kapatır.
- **Uyanık tut:** sol tık süresiz açar, sağ tık süre seçtirir (15 dakikadan 8 saate). Kalan süre düğmede yazar, dolunca kendiliğinden kapanır.
- Rahatsız etme, gece ışığı, parlaklık, mikrofon, ekran alıntısı ve bildirim geçmişi

### Renk ve düzen

Herhangi bir widget'a sağ tık > **Yapılandır** ile renk seçilir, hepsi birlikte değişir. Bildirim merkezinin
**Düzen** sayfasında bölümler ve düğmeler sıralanır ya da gizlenir.

### Oyun modu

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

### Kısayollar

| Tuş | İş |
|---|---|
| Alt+Space | Arama |
| Alt+Tab, ok tuşları | Pencere değiştir |
| Meta+N / Meta+Shift+N | Yeni çalışma alanı / pencereyi oraya taşı |
| Meta+S / Meta+M | Ses çıkışını değiştir / mikrofonu aç-kapat |

### Geri alma

```
./uninstall.sh
```
Kurulumdan önceki masaüstü ayarların geri gelir (yedek: `~/.local/state/iaido`). Kurulan paketler kalır.

### Bilinmesi gerekenler

- Farklı ekran çözünürlüğünde panel genişlikleri ufak düzeltme isteyebilir.
- Yeni Plasma sürümlerinde bazı widget'lar güncelleme isteyebilir.
- GPU göstergesi ve sıcaklık, bilgisayarın algılayıcılarına bağlıdır.
- Arayüz dili Türkçedir.

### Kendi değişikliklerini pakete alma

`./update.sh` çalışan masaüstünü pakete kopyalar ve kişisel bilgi taraması yapar. Hiçbir şey yüklemez.

### Lisans

GPL-3.0-or-later. Başkalarının eserleri: [THIRD-PARTY.md](THIRD-PARTY.md)

---

## English

*Iaido is the art of waiting calmly and drawing the sword in a single motion. This desktop is the same: plain and
quiet for everyday work, in game mode with one click.*

### What's inside

- Three panels on top, a dock at the bottom, and widgets that belong together: music, weather, clock, temperature/CPU/GPU/RAM, network, notification center
- Dark gray colors, colored window buttons on the left, rounded corners, animations, icons and sounds
- Lock, login, shutdown and boot screens in the same style
- Alt+Tab window switching, Alt+Space search
- **Game mode**

### Installation

You need **CachyOS** (or Arch Linux) and **KDE Plasma 6.8**.

1. When installing CachyOS, choose **KDE Plasma** as the desktop.
2. Update the system and restart:
   ```
   sudo pacman -Syu
   ```
3. Download and install:
   ```
   git clone https://github.com/meroluhif/iaido.git
   cd iaido
   ./install.sh
   ```
   Run the script as your own user, not with sudo. It asks for your password when needed, and asks again
   before changing the login and boot screens. Its messages are in Turkish.
4. Restart the computer.
5. Choose your wallpaper: right-click the desktop > **Desktop and Wallpaper**. The picture that comes with the package:
   `~/.local/share/wallpapers/iaido.jpg`
6. Right-click the weather widget > **Configure** and type your city.

| Option | What it does |
|---|---|
| `--yes` | install everything without asking |
| `--no-packages` | do not install packages |
| `--no-login` | leave the login screen alone |
| `--no-boot` | leave the boot screen alone |
| `--home DIR` | only copy the files into the given folder (for testing) |

### Notification center

Opens from the icons at the top right:

- **Sound:** switch between monitor, laptop, headphones and Bluetooth speakers, and set the volume of each app. The monitor is found on whichever graphics card it is plugged into.
- **Bluetooth:** click the button to open the device list. Put the new device in pairing mode and click it when it appears. Saved devices can be connected, disconnected and removed here. Right-click turns Bluetooth on or off.
- **Keep awake** (*Uyanık tut*): left-click keeps the computer awake until you turn it off, right-click lets you choose a time (15 minutes to 8 hours). The button shows the time left and turns itself off at the end.
- Do not disturb, night light, brightness, microphone, screenshot and notification history

### Colors and layout

Right-click any widget > **Configure** to choose a color; all widgets change together. On the notification
center's **Düzen** (layout) page you can reorder or hide sections and buttons.

### Game mode

Turn it on in the notification center at the top right or from the app menu (**Oyun Modu**). While it is on:

- the performance profile is selected, decorative effects and animations are off, notifications are silent
- background programs get a smaller share of the processor
- the browser is frozen while the game is in front, and continues where it left off when you leave the game
- Steam, Discord and Spotify windows are minimized; sound and chat keep working

Everything returns to normal when you turn it off.

Measured in CS2 (i7-7700HQ + GTX 1050, one run per setting):

| | Average FPS | Worst moments (P1) |
|---|---|---|
| Mode off, FSR off | 89.6 | 41.5 |
| Mode on, FSR off | 91.7 | 47.6 |
| Mode on, FSR Ultra Quality | 102.5 | 55.8 |

The gain depends on the computer. CS2 creates its settings file after the game has been started once.
Suggested Steam launch option: `gamemoderun %command%`. On Intel + NVIDIA laptops: `prime-run gamemoderun %command%`

### Shortcuts

| Keys | Action |
|---|---|
| Alt+Space | Search |
| Alt+Tab, arrow keys | Switch windows |
| Meta+N / Meta+Shift+N | New workspace / move the window there |
| Meta+S / Meta+M | Change the sound output / turn the microphone on or off |

### Uninstall

```
./uninstall.sh
```
Your desktop settings from before the installation come back (backup: `~/.local/state/iaido`). Installed packages stay.

### Good to know

- Panel widths may need small adjustments on other screen resolutions.
- Some widgets may need an update for newer Plasma versions.
- The GPU gauge and the temperature depend on the computer's sensors.
- The interface language is Turkish.

### Taking your own changes into the package

`./update.sh` copies the running desktop into the package and scans it for personal information. It uploads nothing.

### License

GPL-3.0-or-later. Works by others: [THIRD-PARTY.md](THIRD-PARTY.md)
