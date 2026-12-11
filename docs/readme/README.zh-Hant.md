<p align="center"><a href="../../README.md">English</a> · <a href="README.zh-Hans.md">简体中文</a> · <b>繁體中文</b> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  一款連殘留檔案一起清理的 Mac App 解除安裝工具。<br>
  原生支援 Apple 晶片，使用 Swift 編寫。<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>下載 Uproot</b></a> · 需要 macOS 26 或以上版本
</p>

把 App 拖到垃圾桶，並不會清除它的設定、快取和背景項目，這些內容仍會留在你的磁碟上。Uproot 會把 App 連同它留下的所有內容一起移除。

- 在移除任何項目之前，先顯示找到的內容，由你決定移除哪些
- 只把項目丟到垃圾桶，絕不永久刪除，並協助你還原
- 能找到你很久以前已移除的 App 所留下的殘留檔案
- 可選的深入搜尋，用於尋找 App 放在資源庫之外的內容：命令列工具、外掛模組、以點開頭的檔案夾
- 會告訴你哪些項目它無法移除（例如 VPN 設定），以及該去哪裡處理
- 透過 Finder 移除需要管理者密碼的 App
- 免費開源，無需帳號，無追蹤，無網路存取
- 支援 14 種語言：英文、中文（簡體和繁體）、日文、韓文、德文、法文、西班牙文、葡萄牙文（巴西）、義大利文、荷蘭文、波蘭文、俄文和土耳其文

Uproot 是原生 SwiftUI App。它可在 Apple 晶片 Mac 上執行，也可在安裝了 macOS 26 的 Intel Mac 上執行。

## 安裝

1. 從[最新版本](https://github.com/jipjacob/uproot/releases/latest)下載 `Uproot-x.y.z.zip`。
2. 解壓縮後，把 **Uproot** 拖到「**應用程式**」檔案夾。
3. 打開 Uproot。macOS 會提示無法檢查該 App 是否含有惡意軟體，按一下**完成**。
4. 打開**系統設定 → 隱私權與安全性**，向下捲動，按一下 Uproot 提示旁邊的**強制打開**，然後用密碼或 Touch ID 確認。
5. 再次打開 Uproot。它會要求**完全取用磁碟**權限並顯示操作步驟。你也可以選擇**稍後再說**；Uproot 仍可使用，但會有一些殘留檔案留下。

第 3 步和第 4 步只需進行一次。macOS 之所以詢問，是因為 Uproot 是免費的，沒有使用付費的 Apple 開發者憑證簽署。Apple 在[打開來自未知開發者的 Mac App](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac)中對此有所說明。所有程式碼都在這裡，你可以自行檢查它做了什麼。

### 為什麼需要完全取用磁碟權限

macOS 會保護資源庫的部分內容，例如其他 App 存放在沙盒容器中的資料。沒有「完全取用磁碟」權限，macOS 不允許任何 App 移動這些內容，所以它們會被留下。Uproot 讀取這些檔案夾，只是為了找出屬於你所選 App 的檔案。

### 更新

下載新版本，並將其拖到「應用程式」檔案夾，取代舊版本。你的歷史記錄會保留。macOS 可能會再次要求完全取用磁碟權限，請允許。

## 使用方式

**App** 會列出你 Mac 上的 App。選擇一個，或從 Finder 把 App 拖到視窗中。Uproot 會顯示該 App 以及找到的所有相關檔案，按類型分組並附上大小。取消勾選你想保留的項目，或使用**全選**，然後按一下**丟到垃圾桶**。

**深入搜尋**是工具列中的一個按鈕，預設為關閉。開啟後，Uproot 還會尋找：

- 個人專屬檔案夾中以 App 名稱命名的隱藏檔案夾，例如 `~/.docker`，以及 `~/.config` 和 `/Users/Shared` 中的檔案夾
- App 安裝的外掛模組，例如音訊外掛模組和偏好設定面板
- `/usr/local/bin` 中連結到該 App 的命令列工具
- App 的安裝套件放在 `/Library` 或 `/usr/local` 中的單一檔案，依據安裝程式自帶的清單讀取

深入搜尋新增的所有項目都標有**深入搜尋**，且不會替你勾選。這些位置可能存放著你想保留的設定，或其他軟體也在使用的檔案，所以由你來選擇。

**殘留檔案**會尋找已不在你 Mac 上的 App 所留下的檔案。這裡不會替你勾選任何項目。每個項目都會顯示其檔案上次更改的時間：日期較近，代表仍有東西在使用它們。來自仍安裝有另一個 App 的開發者的項目會單獨列出，因為那個 App 可能仍在使用它們。

移除過項目之後，就會出現**歷史記錄**。它列出已丟到垃圾桶的項目，在清空垃圾桶之前，按一下即可還原。需要管理者密碼的項目是由 Finder 移動的；請在垃圾桶中用 Finder 的**還原**來還原它們。歷史記錄會標出哪些是這類項目。

當某個 App 首次需要管理者密碼時，macOS 會詢問是否允許 Uproot 控制 Finder。Uproot 透過 Finder 移動這些項目，而 Finder 會要求你輸入密碼。

## Uproot 如何決定移除什麼

靠猜測的解除安裝工具可能會移除錯誤的檔案。Uproot 遵循固定的規則：

- 它只查看 App 存放資料的檔案夾，例如 `~/Library/Caches`、`Preferences`、`Containers` 和 `Application Support`，並且只看其中直接包含的項目。你的文件絕不在範圍之內。
- 當檔案以 App 的 bundle 識別碼命名，或帶有 App 上顯示的完全相同的名稱時，才視為屬於該 App。Uproot 不會依名稱的一部分來比對。
- Apple 自己的 App 以及任何名為 `com.apple.*` 的項目絕不會被移除。
- 當另一個已安裝的 App 可能擁有某個檔案時，該檔案會被保留，或以未勾選的狀態顯示並附上原因。
- App 內嵌但並非自己編寫的輔助程式（例如隨附的 Python 或更新程式）不計算在內：無論這些軟體還安裝在別處的什麼位置，它們的檔案都屬於那個軟體。
- 先處理 App 本身。如果 macOS 拒絕移動它，它的資料就維持原樣。
- 沒有任何會永久刪除的程式碼。一切都會丟到垃圾桶。

## Uproot 不會碰的項目

當 Uproot 發現你正在移除的 App 有下列情況時，會告訴你，並為你打開相應的位置：

- App 新增的 VPN 和網路過濾器設定。macOS 把所有 App 的這類設定集中保存在一個受保護的檔案中，所以請在「系統設定」的「VPN」中移除。
- App 在登入時啟動的輔助程式。macOS 把它們列在「一般」›「登入項目與延伸功能」中。
- 已經在執行的背景項目。它們的檔案會丟到垃圾桶，但在你登出或重新啟動之前，它們仍會繼續執行。

下面這些項目，它絕不會碰觸或讀取：

- 你的鑰匙圈。App 可能把密碼或權杖存放在那裡；請在「鑰匙圈存取」中尋找該 App 的名稱。
- 你自己檔案中的檔案夾，例如 App 在「文件」中建立的檔案夾。
- 安裝程式建立的檔案夾；深入搜尋只會提供安裝程式放置的單一檔案，不會提供它的檔案夾。

## 從原始碼建置

你需要 Xcode 26 或以上版本。

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

選擇 **Uproot** scheme 並執行。專案檔由 `project.yml` 透過 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 產生；修改它之後，請執行 `xcodegen generate`。

尋找和移除檔案的規則位於 `UprootCore` 套件中，並有各自的測試：

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

翻譯位於 `Localization/`，每種語言一個檔案；`python3 scripts/make-strings.py` 會檢查它們並寫出字串目錄。`scripts/e2e.sh Uproot <folder>` 會讓建置好的 App 針對一台模擬的 Mac 執行：它會掃描、移除並還原一個虛擬 App。`scripts/release.sh <version>` 會建置用於發行的 zip。

**Uproot Lite** scheme 是沙盒版本，為可能推出的 Mac App Store 版本而保留。沙盒使它無法移動由安裝套件安裝的 App 以及其他 App 的容器，所以不對外發行。

## 授權

[MIT](../../LICENSE)
