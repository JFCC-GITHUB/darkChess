# 建置暗棋 🇹🇼

[English](BUILDING.md) | **正體中文**

## 事前準備

建置用的電腦必須是 **Linux**（`./build` 是 bash 指令碼，會用到 GNU `timeout`、`zip`、`unzip` 與 `tar`），
`./play` 同樣是 bash 指令碼。

- Godot 4.7.2（`godot` 要在 `PATH` 裡），以及 `zip`、`unzip`、`tar`。
- Godot 4.7.2 匯出範本（只需安裝一次，見下方）。

## 安裝匯出範本（只需一次）

```
curl -L -o /tmp/templates.tpz https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_export_templates.tpz
unzip -q /tmp/templates.tpz -d /tmp/godot-templates
mkdir -p ~/.local/share/godot/export_templates/4.7.2.stable
cp -r /tmp/godot-templates/templates/* ~/.local/share/godot/export_templates/4.7.2.stable/
```

如果缺少範本，`./build` 會檢查並印出這段提示。

## 使用方式

```
./build [linux|windows|macos|web|all]    # 預設：all
```

版本號來自 `game/project.godot` 裡的 `config/version`。Linux 版會做冒煙測試
（解壓縮到空的暫存資料夾，以 `--headless --quit-after 5` 執行）。
如果缺少 `LICENSE`、`LICENSES/` 或 `THIRD_PARTY_LICENSES.txt`，`./build` 會拒絕執行。

## 輸出檔案（在 `dist/`）

- `banqi-<版本>-linux.tar.gz`（x86-64）
- `banqi-<版本>-windows.zip`（內含 `banqi.exe`，x86-64）
- `banqi-<版本>-macos.zip`（內含 `Banqi.app`，通用版，ad-hoc 簽章）
- `banqi-<版本>-web.zip`（網頁版；解壓縮到任何靜態網頁資料夾即可）

每個壓縮檔都另外附有 `LICENSE`、`LICENSES/` 與 `THIRD_PARTY_LICENSES.txt`。
Godot 的授權要求隨遊戲附上它的授權聲明，字型與非商業授權也必須一併附上。

## 架設網頁版

網頁版使用多執行緒，而瀏覽器只允許「跨來源隔離」的頁面使用多執行緒。

- **試玩版：** 同一個 `Pages` 工作流程也會把 `master` 最新的內容建置到網站的 `/lab/`，發版前可先在手機上試。
- **GitHub Pages**（本專案自己的做法）：`Pages` 工作流程會從最新的發行版本取出網頁版壓縮檔並發布。
  網頁版內建的 service worker 會補上所需的標頭，所以不需要設定伺服器。第一次造訪會重新載入一次。
- **自己的伺服器：** 請用 **HTTPS** 提供解壓縮後的資料夾。為了讓啟動最順利，建議同時送出
  `Cross-Origin-Opener-Policy: same-origin` 與 `Cross-Origin-Embedder-Policy: require-corp`。
- **在本機試玩：** 執行 `python3 -m http.server --directory dist/web`，再開啟
  `http://localhost:8000`。請不要直接從資料夾（`file://`）開啟 `index.html`。
- Firefox 的隱私視窗會擋掉 service worker，所以多執行緒版在那裡無法啟動。

## 未簽章的版本

- macOS：先開啟一次 `Banqi.app`，再到「系統設定 → 隱私權與安全性」按「仍要打開」。
  （macOS 15 以後，舊的「按右鍵 → 打開」已經沒有用。）也可以執行
  `xattr -dr com.apple.quarantine Banqi.app`。這個 App 有 ad-hoc 簽章，但沒有經過 Apple 公證。
- Windows：SmartScreen 會顯示「Windows 已保護您的電腦」，請按「其他資訊」，再按「仍要執行」。

## 手動測試清單（作者從未測試過 Windows、macOS、Safari 與手機）

- [ ] 將壓縮檔解壓縮到全新的資料夾，並啟動遊戲
- [ ] 標題畫面出現，並且中文正常顯示（沒有十六進位方框）
- [ ] 開始一場對「大師」電腦的對局，並下到結束
- [ ] 吃子時，角色圖與聲音都正常
- [ ] 正常離開遊戲
- [ ] 網頁版：第一次造訪時頁面重新載入一次後遊戲開始；電腦思考時，瀏覽器分頁不會卡住
