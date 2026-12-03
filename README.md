# 銀齡節奏（Silver Rhythm）

![Silver Rhythm 遊戲圖示](icon.svg)

Silver Rhythm 是以音樂節奏遊玩為核心的 Godot 遊戲專案，提供歌曲選擇、節奏挑戰、自由演奏，以及可個人化的長者友善介面。遊戲支援桌面滑鼠與鍵盤操作，並包含手機觸控介面。

> 本說明依目前 `main` 分支及工作目錄中實際存在的場景、程式與素材整理。Android 裝置、匯出權限及實際觸控手感仍需以實機驗收。

## 專案目標與設計理念

- 以 1280 × 720 橫向畫面為主要 UI 設計尺寸。
- 提供清楚的操作提示、大字體選項、足夠的觸控區域及高對比主題。
- 讓玩家自行設定字體、配色、動畫、音量、角色引導與震動回饋。
- 保持遊戲流程、節奏判定、音訊播放及 UI 呈現分層，避免設定畫面直接管理節奏核心。

## 開發環境與技術

| 項目 | 說明 |
| --- | --- |
| 引擎 | Godot 4.7.2 |
| 程式語言 | GDScript |
| 設計尺寸 | 1280 × 720，橫向 |
| 圖形相容模式 | Godot GL Compatibility |
| 設定保存 | `ConfigFile`，存於 `user://settings.cfg` |

遊戲專案沒有外部 GDScript 執行期套件需求。譜面產生工具 `tools/make_chart.py` 是選用工具；若要使用，需另外安裝 Python、`librosa` 與 `numpy`。

## 遊戲特色

- **節奏遊戲：** 雙軌音符玩法，包含點擊、長按及上下滑動音符。
- **難度選擇：** 每首歌曲提供簡單、普通及挑戰難度。
- **分數與判定：** 遊戲內顯示 Perfect、Good、Miss 判定與 Combo；結算頁顯示分數、準確率、判定統計及 S–D 評級。
- **歌曲影片：** 歌曲譜面可連結影片；目前部分歌曲有對應影片素材。
- **自由演奏：** 使用合成音色演奏八個音高，可選鋼琴、木琴或鼓樂，並支援節拍器、錄製、回放及保存紀錄。
- **可個人化 UI：** 設定會保存，返回場景或重新啟動後可沿用。

### 目前歌曲譜面

| 譜面 ID | 曲目名稱 | 備註 |
| --- | --- | --- |
| `monkey_dancing` | Monkey Dancing (Driftveil City) | 譜面含簡單、普通、挑戰難度；連結本機音訊及影片 |
| `demo_local` | Demo (click track) | 本機示範節拍音訊，提供三種難度 |

曲目標題與譜面資訊取自 `charts/`。曲目素材的授權資訊請以專案實際授權文件為準；未列明的素材不可據此推定為可再散布或商用。

## 主要遊戲畫面

### 主選單

提供開始遊戲、自由演奏、教學及設定入口，並可顯示角色提示。

### 選歌與難度

從 AudioManager 載入歌曲清單，選擇歌曲及簡單、普通或挑戰難度，再開始遊玩。

### 節奏遊戲與暫停

節奏場景以兩條音符軌道及中央影片區呈現遊戲內容。桌面可使用 `F`／`J` 點擊或長按，`E`／`I` 上滑、`D`／`K` 下滑；手機可在對應軌道觸控。右上角按鈕、`Esc` 或 Android 返回鍵可暫停。

暫停選單提供繼續、遊戲設定、重新開始、返回選歌及返回主選單；離開或重開前會顯示確認視窗。音樂音量、打擊音效音量及音符速度可在暫停時調整。

### 結算

顯示評級、總分、準確率、Perfect／Good／Miss 統計，並提供重新開始、返回選歌及返回主選單。

### 教學

說明節奏操作方式，並提供返回主選單的操作。

### 自由演奏

提供八個音高按鍵、鋼琴／木琴／鼓樂合成音色、可調 BPM 的節拍器、演奏統計、錄製與回放。保存的紀錄寫入 `user://free_play_records`；目前 UI 沒有載入舊紀錄的功能，錄製內容為音符事件而非麥克風錄音。

## 動物角色選擇

設定中心目前提供七個有各自圖片及對應叫聲的角色。選擇器為單一角色卡片區，不含舊版的角色分類。

| 角色 | 圖片 | 對應叫聲 |
| --- | --- | --- |
| 狗狗 | `assets/characters/dog.png` | `mixkit-dog-barking-twice-1.wav` |
| 牛 | `assets/characters/cow.png` | `mixkit-cow-moo-in-the-barn-1751.wav` |
| 山羊 | `assets/characters/goat.png` | `mixkit-farm-goat-baa-1763.wav` |
| 馬 | `assets/characters/horse.png` | `mixkit-scared-horse-neighing-85.wav` |
| 貓頭鷹 | `assets/characters/owl.png` | `mixkit-owl-in-a-forest-2466.wav` |
| 豬 | `assets/characters/pig.png` | `mixkit-pig-grunting-3.wav` |
| 猴子 | `assets/characters/monkey.png` | `mixkit-cartoon-monkey-mocking-and-giggling-108.wav` |

玩家可選取角色、試聽或停止叫聲；叫聲使用獨立的設定開關與音量，預覽時會先停止上一個角色音效，且不會在正式節奏遊戲播放期間試聽。專案中可能保留其他動物圖片或音效檔，但它們不屬於目前七角色選擇器的對應清單。

## 背景音樂與音效

### 選單背景音樂

設定中心提供目前工作目錄中存在的三首背景音樂，可選擇曲目、預覽、停止試聽、開關播放及調整音量。

| 設定顯示名稱 | 素材檔案 |
| --- | --- |
| 電子氛圍 | `assets/audio/background_music/003_Vaporware.mp3` |
| 晨光微粒 | `assets/audio/background_music/first_light_particles.wav` |
| 勿忘我（F 大調） | `assets/audio/background_music/forget_me_not_in_f_major.ogg` |

AudioManager 使用獨立的背景音樂播放器與 `BackgroundMusic` 音訊 Bus，切換時以淡出／淡入處理。節奏遊戲及自由演奏播放期間會停止選單背景音樂；暫停或回到非遊戲畫面時依目前設定同步。

### 其他音效

- AudioManager 管理遊戲歌曲、遊戲判定音效、按鍵音效及動物叫聲，並提供總靜音與音量設定。
- 遊戲判定音效及按鍵音效可各自開關與調整音量。
- 動物叫聲可獨立開關及調整音量。
- 自由演奏的樂器音色由程式合成。
- 角色語音及結算提示音目前沒有可用素材，因此相關設定保留但停用；文字提示仍可顯示。

## 設定中心與無障礙選項

設定透過 `GameSettings` 管理，使用 `user://settings.cfg` 保存；缺少欄位時使用預設值。

| 分類 | 目前提供的設定 |
| --- | --- |
| 畫面 | 字體大小 90%、100%、115%、130%；標準、高對比、暖色主題；完整、簡化、關閉非必要動畫 |
| 角色引導 | 七種角色、文字引導、自動提示、重要操作提示、重播提示、字幕及動物叫聲 |
| 聲音 | 選單背景音樂、遊戲音樂、按鍵音效、遊戲判定音效、動物叫聲、總靜音與音量 |
| 震動 | 震動開關、低／中／高強度及測試按鈕 |
| 輔助 | 長者友善模式、較大的觸控操作區、觸控波紋效果及恢復預設設定 |

長者友善模式會暫時套用特大字、高對比、簡化動畫、引導提示及較大的操作區，不會強制變更玩家的聲音或震動選擇；關閉後回到玩家原先設定。震動程式只在 Android 平台呼叫 Godot 手機震動 API，桌面版會略過；Android 匯出權限與實機震動尚待確認。

## UI 動畫與場景轉場

`scripts/ui/ui_animation_manager.gd` 提供共用 UI 動畫，包括主要 UI 的左右滑動場景轉場、按鈕按壓回饋、結算資訊依序顯示，以及不攔截操作的觸控波紋。觸控波紋可獨立關閉；節奏遊戲進行中不顯示一般 UI 波紋。

動畫模式可選：

- **完整：** 一般轉場、按鈕縮放回饋、觸控波紋及結算資訊序列。
- **簡化：** 縮短轉場並簡化非必要效果。
- **關閉非必要動畫：** 不執行非必要動畫，仍保留按鈕基本按壓亮度回饋與必要判定提示。

## 專案資料夾

```text
assets/
  audio/animal_sounds/       動物叫聲素材
  audio/background_music/    三首選單背景音樂
  characters/                動物角色圖片
  licenses/                  素材來源及授權紀錄
audio/                       遊戲歌曲及示範音效
charts/                      歌曲譜面 JSON
docs/                        介面、節奏核心及整合文件
scenes/
  core/                      啟動與節奏遊戲組合場景
  free_play/                 自由演奏場景
  mocks/                     測試用 Mock 場景
  rhythm/                    節奏軌道與音符場景
  ui/                        主選單、選歌、HUD、暫停、結算、設定、教學
scripts/
  audio/                     AudioManager
  core/                      GameManager、GameState、流程控制
  free_play/                 自由演奏
  interfaces/                模組介面
  mocks/                     測試替身
  rhythm/                    節奏軌道與音符邏輯
  shared/                    GameSettings
  ui/                        UI 場景腳本、偏好與動畫
tests/
  core/                      核心狀態測試
  rhythm/                    節奏流程測試
tools/                       譜面產生工具
video/                       歌曲影片素材
```

## 安裝與執行

1. 安裝 Godot 4.7.2。
2. 在 Godot Project Manager 選擇 **Import**，開啟專案根目錄的 `project.godot`。
3. 按 **F5** 執行專案。主場景由 `project.godot` 指向 `scenes/core/bootstrap.tscn`。
4. 若要執行指定場景，可在編輯器開啟場景後按 **F6**。

可在已安裝 Godot 並將命令列執行檔加入 `PATH` 的環境執行測試：

```bash
godot --headless --path . --script res://tests/core/core_state_test.gd
godot --headless --path . res://tests/rhythm/flow_test.tscn
```

自由演奏與節奏遊戲的手機觸控、Android 返回鍵、匯出及震動功能，仍應使用實際 Android 裝置驗收。

## 素材來源與授權

請查閱 [素材授權紀錄](assets/licenses/ASSET_CREDITS.md)。目前紀錄指出：

- 動物圖片的原作者、來源網址及授權尚未確認。
- 狗狗叫聲記錄為 Mixkit Sound Effects Free License，文件註明可用於遊戲且不需署名；原始下載未保留個別作者及精確素材頁面。
- 其他動物叫聲及三首背景音樂的作者、來源或授權未在目前授權文件中完整記錄。

因此，不能僅依素材已存在於專案中，就推定其可再散布或商用。發布前請補齊並確認每項素材的原始授權與署名要求。

## 開發團隊與分工

依專案介面文件所述的模組分工：

| 模組 | 負責範圍 |
| --- | --- |
| A | 核心流程、GameManager、GameState 與模組整合 |
| B | 節奏軌道、音符及判定 |
| C | UI 場景與使用者介面 |
| D | AudioManager、音訊與歌曲資料 |
| E | Android 測試 |

目前 README 未列出個別組員姓名；跨模組訊號與函式契約請參閱 [介面文件](docs/interfaces.md)。

## 相關文件

- [節奏核心說明](docs/rhythm_core.md)
- [模組介面](docs/interfaces.md)
- [整合備註](INTEGRATION.md)
- [自由演奏說明](FREE_PLAY.md)
- [素材授權紀錄](assets/licenses/ASSET_CREDITS.md)
