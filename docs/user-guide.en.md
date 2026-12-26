# Nonet User Guide

<!-- English version of user-guide.md. scripts/build-guide.py makes site/en/guide.html from this file. Keep it in step with user-guide.md, then rebuild both pages with python3 -I scripts/build-guide.py (scripts/tests/site_test.sh catches a page that wasn't rebuilt). Use the app's English labels (the "en" values in Localizable.xcstrings) and the terms in glossary.md -->

## About Nonet

Tap the trackpad lightly with four fingers, and Nonet turns your MacBook trackpad into buttons that change with each app. You use only the trackpad, no keys.

- Tap the trackpad lightly with four fingers to open a board of buttons (the HUD) in the middle of the screen. The board has the same shape as the trackpad, and every button shows its icon and name
- Tap the **same spot** on the trackpad with one finger to run a button. The button at the top left of the board is at the top left of the trackpad. You don't use the pointer
- If you change your mind, tap with four fingers again or press a key. The board closes and nothing runs
- The buttons follow the front app. Each profile can have up to three pages (36 buttons). Each page can hold 4, 6, 8, 9 or 12 buttons, so you can keep just the few you use, large and easy to hit, or fit twelve (see "[Number of buttons](#number-of-buttons)")

In this guide, the "board" is the set of buttons that opens on the screen, and a "button" is one of them, both on the board and in Settings.

### Requirements

- macOS 14 Sonoma or later (Apple silicon or Intel)
- A multi-touch trackpad: a MacBook's built-in trackpad or a Magic Trackpad. Nonet doesn't work on a Mac with only a mouse
- AI actions also need macOS 26 or later and a Mac that supports Apple Intelligence

## Getting started

### Installing Nonet

1. Open the `Nonet-<version>.dmg` file you downloaded
2. Drag `Nonet` to the `Applications` folder
3. Open Nonet from the Applications folder

If you open Nonet from the disk image or from the folder you downloaded it to, it can't install updates from there, so Nonet asks "Move Nonet to the Applications folder?". Click **Move to Applications Folder**, and Nonet moves there and opens again. On an account that isn't an administrator, it moves to the Applications folder in your home folder. If the Applications folder already has a copy of Nonet, Nonet asks again before replacing it and moves the old copy to the Trash. If Nonet can't move itself to either folder, it explains how to move it in the Finder.

Nonet lives in the menu bar and doesn't appear in the Dock. Its menu bar icon is eight dots in a circle with a dot in the center. In this guide, the menu that opens when you click this icon is called the Nonet menu.

Only one copy of Nonet runs at a time. If you open Nonet again while it's running, the running copy opens its Settings window right away instead of a second copy starting. If you open it right after quitting, it waits for the old copy to finish quitting. When a copy opened from the disk image and the copy in the Applications folder meet, the one in the Applications folder runs, unless the disk image copy is a newer version. Then the disk image copy runs: if the copy in the Applications folder is running, Nonet quits it first, and then asks "Move Nonet to the Applications folder?". If the disk image copy isn't newer, it says "Nonet Is Already Running" and quits, and the running copy opens its Settings window.

### Accessibility permission

The first time you open Nonet, the Welcome to Nonet window (the welcome guide) opens. Click **Open System Settings**, and macOS asks for permission. From there, open **System Settings › Privacy & Security › Accessibility** and turn on Nonet (macOS asks for your password or Touch ID). If macOS doesn't ask, or when you click the button again, Nonet opens that section of System Settings. Once you allow Nonet, the welcome guide comes back in front of System Settings and moves on automatically.

**Why Nonet needs it**: macOS requires this permission for apps that work with the keyboard and pointer while you use other apps. Nonet uses it only to:

- Keep trackpad input (pointer movement and clicks) from reaching the front app while the board is open
- Notice key presses only while the board is open (a key press closes it). While the board is closed, Nonet doesn't look at the keyboard at all
- Send the keystrokes you set up, choose menu items and read selected text

**What Nonet doesn't collect**: Nonet never records or sends what you type. Your settings are stored only on your Mac (in `~/Library/Application Support/Nonet/`), and there's no account. Nonet uses the network only to check for updates and to open the purchase page. Reading finger positions on the trackpad needs no permission. For details, see the [privacy policy](privacy.md).

You can click **Not Now** to continue without it, but Nonet doesn't work until you allow it (the Accessibility step at the top of the welcome guide gets a "!"). Until you allow it, tapping the trackpad with four fingers doesn't open the board; "Accessibility permission required" appears at the bottom of the screen instead (with two light taps, and at most once every 30 seconds). If you finish without allowing it, the next time Nonet opens it shows "One more step to start using Nonet". Choose **Don't show again** to stop it. To allow it later, choose **Allow Accessibility Access…** from the Nonet menu (it opens this same step), or click **Open System Settings** in the banner at the top of the Settings window. If Nonet can't find a trackpad, this step says so too, and **Check Again** looks for it again.

The first time you use a File action, or a script uses the URL of the page shown in a browser (`NONET_BROWSER_URL`), macOS asks for Automation permission (see [macOS asks for Automation permission](#macos-asks-for-automation-permission) under Troubleshooting).

### Welcome guide

The Welcome to Nonet window has two steps, shown at the top.

1. **Accessibility**: the permission described above
2. **Try It Out**: two tasks in practice mode. The drawing (the board diagram) shows the names of the buttons the board will show, laid out as on the board. The first task is **Open and tap a button**: tap the trackpad lightly with four fingers (don't press down) to open the board, then tap the trackpad with one finger at the same spot as the button named in the task (if you tap another button, the task tells you where the named one is; a hint under the task helps if the board doesn't open). The second is **Close without tapping a button**: tap with four fingers to open the board again, and this time tap with four fingers once more without tapping a button (a key press or a click closes it too, but here only a four-finger tap counts). When both are done, a short tip says that when there are two or more pages, swiping sideways with two fingers while the board is open goes to the next page. Nothing runs in practice mode. Practice works only while the welcome guide window is in use; if you click another app, the buttons run for real. Click **Skip** to move on. If you can't practice yet, the step says why and offers a fix: **Enable Nonet** if Nonet is disabled, **Check Again** if there's no trackpad, **Open Settings** if the page in use has no buttons, or **Enter License Key…** if your trial has ended (once you register a key, the notice goes away)

At the bottom of the practice step are the **Open Nonet automatically when you log in** checkbox, **Back**, **Open Settings** and, once both tasks are done, **Done** (otherwise **Skip**). The checkbox is checked the first time you open Nonet. When you see the guide again, it starts from your current setting (**Open at login** in Settings). Nonet applies your choice when the guide closes from the practice step (with **Done**, **Skip**, **Open Settings** or the window's close button). If macOS needs your approval, System Settings opens at Login Items, the practice step says "To open Nonet at login, allow it in System Settings under Login Items.", and the guide stays open (click the button again to close it). If you can't see the Nonet icon in the menu bar, the practice step says "If you can't see the icon in the menu bar, open Nonet from the Applications folder to open Settings."

When you close the guide with **Done**, **Skip** or the window's close button, the Nonet icon in the menu bar flashes, and "Nonet lives here" appears under it. Click **Open Settings** to go straight to the Settings window.

Your settings start with a profile for every app on your Mac that has a preset, a ready-made set of buttons (Finder, Safari, Chrome, Arc, Mail, Outlook, Zoom, Teams, Slack, Excel, Word, PowerPoint, Keynote, Pages, Numbers, Notion, Notes, Obsidian, Figma, Photoshop, Final Cut Pro, Xcode, Visual Studio Code, Cursor and Terminal). Delete the profiles you don't want on the Profiles tab of Settings. On a Mac that can't use Apple Intelligence, the presets leave out the AI buttons, and on a Mac without the `claude` command they leave out the Claude Code button. In place of the AI button, another button takes the center and a different button fills the slot it leaves, so the page still has nine. The Claude Code button's slot is left empty (no preset puts Claude Code in the center).

The Global profile also has a launcher of popular apps from your Mac (see [Global profile and launcher](#global-profile-and-launcher) under Basics).

To see the welcome guide again, choose **Show Welcome Guide** from the Nonet menu.

## Basics

### Opening the board

1. Put four fingers down together on the trackpad (anywhere is fine)
2. Lift them right away. Don't press down

A board of buttons opens in the middle of the screen, and the trackpad gives a light tick. The board has the same wide shape as the trackpad: a title at the top (the profile's name, like "Xcode", or "Xcode · Debug" if the page has a name), the grid of buttons in the middle and the page titles at the bottom. Every button shows its icon and name, and a Keystrokes button also shows the keys it sends (like ⌘B) under its name. An empty button is just a faint outline. The board stays open until you close it, so you don't have to keep your fingers down. Read it, then tap the button you want.

- You don't need to press firmly. It has nothing to do with Force Click in macOS, and there are no settings for how to open the board or how easily it opens
- The board doesn't open if the four fingers stay down for more than 0.45 seconds, or if they move (more than about 8 mm). So a resting hand, or a three- or four-finger swipe (Mission Control or switching desktops), doesn't open it
- It still opens if your thumb touches too and makes it five fingers
- It doesn't open while a mouse button or the trackpad is pressed (during a drag, for example)
- While an app set to **Turn Off in This App** is in front, and while you're recording keys in Settings, a four-finger tap does nothing
- It doesn't open while a Nonet window, such as Settings or the welcome guide, is in front (except for practice in the welcome guide). The first time after Nonet starts, a notice at the bottom of the screen says "The board doesn't open while a Nonet window is in front". Try it over another app
- The board appears in the middle of the display that has the pointer (the middle of the area without the menu bar and the Dock). It doesn't follow the pointer

### Tapping a button

1. Look at the board and find the button you want
2. Tap the **same spot** on the trackpad with one finger (touch lightly and lift without moving)

The button runs, and the board closes. The trackpad ticks once.

- The board maps to the whole trackpad. The button at the top left of the board is at the top left of the trackpad, and the one at the bottom right is at the bottom right. You don't use the pointer
- When your finger touches down, the button under it lights up in white. If it's the right one, just lift
- If the wrong button lights up, slide your finger without lifting. Once it has moved more than about 6 mm, the highlight follows your finger (as a white outline), but lifting no longer runs anything. Bring the highlight to the button you want and press down (click) to run it. Each time the highlight moves to another button, the trackpad gives a light tick. You can also lift and tap again
- Pressing down (clicking) with your finger resting on a button runs it too
- Tapping the border between two buttons (about 2 mm on each side of the line) or an empty button runs nothing. You feel two light taps, and the board stays open. While your finger is on a border, the button gets a dotted outline
- A finger that was already touching when the board opened doesn't count until you lift it. Touching with three or more fingers doesn't tap a button either
- The button runs in the app that was in front when you opened the board

### Closing the board

Any of these closes the board without running anything. Closing gives no tap:

- **Tap with four fingers again**: the same tap that opens the board closes it
- **Press a key**: pressing any key (even a modifier such as ⌘ alone, but not media keys such as volume and brightness) while the board is open closes it right away. The key reaches the app as usual
- **Click or scroll with a mouse**: a mouse click or a turn of its wheel while you aren't touching the trackpad closes the board too, and reaches the app as usual
- **Wait without touching**: when the trackpad isn't touched for 12 seconds, the board closes on its own (the time doesn't count while a finger is down; in the welcome guide's practice it's 45 seconds)

The board also closes on its own 60 seconds after it opened. Tapping an empty button or a border, or lifting a finger you slid, runs nothing, but the board stays open.

### Buttons you tap twice

For buttons that do something you can't undo, such as sending or recording, turn on **Tap twice to run** in the inspector.

- These buttons have a small mark (a 2 in a circle) at their top right on the board
- The first tap doesn't run the button. It changes color (an amber outline), "Tap again" appears under its name and the trackpad ticks once (VoiceOver says "Tap again to run")
- Tap the same button again to run it
- Tapping another button, changing pages, or tapping an empty button or a border puts the color back (if you tapped an ordinary button, that button runs)

### The trackpad while the board is open

While the board is open, the pointer stays where it is. Trackpad clicks and scrolling don't reach the front app either (everything is back to normal when the board closes). Moving an external mouse doesn't move the pointer. Clicking the mouse or turning its wheel closes the board without running anything, and that click or scroll reaches the app as usual. If the trackpad stops reporting your fingers while the board is open (for example, a Magic Trackpad disconnects or its battery runs out, your Mac goes to sleep, or Nonet switches to another trackpad), the board closes without running anything.

### Pages

While the board is open, **swipe sideways with two fingers** on the trackpad to change pages.

- Swipe left for the next page and right for the previous one. Move the two fingers together about 1.5 cm sideways. A diagonal swipe (sideways movement less than 1.5 times the vertical movement) doesn't change the page
- One swipe moves one page. To go on, lift your fingers and swipe again
- The pages run in this order: the front app's pages, then the Global pages (Place on Screen, the launcher and Utilities in a fresh setup). Together they form one loop: going on from the last page takes you to the first, and going back from the first takes you to the last. In an app without a profile, only the Global pages are there
- The bottom row of the board shows the page titles (the page's name, or the profile's name if it has none, with a number like "Xcode 2" when a profile has several pages). The current page is on a white pill. There's a little extra space between the app's pages and the Global pages. With six or more pages, only the current page shows its name and the others are dots
- At the right of the bottom row is a short reminder, such as "2-finger swipe: pages  ·  4-finger tap: close" (with a single page, "4-finger tap: close")
- When the page titles and the reminder don't fit in the board's width, the reminder first shortens to "4-finger tap: close". If the row still doesn't fit, only the current page shows its name (the others are dots), and finally the reminder is left out
- When the page changes, the trackpad gives two taps and the next page slides in from the side you swiped toward (with Reduce Motion on in System Settings, the pages swap without moving)
- If you swipe when there's only one page, you get two light taps

Each profile can have up to three pages. After changing pages, tap that page's buttons the same way.

### Global profile and launcher

If the front app has a profile, the first page of the board is that app's buttons. In apps without a profile, the pages of the Global profile, which works in every app, come first. The Global pages also follow the app's pages, so you can reach them with a two-finger swipe in front of any app (see [Pages](#pages)).

The Global profile's first page starts as the nine Place on Screen buttons (Top Left, Top Half, Top Right, Left Half, Maximize, Right Half, Bottom Left, Bottom Half and Bottom Right; see [Place on Screen](#place-on-screen)). After it comes a launcher with up to 9 apps on one page, named **Launcher**. Apps in your Dock come first, in Dock order, and popular apps on your Mac fill the rest. It's a handy stand-in for Launchpad, which macOS 26 no longer has. The last page is **Utilities** (capture and recording, emoji and symbols, mute, display sleep and screen lock; see [Utilities](#utilities)). You can change them like any other profile.

If you delete the Place on Screen or Utilities page, you can add it again with **+** (Add page) in Settings. The same goes if you've used Nonet since an earlier version and your Global profile doesn't have these pages. In the Global profile, Utilities is always the last page, and other pages you add go before it (see [Pages and buttons](#pages-and-buttons)).

### Utilities

**Utilities** holds eight things you do the same way in every app. It's the last Global page, so open the board and swipe right with two fingers to reach it (going back from the first page takes you to the last; see [Pages](#pages)). It opens the same way whether or not the front app has a profile. Each one is a Keystrokes button that sends a macOS shortcut or a short Script button, so they need no new permission.

| | | |
|---|---|---|
| Capture Area (⇧⌘4) | Capture & Record (⇧⌘5) | Stop Recording (⌃⌘Esc) |
| Emoji & Symbols (⌃⌘Space) | Capture & Copy (⌃⇧⌘4) | (empty) |
| Mute / Unmute | Sleep Display | Lock Screen (⌃⌘Q) |

- **Capture Area**: select an area and save it as a file
- **Capture & Copy** (center): select an area and put the picture on the clipboard instead of in a file, ready to paste into a chat or a document
- **Capture & Record**: shows the macOS screenshot toolbar. Start window or full-screen captures and screen recordings from there
- **Stop Recording**: stops a screen recording (the same as the stop button in the menu bar)
- **Emoji & Symbols**: opens the emoji and symbols viewer where you're typing
- **Mute / Unmute**: turns the sound off or back on (the script uses `set volume`). If the output device can't be muted, Nonet shows a failure
- **Sleep Display**: puts the display to sleep (the script uses `pmset displaysleepnow`). The Mac itself doesn't sleep
- **Lock Screen**: locks the screen right away. Tapping it by mistake means typing your password again, so it runs only when you tap it twice (see [Buttons you tap twice](#buttons-you-tap-twice))

The capture, recording, emoji and lock keys are macOS-wide shortcuts. If you've changed or turned them off in **System Settings › Keyboard › Keyboard Shortcuts**, these buttons do nothing. Change the button's **Keys to send** to match.

Mission Control, App Exposé and switching desktops aren't on this page because three- and four-finger trackpad swipes already open them.

### Haptic feedback

When the board opens, the trackpad gives one light tick. It also ticks each time the highlight moves to another button as you slide a finger. It ticks once when a button runs and on the first tap of a button you tap twice, and twice when the page changes. When you tap an empty button or a border, when you swipe with only one page, and when the board doesn't open because the trial has ended, Accessibility permission is missing or you're entering a password, it gives two light taps. Closing gives no tap. You can turn it off with the **Haptic feedback** setting (you can feel it only on a Force Touch trackpad).

## Menu bar

Click the Nonet icon (the circle of dots) in the menu bar to open the Nonet menu.

| Item | What it does |
|---|---|
| Status (the top line) | While Nonet is running, it shows the profile used for the front app, like "Xcode profile" or "Global profile" ("Not used in this app" for an app where you chose **Turn Off in This App**). If something is wrong, it shows the problem, such as "Accessibility permission required", "Can't find a trackpad", "Unavailable while entering a password" or "Nonet is disabled". When the trial has ended it reads "Your trial has ended", and with 3 days or fewer left it reads, for example, "3 days left in your trial" |
| Allow Accessibility Access… | Appears only when Nonet doesn't have permission. Opens the permission step of the welcome guide |
| Dismiss Notice | Appears with a notice, for example when Nonet couldn't read its settings file |
| Stop “Build” | Appears just below the status line only while a background script, shortcut or AI button is running. Choose it to stop the button the same way the timeout does; "Stopped “Build”" appears at the bottom of the screen (it isn't counted as a failure, and Recent Runs marks it "■") |
| Cheat sheet | Shows the buttons the board would open with in front of the front app, laid out as on the board and starting from the first page (each icon on a dark round plate with its name below, or beside it on a short screen). Use ‹ › to see the other pages (the Global pages follow the app's pages). Click a button to open it on the Profiles tab of Settings (it doesn't run; when the pointer is over a button, it gets an outline and a pencil). Option-click a button to run it in the front app, the same way as **Test This Button** in Settings (with VoiceOver, use the action **Run in Front App**). If Nonet is turned off for the front app, a short line such as "Nonet is off in Xcode" appears instead |
| Enable Nonet | Uncheck it, and tapping the trackpad with four fingers no longer opens the board |
| Settings… | Opens the Settings window on the General tab |
| Edit Buttons for Xcode… / Create Buttons for Pages… / Edit Global Buttons… | Opens the front app's buttons on the Profiles tab of Settings. If the app has no profile, Nonet creates one (from its preset, if there is one). For an app without a preset the new profile is empty, and until you add a button to it, the Global pages open in that app too. If you ran one of that profile's buttons in the last minute, that button is selected. When Nonet can't tell the front app, it opens the Global buttons |
| Turn Off in This App | Turns Nonet off in the front app (the item gets a checkmark). In that app, a four-finger tap doesn't open the board, and the trackpad works as usual. Choose it again to turn Nonet back on (see [Profile list](#profile-list) under Editing profiles) |
| Recent Runs | Lists up to 10 buttons you ran recently, newest first, like "✓ Xcode › Build". Ones that failed show "✗" and the first line of the reason, and ones you stopped show "■" (long lines are cut short). Choose one to open that button on the Profiles tab of Settings. For a failed one, the whole reason also appears in the result panel, where you can select and copy it |
| Show Welcome Guide | Opens the Welcome to Nonet window |
| User Guide | Opens this guide |
| 14 days left in your trial / Registered / Your trial has ended | Your license status. Choose **Registered** to open the Settings window on the Nonet tab. Nonet doesn't repeat what the status line already says |
| Buy Nonet… / Enter License Key… | Appear during the trial and after it ends. **Buy Nonet…** opens the purchase page, and **Enter License Key…** opens the Nonet tab of Settings |
| Check for Updates… | Checks for a new version. When an automatic check has already found one, this item changes to **Update Available…**; choose it to see the update |
| Quit Nonet | Quits Nonet (without asking) |

The icon also shows the status. It's dimmed while Nonet is disabled. When something needs your attention (no permission, no trackpad found, a password being entered, the trial has ended or has 3 days or fewer left, or a notice), the top-right dot turns into a "!", and the top line of the menu says why. When a new version is available, the top-right dot grows larger.

While the Settings window or the welcome guide is in front, you can also press ⌘? (**Nonet Help**) to open this guide. ⌘, brings the Settings window to the front (on the tab you were using if it's open, or on the General tab). ⌘Q asks "Quit Nonet?" first: after you quit, tapping the trackpad with four fingers won't open the board until you open Nonet again (to close just the window, press ⌘W). Check **Don't ask again** to quit right away next time.

## Editing profiles

Choose **Edit Buttons for Xcode…** (with your front app's name instead of Xcode) from the Nonet menu to open the Profiles tab of the Settings window. It has three columns: the profile list, the grid of buttons and the inspector.

### Profile list

- **Global** at the top (marked Default) holds the buttons used in apps without a profile. On the board, its pages also follow every app's pages. You can't delete it
- App profiles are listed below it, under **Apps**. Drag to reorder them. The profile the front app is using now is marked In Use
- Click **Add Profile…** and choose an installed app to create its profile. Apps with a preset start with their buttons filled in. For an app that isn't listed, click **Choose Another App…**
- Control-click (or right-click) a profile to see the three **When in Front** choices and **Duplicate for Another App…**, **Reset to Preset…** (only for apps with a preset), **Export This Profile…** and **Delete…**. You can also press Delete. Nonet asks before deleting (you can undo it with ⌘Z)
- **Clean Up Profiles…**: appears under the list (and when you Control-click a profile) once you have two or more app profiles. Select the profiles of apps you don't use and delete them all at once (with **Select All**, **Deselect All**, and **Select Missing Apps** when some apps aren't on this Mac). Nonet asks once and keeps one earlier version, and ⌘Z or **Undo** under the grid brings them all back to where they were
- **When in Front**: at the top right of the grid (or by Control-clicking the profile), choose what happens while the app is in front: **This Profile**, **Use Global** or **Turn Off Nonet in This App**. A profile set to **Use Global** is marked Global, and Nonet uses the Global buttons in that app (the profile's buttons are kept). An app set to **Turn Off Nonet in This App** is marked Off (the same mark appears next to the description above the grid; you can still edit its buttons). In that app, a four-finger tap doesn't open the board, and the trackpad and the keys work as usual. **Turn Off in This App** in the Nonet menu switches it too
- With 8 or more app profiles, a **Filter by name, button or keys** field appears above the list (press ⌘F to show it at any time; press Esc or click × (Clear Filter) to close it). It finds profile names, and the names, contents and keys of buttons in every profile (type keys with their modifiers, like `⌘B`). Results look like "Xcode › Build"
- **Enable Nonet** under the list is the same switch as in the General settings

### Buttons for each site

In a browser (Safari, Chrome, Arc, Edge, Brave or Dia) you can use different buttons for each site you visit, such as playback controls on YouTube or shortcuts to the pages you use on GitHub.

1. On the Profiles tab of Settings, click **Add Site…** below the list
2. Enter the site's URL or host name (such as `youtube.com`) and click **Add**. If you were just on a site in your browser, **Add the site you were viewing** adds it in one click. Choose a suggestion under **With buttons:** (YouTube) to start with that site's keys already in place
3. Add buttons as you would to any other profile

- When you open the board on that site, the site's pages take the place of the browser's (the Global pages follow). A site also matches its subdomains (`youtube.com` matches `m.youtube.com`), and a more specific site (`mail.google.com`) wins
- Sites have a globe in the list. Set **When in Front** to **Use Global** to use the browser's buttons on that site too, or turn Nonet off there so the board doesn't open
- Nonet reads the page's address once, when you open the board, through Accessibility (no Automation permission needed; it's never stored or sent). If it can't read it, you get the browser's buttons
- The YouTube preset: Play/Pause (K) in the center, back and forward 10 seconds (J and L) on the left and right, Full Screen (F) above, Captions (C) below, Slower and Faster at the top corners, Mute (M) at the bottom left and Theater (T) at the bottom right

### Pages and buttons

The middle column shows the buttons of the selected profile. They are laid out in the same grid as the board, in a frame with the same wide shape as the trackpad. Where a button is here is where you tap on the trackpad (the top-left button is at the top left of the trackpad). Each button shows its icon with its name and what it does (the keys it sends, for example) below. An empty button is a dashed outline with a "+". When the page holds a number of buttons other than nine, the grid has that many (see [Number of buttons](#number-of-buttons)). In a small window the line that says what a button does is left out and long names are cut short (hold the pointer over a button to read all of it).

- Below the grid are dots for the pages (‹ ● ○ ›); the selected page's dot is filled. Click a dot or ‹ › (or press ⌘1–⌘3) to switch pages. Like a swipe on the board, ‹ › wraps around from one end to the other. Hold the pointer over a dot to see the page's name
- Click **+** (Add page) next to the dots to add an empty page, or a page filled with the Place on Screen, Utilities or Media buttons (up to three pages). The **…** menu (Page Actions) has **Add Page**, **Rename…** and **Delete This Page…**. The menu after it, **9 Buttons**, sets how many buttons the page holds (see [Number of buttons](#number-of-buttons)). You can also Control-click a dot to rename or delete it. Nonet asks first if the page has buttons
- The dots are in the order a two-finger swipe goes through the pages on the board. On the board, the Global pages follow the app's pages. To edit the Global pages, select **Global** in the profile list
- For an app set to **Use Global** or **Turn Off Nonet in This App** while in front, and for an app with no buttons yet, the board doesn't use the app's pages (with no buttons yet, the Global pages come first until you add one)
- In the Global profile, Utilities is always the last page. Other pages you add to Global go before it. You can change its buttons freely
- Double-click a dot, or Control-click it and choose **Rename…**, to give the page a name such as "Debug" or "Git". The name appears in the board's title ("Xcode · Debug") and among the page titles in its bottom row, and in the title of the cheat sheet at the top of the Nonet menu, like "Buttons for Xcode · Debug". Leave it empty to go back to "Page 1" and so on
- Click a button to select it, and drag to swap buttons. Drag a button onto a page's dot to move it to an empty button on that page. The selected button is lightly filled and outlined: in your accent color when keys (Delete, the arrow keys and so on) go to the grid, and gray when they go somewhere else, such as the profile list or a text field
- Hold the pointer over a button to see its full name (even if it's cut off) and what it does (the keys it sends, the app it opens and so on)
- Use the arrow keys to move the selection, and press Delete to clear a button. For more keys, see "Power editing" below
- Control-click a button to choose **Duplicate**, **Delete** or **Test This Button**. The item acts on the button you Control-clicked and selects it first (after clearing, the notice names the button, as in “Cleared “Build”.”). On an empty button, choose an action type from **Add Action**. Copying, pasting and swapping with the next button are done with keys (see "Power editing" below)

### Number of buttons

Click **9 Buttons** to the right of the page dots to choose how many buttons the page holds: 4, 6, 8, 9 or 12. Each page can have its own number.

- Each number has its own grid: **4** is 2 across × 2 down, **6** is 3 across × 2 down, **8** is 4 across × 2 down, **9** (the default) is 3 across × 3 down and **12** is 4 across × 3 down. The menu shows it too, as in "9 (3 across × 3 down)". The grid in Settings and the board use the same layout
- The board stays the same size, so with fewer buttons each one is bigger, and so is the spot you tap on the trackpad. Icons and names are bigger with fewer buttons too
- Spots are named "top left", "top", "center" and so on for nine buttons, by the four corners for four, and like "top row, spot 2 from the left" for the others (in the welcome guide and with VoiceOver)
- Changing the number never removes a button. A button whose row and column also exist in the new grid stays where it is, and the others move to the empty places in order. If they still don't fit, the menu says **the rest on a new page**, and the buttons that don't fit move to a new page right after this one (if the profile already has three pages, the number can't be chosen: clear some buttons or remove a page first). Press ⌘Z to undo

### Undo and earlier versions

- Press ⌘Z to undo, and ⇧⌘Z to redo: changes to buttons (clearing, deleting, duplicating, creating, swapping, moving to another page, assigning a menu item, pasting), changes in the inspector (one step per button), adding or renaming a page, changing the number of buttons, **Reset to Preset…**, **Duplicate for Another App…**, and deleting a profile or a page
- After you clear a button, replace a filled button, or delete a profile or a page, you can also click **Undo** under the grid. If you changed the button again since then, Nonet doesn't undo it and tells you so
- Replacing profiles by importing can't be undone with ⌘Z. Use a saved version instead (below)
- Nonet saves a copy of your settings while you change them (at most once an hour), and before deleting a profile or a page, importing, resetting to a preset or restoring an earlier version. It keeps the newest 10 in `~/Library/Application Support/Nonet/Backups/`. Under Export & Import on the Nonet tab of Settings, click **Restore an Earlier Version…**, choose a version, then click **Restore…** and **Restore** to go back to those profiles and settings. Your settings from before are saved too, so you can go back again

### Power editing

- **Profiles**: **Duplicate for Another App…** (Control-click the profile) creates a profile for another app with all the pages and buttons. Menu Item buttons that chose the original app's menus choose the new app's menus, which helps when you copy VS Code buttons to Cursor, for example. **Reset to Preset…** asks first, then replaces the buttons with the preset
- **Buttons**: ⌘C and ⌘V copy and paste a button. You can paste into another profile too, which is how you copy buttons between profiles
- **Keys on the grid**: ⌘D duplicates, ⌘⌫ clears, ⌥⌘ and an arrow key swap with the next button, and Return moves to the **Name** field
- **Keys on the Profiles tab**: ⌘1–⌘3 switch pages, and ⌘F filters profiles

### Inspector

The right column is where you set up the selected button. Changes are saved right away.

- **Empty button**: click an action type to create one
- **Name**: the name shown on the button, in Settings and on the board. If you leave it empty, Nonet names the button from its action
- **Icon**: click the icon to the left of the name (Change icon). Choose **Symbol** (SF Symbols, searched by their English names) or **App** (**Use This App's Icon**, available for buttons that open an app, Menu Item buttons and in app profiles). **Restore Default Icon** goes back to the default
- **Action type**: Keystrokes, Paste Text, Open, Place on Screen, Playback & Volume, Script, Shortcut, Menu Item, AI or File (see Action types)
- **Tap twice to run**: when on, one tap on this button on the board doesn't run it; the button changes color instead. Tap the same button again to run it (see [Buttons you tap twice](#buttons-you-tap-twice) under Basics)
- **Test This Button**: runs the button now and shows "Ran successfully." or the error. Output from a script or a shortcut appears below it, where you can select and copy it. In an app profile, Nonet brings the app to the front, then runs the button. A Global button runs in the app you were using before you opened Settings. A button that sends input to the front app, such as Keystrokes, waits until that app is in front and the Settings window no longer has the keyboard. If the app doesn't come to the front in time, Nonet shows a message such as "Couldn't bring Xcode to the front." instead of sending the keys to the Settings window
- **Clear This Button**: removes the action and leaves an empty button

### Pick from Menus

You can assign an app's menu items without looking up keyboard shortcuts.

1. Make sure the app is running
2. Click **Pick from Menus** at the top right of the grid, then choose the app from the pop-up menu
3. Find the item with **Search menus**, then drag it onto a button. You can also double-click it, or Control-click it and choose **Put in Button**. Then it goes into the selected button if that button is empty or a Menu Item button (even one with no item chosen yet), and otherwise into an empty button

Putting an item in a filled button replaces what was there (press ⌘Z, or click **Undo** under the grid, to get it back). When you open the panel with **Pick from Menus** in the inspector's Menu Item editor, the button you're editing stays selected, so a double-clicked item goes into that button. To go back to the inspector, click the × at the top right of the panel (Back to the inspector).

## Action types

### Keystrokes

Sends keystrokes to the front app. Click the **Keys to send** field (**Record Shortcut**), then press the keys you want to send.

- A combination like `⌘B` or `⇧⌘4`
- A sequence like `⌘L → ⌘C`, up to four keystrokes, sent 40 milliseconds apart

While the field is recording (it shows **Type Shortcut…**):

- Press more keys to record a sequence. Return and Tab are recorded too
- Click **Done** or anywhere else to finish. Recording also finishes after four keystrokes
- Press Esc to stop recording without changing anything (**Cancel** does the same). To send the Esc key itself, click **Add Esc**
- To remove a wrong key, click ⌫ (Delete last key)

Some keys never reach the field because macOS uses them first, such as ⌘Tab, ⌘Space and the ⇧⌘4 screenshot shortcut. For those, type the keys in the field below the recorder (**Type keys as text**) and click **Apply**. Nonet reads symbols like `⇧⌘4` as well as words like `cmd+shift+4`. Separate the keystrokes of a sequence with `→` or `,`.

Shortcuts like `⌘[` work correctly on JIS keyboards too. If the current keyboard layout can't type a shortcut (such as `⌘[` on a German layout), Nonet clicks the front app's menu item with the same shortcut, if there is one.

Right before sending, Nonet checks that the front app is still the one that was in front when you opened the board. If it changed (for example, an app opened by the previous button came to the front), Nonet doesn't send the keys, so they can't reach the wrong app, and shows "The front app changed, so the keys weren't sent."

Screenshots are Keystrokes buttons too: the presets' **Capture Area** button simply sends ⇧⌘4. The Global profile's **Utilities** page gathers the capture and recording buttons (see [Utilities](#utilities)).

### Paste Text

Pastes text you've set up (email phrases, a signature, your address, replies you use often) at the cursor in the front app.

- **Text to paste**: any number of lines. `{date}` becomes today's date (2026-11-23) and `{time}` the current time (14:05)
- Nonet sends ⌘V through the clipboard and puts the clipboard back once the app has read it (clipboard history apps don't keep it). If it can't keep what's on the clipboard (it's too large, or reading it isn't allowed), it copies the text instead of pasting it and tells you
- A line break at the end sends the message in a chat or runs the command in Terminal. When you import profiles, buttons like this with a line break are highlighted for you to check first

### Open (app or URL)

Opens an app or a URL. Under **What to open**, choose **App** or **URL**.

- **App**: opens the app, or brings it to the front if it's already running. Under **App to open**, click **Choose App…** and choose an installed app. For an app that isn't listed, click **Choose Another App…**. The app's name appears in the inspector and in the help tag when you hold the pointer over the button. Turn on **Hide if already in front** to hide the app when you run the button again, so you can switch to it and back
- **URL**: opens the **URL to open** in its default app. If you leave out `https://`, Nonet adds it (`http://` for addresses like `localhost`). App URLs like `obsidian://` work too. A path that starts with `/` or `~` opens as a file or folder. Write `{selection}` in the URL to put in the text you have selected when it opens, to search for a word, for example `https://www.google.com/search?q={selection}`. The **Open with Selected Text** menu fills in Search Google, Google Translate, Search YouTube or Look Up in Wikipedia. Nonet trims the selection, turns line breaks into spaces and uses up to 500 characters. In apps whose selection can't be read through Accessibility, it copies with ⌘C (and puts your clipboard back). Nothing opens if no text is selected

### Place on Screen

Puts the front app's window in a fixed part of the screen. Under **Where to place**, choose one of nine: Top Left, Top Half, Top Right, Left Half, Maximize, Right Half, Bottom Left, Bottom Half or Bottom Right. They divide the usable area of the screen (not counting the menu bar and the Dock) in a 3×3 grid: Top Half and Left Half are half of the usable area, and Maximize fills it.

- While your finger rests on this button on the board, the target area is outlined in light blue on the screen with the note "Lift to place it here". Lift without moving, and the window moves there
- It moves the frontmost window of the app that was in front when you opened the board (while this page is open, the board shows what will move, such as "Safari window", next to its title)
- The window stays on its own display. Full-screen windows and windows with a fixed size (such as System Settings) can't be moved, and Nonet shows "This window couldn't be moved". An app with no window (for example, Finder with all its windows closed) shows "No window is in front"
- In a fresh setup, these nine buttons are the first page of the Global profile (see [Global profile and launcher](#global-profile-and-launcher)). In an app with its own profile, they come right after the app's pages, so swipe left with two fingers to reach them; in an app without one, they are the first page. If you delete them, add them again with **+** (Add page) › **Place on Screen** in Settings

### Playback & Volume

Works like the playback, volume and brightness keys on your keyboard. It works whichever app is in front, and macOS shows its volume or brightness indicator.

- **Key to press**: Play/Pause, Next Track, Previous Track, Volume Up, Volume Down, Mute, Brightness Up or Brightness Down
- Volume and brightness change two steps at a time (so it's worth opening the board for)
- **Media** under **+** (Add page) in Settings adds a page with Play/Pause in the center, Previous and Next Track on the left and right, volume above and below, Mute at the bottom left and brightness on the right
- Brightness works on the Mac's built-in display and on Apple displays whose brightness can be adjusted

### Script

Runs the zsh script in the **Script to run (zsh)** field with `/bin/zsh -l -c`. Click **?** above the field to see the environment variables described below.

- **Run**
  - In Background: waits for the script to finish and stops it after the **Timeout** (60 seconds by default, 1–3600 seconds). If the script fails (a non-zero exit code), Nonet shows the last lines of standard error (or of standard output, if nothing was written to standard error). If it hasn't finished after 0.5 seconds, a "Running “…”…" notice stays at the bottom of the screen until it does. While it runs, you can stop it with **Stop “…”** in the Nonet menu
  - In Terminal: runs the script in a new Terminal window. Use it for interactive commands like `claude`. If iTerm2 is installed, you can switch to it with **Terminal app for scripts** on the General tab of Settings
- **Output** (In Background only): if the script writes anything to standard output, Nonet shows it, without the final newline, in the result panel (the same panel as an AI action's **Show Result**, where you can select and copy text). To keep it out of the panel, add `> /dev/null`. What the login shell's startup files (`~/.zprofile`, `~/.zlogin` and so on) print, such as ssh-agent's "Agent pid …", isn't included. Output that's empty, only spaces and line breaks, or not text shows nothing. If the output is longer than 64 KB, Nonet shows only the last 64 KB, under the line "(The output is long, so only the last 64 KB is shown.)", and the script still counts as successful
- **Working directory**: the project folder (see below), or your home folder if there isn't one
- **Environment**: background scripts run in a login shell (`zsh -l`) with the same `PATH` as Terminal, which Nonet reads (including `~/.zshrc`) when it opens. Aliases and functions from `~/.zshrc` work only with **In Terminal** (a script run in Terminal reads `~/.zshrc`). If you change `~/.zshrc`, quit Nonet and open it again

#### Environment variables passed to scripts

These describe the front app when the script runs. **Variables without a value aren't set.**

| Variable | Contents | Example |
|---|---|---|
| `NONET_APP_BUNDLE_ID` | Bundle ID of the front app | `com.apple.dt.Xcode` |
| `NONET_APP_NAME` | Name of the front app | `Xcode` |
| `NONET_DOCUMENT_PATH` | Document open in the front window (empty in apps that don't tell macOS where the document is, such as Visual Studio Code and Cursor) | `/Users/you/dev/App/App.xcodeproj` |
| `NONET_PROJECT_DIR` | Project folder that contains the document | `/Users/you/dev/App` |
| `PROJECT_DIR` | Same as `NONET_PROJECT_DIR` | `/Users/you/dev/App` |
| `NONET_BROWSER_URL` | URL of the current page in Safari, Google Chrome, Arc, Microsoft Edge or Brave | `https://example.com/article` |
| `NONET_SELECTED_TEXT` | Selected text | |

Nonet reads the selected text (`NONET_SELECTED_TEXT`) and the browser URL (`NONET_BROWSER_URL`) only when the script contains the variable's name, because reading them can mean sending ⌘C or asking the browser. A script that doesn't contain these names never sends ⌘C and never asks the browser, so no Automation prompt appears. In apps whose selection can't be read directly, Nonet copies it with ⌘C and then restores the clipboard. If your script only calls a script in another file, write the names of the variables it uses in your script, even in a comment (see the last example below). The other variables (`NONET_APP_BUNDLE_ID`, `NONET_APP_NAME`, `NONET_DOCUMENT_PATH`, `NONET_PROJECT_DIR` and `PROJECT_DIR`) are always set when they have a value.

Visual Studio Code and Cursor don't tell macOS where the open document is (their window title is just “Code”). In front of these apps, `NONET_DOCUMENT_PATH` and `PROJECT_DIR` are empty, so the preset's Claude Code button opens in your home folder. To open it in a project, replace `cd "${PROJECT_DIR:-$HOME}"` in the script with that folder.

Nonet finds the project folder like this:

- If the document is a `.xcodeproj`, `.xcworkspace` or `.playground`, or a `.swiftpm` inside a package, the folder that contains it. For a Swift Playgrounds `Name.swiftpm`, that folder itself
- For any other file, the nearest folder above it that contains `.git` or `Package.swift`. If there isn't one, the folder that contains the file
  - Inside your home folder, Nonet looks at every folder up to, but not including, your home folder, however deep the document is, so deep Maven, Gradle and Android projects work
  - Outside your home folder (for example `/Volumes/SSD`), Nonet looks at no more than 32 folders above the document, and never at `/` or a top-level folder such as `/Volumes`
  - For a document on a network volume, Nonet doesn't search and uses the folder that contains the document
  - If Nonet can't check the location within 0.3 seconds (for example, a sleeping NAS), there's no project folder, and the script runs in your home folder

Examples:

```zsh
# Open Claude Code in the project folder (Run: In Terminal)
cd "$PROJECT_DIR" && claude

# Open the project in VS Code
open -a "Visual Studio Code" "${PROJECT_DIR:-$HOME}"

# Copy the URL of the current page to the clipboard
printf '%s' "${NONET_BROWSER_URL:?No browser is in front}" | pbcopy

# Pass the selected text to a script in another file (Nonet reads it because this comment names NONET_SELECTED_TEXT)
~/bin/translate.sh
```

Always put variables in double quotes, like `"$NONET_SELECTED_TEXT"`, because they can contain spaces and symbols. If a variable might not be set, use `${VARIABLE:-default}` or `${VARIABLE:?message}`. The `:?` message appears on screen as the error.

### Shortcut

Runs a shortcut from the Shortcuts app. Type its name in **Shortcut to run**, or pick it from the list next to the field (Choose a shortcut). Turn on **Pass selected text as input** to pass the selected text to the shortcut.

If the shortcut returns text, Nonet shows it, without the final newline, in the result panel (rich text is shown as plain text, and long text is cut to the last 64 KB, as for scripts). If it returns something that isn't text, such as an image or a file, or returns nothing, nothing is shown, and neither counts as a failure.

### Menu Item

Chooses a menu item in an app. The easiest way to set it up is **Pick from Menus** (the button in the inspector's Menu Item editor opens the same panel, and a double-clicked item goes into the button you're editing). **Menu item to choose** shows where the item is, its app and its keys.

- If the app is in front and the item's keyboard shortcut matches that item's shortcut in the app's menus, Nonet sends the keys, which is fast. Otherwise (for example, if an app update changed the shortcut, or Nonet can't read the menus), Nonet opens the menus one by one and chooses the item. If the app is no longer in front right before Nonet sends the keys, Nonet also chooses the item from the menus instead
- If it has none (**None (Nonet opens the menus to choose it)**), Nonet opens the menus one by one with Accessibility and chooses the item
- Items whose name changes when you choose them, such as Play and Pause or Show Toolbar and Hide Toolbar, keep working after the first press. If Nonet can't find the name, it looks for the paired name, then for the only item in the same menu with the same keyboard shortcut
- The app must be running
- Menu names depend on the macOS language, so reassign the item if you change the language

### AI

Sends the selected text and the **Prompt** to the on-device language model (Apple Intelligence). The text never leaves your Mac.

- Requirements: macOS 26 or later, a Mac that supports Apple Intelligence, and Apple Intelligence turned on in **System Settings › Apple Intelligence & Siri** (with the model fully downloaded)
- **Output**:
  - Replace Selection: replaces the selected text with the result (Nonet pastes it with ⌘V through the clipboard, then restores the clipboard). If the front app changes while Nonet waits for the result, the result is copied to the clipboard instead. If the app didn't report a selection and Nonet read the text with ⌘C (pasting could insert the result at the cursor instead), or if Nonet can't restore what's on the clipboard (see "Nonet can't read the selected text" under Troubleshooting), Nonet shows the result in the result panel instead of pasting it
  - Copy to Clipboard
  - Show Result: shows the result in the result panel, where you can also select and copy text. Click **Copy** to copy the result, and **Close** or Esc to close the panel
- On a Mac that can't use AI actions, the inspector shows why, and so does the error when the button runs
- If it hasn't finished after 0.5 seconds, a "Running “…”…" notice stays at the bottom of the screen until it does
- When Nonet restores the clipboard, a copied image comes back in one image format, and files copied in the Finder come back as files without their icons

### File

Trashes, renames or duplicates the files selected in Finder. Click a file in Finder to select it, open the board and tap this button to use it on that file right away.

- **Operation**:
  - Move to Trash: works like Finder's Move to Trash. It never deletes files for good, so you can put them back from the Trash. Files that are already in the Trash, and files on places without a Trash (such as network volumes), are left alone. When you choose it for a button, **Tap twice to run** turns on automatically (you can turn it off)
  - Rename: starts Finder's rename, as if you pressed Return. Type the new name and press Return. Works when exactly one file is selected
  - Duplicate: makes a copy in the same place. Large files take a while (Nonet waits up to 10 minutes for Finder). If it hasn't finished after 0.5 seconds, a "Running “…”…" notice stays at the bottom of the screen until it does
- **Target**: the files selected in Finder, while Finder is in front (desktop icons count too). Nonet checks which app is in front right before it runs, so if another app is in front it shows an error and does nothing, and never touches files that stay selected in a Finder window in the background. It does the same when nothing is selected. It doesn't touch symbolic links, because that would change what they point to. It does nothing if more than 500 files are selected or the selection includes your home folder, one of its standard folders (Desktop, Documents and so on), the top of a disk, a system folder or another user's home folder
- **Permission**: the first time you use it, macOS asks whether Nonet may control Finder (see [macOS asks for Automation permission](#macos-asks-for-automation-permission)). Nonet reads only the locations of the files selected in Finder, never what is inside them
- **Test This Button** in Settings asks first, because the Settings window can't show what is selected in Finder
- The second page of the Finder preset (“Selected Files”) has Duplicate, Rename and Move to Trash (Tap twice to run)

## Settings

Choose **Settings…** from the Nonet menu to open the General tab of the Settings window. Use the tabs at the top of the window to switch between Profiles, General and Nonet. The Profiles tab is described under [Editing profiles](#editing-profiles), and the license and About parts of the Nonet tab under [Trial and license](#trial-and-license) and [Updates and About](#updates-and-about). The General tab is grouped into these sections.

### Usage and board

| Setting | Default | What it does |
|---|---|---|
| Enable Nonet | On | When off, tapping the trackpad with four fingers doesn't open the button board (HUD). You can also switch it in the Nonet menu and under the profile list |
| How to use | | Briefly shows how to open the board, tap a button, change pages and close it, with a drawing of the trackpad. **Learn more in the User Guide** opens this guide (see [Basics](#basics)). There are no settings for how to open the board or how easily it opens |
| Show larger | Off | Shows the board and the notices at the bottom of the screen at 1.25×. If it doesn't fit on the screen, Nonet makes it as large as fits |
| Haptic feedback | On | The trackpad gives a light tick when the board opens, when the highlight moves to another button as you slide a finger and when a button runs (Force Touch trackpads only). Two taps when the page changes, and two light taps when you tap an empty button or a border or swipe with only one page |

Slow buttons (background scripts, shortcuts, AI and File buttons that duplicate) that haven't finished after 0.5 seconds show a notice like "Running “Translate”…" until they finish, and a notice at the bottom of the screen when they do. Except for File buttons that duplicate, the notice adds "You can stop it from the Nonet menu in the menu bar.", and **Stop “Translate”** in the Nonet menu stops it. When a button fails, Nonet shows which button of which profile it was ("Safari › Reload", plus "(page 2)" if the profile has more than one page) and why, for 3 to 8 seconds depending on the length. Information notices with a second line stay up the same way. If a failure notice is gone, choose the failed button in **Recent Runs** in the Nonet menu to read the whole reason in the result panel.

### Scripts

| Setting | Default | What it does |
|---|---|---|
| Terminal app for scripts | Terminal | Terminal / iTerm2. Scripts set to run In Terminal run in a new window of this app. It appears only when iTerm2 is installed. In iTerm2, a shell stays open in the window after the script ends, so you can read the output even if iTerm2 closes finished sessions. If you remove iTerm2 after choosing it, scripts run in Terminal |

### Startup

| Setting | Default | What it does |
|---|---|---|
| Open at login | Off | Opens Nonet when you log in to your Mac. The first time you open Nonet, the practice step of the welcome guide offers it with the box already checked (see [Welcome guide](#welcome-guide) under Getting started) |

### Export & Import

Under Export & Import on the Nonet tab, you can export profiles to a .nonetprofile file to back them up or to share them with another Mac or another person. Only profiles (the buttons and their actions) are exported. General settings and your license aren't included.

- **Export…**: exports all profiles to one file. To export one profile, Control-click it in the profile list and choose **Export This Profile…**
- **Import…**: adds the profiles in a file (files over 20 MB can't be imported). Double-clicking a `.nonetprofile` file in the Finder imports it the same way. In either of these cases, Nonet first asks "Import “file name”?":
  - Importing would replace something you have (the file contains a Global profile, or a profile for an app you already have a profile for). Nonet lists what would be replaced
  - The file has buttons that run something: Script, Keystrokes, Menu Item, AI and Shortcut buttons, File buttons that trash, rename or duplicate the files selected in Finder, URLs that open a file on your Mac, and URLs that start something else (running a shortcut, ssh, a shared folder and so on). Nonet asks even if nothing would be replaced. In a scrolling list, it shows each of these buttons as "Profile › Button" with everything it does, without cutting anything off: every line of the script, all the keys, the menu item and its keyboard shortcut, the AI prompt and output, the shortcut's name, the file operation, or the location the URL opens. Invisible characters are shown in a visible form, like "⟨U+202E⟩"
- **Restore an Earlier Version…**: goes back to settings saved before deleting, importing and similar changes (see "Undo and earlier versions" under Editing profiles)

In the list, buttons that press a key that works like Return (or a key with ⌃) and lines with commands that need care (curl, wget, base64, eval, `| sh` (also bash, zsh and others), osascript and rm -rf) are marked in orange with an explanation. If the file has buttons that run something, you can't click **Import**, **Replace and Import** or **Add New Profiles Only** until you scroll to the end of the list (Nonet shows "Scroll to the end to check everything before you can import.").

When Nonet asks, check the contents, then choose one of these:

- Replace and Import: shown when something would be replaced. Replaces the listed profiles with the contents of the file and adds any new app profiles. You can't undo this with ⌘Z, but your settings from before the import are kept in **Restore an Earlier Version…**
- Import: shown when nothing would be replaced. Adds the profiles in the file
- Add New Profiles Only: leaves your profiles as they are and adds only profiles for apps you don't have yet (shown only when the file both replaces some profiles and adds new ones)
- Cancel: changes nothing

In other cases, Nonet imports the file without asking. The result (how many profiles were added, replaced or skipped) appears in the banner at the top of the window. For Menu Item buttons, Nonet imports a keyboard shortcut only if it's a single keystroke. It drops longer ones, and Nonet chooses those items by opening the menus. Even a single keystroke is sent only if it matches the item's shortcut in the app's menus; otherwise Nonet chooses the item from the menus (see Menu Item under Action types).

**Import profiles from someone else only if you trust them.** Scripts and keystrokes run with your permissions. Check everything Nonet lists before you import. If the file contains scripts, the banner reminds you after importing.

## Trial and license

- You can use every feature free for **14 days** from the day you first open Nonet. The days left appear in the Nonet menu and on the Nonet tab of Settings
- With 3 days or fewer left, the icon gets a "!", and the top line of the Nonet menu shows the days left. The board also shows a line like "3 days left in your trial" under its title, once a day. You can buy or register at any time with **Buy Nonet…** and **Enter License Key…** in the Nonet menu
- When the trial ends, a four-finger tap no longer opens the board. Instead, "Your trial has ended" and "Buy Nonet or register a license key from its menu bar icon." appear at the bottom of the screen (you feel two light taps; when the menu bar icon is hidden, the second line reads "Open Nonet from the Applications folder, then buy Nonet or register a license key in Settings."). Your settings are kept. You can also buy or register from a small "Your Nonet trial has ended" window (at most once a day, with **Buy Nonet**, **Enter License Key…** and **Not Now**), and from the banner at the top of the Settings window (**Buy Nonet** and **Enter License Key…**)
- After you buy Nonet, your license key arrives by email (within 24 hours at the latest). One license covers every Mac you use. You can get a full refund within 30 days of purchase
- Keys for refunded licenses and keys that were made public stop working in later versions of Nonet. If your registered key stops working, the Nonet tab says why, and Nonet goes back to the trial if any trial time is left

The license section of the Nonet tab of Settings:

- **Status**: "14 days left in your trial (ends November 14)", "Registered" or "Your trial has ended". Once you register, it also shows who it's registered to, the issue date and the license ID
- **One-time purchase**: **Buy Nonet** opens the purchase page (shown only before you register)
- **Already Bought Nonet?**: paste the license key from your purchase email into the field and click **Register**. It takes effect right away. If you paste the text around the key too, like "License key:", Nonet reads only the key. Nonet checks the key on this Mac, so you don't need a network connection or an account. If Nonet can't register the key, it says why and what to do next (**Contact Support…** next to the message writes an email to us). If you can't find your key, click **Can't find your license key?**. If you click **Register in Nonet** in your purchase email or on the page after checkout, or open a `.nonetlicense` file, Nonet fills in the key and asks "Register this license key?" (it never registers a key without asking)
- **License Key**: once you register, click **Copy License Key** to copy your key and register it on your other Macs. **Register a Different Key…** lets you switch to another key
- **Remove License from This Mac**: click **Remove…** and Nonet asks first. **Copy Key and Remove** copies the key to the clipboard and then removes it from this Mac; **Remove** just removes it (with a copy, you can paste the key to register again later). Use this before you sell or give away this Mac. The same key keeps working on your other Macs

## Updates and About

Nonet checks for new versions automatically. When it finds one, the top-right dot of the menu bar icon grows larger, and the **Check for Updates…** item in the Nonet menu changes to **Update Available…**. Choose it to see the update. If Nonet finds an update right after it opens, or while the menu bar icon is hidden so you can't see the dot, it shows the update right away. To check at any time, choose **Check for Updates…** from the Nonet menu.

The Nonet tab of Settings, below the license section and Export & Import, shows the version and has **Check for Updates…**, **User Guide** (this guide), **Privacy Policy**, **Contact Support…** and **Uninstall Nonet…**, plus the licenses of the third-party software Nonet uses. When Nonet runs in English, the purchase page, the user guide and the privacy policy open in English. While a Settings or welcome window is in front, **About Nonet** in the main menu opens this section.

**Contact Support…** opens an email to us in your email app. It contains only the versions of Nonet and macOS, your Mac model and your keyboard type (never your license key or your settings). You decide whether to send it.

## Troubleshooting

When Nonet can't work, the top line of the Nonet menu and the banner at the top of the Settings window tell you why.

### “Accessibility permission required”

Without the permission, tapping the trackpad with four fingers doesn't open the board ("Accessibility permission required" appears at the bottom of the screen, with two light taps).

- Click **Open System Settings** in the banner at the top of the Settings window (the first click shows the macOS prompt; click again to open System Settings), or choose **Allow Accessibility Access…** from the Nonet menu
- Turn on Nonet in **System Settings › Privacy & Security › Accessibility**. Nonet starts working once you allow it
- If Nonet is on but still doesn't work (after an update, for example), select Nonet in the list, click − to remove it, then click + to add it again and turn it on (the banner in the Settings window and the permission step of the welcome guide say this too)

### “Nonet doesn't work while you enter a password”

While the cursor is in a password field, or while Secure Keyboard Entry is on in Terminal, macOS keeps keystrokes from other apps, so Nonet doesn't open the board (a four-finger tap shows "Doesn't open while you're entering a password" at the bottom of the screen, at most once every 30 seconds, with two light taps). Leave the password field, or turn off **Terminal › Secure Keyboard Entry**. Nonet starts working again on its own. To check right away, click **Check Again** in the banner.

### “Can't find a multi-touch trackpad”

Nonet needs a MacBook's built-in trackpad or a Magic Trackpad. It doesn't work with only a mouse. When you connect or reconnect a Magic Trackpad, Nonet finds it again on its own, which can take about 10 seconds. To check right away, click **Check Again** in the banner. If it still doesn't respond, choose **Quit Nonet** from the Nonet menu and open Nonet again.

### Nothing happens

- Make sure **Enable Nonet** is checked in the Nonet menu
- Make sure **Turn Off in This App** isn't checked for the front app (such apps are marked Off in the profile list)
- Make sure your trial hasn't ended (the Nonet menu shows "Your trial has ended")
- Check whether one of the three problems above (Accessibility, password entry or trackpad) is shown
- Make sure you put four fingers down together and lift them right away. The board doesn't open if you press down, move your fingers while they're down, or keep them down for more than 0.45 seconds (see [Opening the board](#opening-the-board) under Basics)
- The board doesn't open while a mouse button or the trackpad is pressed (during a drag, for example)
- While a Nonet window such as Settings is in front, a four-finger tap doesn't open the board. Switch to the app you want to use first, or, to try a button in Settings, use **Test This Button** in the inspector. When you close the Settings window, the app you were using before comes back to the front

### The menu bar icon is missing

When the menu bar is crowded, the Nonet icon can be hidden. Open Nonet again from the Applications folder, and the Settings window opens right away. While the icon is hidden, notices that would point to the menu bar (such as the end of the trial) tell you to open Nonet from the Applications folder instead, and when an update is found, Nonet shows it right away instead of marking the icon.

### The board opens when you didn't mean to

The board opens when four fingers (or five, with your thumb) touch the trackpad together and lift within 0.45 seconds without moving. So it also opens if four fingers happen to brush the trackpad and lift right away. If that happens, tap with four fingers again or press any key, and the board closes without running anything. If you leave it, it closes on its own once the trackpad hasn't been touched for 12 seconds. A resting hand, or a three- or four-finger swipe (Mission Control or switching desktops), doesn't open it. For apps where you don't use Nonet, choose **Turn Off in This App** from the Nonet menu, and the board won't open there.

### The pointer doesn't move or clicks don't work

While the board is open, Nonet keeps the pointer where it is and keeps clicks and scrolling from reaching the front app. If the board is still open, any of these closes it and gets things back to normal:

- Tap the trackpad with four fingers
- Press any key (this closes it right away)
- Click the mouse (the click reaches the app as usual)
- Wait 12 seconds without touching the trackpad (the board also closes on its own 60 seconds after it opened)
- If none of these work, choose **Quit Nonet** from the Nonet menu

### The wrong button runs

A button is chosen by **where you tap** on the trackpad. The board maps to the whole trackpad, so the button at the top right of the board is at the top right of the trackpad. When your finger touches down, the button under it lights up in white, so check it before you lift. If the wrong one lights up, slide your finger without lifting. Lifting a finger you slid runs nothing, so lift and tap again, or bring the highlight to the button you want and press down. With fewer buttons on a page, each one is bigger and easier to hit (see [Number of buttons](#number-of-buttons)). For buttons that do something you can't undo, turn on **Tap twice to run** (see [Buttons you tap twice](#buttons-you-tap-twice) under Basics). **Recent Runs** in the Nonet menu shows what ran.

If a Keystrokes button says "The front app changed, so the keys weren't sent.", another app came to the front between opening the board and sending the keys (for example, an app opened by the previous button). Nonet sent nothing, so the keys didn't reach the wrong app. Bring the app you want to the front and run the button again. A Menu Item button chooses the item from the menus in this case instead of sending the keys.

### A script fails

- Read the error on screen (if the script wrote nothing to standard error, it shows the end of standard output). If the notice is already gone, choose the failed run ("✗") in **Recent Runs** in the Nonet menu to see the whole reason in the result panel. If the exit code is 127 (`command not found`), run `command -v <name>` in Terminal to check that the command is installed. Background scripts use the same `PATH` as Terminal. Nonet reads it when it opens, so if you change `~/.zshrc`, open Nonet again
- To test under similar conditions, run `zsh -lic '<script>'` in Terminal
- **Test This Button** in the inspector shows the result right away
- For long tasks, raise the **Timeout** or choose **In Terminal**. To stop one that keeps running, choose **Stop “…”** from the Nonet menu

### macOS asks for Automation permission

When a script contains `NONET_BROWSER_URL` and a supported browser (Safari, Google Chrome, Arc, Microsoft Edge or Brave) is in front, Nonet asks that browser for the URL of the current page just before the script runs. The first time, macOS asks whether Nonet may control that browser. If you want to use the URL, allow it and run the button again. If you don't allow it, the script still runs, without `NONET_BROWSER_URL`.

The first time you use a File action, macOS asks whether Nonet may control Finder. Nonet uses it to read the files selected in Finder and to trash, rename or duplicate them. If you don't allow it, File buttons show “Automation (Finder) permission required.” and do nothing.

If you denied it and want it later, turn on the browser or Finder under Nonet in **System Settings › Privacy & Security › Automation**.

### Nonet is listed under Screen Recording

An earlier version had a setting that changed icon colors to match the brightness of the screen under the HUD, and it asked for the macOS Screen Recording permission for that. Nonet now draws the board with white text and icons on a dark surface and no longer uses this permission. You can turn Nonet off, or remove it from the list, in **System Settings › Privacy & Security › Screen & System Audio Recording** (Screen Recording on macOS 14).

### A Menu Item action fails

- Make sure the app is running
- Check whether the menu item's name changed, for example after an app update or a change of the macOS language. If it did, assign it again with **Pick from Menus**

### AI actions aren't available

Make sure you're on macOS 26 or later, your Mac supports Apple Intelligence, and Apple Intelligence is turned on with the model fully downloaded. The AI editor in the inspector also shows the reason. Select some text before you run the button.

### Nonet can't read the selected text

When Nonet passes the selected text to an AI action, a shortcut or a script and the app doesn't report its selection directly, Nonet copies the text with ⌘C and then restores the clipboard. If an AI action can't get the text, Nonet tells you why (shortcuts and scripts run without the selected text):

- "Select some text first.": select the text and run the button again. In VS Code, Cursor, Obsidian, JetBrains IDEs and Sublime Text, ⌘C with nothing selected copies the whole line, so a single copied line that ends with a line break doesn't count as selected text. The message then says "To use a single line, select it without the line break at the end."
- "Couldn't read the selected text without losing what's on the clipboard. …": the clipboard holds something Nonet can't put back, such as more than 64 MB, files that are created when pasted, or content the app that copied it is too slow to provide, so Nonet didn't send ⌘C. Copy the selected text with ⌘C yourself, then run the button again
- "Couldn't read the selected text because Nonet isn't allowed to read the clipboard. …": macOS is set not to let Nonet read the clipboard (see below). Allow it in **System Settings › Privacy & Security**

On macOS 15.4 and later, if your Mac is set to ask before apps read the clipboard, macOS may ask whether Nonet can paste from other apps when Nonet reads the clipboard. Answer within 20 seconds. If it's set to always deny, Nonet never reads or restores the clipboard. It doesn't use ⌘C to read the selected text, and Replace Selection shows the result in the result panel instead.

- Passwords copied from a password manager are never read and never put back
- If ⌘C copies nothing, Nonet waits 0.5 seconds for apps that copy late. It puts the clipboard back only if that app is still in front, and it never undoes a copy you make later yourself

### No haptic feedback

Make sure **Haptic feedback** isn't turned off. You can feel it only on a Force Touch trackpad.

### Nonet doesn't open at login

When you turn on **Open at login** (or **Open Nonet automatically when you log in** in the welcome guide), macOS may ask you to approve it. Allow Nonet in **System Settings › General › Login Items** (Login Items & Extensions on macOS 15 and later).

### “Couldn't load the settings file because it was damaged”

If Nonet says it couldn't load the settings file because it was damaged, it started with the default settings. The original file is kept, under the name shown in the notice, in the same folder (`~/Library/Application Support/Nonet/`). If **Restore an Earlier Version…** has a saved version, you can go back to it. If you exported your profiles, you can also bring them back with **Import…**. To clear the notice, choose **Dismiss Notice** from the Nonet menu.

### Resetting your settings

Quit Nonet, move `~/Library/Application Support/Nonet/` to the Trash, and open Nonet again. It starts as if it were opened for the first time. The days left in your trial and your registration stay as they were. To go back only a little, use **Restore an Earlier Version…** instead.

## Uninstalling

1. On the Nonet tab of Settings, click **Uninstall Nonet…**, then **Uninstall**. Nonet stops opening at login, and moves the app, its settings folder (`~/Library/Application Support/Nonet/`) and its caches to the Trash. Your license key and trial record stay on this Mac, so Nonet works right away if you reinstall it, and the trial doesn't start over. You can undo this until you empty the Trash
2. Click **Open System Settings and Quit**. System Settings opens and Nonet quits. In **Privacy & Security › Accessibility**, select Nonet and click − to remove it. Running `tccutil reset Accessibility com.iam74k4.Nonet` in Terminal does the same

If Nonet can't move itself to the Trash, it changes nothing and tells you. Quit Nonet, then move it from the Applications folder to the Trash in the Finder.

To remove your license key and trial record too, quit Nonet and also delete:

- `~/Library/Preferences/com.iam74k4.Nonet.plist` (preferences such as the trial record and your license key)
- The item you find when you search for `com.iam74k4.Nonet.license.trial` in Keychain Access (the trial record)
- In Keychain Access, the item whose name is 64 hexadecimal digits (0–9 and a–f). It holds a copy of the same trial record. Its name is made from this Mac and the app, and it doesn't say Nonet

If you'll use your license on another Mac, keep a copy of your license key first (**Copy License Key** on the Nonet tab of Settings).
