# 暗棋 Banqi 🇹🇼

[English](README.md) | **正體中文**

台灣製作 🇹🇼。採用台灣規則的暗棋（Banqi、中國象棋暗棋玩法），使用
[Godot](https://godotengine.org) 4.7.2 與 GDScript 開發。可以兩人同機對弈，也可以挑戰五種強度的電腦對手。
遊戲介面為正體中文。

![標題畫面](docs/screenshots/title.png)
![三國模式對局](docs/screenshots/board.png)

## 開始遊玩

| 平台 | 取得方式 |
| --- | --- |
| 🌐 **網頁版（HTML5）** | [直接在瀏覽器遊玩](https://jfcc-github.github.io/darkChess/) |
| 🪟 Windows | 到[發行版本](https://github.com/JFCC-GITHUB/darkChess/releases/latest)下載 `banqi-<版本>-windows.zip` |
| 🐧 Linux | 到[發行版本](https://github.com/JFCC-GITHUB/darkChess/releases/latest)下載 `banqi-<版本>-linux.tar.gz` |
| 🍎 macOS | 到[發行版本](https://github.com/JFCC-GITHUB/darkChess/releases/latest)下載 `banqi-<版本>-macos.zip` |
| 🌐 網頁版（自行架設） | 到[發行版本](https://github.com/JFCC-GITHUB/darkChess/releases/latest)下載 `banqi-<版本>-web.zip` |

桌面版**沒有程式碼簽章**，所以 Windows 與 macOS 第一次開啟時會出現警告，
怎麼處理請看[平台注意事項](#平台注意事項)。

## 遊戲玩法

暗棋在 4 × 8 的棋盤上進行，32 顆棋子一開始全部蓋著並且洗牌。

- 輪到你時，可以翻開一顆蓋著的棋子，或將一顆自己已翻開的棋子往上、下、左、右移動一格。
- 第一顆被翻開的棋子，決定雙方各是紅方或黑方。
- 棋子可以吃掉階級相同或較低的敵方棋子。兵（卒）是例外：兵可以吃掉將（帥），
  而將（帥）不能吃兵（卒）。
- 炮（包）必須隔著剛好一顆棋子（翻開或蓋著都可以）直線跳過去才能吃子。
- 吃光對方所有棋子，或讓對方無棋可走，就獲勝。

開局畫面可以選玩法（預設「標準」，就是上面的規則）：

- **明棋連吃**：吃掉一顆後，同一顆棋子若還能吃敵方明棋，可以接著吃，數量不限；炮連吃時仍要隔一顆棋子。
  隨時可按「停手」，沒得吃就自動結束。連吃途中不能走空格。
- **暗棋連吃**：包含明棋連吃，另外可用明棋直接吃相鄰的暗棋（炮除外）。翻開是敵棋且吃得下，就吃掉並可繼續；
  吃不下，己方棋子出局、敵棋留在原地；翻到己方棋子只是翻開，連吃結束。

### 三方混戰

開局畫面按「三方混戰」進入獨立的選單，可三人同機，或一人對兩家電腦，同樣有標準、明棋連吃、暗棋連吃。

- 棋盤 6 × 8，紅、黑、綠各 16 子，共 48 子。綠方用字：王（將）、侍（士）、丞（象）、軒（車）、騎（馬）、拋（炮）、勇（卒）。
- 第一顆翻開的棋子決定先手的顏色，之後依紅、黑、綠的順序輪流。任何一方都可以吃另外兩方。
- 棋子被吃光就出局，留到最後的一方獲勝。還有三方時，無棋可走的一方跳過；只剩兩方時，無棋可走就輸。
- 認輸的一方出局，棋子留在棋盤上，其他人繼續。連續 150 步沒有吃子或翻子就和棋。
- 三方混戰不計入戰績。

完整規則與設計理由請見
[`specs/001-banqi-combat-game/spec.md`](specs/001-banqi-combat-game/spec.md)。

## 特色

- 兩人同機對弈，或單人對電腦。
- 開局畫面可選棋盤畫面：三國模式（預設，體素點陣角色）或木頭棋子；直式與橫式都能玩，支援觸控、滑鼠與純鍵盤。
- 電腦有五種強度：入門、休閒、標準、挑戰、大師。電腦使用 expectiminimax 搜尋，
  會把看不到的蓋牌也納入考量。
- 每次吃子都在棋盤上演出，七種棋子各有招式：帥將天降巨劍、仕士八卦旋風、相象震地、俥車輾過、傌馬躍擊、炮砲投石、兵卒連刺；吃到將帥時紅月升起。
- 所有音效與音樂都由程式即時合成，遊戲不含任何音訊檔案。
- 對局結束可按「再來一局」，用同樣的設定馬上重開；輸給電腦時會顯示對方還剩幾子，並和以前最接近的一次比較（三方混戰不留紀錄）。
- 內建像素字型，所以即使電腦沒有安裝任何中文字型，也能正確顯示中文。
- 內含測試，涵蓋規則、電腦對手、介面流程與字型字元。

## 更新紀錄

### 0.8.1（2026-12-23）

- 介面和棋子上的字更清楚（字型風格不變）：字級對齊點陣、整體放大、加陰影；木頭棋子與三國模式棋字牌的字加大、提高對比。
- 側欄重新排版，放大後的字在直式、橫式都放得下。

### 0.8.0（2026-12-23）

- 兩種棋盤（開局畫面選，會記住）：**三國模式**（預設，黃昏城樓與三國戰士，炮是投石車）與**木頭棋子**（點陣風木棋盤與木頭象棋）。
- 直式、橫式都能玩；支援觸控、滑鼠與純鍵盤（方向鍵移動、Enter 選取、Z 悔棋、X 停手、N 新局、R 認輸、O 聲音、K 略過戰鬥）。
- 選單、側欄、結算、戰績、聲音設定換成三國夜色風。
- 吃子直接在棋盤上演出，七種兵種各有招式與音效；紅方暖色、黑方冷色；走路與翻子動畫，吃到將帥後升起紅月。
- 包含 0.7.1 的修正：iPhone 橫向看得到選取框與可吃目標。規則與電腦對手沒有變動。

## 平台注意事項

下表說明哪些有測試過、哪些沒有。我只能在 Linux 與 Chrome 上測試。

| 平台 | 需求 | 說明 |
| --- | --- | --- |
| **Windows** | 64 位元（x86-64）Windows 10 以上（[Godot 系統需求](https://docs.godotengine.org/en/4.7/about/system_requirements.html)） | 未簽章。SmartScreen 會顯示「Windows 已保護您的電腦」，請按**其他資訊**，再按**仍要執行**。**尚未在真實的 Windows 上測試。** |
| **Linux** | 64 位元（x86-64）、glibc 2.28 以上（例如 Debian 10、Ubuntu 20.04、RHEL 8 以上）、X11 或 Wayland、Vulkan 或 OpenGL 顯示驅動程式 | 解壓縮後執行 `./banqi`。已在 Fedora 測試，**包含完全沒有安裝系統字型的情況**。沒有 ARM 版。若在舊顯示卡或虛擬機器上視窗打不開，請改用 `./banqi --rendering-method gl_compatibility`。聲音需要 PulseAudio、PipeWire 或 ALSA。 |
| **macOS** | Intel 機型需 macOS 11 以上，Apple 晶片機型需 macOS 13 以上（單一通用 App） | 已做 ad-hoc 簽章，但**未經 Apple 公證**。先開啟一次 `Banqi.app`，再到**系統設定 → 隱私權與安全性**，按**仍要打開**（Open Anyway）。macOS 15 以後，舊的「按右鍵 → 打開」已經沒有用。也可以在終端機執行 `xattr -dr com.apple.quarantine Banqi.app`。**尚未在真實的 Mac 上測試。** |
| **網頁** | 目前版本的 Chrome、Edge、Firefox 或 Safari，支援 WebGL 2，並且使用 **HTTPS**（或 `localhost`） | 第一次造訪時，頁面會自動重新載入一次，這是為了啟用電腦對手需要的多執行緒。Firefox 的**隱私視窗**會擋掉這個功能，請改用一般視窗。請不要直接從資料夾（`file://`）開啟 `index.html`。聲音在你第一次點擊後才會開始。下載量約 13 MB。只在 Chrome 測試過；Safari 與手機實機**尚未測試**。 |

## 從原始碼執行

需要 [Godot 4.7.2](https://godotengine.org/download)，並且 `godot` 要在 `PATH` 裡。

```
./play
```

執行測試：

```
godot --headless --path game --script res://tests/run.gd
```

全部通過時會印出 `checks N failed 0`。

## 建置

```
./build [linux|windows|macos|web|all]
```

壓縮檔會放在 `dist/`。第一次設定與網頁版架設方式，請看 [BUILDING.zh-TW.md](BUILDING.zh-TW.md)。

## 專案結構

| 路徑 | 內容 |
| --- | --- |
| `game/engine/` | 規則、棋盤、對局狀態與電腦對手，不含介面程式。 |
| `game/presentation/` | 畫面、棋盤繪製、對決動畫、音效合成。 |
| `game/assets/stacks/` | 三國模式與木頭棋子的圖，由 `godot --headless --path game --script res://tools/bake.gd` 產生，請勿手改。 |
| `game/tools/` | 上面那些圖的原始模型與烘圖程式，不打包進遊戲。 |
| `game/assets/fonts/` | 內建像素字型與其授權文件。 |
| `game/tests/` | 測試。 |
| `specs/`、`openspec/` | 設計規格與變更提案。 |

## 隱私

暗棋不蒐集任何資料，也不會連上網路。你的聲音設定只會存在你自己的裝置上
（桌面版存在遊戲的使用者資料夾，網頁版存在瀏覽器的儲存空間）。

## 授權 ⚖️

**僅限非商業用途免費使用；未經同意不得商業使用。**

- 程式碼：[PolyForm Noncommercial License 1.0.0](LICENSES/PolyForm-Noncommercial-1.0.0.md)
- 美術、音效與文件：[CC BY-NC-SA 4.0](LICENSES/CC-BY-NC-SA-4.0.txt)
- 第三方：Godot 引擎（MIT）與 Fusion Pixel 字型（SIL OFL 1.1）保有各自的授權，
  請見 [THIRD_PARTY_LICENSES.txt](THIRD_PARTY_LICENSES.txt)。

各部分適用哪一種授權，請見 [LICENSE](LICENSE)。若想洽詢商業使用，請到
[issues](https://github.com/JFCC-GITHUB/darkChess/issues) 留言。每個發行版本的壓縮檔都包含全部授權文件。
授權條款的法律效力以英文版全文為準。

暗棋 Banqi，作者 JFCC 🇹🇼
