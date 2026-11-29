# C 模組 — UI/UX 開發文件

> 專案：Multimedia-project<br>
> Repository：https://github.com/molang12123/Multimedia-project<br>
> 負責模組：C — UI/UX<br>
> 開發引擎：Godot 4.x<br>
> 腳本語言：GDScript<br>
> 畫面設計方向：深色背景、藍色強調、簡潔且具有節奏遊戲風格

---

## 1. 模組負責範圍

C 模組負責整個節奏遊戲的使用者介面（UI）與使用者體驗（UX）。

主要工作包括：

1. 主選單（MainMenu）
2. 選曲畫面（SongSelect）
3. 遊戲 HUD（RhythmHUD）
4. 暫停選單（PauseOverlay）
5. 遊戲教學（TutorialScreen）
6. 結算畫面（ResultsScreen）
7. 遊戲設定（SettingsScreen）

C 模組主要負責：
- 建立 UI 場景與節點。
- 設計畫面配置、按鈕、文字、顏色與互動效果。
- 接收 A、B、D 模組提供的資料並呈現在畫面上。
- 玩家操作時發出 UIPort 定義的訊號。
- 實作 UIPort 規範要求的 UI 更新方法。

C 模組不負責：
- 遊戲狀態管理。
- 場景流程控制。
- 音符生成與移動。
- 判定 PERFECT、GREAT、MISS。
- 分數與準確率計算。
- 音樂播放及音訊同步。

上述功能分別由其他模組負責。

---

## 2. 團隊模組分工

| 成員 | 模組 | 負責內容 |
|---|---|---|
| 李永華 | A | 核心架構、GameState、GameManager、場景流程與模組整合 |
| 余佳峻 | B | 節奏遊戲核心、音符、判定、分數 |
| 本人 | C | UI/UX、七個主要 UI 畫面 |
| 方禹鈞 | D | 音訊管理、歌曲目錄、譜面、音樂同步 |
| 陳昱翔 | E | 測試、Android、文件 |

### 模組互動原則

- A 負責管理整體遊戲流程。
- B 負責遊戲核心邏輯與判定。
- C 負責顯示資料及接收玩家操作。
- D 負責歌曲資料、音訊播放與譜面。
- E 負責測試與平台驗證。

C 不應直接修改 GameState，也不應直接操作 B 的分數計算邏輯。

---

## 3. 專案檔案位置

C 模組主要使用以下資料夾：

```text
Multimedia-project/
│
├── README.md
│
├── docs/
│   ├── core_architecture.md
│   ├── interfaces.md
│   └── ui_ux.md
│
├── scenes/
│   ├── core/
│   ├── mocks/
│   │
│   └── ui/
│       ├── main_menu.tscn
│       ├── song_select.tscn
│       ├── rhythm_hud.tscn
│       ├── pause_overlay.tscn
│       ├── tutorial_screen.tscn
│       ├── results_screen.tscn
│       └── settings_screen.tscn
│
├── scripts/
│   ├── core/
│   ├── mocks/
│   │
│   ├── interfaces/
│   │   └── ui_port.gd
│   │
│   └── ui/
│       ├── main_menu.gd
│       ├── song_select.gd
│       ├── rhythm_hud.gd
│       ├── pause_overlay.gd
│       ├── tutorial_screen.gd
│       ├── results_screen.gd
│       └── settings_screen.gd
│
├── scenes/
│   ├── rhythm/
│   └── audio/
│
├── scripts/
│   ├── rhythm/
│   └── audio/
│
└── charts/
```

注意：以上是預定的 C 模組檔案配置。建立前應先確認 Repository 實際目錄，避免覆蓋其他組員已建立的檔案。

---

## 4. UIPort 介面規範

C 模組必須遵守：

`res://scripts/interfaces/ui_port.gd`

目前團隊定義的介面：

```gdscript
class_name UIPort
extends Control

signal start_pressed()
signal song_selected(song_id: String, difficulty: String)

signal pause_requested()
signal resume_requested()
signal restart_requested()
signal menu_requested()
signal song_select_requested()
signal tutorial_requested()
signal settings_requested()
signal free_play_requested()

signal tap_requested()

func set_song_info(_song_id: String, _difficulty: String) -> void:
    pass

func set_score(_value: int) -> void:
    pass

func show_judgement(_result: Dictionary) -> void:
    pass

func set_paused(_paused: bool) -> void:
    pass

func set_result(_result: Dictionary) -> void:
    pass
```

### 4.1 C 模組訊號

| 訊號 | 用途 |
|---|---|
| start_pressed() | 開始遊戲流程 |
| song_selected(song_id, difficulty) | 玩家選擇歌曲與難度 |
| pause_requested() | 要求暫停 |
| resume_requested() | 要求繼續 |
| restart_requested() | 要求重新開始 |
| menu_requested() | 要求返回主選單 |
| song_select_requested() | 要求進入選曲畫面 |
| tutorial_requested() | 要求進入教學 |
| settings_requested() | 要求進入設定 |
| free_play_requested() | 要求進入自由遊玩 |

`tap_requested()` 是舊有 Mock HUD 使用的輔助訊號，正式 UI 不需要依賴它。

### 4.2 A 模組呼叫的 UI 方法

| 方法 | 用途 |
|---|---|
| set_song_info(song_id, difficulty) | 顯示歌曲與難度 |
| set_score(value) | 更新分數 |
| show_judgement(result) | 顯示判定結果 |
| set_paused(paused) | 更新暫停介面狀態 |
| set_result(result) | 顯示結算資料 |

### 4.3 必須遵守的原則

每個正式 UI 場景的腳本都應：

```gdscript
extends UIPort
```

不可重新宣告 UIPort 已有的訊號。

例如：

```gdscript
# 正確
extends UIPort

func _on_start_pressed() -> void:
    start_pressed.emit()
```

錯誤示範：

```gdscript
extends UIPort

# 錯誤：UIPort 已經定義過
signal start_pressed()
```

C 模組只能發出訊號，不應直接呼叫：

```gdscript
get_tree().change_scene_to_file(...)
```

也不應直接修改：

```gdscript
GameState.current_state = ...
```

實際場景切換與狀態管理由 A 模組的 GameManager 負責。

---

## 5. 七個 UI 場景實作說明

### 5.1 MainMenu — 主選單

檔案：

```text
scenes/ui/main_menu.tscn
scripts/ui/main_menu.gd
```

主要節點：

```text
MainMenu
└── Background
    └── Content
        ├── Title
        ├── Subtitle
        ├── Spacer
        ├── StartButton
        ├── FreePlayButton
        ├── TutorialButton
        ├── SettingsButton
        └── VersionLabel
```

按鈕與訊號：

| 按鈕 | 發出的訊號 |
|---|---|
| START | start_pressed |
| FREE PLAY | free_play_requested |
| TUTORIAL | tutorial_requested |
| SETTINGS | settings_requested |

實作原則：
- `_ready()` 中連接按鈕事件。
- 按鈕被點擊時 emit 對應訊號。
- 不直接切換場景。

目前進度：四個訊號已經完成測試。

### 5.2 SongSelect — 選曲畫面

檔案：

```text
scenes/ui/song_select.tscn
scripts/ui/song_select.gd
```

主要節點：

```text
SongSelect
└── Background
    └── Content
        ├── Header
        │   ├── BackButton
        │   └── Title
        ├── SongList
        │   ├── SongButton1
        │   ├── SongButton2
        │   └── SongButton3
        ├── DifficultyTitle
        ├── DifficultyContainer
        │   ├── EasyButton
        │   ├── NormalButton
        │   └── ChallengeButton
        └── ConfirmButton
```

功能：
- 顯示歌曲清單。
- 選擇歌曲。
- 選擇難度。
- 確認歌曲選擇。
- 返回上一層選單。

訊號：

```gdscript
menu_requested.emit()

song_selected.emit(
    selected_song_id,
    selected_difficulty
)
```

難度只能使用：

```text
easy
normal
challenge
```

注意：
- song_id 必須是 String。
- 不可以自行使用 int 作為正式 song_id。
- 不可以自行假設 D 模組的歌曲 ID。
- 正式歌曲資料應由 D 模組的 `AudioManager.get_song_catalog()` 提供。
- `song_01`、`song_02`、`song_03` 僅為 UI 測試用假資料。
- 舊有 B Prototype 使用的 `hard` 與正式介面的 `challenge` 不可直接混用，需由團隊確認對應方式。

### 5.3 RhythmHUD — 遊戲 HUD

檔案：

```text
scenes/ui/rhythm_hud.tscn
scripts/ui/rhythm_hud.gd
```

主要節點：

```text
RhythmHUD
└── HUDContainer
    ├── TopBar
    │   ├── ScoreContainer
    │   │   ├── ScoreTitle
    │   │   └── ScoreLabel
    │   └── PauseButton
    └── JudgementContainer
        └── JudgementLabel
```

功能：
- 顯示分數。
- 顯示判定文字。
- 提供暫停按鈕。

主要方法：

```gdscript
func set_score(value: int) -> void:
    score_label.text = "%06d" % value
```

```gdscript
func show_judgement(result: Dictionary) -> void:
    var judgement: String = str(
        result.get("judgement", result.get("result", ""))
    )

    judgement_label.text = judgement.to_upper()
```

暫停按鈕：

```gdscript
func _on_pause_pressed() -> void:
    pause_requested.emit()
```

注意：
- 分數由 B 計算，C 只顯示。
- 判定資料格式必須與 B 確認。
- `judgement`、`result` 目前是程式測試時使用的候選欄位，尚未確認為正式資料格式。
- Combo 若要顯示，需先與 A、B 討論是否擴充 UIPort。
- 不可自行建立與正式架構衝突的分數系統。

### 5.4 PauseOverlay — 暫停選單

檔案：

```text
scenes/ui/pause_overlay.tscn
scripts/ui/pause_overlay.gd
```

主要節點：

```text
PauseOverlay
└── Background
    └── CenterContainer
        └── Panel
            └── Content
                ├── Title
                ├── ResumeButton
                ├── RestartButton
                └── MenuButton
```

按鈕：

| 按鈕 | 訊號 |
|---|---|
| RESUME | resume_requested |
| RESTART | restart_requested |
| MAIN MENU | menu_requested |

重要設定：

```text
PauseOverlay
Inspector
└── Process
    └── Mode = Always
```

原因：
遊戲暫停時，暫停選單仍必須能接收玩家輸入。

顯示控制：

```gdscript
func set_paused(paused: bool) -> void:
    visible = paused
```

注意：
- PauseOverlay 的 Process Mode 必須設為 Always。
- 是否真正暫停 SceneTree 或音樂由 A、D 負責。
- C 不可自行操作遊戲暫停狀態。

### 5.5 TutorialScreen — 教學畫面

檔案：

```text
scenes/ui/tutorial_screen.tscn
scripts/ui/tutorial_screen.gd
```

主要節點：

```text
TutorialScreen
└── Background
    └── Content
        ├── Header
        │   ├── BackButton
        │   └── Title
        ├── IntroLabel
        ├── ControlsPanel
        │   └── ControlsContent
        ├── JudgementPanel
        │   └── JudgementContent
        └── StartButton
```

功能：
- 顯示遊戲操作說明。
- 顯示判定說明。
- 返回主選單。
- 通知 A 開始遊戲流程。

訊號：

```gdscript
func _on_back_pressed() -> void:
    menu_requested.emit()

func _on_start_pressed() -> void:
    start_pressed.emit()
```

注意：
- 判定文字及時間區間應以 B 模組實際實作為準。
- 不可自行宣稱 PERFECT、GREAT 的毫秒範圍。
- GOT IT 目前使用 start_pressed，是暫定流程；正式教學結束後要進入哪個場景應由 A 確認。

### 5.6 ResultsScreen — 結算畫面

檔案：

```text
scenes/ui/results_screen.tscn
scripts/ui/results_screen.gd
```

主要節點：

```text
ResultsScreen
└── Background
    └── Content
        ├── Title
        ├── RankLabel
        ├── ScoreTitle
        ├── ScoreLabel
        ├── StatsContainer
        │   ├── PerfectTitle
        │   ├── PerfectValue
        │   ├── GreatTitle
        │   ├── GreatValue
        │   ├── MissTitle
        │   └── MissValue
        ├── AccuracyTitle
        ├── AccuracyLabel
        └── Buttons
            ├── RetryButton
            └── MenuButton
```

顯示項目：
- Rank
- Total Score
- PERFECT 數量
- GREAT 數量
- MISS 數量
- Accuracy

主要方法：

```gdscript
func set_result(result: Dictionary) -> void:
    # 依照 A、B 提供的資料更新 UI
    pass
```

訊號：

```gdscript
restart_requested.emit()
menu_requested.emit()
```

注意：
- 分數與統計由 B 計算。
- Dictionary 欄位名稱必須與 A、B 確認。
- accuracy 必須確認是 0–1 或 0–100。
- Rank 門檻必須與團隊確認。
- 目前 `score`、`perfect`、`great`、`miss`、`accuracy` 是測試用假設，不應直接視為正式 API。
- 不可在 C 模組重新計算正式分數或判定統計。

### 5.7 SettingsScreen — 設定畫面

檔案：

```text
scenes/ui/settings_screen.tscn
scripts/ui/settings_screen.gd
```

主要節點：

```text
SettingsScreen
└── Background
    └── CenterContainer
        └── Panel
            └── Content
                ├── Title
                ├── MusicContainer
                │   ├── MusicLabel
                │   └── MusicSlider
                ├── MusicValue
                ├── SFXContainer
                │   ├── SFXLabel
                │   └── SFXSlider
                ├── SFXValue
                └── BackButton
```

功能：
- 調整音樂音量。
- 調整音效音量。
- 顯示目前音量百分比。
- 返回主選單。

Slider 設定：

| 屬性 | 數值 |
|---|---|
| Min Value | 0 |
| Max Value | 100 |
| Step | 1 |
| Value | 100 |

音量換算：

```gdscript
music_volume = value / 100.0
sfx_volume = value / 100.0
```

D 模組預定提供：

```gdscript
AudioManager.set_music_volume(value)
AudioManager.set_sfx_volume(value)
```

其參數範圍為 0.0–1.0。

注意：
- 目前 UI 版本只更新 Slider 與百分比文字。
- 正式整合前需與 A、D 確認音量控制的呼叫方式。
- 不可自行假設 UIPort 已有音量變更訊號。
- 音量的實際控制由 AudioManager 負責。

---

## 6. 模組整合關係

### 6.1 UI 操作流程

```text
MainMenu
   |
   | start_pressed
   v
GameManager (A)
   |
   v
SongSelect
   |
   | song_selected(song_id, difficulty)
   v
GameManager (A)
   |
   v
RhythmGameController
   |
   +----------------------+
   |                      |
   v                      v
RhythmHUD (C)         AudioManager (D)
   |                      |
   | set_score()          | get_song_time()
   | show_judgement()     | play_song()
   |                      |
   +----------+-----------+
              |
              v
          ResultsScreen
```

以上是概念流程，正式場景名稱、呼叫時機及資料傳遞方式仍以 A 模組實際整合為準。

### 6.2 UI 與 A 模組

C 發出訊號：

```gdscript
start_pressed.emit()
song_selected.emit(song_id, difficulty)
pause_requested.emit()
resume_requested.emit()
restart_requested.emit()
menu_requested.emit()
```

A 接收訊號後負責：
- 場景切換。
- 遊戲狀態更新。
- 暫停與繼續。
- 重新開始。
- 將遊戲資料傳回 UI。

### 6.3 UI 與 B 模組

B 提供遊戲資料，C 負責顯示：

```text
B → A → C
```

例如：
- 分數。
- 判定結果。
- 結算統計。
- 準確率。

C 不直接操作 B 的內部節奏判定程式。

### 6.4 UI 與 D 模組

D 預定提供：

```gdscript
AudioManager.get_song_catalog()
AudioManager.set_music_volume(value)
AudioManager.set_sfx_volume(value)
AudioManager.play_song(song_id)
AudioManager.get_song_time()
```

C 主要需要：
- 從歌曲目錄取得歌曲資料。
- 將選曲結果交給 A。
- 提供音量設定介面。

正式呼叫方式需與 A、D 確認，避免破壞模組依賴方向。

---

## 7. Godot 開發注意事項

### 7.1 場景與腳本命名

建議使用小寫 snake_case：

```text
main_menu.tscn
main_menu.gd
song_select.tscn
song_select.gd
```

節點使用 PascalCase：

```text
MainMenu
StartButton
ScoreLabel
```

### 7.2 節點路徑

使用 `$Node/Child` 時，必須確認場景節點名稱與階層完全一致。

例如：

```gdscript
@onready var score_label: Label = \
    $HUDContainer/TopBar/ScoreContainer/ScoreLabel
```

如果修改場景樹，必須同步檢查 GDScript 的節點路徑。

### 7.3 UIPort 繼承

所有正式 UI 場景都應繼承：

```gdscript
extends UIPort
```

不要重複宣告 UIPort 已定義的訊號。

### 7.4 Process Mode

PauseOverlay 必須使用：

```text
Process Mode = Always
```

否則遊戲暫停時可能無法操作暫停選單。

### 7.5 場景切換

C 不應直接執行：

```gdscript
get_tree().change_scene_to_file(...)
```

所有流程交由 A 的 GameManager 控制。

### 7.6 測試訊號

開發期間可以使用：

```gdscript
start_pressed.connect(func():
    print("Signal: start_pressed")
)
```

測試完成後必須移除臨時測試程式，避免正式整合時重複連接訊號或產生多餘輸出。

### 7.7 測試假資料

以下資料只能用於 UI 開發測試：

```gdscript
"song_01"
"song_02"
"song_03"
```

以及尚未確認的結算 Dictionary 欄位。

正式整合時必須改成團隊確認的資料格式。

---

## 8. GitHub 協作注意事項

Repository：

https://github.com/molang12123/Multimedia-project

### 8.1 開發前

1. 先取得最新 main 分支。
2. 確認其他組員是否修改相同檔案。
3. 確認 `interfaces.md` 是否有更新。
4. 不要直接覆蓋其他模組的檔案。

### 8.2 C 模組修改範圍

主要修改：

```text
scenes/ui/
scripts/ui/
docs/ui_ux.md
```

若要修改：

```text
scripts/interfaces/ui_port.gd
docs/interfaces.md
```

應先與 A 模組討論。

### 8.3 建議 Git 提交訊息

```text
feat(ui): add main menu
feat(ui): add song selection screen
feat(ui): add rhythm HUD
feat(ui): add pause overlay
feat(ui): add tutorial screen
feat(ui): add results screen
feat(ui): add settings screen
docs(ui): add UI implementation documentation
```

建議每完成一個畫面就提交一次，不要將所有修改累積成單一大型提交。

---

## 9. 目前進度與待辦事項

以下進度依開發紀錄整理；除 MainMenu 的四個訊號外，其餘畫面仍應以實際 Godot 專案測試結果為準。

| 項目 | 目前紀錄 |
|---|---|
| MainMenu | 四個訊號已測試 |
| SongSelect | 已提供實作與測試步驟，待確認實際完成狀態 |
| RhythmHUD | 已提供實作與測試步驟，待確認實際完成狀態 |
| PauseOverlay | 已提供實作與測試步驟，待確認實際完成狀態 |
| TutorialScreen | 已提供實作與測試步驟，待確認實際完成狀態 |
| ResultsScreen | 已提供實作與測試步驟，待確認實際完成狀態 |
| SettingsScreen | 已提供實作與測試步驟，待確認實際完成狀態 |
| A 模組整合 | 待確認 |
| B 模組資料格式 | 待確認 |
| D 模組音量整合 | 待確認 |
| Android UI 測試 | 待進行 |

### 下一階段優先事項

1. 確認七個場景與腳本都已建立。
2. 逐一執行 F6，確認沒有 GDScript 錯誤。
3. 確認所有 UI 腳本都繼承 UIPort。
4. 與 A 確認訊號連接及場景切換方式。
5. 與 B 確認判定與結算資料格式。
6. 與 D 確認歌曲目錄及音量控制方式。
7. 將 UI 場景整合至正式遊戲流程。
8. 進行 Android 解析度、觸控及版面測試。

---

## 10. 正式整合前的檢查清單

- [ ] 七個 UI 場景都已建立。
- [ ] 七個 UI 腳本都已建立。
- [ ] 所有腳本都繼承 UIPort。
- [ ] 沒有重複宣告 UIPort 訊號。
- [ ] 所有按鈕都能正常觸發。
- [ ] 所有節點路徑都正確。
- [ ] PauseOverlay 設為 Process Mode = Always。
- [ ] SongSelect 已接上正式歌曲目錄。
- [ ] Difficulty 使用 easy、normal、challenge。
- [ ] RhythmHUD 已確認 B 的判定資料格式。
- [ ] ResultsScreen 已確認正式結算資料格式。
- [ ] SettingsScreen 已確認 AudioManager 呼叫方式。
- [ ] C 沒有直接修改 GameState。
- [ ] C 沒有直接控制場景切換。
- [ ] 已與 A、B、D 完成介面確認。
- [ ] 已完成 Android UI 測試。

---

## 11. 參考文件

正式開發時應搭配閱讀：

- `README.md`：專案整體說明與啟動方式。
- `docs/core_architecture.md`：核心架構、模組分工及場景流程。
- `docs/interfaces.md`：A、B、C、D 的介面契約。
- `scripts/interfaces/ui_port.gd`：C 模組正式介面定義。

**最重要的開發原則：C 模組負責 UI 呈現與玩家操作訊號，遊戲流程由 A 管理，節奏判定由 B 負責，音訊與歌曲資料由 D 提供。任何跨模組介面變更都應先與相關組員確認。**