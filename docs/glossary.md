# 英語用語集

このファイルは Nonet の英語版の用語集で、翻訳する人のための訳語の基準です。アプリの文字列カタログ（`Localizable.xcstrings`）、設定画面、利用ガイド、販売サイト（`site/en/`）を英語にするときは、ここにある訳語をそのまま使ってください。macOS に Apple 自身の用語があるもの（システム設定、アクセシビリティ、ショートカット、Open at Login など）はそれに合わせました。公開済みの英語サイトの言い回しとも食い違わないようにしています。大文字・小文字の使い分けも Apple に合わせます。ウインドウ名、メニュー項目、ボタン、ポップアップの選択肢、タブ名は Title Case にします（例: Check for Updates…、Center of Screen）。設定の項目名、チェックボックス、説明文、メッセージは、文頭だけを大文字にする sentence case にします（例: Open at login）。販売サイトの見出しは今のまま sentence case です。新しい用語が必要になったら、訳す前にこの表へ追加してください。

| Japanese | English | Note |
|---|---|---|
| Nonet | Nonet | Product name. Never translate, never all caps. |
| 4本指でタップ / 4本指のタップ | tap with four fingers / four-finger tap | The way to open the board, and to close it again without running anything: put four fingers on the trackpad together and lift them right away. App: "Tap the trackpad with four fingers to open a board of buttons that changes with each app" (the tagline shared by the welcome guide and About), "Tap the trackpad lightly with four fingers (don't press down)". Japanese says 4本指で（軽く）タップ; 押す alone can't be told from a click. Short forms on the board: "4-finger tap: close". The figure label in the welcome guide is "Four-finger tap". Never "press", "click", "long press" / 長押し or "swipe" for opening. It has nothing to do with the macOS Force Click setting, and there is no setting for how to open or how easily. |
| ボード / ボタンのボード（HUD） | board / button board (the HUD) | What opens in the middle of the screen: a panel with the same shape as the trackpad, where every button shows its icon and name. Japanese calls it ボード; the first mention on a screen is ボタンのボード（HUD）. English: "the board"; first mention "the button board (HUD)" (Settings captions) or "a board of buttons (the HUD)" (welcome guide). Site: "a board of nine buttons opens in the middle of the screen". Do not use "panel", "palette", "overlay", "grid" (that is the layout) or "ring" for it. |
| 同じ場所を1本指でタップ | tap the same spot with one finger | How a button is run: the board maps to the whole trackpad, so you tap the trackpad where the button is on the board. App: "Tap the same spot as the button you want with one finger to run it", "tap the trackpad at the top left with one finger". Site: "Tap the same spot". The pointer is not used and stays put while the board is open. Tapping an empty button or the line between two buttons runs nothing and leaves the board open. Never "point at", "slide to" or "lift on" a button. |
| キーを押す（閉じる） | press a key | Keyboard only. Pressing any key while the board is open closes it without running anything, and the key still reaches the front app: "tap with four fingers again or press a key to close". |
| 修飾キー | modifier key | Apple term. |
| マス / ボタン | button | Use "button" everywhere users see it: the app, the guide and the site. The site's visible English copy uses "button" throughout: the title "nine buttons for every app", "a board of nine buttons", and "profiles, buttons, actions" in the privacy policy. In Japanese, one cell on the board is ボタン (the welcome guide, Settings › General, the board itself and the site); where you edit them (Settings › Profiles, the Nonet menu, tips, the filter placeholder) it is マス, so マス never competes with real push buttons in Settings. Both are "button" in English. "cell" and "tile" appear only as HTML/CSS class names in the site's illustrations, and in code such as `CellIconView`. Users never see them, so they can stay as code names. "cell" reads like a spreadsheet cell and "tile" like a passive decoration. "button" tells people that tapping it runs something. To avoid confusing it with push buttons in the Settings window, docs refer to on-screen controls by their label ("click Add Profile"), not as "the … button". |
| 9つのボタン | nine buttons; 3×3 grid | Spell out "nine" for the set (site: "Your trackpad becomes nine buttons."). A page holds nine buttons by default and can hold 4, 6, 8, 9 or 12, so outside the site's headlines say "the board" or "the buttons", not "the nine buttons". Use "grid" only for the layout itself ("a 3×3 grid"). Always use × (U+00D7), never x. Some Settings captions still say 9マス / "nine buttons" for a profile's buttons ("Nine buttons used when %@ is in front"). |
| 空きマス | empty button | Site: "an empty button". Do not use "blank" or "unassigned". |
| マスの境目 / ボタンの境目 | line between two buttons | A tap right on the line between two buttons runs nothing (the board stays open). The guide: "the line between two buttons". While you slide a finger, the highlight follows it from button to button, with a light tick each time. |
| HUD | HUD | Keep the acronym and write "the HUD". Do not expand it in the UI. It now appears only next to the first mention of the board on a screen: "the button board (HUD)". Everywhere else say "the board" (see ボード). Code keeps the name (`HUDView`, `HUDStore`). Do not use "heads-up display", "overlay" or "palette" as its name. |
| ハイライト / 白く光る | highlight / highlighted | "The button under your finger is highlighted." (white while a tap would run it; a white outline once the finger has slid, when lifting no longer runs it). Do not use "glow" or "light up". |
| 実行する | run | Site: "buttons no longer run". Use "run" for buttons, actions, scripts and shortcuts. Avoid "execute", "fire" and "trigger" (as a verb). |
| 指を置く | put a finger down / rest a finger | Touching the trackpad without pressing down: "put four fingers down together and lift them right away", "While a finger rests on that button…". For the trackpad, Japanese uses タップ / 置く / 滑らせる / スワイプ / 離す, never 長押し; English uses "tap", "put down" / "rest", "slide", "swipe" and "lift", never "long press" or "touch and hold". 押し込む / "press down" is the physical click, which is not how the board opens. 押す alone is for keys, on-screen buttons and the button a tap presses. |
| 指を滑らせる | slide | Moving a finger that is already down. The highlight follows the finger, but lifting after a slide runs nothing (only a tap, or pressing the trackpad down, runs a button). Not "drag" (that is for moving things in Settings) and not "swipe" (that is the two-finger page change). |
| 指を離す | lift your finger | App: "put four fingers down together and lift them right away", "Lift to place it here" (the note on the Place on Screen outline). |
| 閉じる（やめる） | close | Closing the board without running anything: tap with four fingers again, press a key, click or scroll with a mouse, or don't touch the trackpad for 12 seconds. App: "tap with four fingers again or press a key to close", "The board closes without running anything." Use "cancel" only for dialogs; the button label there is "Cancel". |
| 2本指で横にスワイプ | swipe sideways with two fingers | The way to change pages while the board is open. App: "Swipe sideways with two fingers to change pages", "swipe sideways with two fingers while the board is open to go to the next page". Short form on the board: "2-finger swipe: pages". All pages form one loop: the front app's pages first, then the Global pages; past the last page it wraps around to the first. Swiping left goes to the next page, swiping right to the previous one. |
| ランチャー（ページの名前） | Launcher | Name of the Global profile's second page in a fresh setup (the apps from the Dock and popular apps). Title Case as a page name; "the launcher" in prose. |
| ページが2つ以上あるときは… | When there are two or more pages… | Tip after both practice tasks in the welcome guide: "When there are two or more pages, swipe sideways with two fingers while the board is open to go to the next page." |
| ページ | page | "up to three pages (36 buttons)", "a page of 4, 6, 8, 9 or 12 buttons". |
| ページの見出し | page titles | The bottom row of the board, which names the pages in order (the page's name, or the profile's name when the page has none; "Xcode 2" for a profile's second unnamed page). The current page is marked; with more than five pages, or when the names and the how-to line don't fit in the board's width, only the current one is named and the others are dots. VoiceOver: "Page %2$lld of %1$lld". In Settings the pages of a profile are "page dots" (‹ ● ○ ›). |
| プロファイル | profile | Site: "A profile for each app". |
| アプリのプロファイル | app profile | "the Xcode profile". |
| グローバル | Global | Proper name of the profile that applies to every app, so it is capitalized: "the Global profile", "Global pages". Apple's "All Applications" (Keyboard › App Shortcuts) was considered, but it doesn't work in compound labels. Do not use "Default" or "Universal". |
| プリセット | preset | Use "preset" in the app and guide. The site's marketing may say "ready-made layout". |
| ランチャー | launcher | Common noun, lowercase. Site: "a launcher filled with apps from your Mac, a handy stand-in for Launchpad". Launchpad is an Apple trademark and no longer exists in macOS 26. |
| 前面のアプリ | front app | Site: "the front app", "the app in front". "frontmost app" is Apple's developer term; keep it out of the UI. Do not use "active app", "foreground app" or "current app". |
| 起動中のアプリ | running app | Site: "a running app". |
| インストール済みのアプリ | installed apps | |
| アプリ | app | Apple's user-facing word. Use "Applications" only for the folder name. |
| 起動する / 開く（アプリを） | open | Apple prefers "open" to "launch" in user-facing text. The action is "Open" (with App chosen under What to open) and the setting is "Open at login". |
| 前面のときは隠す | Hide if already in front | Checkbox of the Open action when it opens an app. |
| アクション | action | "eight kinds of actions" (site). |
| アクションの種類 | Action type | Inspector label. |
| キー入力 | Keystrokes | Action type (site). In prose: "send keystrokes". The plural is deliberate because one action can send a key sequence. |
| 続けて押すキー | sequence | Site: "a sequence like ⌘L then ⌘C". Display it as "⌘L → ⌘C". |
| 記録する / 記録欄 | record / shortcut recorder | The field shows "Record Shortcut" and changes to "Type Shortcut" while recording. |
| キー配列 / JIS 配列 | keyboard layout / JIS keyboard | Site: "JIS keyboards", "any keyboard layout". |
| 開く（アクションの種類） | Open | Action type that opens an app or a URL (the former Open App and URL kinds). The site's chip reads "Open an app or URL". |
| 開くもの / アプリ / URL | What to open / App / URL | Segmented control of the Open action. The アプリ key is shared with the icon picker segment and the Menu Item editor's row label. |
| 画面に置く | Place on Screen | Action type that moves the front app's window to a fixed part of the screen. Title Case as an action type and as the name of the Global profile's first page; in prose "place the window". Not "snap", "tile" or "window management". |
| 場所（画面に置く） | Position | Inspector label of the Place on Screen action. The nine values are Top Left / Top Half / Top Right / Left Half / Maximize / Right Half / Bottom Left / Bottom Half / Bottom Right (Title Case; "half", not "side"). |
| 置く枠 / 離すと、ここに置きます | target area (outline) / Lift to place it here | The light-blue outline shown on screen while a Place on Screen button is highlighted, and its note. |
| %@ のウインドウ / 前面のウインドウ | %@ window / The front window | Shown next to the board's title, and read by VoiceOver, to say what a Place on Screen page acts on: "Safari window". |
| ユーティリティ | Utilities | Name of the Global profile's last page in a fresh setup (it stays last among the Global pages; swipe right from the first page to reach it), and of its Add Page template. Its buttons: 範囲を撮影 Capture Area / 撮影と収録 Capture & Record / 収録を止める Stop Recording / 絵文字と記号 Emoji & Symbols / 撮影してコピー Capture & Copy / (an empty button) / 消音の切り替え Mute / Unmute / 画面を消す Sleep Display / 画面をロック Lock Screen (Title Case, as macOS names them). |
| メディア | Media | Name of the Add Page template (not in a fresh setup) with the Playback & Volume buttons: Play/Pause in the center, Previous and Next Track left and right, volume above and below, Mute at the bottom left, brightness on the right. |
| 再生・音量 | Playback & Volume | Action type that works like the playback, volume and brightness keys of the keyboard (Play/Pause, Previous Track, Next Track, Volume Up, Volume Down, Mute, Brightness Up, Brightness Down). |
| テキストを貼る | Paste Text | Action type that pastes a fixed phrase, signature or address at the cursor. {date} and {time} in the text become the current date and time. Keep the placeholders {date} and {time} untranslated. |
| ボタンの数 / ボタンの数の変更 | Number of Buttons / Change Number of Buttons | Settings control that sets how many buttons a page holds: 4, 6, 8, 9 (the default) or 12. The buttons are laid out as a grid: 2×2, 3×2, 4×2, 3×3 or 4×3 (across × down). The menu's title is "9 Buttons" and its items read "9 (3 across × 3 down)". Buttons that no longer fit move to a new page (", the rest on a new page" in the menu): "Moved %1$lld buttons that didn’t fit to the new page %2$lld." |
| サイトを追加… / 見ていたサイト「%@」を追加 | Add Site… / Add the site you were viewing, “%@” | Settings › Profiles item for browsers: a profile with its own buttons for one site (YouTube has a preset). The site is matched by host name, subdomains included. The popover also offers the site shown in the browser a moment ago. |
| URL の最後に {selection} を足す | Add {selection} to the End of the URL | Open action option. {selection} in a URL is replaced with the text you have selected when it opens (to search, translate or look up a word); nothing opens if no text is selected. Keep {selection} untranslated. |
| 空のページ | Empty Page | First item of the Add Page menu (the **+** next to the page chips and Page Actions › Add Page); the others are the Place on Screen, Utilities and Media templates. |
| スクリプト | Script | Action type; "zsh script" in prose. |
| 実行の仕方: 裏で実行 / ターミナルで実行 | Run: In Background / In Terminal | Script options. In prose: "run in the background", "run in Terminal". |
| 「ターミナルで実行」のアプリ / ターミナル | Terminal app for scripts / Terminal | Settings › General row under Scripts (`GlobalSettings.terminalApp`), shown only when iTerm2 is installed. Segmented options "Terminal" and "iTerm2" (a product name, never translated). Caption: "Scripts set to run In Terminal run in a new window of this app. In iTerm2, a shell stays open in the window after the script ends". |
| 制限時間 | Timeout | "Timeout: 60 s". |
| 作業フォルダ | working directory | Standard shell term, which script users already know. |
| プロジェクトのフォルダ | project folder | Site: "its project folder". |
| 書類 | document | Apple term: "the document open in the front window". |
| 環境変数 | environment variable | |
| 終了コード | exit code | "Script failed (exit code %d)". |
| エラー出力 | standard error | "the last lines of standard error". |
| ショートカット（ショートカット.app） | the Shortcuts app; a shortcut | Apple calls the app "Shortcuts" and an item in it "a shortcut", lowercase. The action type is "Shortcut". Do not write "Shortcuts.app" in UI text. |
| ショートカット（キーの組み合わせ） | keyboard shortcut | Always write "keyboard shortcut" when the text means a key combination, so it is not confused with Shortcuts items. The site's marketing ("no shortcuts to memorize") is fine as is. |
| 選択中のテキストを渡す | Pass selected text as input | Checkbox for the Shortcut action. |
| メニュー項目 | Menu Item / menu item | Apple term. Title Case as an action type. Use Apple's verb in prose: "choose a menu item". |
| メニューから割り当てる | Pick from Menus | Button and sheet title. Site: "Pick from the menus". The search field placeholder is "Search menus" (site). The Menu Item editor's button メニューから選ぶ… is also "Pick from Menus", without an ellipsis, because it opens the same panel. |
| 割り当てる | assign | "assign it to an empty button". |
| AI | AI | Action type. Use "Apple Intelligence" for the system feature. AI actions run on "the on-device language model" (privacy policy). |
| 指示文 | prompt | Field label "Prompt". |
| 結果の出し方 | Output | Label for the result options of the AI action. Background scripts and shortcuts have no Output option: their text output, if any, goes to the result panel. |
| 選択範囲を置き換える | Replace Selection | Output option. |
| クリップボードにコピー | Copy to Clipboard | Output option of the AI action. Same wording as the Shortcuts app. |
| 画面に表示 | Show Result | Output option. It opens the "result panel", which has Copy and Close buttons. |
| 結果のパネル | result panel | |
| ファイル（アクションの種類） | File | Action type for the files selected in Finder. Singular, like Script and Shortcut. Not "File Management" (that is the preset category ファイル of the Finder preset). |
| ゴミ箱に入れる / 名前を変更 / 複製 | Move to Trash / Rename / Duplicate | The three operations of the File action. "Move to Trash" is Finder's own term. Never "Delete": Nonet never deletes files for good. |
| Finder で選んでいるファイルを | On the files selected in Finder | Label above the File action's operations. |
| 選んだファイル | Selected Files | Name of the Finder preset's second page (Duplicate, Rename and Move to Trash, plus Finder keys). Its button 新規フォルダへ (⌃⌘N, "New Folder with Selection" in Finder) is "Into New Folder" because button names are at most 16 columns wide. |
| Finder で選んでいるファイルに「%@」を実行しますか？ / 実行する | Run “%@” on the files selected in Finder? / Run | Confirmation before the Test Run of a File button (every operation changes files). |
| オートメーション（Finder） | Automation (Finder) | Permission name in the error "Automation (Finder) permission required." The macOS pane is Privacy & Security › Automation. |
| 選択中のテキスト | selected text | Apple term. Error text: "Select some text first." |
| 選択範囲 | selection | |
| クリップボード | clipboard | Lowercase in prose. |
| Mac の中の言語モデル | on-device language model | Privacy policy wording. |
| Apple Intelligence | Apple Intelligence | Apple trademark. Never write "Apple AI". |
| 設定 / 設定… | Settings / Settings… | macOS 13 and later. Never "Preferences". The window title is "Nonet Settings". |
| 一般 | General | Settings pane. |
| サイドバー | sidebar | |
| インスペクタ | inspector | Apple term (Xcode, Pages). |
| 表示名 | Name | Inspector field: the text shown under the icon. |
| アイコン（SF Symbols / アプリのアイコン） | Icon: Symbol / App Icon | Icon sources. Mention "SF Symbols" only when naming Apple's library. |
| プロファイルを追加 | Add Profile… | Ends with an ellipsis because an app must be chosen next. The sheet it opens is titled "Add Profile", without an ellipsis (its own key, `settings.addProfileSheet.title`). |
| 複製 / 削除 | Duplicate / Delete | Context menu commands for buttons (with Test This Button, and Add Action on an empty button). コピー / ペースト ("Copy" / "Paste") are the Edit menu items: ⌘C and ⌘V copy and paste a button, also between profiles. |
| 隣と入れ替え / 上と入れ替え / 下と入れ替え / 左と入れ替え / 右と入れ替え | Swap With / Swap with Button Above / Swap with Button Below / Swap with Button on the Left / Swap with Button on the Right | VoiceOver actions for a button, done with ⌥⌘ and an arrow key (not in the context menu). |
| 複製して別のアプリに使う… / プリセットに戻す… | Duplicate for Another App… / Reset to Preset… | Profile context menu commands. Reset to Preset… appears only for apps that have a preset. |
| 前面にあるとき / このプロファイル / グローバルを使う / このアプリでは Nonet を使わない | When in Front / This Profile / Use Global / Turn Off Nonet in This App | Pop-up menu in the profile header (and in the profile context menu) that sets how an app uses Nonet. The header's tooltip is "When %@ is in front". |
| オフ / グローバル / 使用中（サイドバーの印） | Off / Global / In Use | Badges in the profile list: turned off in this app, uses the Global buttons (its own key, `settings.sidebar.usesGlobalBadge`), and the profile the front app is using now. |
| プロファイルを絞り込む / 名前・マス・キーで絞り込み / 絞り込みをやめる | Filter Profiles / Filter by name, button or keys / Clear Filter | The filter above the profile list (⌘F; always shown with 8 or more app profiles). Results read "Xcode › Build". |
| プロファイルを整理… / プロファイルを整理 / すべて選択 / 選択を解除 / 見つからないアプリを選択 / 見つからない | Clean Up Profiles… / Clean Up Profiles / Select All / Deselect All / Select Missing Apps / Not Found | Button under the profile list (and in a profile's context menu) with two or more app profiles, and its sheet: check the app profiles to delete at once. One confirmation ("Delete %lld profiles?"), one earlier version kept, one undo. 見つからない marks profiles of apps that aren't on this Mac. |
| 名前を変更… / ページの名前 | Rename… / Page Name | Renaming a page. A named page shows in the cheat sheet title as "Xcode · Debug", and as that page's title in the bottom row of the board. |
| ページの操作 / ページを追加 / このページを削除… | Page Actions / Add Page / Delete This Page… | The … menu next to the page chips (its help tag and VoiceOver label are "Page Actions"). It acts on the selected page and also has Rename…. The menu item Add Page has its own key (`settings.pageMenu.addPage`), because the + button's help tag ページを追加 is "Add page". |
| 以前の設定に戻す… / 戻す… / この設定に戻す / 控え | Restore an Earlier Version… / Restore… / Restore / saved version | Button under Export & Import, its sheet and its confirmation. In prose, 控え (a saved copy of the settings) is "saved version". Don't call it a "backup" in the UI, so it isn't confused with an exported file. |
| このマスをテスト実行 | Test This Button | Context menu command. In prose: "test run". Nonet doesn't open the board while its own window is the key window (Settings uses the trackpad for dragging buttons), so this is how to try a button from Settings. |
| 前面のアプリで実行 | Run in Front App | Option-click on a button in the cheat sheet, and its VoiceOver action. Runs the button the same way as Test This Button. Tooltip: "Click to edit “%@” in Settings. Option-click to run it in the front app." An empty button's tooltip: "Empty. Click to add an action in Settings." (not "this empty button", which reads like a push button). |
| もう一度タップして実行 | Tap twice to run | Inspector checkbox (`Cell.requiresHold`; the configuration file still calls it `requiresHUD`) and the VoiceOver value of the mark at the top right of such a button on the board and in the Settings grid. Sentence case. The first tap doesn't run the button; it changes color (amber) and shows もう一度タップ / "Tap again" under its name. A second tap on the same button runs it. Caption: "The first tap doesn't run the button; it changes color instead. Tap the same button again to run it. For buttons you don't want to hit by mistake, such as Send or Move to Trash." VoiceOver while it waits: もう一度タップすると実行 / "Tap again to run". Do not use "double-tap" (the two taps need not be quick), "hold", "long press" or "confirm". |
| 並べ替え / 入れ替え | reorder / swap | "Drag to reorder", "drag to swap buttons". |
| 右クリック | Control-click | Apple docs style: "Control-click (or right-click)". |
| Nonet を有効にする | Enable Nonet | Settings checkbox, and a menu bar menu item with a checkmark. Caption in Settings: "When off, tapping the trackpad with four fingers doesn't open the button board (HUD)". |
| 使い方 | How to use | Row under Usage and board in Settings › General, with a small figure of the trackpad and four fingers. Caption: "Tap the trackpad lightly with four fingers to open the button board in the middle of the screen. The board has the same shape as the trackpad. Tap the same spot as the button you want with one finger to run it. Swipe sideways with two fingers to change pages, and tap with four fingers again or press a key to close." Its link is くわしくは利用ガイドへ / "Learn more in the User Guide". |
| 大きく表示 | Show larger | Settings toggle that replaces the old HUD size options (`HUDScale.standard` / `.large`, 1 / 1.25×). Caption: "Shows the board and the notices at the bottom of the screen at 1.25×". |
| 背景に合わせて色を変える | Match colors to the background | Retired: the board is one dark panel, which reads on any background, so Nonet never captures the screen and needs no Screen Recording permission. The old setting value (`adaptiveHUDInk`) is read and dropped. |
| 台（アイコンの下の暗い丸） | plate | The dark round plate under each icon in the cheat sheet of the Nonet menu (`HUDPlate`). The board itself draws each button as a rounded square with its icon and name, with no plate. |
| HUD の位置 | HUD position | Retired: the board always opens in the middle of the screen the pointer is on. The old setting value (`hudPosition`) is read and dropped. |
| 触覚 | Haptic feedback | Apple term. Settings toggle (on is the medium strength). Caption: "The trackpad gives a light tick when the board opens, when you touch a button and when a button runs (Force Touch trackpads only)". Not "Firm", which Apple uses for trackpad click pressure. Prose can describe the feeling as "a light tick"; a tap that runs nothing (an empty button, the line between two buttons) gives two short ticks. Keep "tap" for the finger action; call the haptic a "tick". Avoid "vibration" in the UI. |
| ポインタ | pointer | Apple calls the mouse arrow the "pointer" (Japanese ポインタ), and the docs do too ("the pointer stays put while the board is open"). Japanese UI text says ポインタ, never カーソル, for it. Use "cursor" (カーソル) only for a text insertion point. |
| ログイン時に起動 | Open at login | Apple's wording (Dock menu and Login Items). Sentence case because it is a checkbox. |
| ログイン項目 | Login Items | System Settings › General › Login Items on macOS 14; the pane is "Login Items & Extensions" on macOS 15 and later. |
| プロファイルの書き出し / 読み込み | Export or import profiles | Setting label under Export & Import on the Nonet tab, next to the push buttons "Export…" and "Import…". The save and open panels are titled "Export Profiles" and "Import Profiles". The file is "a .nonetprofile file". |
| ライセンス | License | The license section at the top of the Nonet tab of Settings (status, purchase, key registration). US spelling, never "licence". |
| 情報 | About | The About part at the bottom of the Nonet tab of Settings (version, User Guide, Check for Updates…, Contact Support…, Uninstall Nonet…). |
| Nonet（設定のタブ） | Nonet | The third Settings tab (Profiles / General / Nonet). It holds the license section, Export & Import and the About part. The menu items Registered and Enter License Key… open it. |
| 利用ガイド | User Guide | |
| お問い合わせ | Contact | Site footer. |
| お問い合わせ… | Contact Support… | Button in the About part of the Nonet tab of Settings and next to license errors. It opens a pre-filled email (subject "Nonet %@ support"). |
| Nonet をアンインストール… / アンインストール | Uninstall Nonet… / Uninstall | Button in the About part of the Nonet tab of Settings, and its confirmation. The last step is "Open System Settings and Quit". |
| 試用 / 試用期間 | trial / free trial | Site: "14-day free trial", "When the trial ends". Do not use "evaluation" or "demo". |
| 試用期間が終了しました | Your trial has ended | Exact site wording (FAQ). |
| 試用期間が終了しました。メニューバーの Nonet から購入・登録できます。 | Your trial has ended. Buy Nonet or register a license key from its menu bar icon. | Banner on the board and notice after the trial ends. |
| 試用の残り日数 | days left in your trial | "%lld days left in your trial". Use xcstrings plural variants ("1 day left"). The same English is used for 試用期間は残り%lld日です (the menu status and the board's reminder with 3 days or fewer left) and 試用期間：残り%lld日. Japanese writes day counts without spaces (残り14日) and uses the full-width colon. |
| 試用期間中（残り%lld日・%@まで） | %lld days left in your trial (ends %@) | Status line of the license section (Nonet tab), with the end date in the UI language ("November 14"). |
| ライセンスキー | license key | Site: "Enter a license key". The placeholder of the license section's key field is "License key" (its own key, `settings.license.keyPlaceholder`); the row label ライセンスキー is "License Key". |
| 登録 / 登録者 | Register / Registered to | Entering a valid key registers your copy. The button is "Register" and the status reads `Registered to <name>`. Do not use "Activate", because that suggests online activation and keys are checked offline. |
| 購入する / 購入ページ | Buy Nonet / purchase page | Site button and privacy policy wording. Also the button in the license section of the Nonet tab, in the trial-ended window and in the Settings banner. |
| Nonet を購入… / ライセンスキーを入力… | Buy Nonet… / Enter License Key… | Nonet menu items during the trial and after it ends. Enter License Key… is also the button in the trial-ended banner of Settings and in the welcome guide. |
| 購入済みの方 / 別のライセンスキーを登録 | Already Bought Nonet? / Register a Different License Key | Section headers above the license key field in the license section of the Nonet tab. |
| ライセンスキーが見つからないときは | Can't find your license key? | Link under the license key field. It opens the site's FAQ. |
| キーをコピー / 別のキーを登録… | Copy License Key / Register a Different Key… | Buttons in the License Key row once registered. |
| このライセンスキーを登録しますか？ | Register this license key? | Asked when a `nonet://register` link or a .nonetlicense file is opened. Nonet never registers a key without asking. |
| Nonet の試用期間が終了しました / あとで / ライセンスキーを入力… | Your Nonet trial has ended / Not Now / Enter License Key… | The small window shown at most once a day after the trial ends, together with Buy Nonet. |
| 買い切り | one-time purchase | Site. |
| メニューバー / メニューバーのアイコン | menu bar / menu bar icon | Apple term. |
| Nonet のメニュー | the Nonet menu | The menu that opens from the menu bar icon. The user guide uses this name: "choose Settings… from the Nonet menu". |
| 早見表 | cheat sheet | Docs-only name (lowercase in prose) for the grid of buttons at the top of the Nonet menu (laid out like the board): the buttons the front app would show if you opened them now, from the first page. Its title is the profile's, "Buttons for %@" or "Global Buttons" (with " · " and the page name when the page has one); ‹ › are "Previous Page" / "Next Page"; clicking a button opens it in Settings › Profiles. In an app set to Turn Off Nonet in This App, one line replaces the grid: "Nonet is off in %@". The UI itself never shows the words 早見表 or "cheat sheet". |
| %@ のマスを編集… / %@ のマスを作る… / グローバルのマスを編集… | Edit Buttons for %@… / Create Buttons for %@… / Edit Global Buttons… | Nonet menu item for the front app. Japanese prose in the guide writes ◯◯ のマスを編集…; the English guide writes "Edit Buttons for Xcode…". The welcome guide's tip doesn't name an app (the app behind the window may not be the one the user means): "Click the 3×3 icon in the menu bar and choose Edit Buttons for <app>… to change the buttons for the app in front." |
| このアプリでは使わない | Turn Off in This App | Nonet menu item with a checkmark. Sets the front app to Turn Off Nonet in This App: in that app, a four-finger tap doesn't open the board and the trackpad works as usual ("Nonet is off in %@. The trackpad works as usual."). |
| 最近の実行 | Recent Runs | Nonet menu submenu. Each item reads "✓ Xcode › Build"; a failure reads "✗ …", then " — " and the first line of the reason; a stopped run reads "■ … — Stopped". Long items are cut short with "…". Choosing a failed run also shows its whole reason in the result panel. |
| 実行中の「%@」を止める / 「%@」を止めました / 止めました | Stop “%@” / Stopped “%@” / Stopped | Nonet menu item shown just below the status line while a background script, shortcut or AI button runs, the notice after choosing it, and the reason kept in Recent Runs. The running notice adds "You can stop it from the Nonet menu in the menu bar." Use "stop", not "cancel" (cancel means closing the HUD without running anything) or "kill". |
| ヘルプ / Nonet ヘルプ | Help / Nonet Help | Help menu of the hidden main menu (⌘?). |
| Nonet はここにいます | Nonet lives here | Bubble under the menu bar icon when the welcome guide closes (with Done, Skip or the close button; not with Open Settings). |
| 「Xcode のプロファイル」（メニューの状態） | Xcode profile | Status line in the menu bar menu. |
| 初回の案内 / 初回の案内をもう一度 | welcome guide / Show Welcome Guide | Menu item without an ellipsis, because it only opens a window. |
| 試してみる | Try It Out | Onboarding step and button (the second and last step, after Accessibility). Apple uses "choose" for user decisions and "select" for text or list items. |
| 試してみましょう / 開いて、ボタンをタップする / 何も押さずに、閉じる / いまの課題 / この後の課題 / 済み | Try it out / Open and tap a button / Close without tapping a button / Current task / Next task / Done | The practice step's heading, its two tasks and their states. The first task: "Tap the trackpad lightly with four fingers (don't press down) and a board of buttons (the HUD) opens in the middle of the screen. The board has the same shape as the trackpad. “%1$@” is at the %2$@, so tap the trackpad at the %3$@ with one finger." The second: "Tap with four fingers to open the board again, and this time tap with four fingers once more without tapping a button. The board closes without running anything." |
| Nonet を使うには、あと1つ許可が必要です / 今後表示しない | One more step to start using Nonet / Don't show again | The permission step when the welcome guide reopens at launch without Accessibility permission. |
| Mac にログインしたら Nonet を自動で起動する | Open Nonet automatically when you log in | Checkbox at the bottom of the welcome guide's Try It Out step. Checked on first launch; when the guide is shown again, it starts from the current Open at login setting. Applied when the guide closes from that step. Sentence case because it is a checkbox. If the menu bar icon is hidden, the step also says "If you can't see the icon in the menu bar, open Nonet from the Applications folder to open Settings." |
| 練習モード | practice mode | "Nothing runs in practice mode." |
| アップデート / アップデートを確認 | update / Check for Updates… | Sparkle's standard menu item. |
| アップデートがあります… | Update Available… | Replaces Check for Updates… in the Nonet menu when a scheduled check has found an update. Title Case and an ellipsis, because it opens Sparkle's update window. |
| 終了 | Quit Nonet | Apple's `Quit <App>` pattern. |
| Nonet を終了しますか？ / 終了 / 次回から確認しない | Quit Nonet? / Quit / Don't ask again | Asked when ⌘Q (Quit Nonet in the hidden main menu) is pressed while a Nonet window is in front. The button is "Quit" (its own key, `shell.quitConfirmation.quit`). Quit Nonet in the menu bar menu quits without asking. |
| Nonet について | About Nonet | App menu item of the hidden main menu. It opens the Nonet tab of Settings. |
| 取り消す / やり直す / カット / コピー / ペースト / ペーストしてスタイルを合わせる / 削除 / すべてを選択 | Undo / Redo / Cut / Copy / Paste / Paste and Match Style / Delete / Select All | Edit menu of the hidden main menu. These are Apple's standard item names. The menu itself is "Edit" (its own key, `menu.edit`, because 編集 is also the symbol group "Editing"). |
| ウインドウ / 閉じる / しまう | Window / Close / Minimize | Window menu of the hidden main menu (⌘W, ⌘M). |
| 2本指で横にスワイプ: ページ　4本指でタップ: 閉じる | 2-finger swipe: pages  ·  4-finger tap: close | The one line of how-to text on the board, at the right of its bottom row. With a single page it is only "4-finger tap: close". When the row doesn't fit in the board's width, the line first shortens to "4-finger tap: close", then the page titles shrink to the current page's name and dots, and last the line is left out. |
| もう一度タップ / もう一度タップすると実行 | Tap again / Tap again to run | Shown under the name of a Tap twice to run button after its first tap, and what VoiceOver reads then. |
| Nonet のウインドウが前面のときは、ボードは開きません / ほかのアプリの上で試してください | The board doesn't open while a Nonet window is in front / Try it over another app | Notice at the bottom of the screen, shown once per launch when the user taps with four fingers while Settings or the welcome guide is in front. Info style, not an error. |
| うまく開かないときは… / ボタンを押す前に閉じました。… / キーかクリックでボードを閉じました。… / しばらく触れなかったので、ボードを閉じました。… / 「%@」をタップしました。… | If it doesn't open… / The board closed before a button was tapped. … / A key press or a click closed the board. … / The board closed because the trackpad wasn't touched for a while. … / You tapped “%@”. … | Practice hints in the welcome guide: the standing hint under task 1 ("If it doesn't open, put four fingers down together and lift them right away. It won't open if you press down or move your fingers while they are down."), one hint per reason the board closed without running anything, and the hint when a button ran during the closing task ("You tapped “%@”. To close the board, tap with four fingers without tapping a button."). Each ends with what to do next. |
| ボード（HUD）の見た目 | the board | One dark panel in the middle of the screen: a title row (the profile's name, what it acts on, and "Practice" during the welcome guide's practice), the grid of buttons in the shape of the trackpad, and a row with the page titles and the one-line hint. Retired: the nine icons around the pointer (the ring) and, before that, the "trackpad map". |
| 練習中（ボード） | Practice | At the right of the board's title row while the welcome guide's practice runs. |
| 「%@」を実行中… | Running “%@”… | Notice while a slow button runs. |
| %@ › %@ / %@ › %@（%lldページ目） | %1$@ › %2$@ / %1$@ › %2$@ (page %3$lld) | Title of a failure notice: profile › button, plus the page when the profile has more than one. |
| アクセシビリティ | Accessibility | Name of the System Settings pane, so it is capitalized: "Accessibility permission". |
| オートメーション | Automation | Same rule: "Automation permission". |
| 許可 / 許可する | permission / allow | "Nonet needs Accessibility permission", "allow Nonet". The status reads "Accessibility permission required", and the error is "%@ permission required". |
| システム設定 | System Settings | Never "System Preferences". Path style: "System Settings › Privacy & Security › Accessibility" (› as on the site). |
| システム設定を開く | Open System Settings | Apple's own button wording. |
| プライバシーとセキュリティ | Privacy & Security | |
| Apple Intelligence と Siri | Apple Intelligence & Siri | System Settings pane. |
| セキュアキーボード入力 | Secure Keyboard Entry | Terminal menu item. |
| ターミナル | Terminal | The app's name, capitalized. |
| トラックパッド / マルチタッチ | trackpad / multi-touch | "Magic Trackpad" is an Apple trademark. |
| 感圧タッチ | Force Touch trackpad | |
| Apple シリコン | Apple silicon | Lowercase s (Apple style). |
| ゴミ箱 / アプリケーションフォルダ / ホームフォルダ | Trash / Applications folder / home folder | Finder terms. |
| セッション | (internal only) | Code term for the time from opening the board until it closes. Do not show it to users. |
| トースト / 通知 | notice | "toast" is the internal name; users see "notice". Japanese captions call it 通知 (画面の下に出る通知). |
| 〜できませんでした | Couldn't … | Apple style uses contractions: "Couldn't open %@". |
| 〜が見つかりません | Can't find … | "Can't find the menu item “%@”". |
| 〜してください | imperative, no "please" | "Select some text first." Apple style avoids "please". |
| 。（日本語の文末） | (period) | Japanese only: a one-sentence caption, notice, status line or alert text has no 。 at the end; text with two or more sentences ends every sentence, including the last, with 。. English keeps its own periods. |
| ない（無い） | — | Japanese UI text writes ない in hiragana (プロファイルのないアプリ, 一覧にないアプリを選ぶ…), as Apple does. |
| 次へ進んでください | Click Next to continue. | Footer of the welcome guide's permission step once Accessibility is allowed. The card already says 許可されています, so the footer doesn't repeat it. |
| 〜など%lld個（プリセットの説明） | %lld buttons, including … | "%lld buttons, including Build, Test and Open Quickly". Use plural variants. Name only buttons the preset really has on this Mac (AI and Claude Code buttons are left out when they can't run). |
| プリセットのボタン名 | the target app's own English wording | Take preset names from the target app's English menus (Xcode "Build", "Test"; Zoom "Mute"). |
| 「」 / … / 〜 / 秒 | “ ” / … (U+2026) / – (en dash) / s | Curly quotes, the single ellipsis character, an en dash for ranges ("1–2 characters"), and a space before units: "0.6 s", "60 s". Spell out "seconds" in running prose. Menu paths: "Nonet › Settings…". |
| 打鍵 | keystroke | "Adds Esc as a keystroke". The action type is still "Keystrokes". |
| 表記で入力 / キーの表記 | Type keys as text / Keys as text | Placeholder and VoiceOver label of the field where keys are typed as text. The example is in the caption under the field: "For example, ⌘L → ⌘C. …". Apple style avoids "e.g.". |
| 決定（入力欄の横のボタン） / 使う（アイコンの文字） | Apply / Use | Buttons that confirm a typed value. |
| 送るキー / 開くアプリ / 開く URL / 実行するスクリプト / 実行するショートカット / 押すメニュー項目 | Keys to send / App to open / URL to open / Script to run / Shortcut to run / Menu item to choose | Inspector field labels, sentence case. |
| 未設定 / なし（メニューを順にたどって押します） | Not set / None (Nonet opens the menus to choose it) | Values shown when a button or a menu item has nothing set. |
| 登録済み | Registered | License status title and menu bar line. The detail line is "Registered to %@". |
| この Mac から登録を消す / 登録を消す… / 登録を消す | Remove License from This Mac / Remove… / Remove | Opposite of Register. Never "Deactivate" or "Unregister". Alert title: "Remove the license from this Mac?". Result: "The license was removed from this Mac." |
| キーをコピーして消す / 消す | Copy Key and Remove / Remove | The two buttons of "Remove the license from this Mac?". The default copies the key to the clipboard first. 消す has its own key (`settings.license.removeWithoutCopying`). |
| 無効になっている / 無効にされている（ライセンスキー） | deactivated | A key we revoked (a refunded license or a key that was made public): "This license key has been deactivated". The user can't undo it, so it's not the same as Remove License from This Mac. |
| 発行日 / ライセンス ID / 買い切りのライセンス | Issued / License ID / One-time purchase | License pane labels. |
| もう一度確かめる | Check Again | Button in the Settings status banner and in the welcome guide (looks for the trackpad, or checks secure input, again). The Accessibility banner has only Open System Settings. |
| 使い方とボード / スクリプト / 起動 / 書き出しと読み込み / 状態 | Usage and board / Scripts / Startup / Export & Import / Status | Settings section headers (Title Case, except Usage and board, which the string catalog has in sentence case). 使い方とボード, スクリプト and 起動 are on the General tab; 書き出しと読み込み and 状態 are on the Nonet tab. |
| 新しいプロファイルだけ追加 / 置き換えて読み込む / 読み込む | Add New Profiles Only / Replace and Import / Import | Buttons in the import confirmation sheet. "Import" is shown when nothing would be replaced. It has its own key (`settings.import.confirmButton`), because the bare 読み込む is "Load" in the Pick from Menus panel. When the sheet lists buttons that run something, these buttons stay disabled until the list is scrolled to the end. |
| ・%@ › %@ / スクリプト（%lld行）: / キー入力: %@ / メニュー項目: %@ › %@ / ショートカット: %@ / AI への指示: / 結果: %@ / 開くファイル: %@ | • %1$@ › %2$@ / Script (%lld lines): / Keystrokes: %@ / Menu item: %1$@ › %2$@ / Shortcut: %@ / Instructions for AI: / Result: %@ / File to open: %@ | The import confirmation's list of buttons that run something (Script, Keystrokes, Menu Item and AI buttons, and URLs that open a file): "Profile › Button", then everything the button does, never cut off: every line of the script, all the keys, the menu item and its keyboard shortcut, the AI prompt and output, or the file. Use plural variants for the line count. |
| 最後までスクロールして中身をすべて確かめると、読み込めます / Return と同じ働きのキー（または ⌃ の付いたキー）を押します。… / 注意が要る命令（%@）を含みます。… | Scroll to the end to check everything before you can import. / Presses a key that works like Return (or a key with ⌃). … / Contains commands that need care (%@). … | Hint and warnings in the import confirmation sheet. "a key that works like Return" covers Return, Enter and keys that type a line break in the current keyboard layout; "commands that need care" are curl, wget, base64, eval, a pipe into a shell, osascript and rm -rf. |
| 元に戻す（升目の下） / マスを空にしました | Undo / Cleared the button. | The notice and link under the grid after a button is cleared. Other notices: "Replaced the button with the menu item.", "Replaced the button with the pasted one.", "Deleted the “%@” profile." and "Deleted “%@”." (a page). |
| マスを空にする / マスの移動 / マスの入れ替え / メニュー項目の割り当て / マスの変更 / マスの貼り付け / プロファイルの削除 / ページの削除 / プロファイルの複製 / プリセットに戻す / ページの名前の変更 | Clear Button / Move Button / Swap Buttons / Assign Menu Item / Change Button / Paste Button / Delete Profile / Delete Page / Duplicate Profile / Reset to Preset / Rename Page | Undo action names (`UndoManager.setActionName`) for edits in Settings. Title Case. Change Button is one inspector edit step. |
| 既定（サイドバーのバッジ） | Default | Only the badge next to the Global profile. The profile itself is always named "Global". |
| プリセットあり / 追加済み / 設定済み | Preset / Added / Added | Badges in app lists. 設定済み（無効） is "Added, disabled". |
| 記号 / アプリ（アイコンの種類） | Symbol / App | Icon picker segments. The アプリ key is shared with the Open action's What to open segment and the Menu Item editor's row label, so the segment says "App", not "App Icon". The Profiles sidebar header has its own key (`settings.sidebar.appsHeader`) and reads "Apps". |
| 左上 / 上 / 右上 / 左 / 中央 / 右 / 左下 / 下 / 右下 | top left / top / top right / left / center / right / bottom left / bottom / bottom right | Button positions, lowercase. Used inside "Button %lld (%@)" and VoiceOver labels. Before a noun, the four corners use their own keys (`attributivePosition.topLeft` and so on) with U+2011 non-breaking hyphens, so the line doesn't wrap at the hyphen: "the bottom‑left button". The welcome guide's practice feedback uses the plain form: "That was “Build” (top left). “Run” is at the center." |
| 開発 / デザイン / チャット / メール / ブラウザ / 会議 / ドキュメント / ファイル（プリセットの分類） | Development / Design / Chat / Mail / Web Browsing / Video Conferencing / Writing / File Management | Preset categories shown with each app in Add Profile. Title Case. |
| よく使う / 編集 / 画面と操作 / メディアと連絡 / AI と文章 / 開発（記号の分類） | Common / Editing / Windows & Navigation / Media & Communication / AI & Writing / Development | Symbol groups in the icon picker. 編集 here is "Editing", not the Edit menu. |
| マス %lld（%@） | Button %lld (%@) | Inspector heading and VoiceOver label, e.g. "Button 3 (top right)". An empty one is "%@: empty" in Settings and "Empty button, %@" on the board. |
| アクションを追加 / マスに入れる / このマスを空にする / 既定のアイコンに戻す | Add Action / Put in Button / Clear This Button / Restore Default Icon | Commands, Title Case. マスに入れる is the Pick from Menus panel's context menu item (it puts the item in the selected Menu Item button, or an empty button). |
| アプリを選ぶ…（1つ選ぶ） / 一覧にないアプリを選ぶ… | Choose App… / Choose Another App… | Singular wherever one app is picked (the Open action's App to open, Add Profile). The bare key アプリを選ぶ is also used for the Pick from Menus app pop-up's placeholder and for the app open panel's title, translated "Choose App". |
| 一覧を読み直す / 読み直す / 読み込む / メニューを読み込む / もう一度読む | Reload List / Reload / Load / Load Menus / Try Again | Shortcut list, Pick from Menus panel and their retry buttons. |
| 「ボタン名」を押す（文中で操作を指す） | click <label> | In UI text, name controls by their label without quotes: "Click Add Profile to…", "click Register", "Click Next to continue". |
| 動作中 / 停止しています / パスワード入力中は使えません | Running / Stopped / Unavailable while entering a password | Menu bar status line. |
| パスワードの入力中は開きません / アクセシビリティの許可が必要です（通知） | Doesn't open while you're entering a password / Accessibility permission required | Notices at the bottom of the screen when a four-finger tap can't open the board (at most once every 30 seconds each). The Accessibility notice says where to turn it on: "Choose Allow Accessibility Access… from the Nonet menu in the menu bar, or turn on Nonet in System Settings › Privacy & Security › Accessibility." (only the System Settings part while the menu bar icon is hidden). |
| この知らせを消す / アクセシビリティを許可… | Dismiss Notice / Allow Accessibility Access… | Menu bar menu items. |
| Nonet（無効） / Nonet（確認が必要） / Nonet（アップデートがあります） | Nonet (disabled) / Nonet (needs attention) / Nonet (update available) | Menu bar icon tooltip and VoiceOver. |
| あとで許可する | Not Now | Onboarding. No exclamation marks. |
| スクリプトで使える環境変数 / スクリプトに渡す環境変数 | Environment variables for scripts / Environment variables passed to scripts | Help button label and popover heading in the Script editor. |
| ほか%lld個 | And %lld more | End of a list in the import confirmation. Use plural variants. |
| ' （アポストロフィ） | ' | Use the straight apostrophe in contractions ("Can't", "doesn't"), as the existing catalogs do. Quoted names use curly quotes: Delete the “%@” profile? Code examples keep straight quotes. |
| ・（箇条書きの頭） | • | Bullet for list lines in alerts: "• %@". |
