# QBForm-PE API Reference

All commands, functions, event callbacks, Base64 utilities, and WinAPI (`user32` / `comdlg32` / `kernel32`) wrappers provided by **QBForm-PE**.

---

## 1. Form & App Lifecycle Commands

| Command / Function | Signature | Description |
|---|---|---|
| `GUI_Init` | `GUI_Init themeId%` | Initializes the GUI runtime, Base64 codec, embedded control PNG assets, and theme (`THEME_DARK`, `THEME_LIGHT`, `THEME_CLASSIC`). |
| `GUI_CreateForm` | `GUI_CreateForm title$, w%, h%` | Creates the 32-bit QB64-PE window and applies WinAPI window title, resize style, and always-on-top flags. |
| `GUI_Run` | `GUI_Run` | Starts the 60 FPS event & rendering loop, fires `GUI_OnLoad`, dispatches mouse/keyboard/window events, and frees assets on exit. |
| `GUI_Stop` | `GUI_Stop` | Stops the main GUI loop cleanly. |
| `GUI_SetTheme` | `GUI_SetTheme themeId%` | Switches active palette (`THEME_DARK = 0`, `THEME_LIGHT = 1`, `THEME_CLASSIC = 2`). |
| `GUI_ClearAllControls` | `GUI_ClearAllControls` | Removes all controls and frees any loaded PictureBox image handles. |
| `GUI_Update` | `GUI_Update offsetX%, offsetY%` | Processes one frame of mouse/keyboard input relative to `(offsetX%, offsetY%)`. |
| `GUI_Render` | `GUI_Render offsetX%, offsetY%` | Renders the Form and all visible controls at `(offsetX%, offsetY%)`. |

---

## 2. Control Creation Functions

Every creation function returns an `INTEGER` control ID (`1..256`), or `0` if the control table is full.

| Function | Signature |
|---|---|
| `GUI_AddButton%` | `GUI_AddButton%(name$, caption$, x%, y%, w%, h%)` |
| `GUI_AddLabel%` | `GUI_AddLabel%(name$, caption$, x%, y%, w%, h%)` |
| `GUI_AddTextBox%` | `GUI_AddTextBox%(name$, initialText$, x%, y%, w%, h%)` |
| `GUI_AddCheckBox%` | `GUI_AddCheckBox%(name$, caption$, x%, y%, w%, h%)` |
| `GUI_AddRadioButton%` | `GUI_AddRadioButton%(name$, caption$, x%, y%, w%, h%, groupId%)` |
| `GUI_AddFrame%` | `GUI_AddFrame%(name$, caption$, x%, y%, w%, h%)` |
| `GUI_AddListBox%` | `GUI_AddListBox%(name$, x%, y%, w%, h%)` |
| `GUI_AddDropDown%` | `GUI_AddDropDown%(name$, x%, y%, w%, h%)` |
| `GUI_AddSlider%` | `GUI_AddSlider%(name$, x%, y%, w%, h%, minVal#, maxVal#, initialVal#)` |
| `GUI_AddProgressBar%` | `GUI_AddProgressBar%(name$, x%, y%, w%, h%, minVal#, maxVal#, initialVal#)` |
| `GUI_AddPictureBox%` | `GUI_AddPictureBox%(name$, x%, y%, w%, h%)` |
| `GUI_AddToggle%` | `GUI_AddToggle%(name$, caption$, x%, y%, w%, h%)` |

---

## 3. Control Property Commands & Functions

| Command / Function | Signature | Description |
|---|---|---|
| `GUI_FindControl%` | `GUI_FindControl%(name$)` | Looks up a control ID by its name (case-insensitive). |
| `GUI_DeleteControl` | `GUI_DeleteControl id%` | Deletes a control and frees its resources. |
| `GUI_SetText` / `GUI_GetText$` | `GUI_SetText id%, txt$` / `GUI_GetText$(id%)` | Gets or sets caption/text. |
| `GUI_SetValue` / `GUI_GetValue#` | `GUI_SetValue id%, v#` / `GUI_GetValue#(id%)` | Gets or sets numeric value (Slider, ProgressBar). |
| `GUI_SetRange` | `GUI_SetRange id%, minVal#, maxVal#` | Sets minimum and maximum range for Slider/ProgressBar. |
| `GUI_SetChecked` / `GUI_GetChecked%` | `GUI_SetChecked id%, state%` / `GUI_GetChecked%(id%)` | Gets or sets checked state (CheckBox, Toggle, mutually-exclusive RadioButton). |
| `GUI_SetPos` / `GUI_SetSize` | `GUI_SetPos id%, x%, y%` / `GUI_SetSize id%, w%, h%` | Moves or resizes a control at runtime. |
| `GUI_SetColors` | `GUI_SetColors id%, foreCol~&, backCol~&` | Applies custom 32-bit RGB colors to a control. |
| `GUI_SetVisible` / `GUI_SetEnabled` | `GUI_SetVisible id%, flag%` / `GUI_SetEnabled id%, flag%` | Shows/hides or enables/disables a control. |
| `GUI_SetAlign` | `GUI_SetAlign id%, alignMode%` | Sets text alignment (`ALIGN_LEFT`, `ALIGN_CENTER`, `ALIGN_RIGHT`). |
| `GUI_SetPasswordMode` | `GUI_SetPasswordMode id%, flag%` | Masks TextBox characters with `*`. |
| `GUI_SetFocus` | `GUI_SetFocus id%` | Moves keyboard focus to a control. |
| `GUI_SetPictureB64` | `GUI_SetPictureB64 id%, b64Image$` | Decodes a Base64 PNG/BMP/JPG into a PictureBox via `_LOADIMAGE(..., 32, "memory")`. |
| `GUI_AddItem` / `GUI_ClearItems` | `GUI_AddItem id%, text$` / `GUI_ClearItems id%` | Adds or clears ListBox / DropDown items. |
| `GUI_GetItemCount%` / `GUI_GetItem$` | `GUI_GetItemCount%(id%)` / `GUI_GetItem$(id%, idx%)` | Queries item count or item text by 1-based index. |
| `GUI_GetSelectedIndex%` / `GUI_SetSelectedIndex` | `GUI_GetSelectedIndex%(id%)` / `GUI_SetSelectedIndex id%, idx%` | Gets or sets the selected item index. |
| `GUI_GetSelectedText$` | `GUI_GetSelectedText$(id%)` | Returns the currently selected item's text. |

---

## 4. Base64 Embedding & Serialization

| Command / Function | Signature | Description |
|---|---|---|
| `GUI_Base64Encode$` | `GUI_Base64Encode$(rawData$)` | Pure QB64-PE RFC 4648 Base64 encoder. |
| `GUI_Base64Decode$` | `GUI_Base64Decode$(b64Text$)` | Pure QB64-PE RFC 4648 Base64 decoder (ignores whitespace/newlines). |
| `GUI_LoadImageB64&` | `GUI_LoadImageB64&(b64Image$)` | Decodes a Base64 image string and loads it into a 32-bit QB64-PE image handle. |
| `GUI_SaveFormB64$` | `GUI_SaveFormB64$` | Serializes the Form and every control (properties, items, embedded images) into a Base64 string. |
| `GUI_LoadFormB64` | `GUI_LoadFormB64 b64Form$, createWindow%` | Reconstructs the entire Form and all controls from an embedded Base64 string. |

---

## 5. WinAPI Wrappers (`user32`, `comdlg32`, `kernel32`)

All WinAPI functions are wrapped in `$IF WIN THEN ... $ELSE ... $END IF` with cross-platform fallbacks.

| Command / Function | Underlying DLL & API | Description |
|---|---|---|
| `GUI_MsgBox&` / `Win_MessageBox&` | `user32!MessageBoxA` | Native Windows MessageBox dialog (`WIN_MB_OK`, `WIN_MB_YESNO`, `WIN_MB_ICONINFO`, etc.). |
| `GUI_OpenFile$` / `Win_OpenFileDialog$` | `comdlg32!GetOpenFileNameA` | Native Windows Open File dialog. |
| `GUI_SaveFile$` / `Win_SaveFileDialog$` | `comdlg32!GetSaveFileNameA` | Native Windows Save File dialog. |
| `Win_SetCursor` | `user32!LoadCursorA`, `SetCursor` | Sets native hardware cursors (`WIN_IDC_ARROW`, `WIN_IDC_IBEAM`, `WIN_IDC_HAND`, `WIN_IDC_SIZENWSE`, etc.). |
| `GUI_SetTopMost` / `Win_SetWindowTopMost` | `user32!SetWindowPos` | Toggles Always-On-Top window state. |
| `Win_SetWindowResizable` | `user32!GetWindowLongA`, `SetWindowLongA` | Enables or disables window resize frame & maximize box. |
| `GUI_Flash` / `Win_FlashWindow` | `user32!FlashWindow` | Flashes the application window / taskbar button. |
| `GUI_Beep` / `Win_MessageBeep` | `user32!MessageBeep` | Plays a standard Windows notification sound. |
| `Win_GetSystemMetric&` | `user32!GetSystemMetrics` | Queries system display/frame metrics. |
| `Win_IsKeyDown%` | `user32!GetAsyncKeyState` | Checks modifier keys (`WIN_VK_CONTROL`, `WIN_VK_SHIFT`, `WIN_VK_MENU`). |
| `Win_SetWindowTitle` | `user32!SetWindowTextA` | Updates native window caption. |
| `Win_BringToFront` | `user32!SetForegroundWindow` | Brings the window to the foreground. |

---

## 6. Event Callbacks (User-Implemented in `.bas`)

```basic
SUB GUI_OnLoad
    ' Fired once when GUI_Run starts
END SUB

SUB GUI_OnClick (ctrlId AS INTEGER)
    ' Fired when a Button, CheckBox, RadioButton, Toggle, or ListBox item is clicked
END SUB

SUB GUI_OnChange (ctrlId AS INTEGER)
    ' Fired when a TextBox, Slider, DropDown, CheckBox, Toggle, or ListBox value changes
END SUB

SUB GUI_OnKeyPress (ctrlId AS INTEGER, keyCode AS LONG)
    ' Fired when a key is pressed while ctrlId has focus
END SUB

SUB GUI_OnClose (cancel AS INTEGER)
    ' Fired when the user clicks the window close button; set cancel = -1 to abort closing
END SUB
```
