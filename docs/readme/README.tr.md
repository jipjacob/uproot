<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <b>Türkçe</b></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  Kalıntıları da beraberinde götüren, Mac için bir uygulama kaldırıcı.<br>
  Apple silikonda yerel çalışır, Swift ile yazılmıştır.<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>Uproot’u İndir</b></a> · macOS 26 veya daha yenisi
</p>

Bir uygulamayı Çöp Sepeti’ne sürüklemek, uygulamanın ayarlarını, önbelleklerini ve arka plan öğelerini diskinizde bırakır. Uproot, uygulamayı geride bıraktığı her şeyle birlikte kaldırır.

- Hiçbir şeyi kaldırmadan önce bulduklarını size gösterir; neyin gideceğine siz karar verirsiniz
- Her şeyi Çöp Sepeti’ne taşır, asla silmez ve onları yerine koymanıza yardımcı olur
- Uzun zaman önce kaldırdığınız uygulamaların kalıntılarını bulur
- Uygulamaların Kitaplık klasörünün dışına koyduklarını bulmak için isteğe bağlı ayrıntılı arama: komut satırı araçları, yazılım ekleri, nokta ile başlayan klasörler
- VPN yapılandırması gibi kaldıramadığı şeyleri ve bunları nerede kaldırabileceğinizi söyler
- Yönetici parolası gerektiren uygulamaları Finder aracılığıyla kaldırır
- Ücretsiz ve açık kaynaklı; hesap yok, izleme yok, ağ erişimi yok
- 14 dilde: İngilizce, Çince (Basitleştirilmiş ve Geleneksel), Japonca, Korece, Almanca, Fransızca, İspanyolca, Portekizce (Brezilya), İtalyanca, Felemenkçe, Lehçe, Rusça ve Türkçe

Uproot, yerel bir SwiftUI uygulamasıdır. Apple silikonda ve macOS 26 yüklü Intel Mac’lerde çalışır.

## Kurulum

1. [Son sürümden](https://github.com/jipjacob/uproot/releases/latest) `Uproot-x.y.z.zip` dosyasını indirin.
2. Arşivi açın ve **Uproot**’u **Uygulamalar** klasörüne sürükleyin.
3. Uproot’u açın. macOS, uygulamayı kötü amaçlı yazılım açısından denetleyemediğini söyler. **Bitti**’ye tıklayın.
4. **Sistem Ayarları → Gizlilik ve Güvenlik**’i açın, aşağı kaydırın ve Uproot iletisinin yanındaki **Yine de Aç**’a tıklayın. Parolanızla veya Touch ID ile onaylayın.
5. Uproot’u yeniden açın. **Tam Disk Erişimi** ister ve adımları gösterir. **Şimdi Değil**’i seçebilirsiniz; Uproot yine çalışır, ancak bazı kalıntılar geride kalır.

3\. ve 4. adımlar yalnızca bir kez gerekir. macOS bunu sorar, çünkü Uproot ücretsizdir ve ücretli bir Apple geliştirici sertifikasıyla imzalanmamıştır. Apple bunu [Mac’te tanımlanmamış bir geliştiricinin uygulamasını açma](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac) sayfasında açıklar. Ne yaptığını denetlemek isterseniz tüm kod burada.

### Neden Tam Disk Erişimi

macOS, Kitaplık klasörünüzün bazı bölümlerini, örneğin diğer uygulamaların korumalı alan kapsayıcılarında tuttuğu verileri korur. Tam Disk Erişimi olmadan macOS hiçbir uygulamanın bunları taşımasına izin vermez; bu yüzden geride kalırlar. Uproot bu klasörleri yalnızca seçtiğiniz uygulamaya ait dosyaları bulmak için okur.

### Güncelleme

Yeni sürümü indirin ve eskisinin üzerine yazarak Uygulamalar’a sürükleyin. Geçmişiniz korunur. macOS yeniden Tam Disk Erişimi isteyebilir; izin verin.

## Kullanım

**Uygulamalar**, Mac’inizdeki uygulamaları listeler. Birini seçin veya Finder’dan pencereye bir uygulama sürükleyin. Uproot, uygulamayı ve bulduğu tüm ilgili dosyaları türe göre gruplanmış ve boyutlarıyla birlikte gösterir. Tutmak istediklerinizin işaretini kaldırın veya **Tümünü Seç**’i kullanın ve **Çöp Sepeti’ne Taşı**’ya tıklayın.

**Ayrıntılı Arama**, araç çubuğundaki bir düğmedir ve varsayılan olarak kapalıdır. Açıkken Uproot ayrıca şunları arar:

- ana klasörünüzde uygulamanın adını taşıyan gizli klasörler (`~/.docker` gibi) ile `~/.config` ve `/Users/Shared` içindeki klasörler
- uygulamanın yüklediği yazılım ekleri (ses yazılım ekleri ve tercih panelleri gibi)
- `/usr/local/bin` içinde uygulamaya bağlantı olan komut satırı araçları
- uygulamanın yükleyici paketinin `/Library` veya `/usr/local` içine koyduğu tekil dosyalar; yükleyicinin kendi listesinden okunur

Ayrıntılı aramanın eklediği her şey **Ayrıntılı Arama** olarak işaretlenir ve sizin için seçilmez. Bu yerler tutmak isteyeceğiniz ayarları veya başka yazılımların da kullandığı dosyaları barındırabilir; bu yüzden seçimi siz yaparsınız.

**Kalıntılar**, artık Mac’inizde olmayan uygulamaların dosyalarını arar. Burada sizin için hiçbir şey seçilmez. Her kayıt, dosyalarının en son ne zaman değiştiğini gösterir: yakın bir tarih, bir şeyin bunları hâlâ kullandığı anlamına gelir. Başka bir uygulaması hâlâ yüklü olan bir geliştiricinin kayıtları ayrı listelenir; çünkü o uygulama bunları hâlâ kullanıyor olabilir.

**Geçmiş**, bir şey kaldırdığınızda görünür. Çöp Sepeti’ne giden öğeleri listeler ve siz Çöp Sepeti’ni boşaltana kadar tek tıklamayla yerine koyar. Yönetici parolası gerektiren öğeleri Finder taşımıştır; bunları Çöp Sepeti’nin içinden Finder’ın **Yerine Koy** komutuyla yerine koyun. Geçmiş, hangilerinin bunlar olduğunu işaretler.

Bir uygulama ilk kez yönetici parolası gerektirdiğinde macOS, Uproot’un Finder’ı denetleyip denetleyemeyeceğini sorar. Uproot bu öğeleri taşımak için Finder’ı kullanır ve Finder parolanızı ister.

## Uproot neyi kaldıracağına nasıl karar verir

Tahmin yürüten bir kaldırıcı yanlış dosyaları kaldırabilir. Uproot sabit kurallara uyar:

- Yalnızca uygulamaların verilerini tuttuğu klasörlere, örneğin `~/Library/Caches`, `Preferences`, `Containers` ve `Application Support` klasörlerine bakar ve yalnızca doğrudan bunların içindeki öğelere bakar. Belgeleriniz hiçbir zaman kapsam içinde değildir.
- Bir dosya, uygulamanın paket tanımlayıcısıyla adlandırılmışsa veya uygulamada gördüğünüz tam adı taşıyorsa o uygulamaya aittir. Uproot ad parçalarıyla eşleştirme yapmaz.
- Apple’ın kendi uygulamaları ve `com.apple.*` adlı her şey asla kaldırılmaz.
- Başka bir yüklü uygulama bir dosyanın sahibi olabiliyorsa dosya yerinde kalır veya nedeniyle birlikte işaretsiz gösterilir.
- Bir uygulamanın içine gömdüğü ama yazmadığı yardımcılar, örneğin paketlenmiş bir Python veya bir güncelleyici sayılmaz: bunların dosyaları, başka nerede yüklü olursa olsun o yazılıma aittir.
- Önce uygulama gider. macOS onu taşımayı reddederse verileri olduğu yerde kalır.
- Kalıcı olarak silen hiçbir kod yoktur. Her şey Çöp Sepeti’ne gider.

## Uproot neye dokunmaz

Uproot, kaldırdığınız uygulama için bunlardan birini görürse size söyler ve doğru yeri sizin için açar:

- Bir uygulamanın eklediği VPN ve ağ filtresi yapılandırmaları. macOS bunları tüm uygulamalar için tek bir korumalı dosyada tutar; bu yüzden Sistem Ayarları’nda VPN bölümünden kaldırın.
- Bir uygulamanın oturum açıldığında başlattığı yardımcılar. macOS bunları Genel › Oturum Açma Öğeleri ve Genişletmeler altında listeler.
- Zaten çalışmakta olan arka plan öğeleri. Dosyaları Çöp Sepeti’ne gider, ancak oturumu kapatana veya yeniden başlatana kadar çalışmaya devam ederler.

Şunlara ise asla dokunmaz veya bunları okumaz:

- Anahtar zinciriniz. Bir uygulama orada parola veya anahtar saklamış olabilir; adını Anahtar Zinciri Erişimi’nde arayın.
- Kendi dosyalarınız arasındaki klasörler; örneğin bir uygulamanın Belgeler’de oluşturduğu klasör.
- Bir yükleyicinin oluşturduğu klasörler; ayrıntılı arama yükleyicinin tekil dosyalarını sunar, klasörlerini değil.

## Kaynaktan derleme

Xcode 26 veya daha yenisi gerekir.

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

**Uproot** şemasını seçin ve çalıştırın. Proje dosyası, [XcodeGen](https://github.com/yonaskolb/XcodeGen) ile `project.yml` dosyasından üretilir; bunu değiştirdikten sonra `xcodegen generate` komutunu çalıştırın.

Dosyaları bulma ve kaldırma kuralları `UprootCore` paketinde bulunur ve kendi testleri vardır:

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

Çeviriler `Localization/` içinde, dil başına bir dosya olarak durur; `python3 scripts/make-strings.py` bunları denetler ve dizge kataloglarını yazar. `scripts/e2e.sh Uproot <folder>` derlenmiş uygulamayı sahte bir Mac üzerinde çalıştırır: sahte bir uygulamayı tarar, kaldırır ve geri yükler. `scripts/release.sh <version>` bir sürüm için zip dosyasını oluşturur.

**Uproot Lite** şeması, olası bir Mac App Store sürümü için saklanan, korumalı alanlı bir varyanttır. Korumalı alan, bir yükleyici paketiyle yüklenen uygulamaları ve diğer uygulamaların kapsayıcılarını taşımasını engeller; bu yüzden yayımlanmaz.

## Lisans

[MIT](../../LICENSE)
