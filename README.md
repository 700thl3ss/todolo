# Todolo — Free Customizable iOS To-Do Widget App

A native SwiftUI + WidgetKit iOS 17+ to-do list & Home Screen widget app with zero paywalls, built to be compiled for free via GitHub Actions and sideloaded with **SideStore** or **AltStore**.

## Features
- **Interactive Home Screen Widgets (iOS 17+):** Check off tasks directly from Small, Medium, and Large Home Screen widgets without opening the app (+ Lock Screen rectangular widget).
- **Multiple Independent Lists:** Create unlimited lists; assign any widget on your Home Screen to a different list (`Long-press widget → Edit Widget → List`).
- **Full Visual Customization (Per List):**
  - 14 built-in themes (Midnight, Minimal, OLED Dark, Matcha, Sunset, Ocean, Paper, Rose, Forest, Lavender, Terminal, Espresso, Sky, Ink)
  - Solid colors, 2-color gradients (4 directions), or **custom photo backgrounds** with adjustable readability tint
  - Custom accent, text, completed-text, and divider colors
  - Font family (Sans, Rounded, Serif, Mono), weight, adjustable task & header font sizes, and Left / Center / Right alignment
  - 7 checkbox styles (Circle, Rounded, Square, Diamond, Heart, Star, Bullet) and Compact / Normal / Cozy spacing
  - Toggleable header, icon, task counter, progress bar, dividers, strikethrough, and hide/sort completed
- **Fast Editing & Sync:** Inline quick-add bar, task priorities, due dates, notes, drag-to-reorder, swipe actions, JSON backup/restore, and dynamic `ALTAppGroups` + `embedded.mobileprovision` App Group resolution so SideStore/AltStore widgets stay in sync.

## Build the `.ipa` for Free (No Mac Needed)
1. Push this folder to a GitHub repository.
2. Open the **Actions** tab on GitHub — **Build Todolo IPA** runs automatically on `macos-15`.
3. Once green, download the **`Todolo-iOS-IPA`** artifact and unzip it to get **`Todolo.ipa`**.

## Sideload onto iPhone (SideStore / AltStore)
1. Transfer **`Todolo.ipa`** to your iPhone (iCloud Drive, Files, AirDrop, etc.).
2. Open **SideStore** (recommended — auto-refreshes over Wi-Fi without a PC) or **AltStore**, tap **`+`**, and select **`Todolo.ipa`**.
3. **Important:** When prompted **"Keep App Extensions?"**, tap **Keep App Extensions** (required for the Home Screen widget!).
4. Open **Todolo** once, then long-press your Home Screen → **`+`** → search **Todolo** → place a Small, Medium, or Large widget.
5. Long-press any placed widget → **Edit Widget** → pick which list it displays.

> **Troubleshooting Widget Sync:** Open **Todolo → Settings (gear icon)** and verify **Shared Container** says **Connected**. If you ever see *Local Fallback*, make sure you selected **Keep App Extensions** when sideloading (free Apple IDs allow up to 10 App IDs; Todolo uses 2: main app + widget).
