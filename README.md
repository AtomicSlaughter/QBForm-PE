# QBForm-PE

A visual WYSIWYG GUI Form Designer, Built-In Code IDE, and Event-Driven UI Framework written **100% in pure QB64-PE**, inspired by **InForm-PE**.

## Key Features
- **100% Pure QB64-PE**: Both the visual editor ([`qbform_editor.bas`](qbform_editor.bas)) and the GUI runtime (`lib/qbform.*`) are written entirely in `OPTION _EXPLICIT` QB64-PE with zero external C++ header dependencies.
- **Base64-Embedded Controls & Assets**:
  - All 12 toolbox icons and UI control glyphs (checkmark, radio dot, dropdown chevron) are embedded directly as Base64-encoded RGBA PNG strings (`lib/qbform_b64.bi`) and decoded into memory via `_LOADIMAGE(..., 32, "memory")`.
  - Entire forms and all their window controls serialize into a compact **Base64 payload** (`GUI_SaveFormB64$` / `GUI_LoadFormB64`), embedded directly inside your generated `.frm` file.
- **100% Built-In Floating QB64-PE IDE** (no separate IDE window):
  - Toggle **Code** in the toolbar — or **double-click any control** on the Form to jump straight to its `CASE <controlName>` event handler.
  - Classic QB64-PE syntax highlighting, 4,000-line capacity, horizontal & vertical scrolling, and blinking caret.
  - **Mouse drag & `Shift+Arrow` text selection**, **`Ctrl+A`** Select All, **Windows Clipboard** (`Ctrl+C` / `Ctrl+X` / `Ctrl+V`), **16-step Undo** (`Ctrl+Z`), and **inline Find bar** (`Ctrl+F`).
  - **Auto-Casing & Auto-Formatting (`Format`)**: Automatically uppercases QB64-PE keywords and smart-indents block structures (`SUB`, `IF ... THEN`, `SELECT CASE`, `FOR`, `DO`, `WHILE`).
  - **Non-Destructive `+ Sync`**: Inserts missing control event handlers into `GUI_OnClick` / `GUI_OnChange` without erasing your existing code.
  - **Headless Syntax `Check` & One-Click `Run F5`**: Runs `qb64pe -z` / `qb64pe -x` silently in the background, highlights any error line in **red** inside the Built-In IDE status bar, or launches your compiled `.exe` immediately.
- **One-Click Unified Save**: A single **`Save`** button (or **`Ctrl+S`**) opens the native Save File Dialog and writes **`<name>.bas`**, **`<name>.frm`** (self-contained with the full runtime), and **`<name>.bi`** all at once.
- **Floating Z-Order Windows**: Both the **Form** and the **Built-In IDE** can be dragged anywhere on screen — even on top of panels — with click-to-focus Z-order.
- **Resizable, Maximizable & Fullscreen Mode**: Resize or maximize the editor freely, or click **`Fullscreen`** (or press **`F11`**) for native desktop-resolution fullscreen editing.
- **12 Built-In Controls & 3 Themes**: `Button`, `Label`, `TextBox`, `CheckBox`, `RadioButton`, `Frame`, `ListBox`, `DropDown`, `Slider`, `ProgressBar`, `PictureBox`, and `Toggle` — with `Dark Modern`, `Light Clean`, and `Classic Win95` themes plus **Live Preview Mode**.
- **Native WinAPI Integration (`user32`, `comdlg32`, `kernel32`)**: Native MessageBoxes, Open/Save file dialogs, hardware cursors, Always-On-Top & Resizable window styles, `FlashWindow`, `MessageBeep`, `GetAsyncKeyState`, and `GetSystemMetrics` — with automatic `$IF WIN THEN` cross-platform fallbacks.

---

## Project Structure
```text
qbform-pe/
├── qbform_editor.bas       # Visual WYSIWYG GUI Editor & Built-In QB64-PE IDE
├── lib/
│   ├── qbform.bi           # Core GUI types, constants & shared state
│   ├── qbform.bm           # Core GUI runtime, renderer, input loop & Base64 serializer
│   ├── qbform_b64.bi       # Base64-embedded PNG control icons & glyphs
│   ├── qbform_b64.bm       # Pure QB64-PE Base64 encoder/decoder & memory image loader
│   ├── qbform_winapi.bi    # user32 / comdlg32 / kernel32 WinAPI declarations
│   └── qbform_winapi.bm    # WinAPI wrapper commands with cross-platform fallbacks
├── examples/
│   └── demo_app.bas        # Working sample app with Base64-embedded form controls
└── docs/
    └── API_REFERENCE.md    # Condensed API reference
```

---

## Quick Start in QB64-PE
1. Place `qbform-pe` inside your **QB64-PE** folder (either right next to `qb64pe.exe` or as a `qbform-pe\` subfolder inside it — this enables headless **`Check`** and **`Run F5`** directly from the Built-In IDE).
2. Open `qbform_editor.bas` in **QB64-PE** (v3.4+ recommended) and press **F5** to launch the editor. It opens with a clean, blank **`Untitled Form`** ready for a new project.
3. **Design your form**:
   - Pick any control in the left **Toolbox** and click the **Form** canvas to place it.
   - Drag controls to move them, or drag any of the 8 resize handles (and the yellow bottom-right Form resize handle).
   - Drag the Form's titlebar to move the Form anywhere on screen.
   - Edit properties inline in the right **Properties Inspector** (press **Enter** to apply). For `ListBox` / `DropDown`, enter pipe-separated items in **`Items (|)`** (e.g. `Red|Green|Blue`).
   - Click **`Preview: OFF`** in the toolbar to test your controls live.
4. **Write code & run inside the Built-In IDE**:
   - **Double-click any control** on the Form (or click **`Code: OFF`** in the toolbar) to open the Built-In IDE and jump straight to its event handler.
   - Use **`+ Sync`**, **`Format`**, **`Check`**, and **`Run F5`** directly from the IDE tab bar.
5. **Save your project**:
   - Click **`Save`** (or press **`Ctrl+S`**) to choose a filename and save all three files at once:
     - **`<name>.bas`** — Your application source code and event handlers.
     - **`<name>.frm`** — Auto-generated `SUB Form_Init` (Base64-embedded form & controls) + complete self-contained GUI runtime.
     - **`<name>.bi`** — Auto-generated declarations, WinAPI bindings, Base64 icons, and `DIM SHARED` control handles.
   - Saved projects compile standalone in **QB64-PE** from any folder!

---

## Toolbar Buttons & Keyboard Shortcuts

### Top Toolbar
`New` | `Open .frm` | `Save` | `Preview` | `Grid` | `Theme` | `Duplicate` | `Delete` | `Code` | `Fullscreen`

### Keyboard Shortcuts
| Shortcut | Action |
|---|---|
| **F5** | Save, compile headlessly (`qb64pe -x`), and run your app |
| **F11** | Toggle Fullscreen / Windowed mode |
| **Double-Click Control** | Open Built-In IDE & jump straight to its event handler |
| **Ctrl + S** | Open Save dialog and save `.bas` + `.frm` + `.bi` together |
| **Ctrl + C / X / V** | Copy / Cut / Paste in Built-In IDE (Windows clipboard) |
| **Ctrl + Z** | Undo in Built-In IDE (up to 16 steps) |
| **Ctrl + A** | Select All in Built-In IDE |
| **Ctrl + F** | Toggle inline Find bar (`Enter` = Find Next, `Esc` = close) |
| **Shift + Arrows / Drag** | Select text in Built-In IDE |
| **Tab / Shift + Tab** | Indent / Outdent 4 spaces in Built-In IDE |
| **Arrow Keys** (on Form) | Nudge selected control by 1 grid step (8px) |
| **Shift + Arrows** (on Form) | Fine nudge selected control by 1px |
| **Ctrl + D** | Duplicate selected control |
| **Delete** | Delete selected control (or selected text in Built-In IDE) |
| **Esc** | Clear selection / cancel tool / unfocus Built-In IDE |

---

## Complete Command & Function Reference

### 1. Form & App Lifecycle

| Command | Syntax | Description |
|---|---|---|
| `GUI_Init` | `GUI_Init themeId%` | Initializes the GUI runtime, Base64 codec, embedded PNG glyphs, and color theme (`THEME_DARK = 0`, `THEME_LIGHT = 1`, `THEME_CLASSIC = 2`). |
| `GUI_CreateForm` | `GUI_CreateForm title$, w%, h%` | Creates the 32-bit QB64-PE window and applies WinAPI title, resize style, and Always-On-Top settings. |
| `GUI_Run` | `GUI_Run` | Starts the 60 FPS event & render loop, triggers `GUI_OnLoad`, dispatches input/events, and cleans up assets on exit. |
| `GUI_Stop` | `GUI_Stop` | Exits the `GUI_Run` loop cleanly to close the application. |
| `GUI_SetTheme` | `GUI_SetTheme themeId%` | Switches the live color theme (`THEME_DARK`, `THEME_LIGHT`, or `THEME_CLASSIC`). |
| `GUI_ClearAllControls` | `GUI_ClearAllControls` | Deletes all controls and frees any loaded PictureBox images. |
| `GUI_Update` | `GUI_Update offsetX%, offsetY%` | Reads mouse/keyboard and processes one frame of GUI input relative to `(offsetX%, offsetY%)`. |
| `GUI_UpdateInput` | `GUI_UpdateInput mx%, my%, mb%, wheel%` | Processes one frame of GUI input using pre-read mouse coordinates, button state, and scroll wheel delta. |
| `GUI_Render` | `GUI_Render offsetX%, offsetY%` | Draws the Form and all visible controls at `(offsetX%, offsetY%)`. |

---

### 2. Creating Controls at Runtime

Every creation function returns an `INTEGER` control ID (`1..256`), or `0` if full. *(When using the visual editor, controls are created automatically in `Form_Init` and bound to their named `DIM SHARED` variables.)*

| Function | Syntax | Description |
|---|---|---|
| `GUI_AddButton%` | `id% = GUI_AddButton%(name$, caption$, x%, y%, w%, h%)` | Clickable push button with hover & pressed states. |
| `GUI_AddLabel%` | `id% = GUI_AddLabel%(name$, caption$, x%, y%, w%, h%)` | Static text label (supports left/center/right alignment). |
| `GUI_AddTextBox%` | `id% = GUI_AddTextBox%(name$, text$, x%, y%, w%, h%)` | Single-line editable text input with blinking caret, arrow keys, Home/End, Backspace/Delete, and optional password masking. |
| `GUI_AddCheckBox%` | `id% = GUI_AddCheckBox%(name$, caption$, x%, y%, w%, h%)` | Toggleable checkbox with Base64-embedded checkmark glyph. |
| `GUI_AddRadioButton%` | `id% = GUI_AddRadioButton%(name$, caption$, x%, y%, w%, h%, groupId%)` | Mutually exclusive radio button grouped by `groupId%`. |
| `GUI_AddFrame%` | `id% = GUI_AddFrame%(name$, caption$, x%, y%, w%, h%)` | Titled container border drawn behind other controls. |
| `GUI_AddListBox%` | `id% = GUI_AddListBox%(name$, x%, y%, w%, h%)` | Scrollable item list supporting click selection and mouse wheel scrolling. |
| `GUI_AddDropDown%` | `id% = GUI_AddDropDown%(name$, x%, y%, w%, h%)` | Expandable dropdown selector with Base64-embedded arrow glyph. |
| `GUI_AddSlider%` | `id% = GUI_AddSlider%(name$, x%, y%, w%, h%, min#, max#, val#)` | Horizontal draggable trackbar from `min#` to `max#`. |
| `GUI_AddProgressBar%` | `id% = GUI_AddProgressBar%(name$, x%, y%, w%, h%, min#, max#, val#)` | Progress bar with automatic centered percentage readout. |
| `GUI_AddPictureBox%` | `id% = GUI_AddPictureBox%(name$, x%, y%, w%, h%)` | Image display box for Base64-embedded PNG/BMP/JPG images. |
| `GUI_AddToggle%` | `id% = GUI_AddToggle%(name$, caption$, x%, y%, w%, h%)` | Modern on/off toggle switch. |

---

### 3. Reading & Modifying Control Properties

| Command / Function | Syntax | Description |
|---|---|---|
| `GUI_FindControl%` | `id% = GUI_FindControl%(name$)` | Looks up a control's ID by its name (case-insensitive). |
| `GUI_DeleteControl` | `GUI_DeleteControl id%` | Removes a control and frees its resources. |
| `GUI_SetText` | `GUI_SetText id%, text$` | Sets the caption or text of a Button, Label, TextBox, CheckBox, RadioButton, Frame, or Toggle. |
| `GUI_GetText$` | `s$ = GUI_GetText$(id%)` | Reads the current text/caption of a control (e.g., user input from a `TextBox`). |
| `GUI_SetValue` | `GUI_SetValue id%, val#` | Sets the numeric value of a `Slider` or `ProgressBar` (clamped to `[MinVal, MaxVal]`). |
| `GUI_GetValue#` | `v# = GUI_GetValue#(id%)` | Reads the current numeric value of a `Slider` or `ProgressBar`. |
| `GUI_SetRange` | `GUI_SetRange id%, min#, max#` | Changes the minimum and maximum range of a `Slider` or `ProgressBar`. |
| `GUI_SetChecked` | `GUI_SetChecked id%, state%` | Checks (`-1`) or unchecks (`0`) a `CheckBox`, `Toggle`, or `RadioButton` (automatically unchecks other radios in the same `GroupId`). |
| `GUI_GetChecked%` | `c% = GUI_GetChecked%(id%)` | Returns `-1` (TRUE) if checked/on, or `0` (FALSE) if unchecked/off. |
| `GUI_SetPos` | `GUI_SetPos id%, x%, y%` | Moves a control to `(x%, y%)` at runtime. |
| `GUI_SetSize` | `GUI_SetSize id%, w%, h%` | Resizes a control to `(w%, h%)` at runtime. |
| `GUI_SetColors` | `GUI_SetColors id%, fg~&, bg~&` | Overrides a control's foreground and background colors using `_RGB32(r, g, b)`. |
| `GUI_SetVisible` | `GUI_SetVisible id%, flag%` | Shows (`-1`) or hides (`0`) a control. |
| `GUI_SetEnabled` | `GUI_SetEnabled id%, flag%` | Enables (`-1`) or disables (`0`) user interaction on a control. |
| `GUI_SetAlign` | `GUI_SetAlign id%, alignMode%` | Sets text alignment (`ALIGN_LEFT = 0`, `ALIGN_CENTER = 1`, `ALIGN_RIGHT = 2`). |
| `GUI_SetPasswordMode` | `GUI_SetPasswordMode id%, flag%` | Masks `TextBox` input with `*` when `flag% = -1`. |
| `GUI_SetFocus` | `GUI_SetFocus id%` | Moves keyboard focus to a control (e.g., focuses a `TextBox` for typing). |
| `GUI_SetPictureB64` | `GUI_SetPictureB64 id%, b64$` | Decodes a Base64 PNG/BMP/JPG string and displays it inside a `PictureBox`. |

**Usage Example:**
```basic
' Read text from a TextBox and show it on a Label
DIM userName AS STRING
userName = GUI_GetText$(txtName)
GUI_SetText lblGreeting, "Hello, " + userName + "!"

' Sync a ProgressBar to a Slider's value
GUI_SetValue prgProgress, GUI_GetValue#(sldVolume)

' Check a CheckBox or Toggle
IF GUI_GetChecked%(chkSound) THEN GUI_Beep
```

---

### 4. ListBox & DropDown Commands

| Command / Function | Syntax | Description |
|---|---|---|
| `GUI_AddItem` | `GUI_AddItem id%, itemText$` | Appends a new item to a `ListBox` or `DropDown` (auto-selects index `1` on the first item). |
| `GUI_ClearItems` | `GUI_ClearItems id%` | Clears all items and resets the selection and scroll position. |
| `GUI_GetItemCount%` | `n% = GUI_GetItemCount%(id%)` | Returns the total number of items in the list. |
| `GUI_GetItem$` | `s$ = GUI_GetItem$(id%, idx%)` | Returns the text of item `idx%` (1-based). |
| `GUI_GetSelectedIndex%` | `idx% = GUI_GetSelectedIndex%(id%)` | Returns the 1-based index of the currently selected item (`0` if none). |
| `GUI_SetSelectedIndex` | `GUI_SetSelectedIndex id%, idx%` | Programmatically selects item `idx%` (1-based). |
| `GUI_GetSelectedText$` | `s$ = GUI_GetSelectedText$(id%)` | Returns the text of the currently selected item. |

**Usage Example:**
```basic
' Populate a DropDown on startup
GUI_ClearItems cmbFruit
GUI_AddItem cmbFruit, "Apple"
GUI_AddItem cmbFruit, "Banana"
GUI_AddItem cmbFruit, "Cherry"
GUI_SetSelectedIndex cmbFruit, 1

' Read the selected item inside GUI_OnChange
DIM picked AS STRING, idx AS INTEGER
picked = GUI_GetSelectedText$(cmbFruit)
idx = GUI_GetSelectedIndex%(cmbFruit)
```

---

### 5. Base64 Embedding & Form Serialization

| Command / Function | Syntax | Description |
|---|---|---|
| `GUI_Base64Encode$` | `b64$ = GUI_Base64Encode$(raw$)` | Pure QB64-PE RFC 4648 Base64 encoder. |
| `GUI_Base64Decode$` | `raw$ = GUI_Base64Decode$(b64$)` | Pure QB64-PE RFC 4648 Base64 decoder (ignores whitespace/newlines). |
| `GUI_LoadImageB64&` | `img& = GUI_LoadImageB64&(b64$)` | Decodes a Base64 PNG/BMP/JPG string directly into a 32-bit QB64-PE image handle. |
| `GUI_SaveFormB64$` | `b64$ = GUI_SaveFormB64$` | Serializes the entire Form and all its controls into a single Base64 string. |
| `GUI_LoadFormB64` | `GUI_LoadFormB64 b64$, createWin%` | Reconstructs the Form and all controls from a Base64 string (creates the window if `createWin% = -1`). |

---

### 6. WinAPI Commands & Wrappers (`user32`, `comdlg32`, `kernel32`)

All WinAPI helpers have automatic `$IF WIN THEN` fallbacks on Linux/macOS.

| Command / Function | WinAPI Call | Description |
|---|---|---|
| `GUI_MsgBox&` / `Win_MessageBox&` | `user32!MessageBoxA` | Shows a native Windows message box. Flags: `WIN_MB_OK`, `WIN_MB_OKCANCEL`, `WIN_MB_YESNO`, `WIN_MB_YESNOCANCEL`, `WIN_MB_ICONINFO`, `WIN_MB_ICONWARNING`, `WIN_MB_ICONERROR`, `WIN_MB_ICONQUESTION`. Returns `WIN_IDOK`, `WIN_IDCANCEL`, `WIN_IDYES`, `WIN_IDNO`. |
| `GUI_OpenFile$` / `Win_OpenFileDialog$` | `comdlg32!GetOpenFileNameA` | Opens a native Windows Open File dialog (`filterSpec$` uses `|` separators, e.g. `"Text (*.txt)|*.txt|All (*.*)|*.*"`). Returns selected path or `""` if cancelled. |
| `GUI_SaveFile$` / `Win_SaveFileDialog$` | `comdlg32!GetSaveFileNameA` | Opens a native Windows Save File dialog with overwrite prompt. |
| `GUI_SetTopMost` / `Win_SetWindowTopMost` | `user32!SetWindowPos` | Pins (`-1`) or unpins (`0`) the window above all other windows. |
| `Win_SetWindowResizable` | `user32!GetWindowLongA`, `SetWindowLongA` | Enables (`-1`) or disables (`0`) window resize borders and maximize button. |
| `Win_SetCursor` | `user32!LoadCursorA`, `SetCursor` | Sets the native hardware cursor (`WIN_IDC_ARROW`, `WIN_IDC_IBEAM`, `WIN_IDC_HAND`, `WIN_IDC_CROSS`, `WIN_IDC_SIZENWSE`, `WIN_IDC_SIZENESW`, `WIN_IDC_SIZEWE`, `WIN_IDC_SIZENS`, `WIN_IDC_SIZEALL`). |
| `GUI_Flash` / `Win_FlashWindow` | `user32!FlashWindow` | Flashes the application window/taskbar button to get the user's attention. |
| `GUI_Beep` / `Win_MessageBeep` | `user32!MessageBeep` | Plays a standard Windows system alert sound. |
| `Win_GetSystemMetric&` | `user32!GetSystemMetrics` | Queries Windows system metrics (`WIN_SM_CXSCREEN`, `WIN_SM_CYSCREEN`, `WIN_SM_CYCAPTION`, etc.). |
| `Win_IsKeyDown%` | `user32!GetAsyncKeyState` | Returns `-1` if a virtual key (`WIN_VK_CONTROL`, `WIN_VK_SHIFT`, `WIN_VK_MENU`) is currently held down. |
| `Win_SetWindowTitle` | `user32!SetWindowTextA` | Sets the native window titlebar caption. |
| `Win_BringToFront` | `user32!SetForegroundWindow` | Brings the application window to the foreground. |

**Usage Example:**
```basic
' Native Windows Open File dialog
DIM filePath AS STRING
filePath = GUI_OpenFile$("Choose a File", "Text Files (*.txt)|*.txt|All Files (*.*)|*.*", "txt")
IF LEN(filePath) > 0 THEN GUI_SetText txtPath, filePath

' Native Windows Yes/No confirmation box
IF GUI_MsgBox&("Confirm Exit", "Close the application?", WIN_MB_YESNO OR WIN_MB_ICONQUESTION) = WIN_IDYES THEN
    GUI_Stop
END IF
```

---

### 7. Event Callbacks (In Your `.bas` File)

Every QBForm-PE application implements these five event `SUB`s (automatically scaffolded and kept in sync by the Built-In IDE):

```basic
SUB GUI_OnLoad
    ' Runs once right before the main window loop starts
END SUB

SUB GUI_OnClick (ctrlId AS INTEGER)
    ' Runs when a Button, CheckBox, RadioButton, Toggle, or ListBox item is clicked
    SELECT CASE ctrlId
        CASE btnGreet
            DIM ok AS LONG
            ok = GUI_MsgBox&("Hello", "Welcome, " + GUI_GetText$(txtName) + "!", WIN_MB_OK OR WIN_MB_ICONINFO)
    END SELECT
END SUB

SUB GUI_OnChange (ctrlId AS INTEGER)
    ' Runs when a TextBox, Slider, DropDown, CheckBox, Toggle, or ListBox value changes
    SELECT CASE ctrlId
        CASE sldVolume
            GUI_SetValue prgVolume, GUI_GetValue#(sldVolume)
    END SELECT
END SUB

SUB GUI_OnKeyPress (ctrlId AS INTEGER, keyCode AS LONG)
    ' Runs when a key is pressed while ctrlId has focus (13 = Enter, 27 = Esc)
    IF ctrlId = txtName AND keyCode = 13 THEN GUI_OnClick btnGreet
END SUB

SUB GUI_OnClose (cancel AS INTEGER)
    ' Runs when the user clicks the window X button; set cancel = -1 to prevent closing
    cancel = 0
END SUB
```
