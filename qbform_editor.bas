' =============================================================================
' QBForm-PE :: Visual WYSIWYG GUI Editor for QB64-PE
' Built 100% in pure QB64-PE with Base64-embedded controls & WinAPI integration
' =============================================================================
OPTION _EXPLICIT
$RESIZE:ON

'$INCLUDE:'lib/qbform.bi'

' --- Editor Layout Constants ---
CONST ED_TOOLBAR_H = 42
CONST ED_TOOLBOX_W = 196
CONST ED_PROPS_W = 284
CONST ED_STATUS_H = 26
CONST ED_TITLEBAR_H = 28

' Dynamic Editor Window Dimensions (updated on resize/maximize)
DIM SHARED EdWinW AS INTEGER
DIM SHARED EdWinH AS INTEGER

' --- Resize Handle IDs ---
CONST HANDLE_NONE = 0
CONST HANDLE_NW = 1
CONST HANDLE_N = 2
CONST HANDLE_NE = 3
CONST HANDLE_E = 4
CONST HANDLE_SE = 5
CONST HANDLE_S = 6
CONST HANDLE_SW = 7
CONST HANDLE_W = 8
CONST HANDLE_FORM_SE = 9
CONST HANDLE_FORM_MOVE = 10
CONST HANDLE_CODE_MOVE = 11
CONST HANDLE_CODE_SE = 12

' --- Editor State ---
DIM SHARED EdScreen AS LONG
DIM SHARED EdRunning AS INTEGER
DIM SHARED EdPreviewMode AS INTEGER
DIM SHARED EdSnapGrid AS INTEGER
DIM SHARED EdGridSize AS INTEGER
DIM SHARED EdActiveTool AS INTEGER      ' 0 = Pointer, 1..12 = Control Type
DIM SHARED EdSelectedId AS INTEGER      ' 0 = Form selected, 1..N = Control ID
DIM SHARED EdStatusMsg AS STRING
DIM SHARED EdCurrentFile AS STRING

' Canvas Form Origin on Screen
DIM SHARED EdFormX AS INTEGER
DIM SHARED EdFormY AS INTEGER

' Floating Built-In QB64-PE IDE State
CONST ED_MAX_BAS_LINES = 4000
DIM SHARED EdShowCodeWin AS INTEGER
DIM SHARED EdTopWindow AS INTEGER       ' 0 = Form on top, 1 = Code Window on top
DIM SHARED EdCodeX AS INTEGER
DIM SHARED EdCodeY AS INTEGER
DIM SHARED EdCodeW AS INTEGER
DIM SHARED EdCodeH AS INTEGER
DIM SHARED EdCodeTab AS INTEGER         ' 0 = .bas (editable), 1 = .frm (auto-generated)
DIM SHARED EdCodeScroll AS INTEGER
DIM SHARED EdCodeScrollX AS INTEGER
DIM SHARED EdCodeFocused AS INTEGER
DIM SHARED EdCodeCurLine AS INTEGER
DIM SHARED EdCodeCurCol AS INTEGER
DIM SHARED EdCodeBlinkTimer AS DOUBLE
DIM SHARED EdBasLines(1 TO ED_MAX_BAS_LINES) AS STRING
DIM SHARED EdBasLineCount AS INTEGER
DIM SHARED EdBasDirty AS INTEGER
DIM SHARED EdFrmLines(1 TO 512) AS STRING
DIM SHARED EdFrmLineCount AS INTEGER

' Built-In IDE Selection, Undo, Find, and Compiler Status Bar State
DIM SHARED EdCodeSelActive AS INTEGER
DIM SHARED EdCodeSelStartLine AS INTEGER
DIM SHARED EdCodeSelStartCol AS INTEGER
DIM SHARED EdCodeSelEndLine AS INTEGER
DIM SHARED EdCodeSelEndCol AS INTEGER
DIM SHARED EdCodeSelecting AS INTEGER
DIM SHARED EdCodeFindOpen AS INTEGER
DIM SHARED EdCodeFindQuery AS STRING
DIM SHARED EdCodeErrLine AS INTEGER
DIM SHARED EdCodeErrMsg AS STRING
DIM SHARED EdQB64ExePath AS STRING
DIM SHARED EdUndoBuf(1 TO 16) AS STRING
DIM SHARED EdUndoLine(1 TO 16) AS INTEGER
DIM SHARED EdUndoCol(1 TO 16) AS INTEGER
DIM SHARED EdUndoCount AS INTEGER
DIM SHARED EdLastClickId AS INTEGER
DIM SHARED EdLastClickTime AS DOUBLE

' Drag / Resize State
DIM SHARED EdDragging AS INTEGER
DIM SHARED EdDragHandle AS INTEGER
DIM SHARED EdDragStartMX AS INTEGER
DIM SHARED EdDragStartMY AS INTEGER
DIM SHARED EdDragOrigX AS INTEGER
DIM SHARED EdDragOrigY AS INTEGER
DIM SHARED EdDragOrigW AS INTEGER
DIM SHARED EdDragOrigH AS INTEGER

' Property Inspector Inline Editor State
DIM SHARED EdEditPropIdx AS INTEGER     ' 0 = none, 1..15 = active property row
DIM SHARED EdEditBuf AS STRING

' Toolbar Button Definitions
TYPE EdToolbarBtn
    X AS INTEGER
    W AS INTEGER
    Label AS STRING * 18
END TYPE

' Editor / Program UI Theme Palette (independent of the Form's theme!)
TYPE EdUiPalette
    WorkspaceBg AS _UNSIGNED LONG
    WorkspaceDot AS _UNSIGNED LONG
    BarBg AS _UNSIGNED LONG
    PanelBg AS _UNSIGNED LONG
    Border AS _UNSIGNED LONG
    BtnBg AS _UNSIGNED LONG
    BtnHover AS _UNSIGNED LONG
    BtnBorder AS _UNSIGNED LONG
    BtnText AS _UNSIGNED LONG
    RowBg AS _UNSIGNED LONG
    RowHover AS _UNSIGNED LONG
    RowActive AS _UNSIGNED LONG
    RowActiveText AS _UNSIGNED LONG
    InputBg AS _UNSIGNED LONG
    InputEditBg AS _UNSIGNED LONG
    TextPrimary AS _UNSIGNED LONG
    TextMuted AS _UNSIGNED LONG
    StatusBg AS _UNSIGNED LONG
    ShadowCol AS _UNSIGNED LONG
END TYPE

DIM SHARED EdToolBtns(1 TO 10) AS EdToolbarBtn
DIM SHARED EdCtrlNames(1 TO 12) AS STRING
DIM SHARED EdCtrlCounters(1 TO 12) AS INTEGER
DIM SHARED EdFullScreen AS INTEGER
DIM SHARED EdSavedWinW AS INTEGER
DIM SHARED EdSavedWinH AS INTEGER
DIM SHARED EdThemeId AS INTEGER
DIM SHARED EdPal AS EdUiPalette

' Mouse State for Editor
DIM SHARED EdMX AS INTEGER
DIM SHARED EdMY AS INTEGER
DIM SHARED EdMB AS INTEGER
DIM SHARED EdPrevMB AS INTEGER

' =============================================================================
' MAIN ENTRY POINT
' =============================================================================
Ed_Init
Ed_MainLoop
GUI_FreeBase64Assets
SYSTEM

' =============================================================================
' INITIALIZATION
' =============================================================================
SUB Ed_Init
    EdWinW = 1280
    EdWinH = 760
    EdSavedWinW = EdWinW
    EdSavedWinH = EdWinH
    EdFullScreen = 0
    EdScreen = _NEWIMAGE(EdWinW, EdWinH, 32)
    SCREEN EdScreen
    Win_SetWindowTitle "QBForm-PE :: Visual GUI Editor & Built-In QB64-PE IDE"
    Win_SetWindowResizable -1

    GUI_Init THEME_DARK
    GUI_Form.Title = "Untitled Form"
    GUI_Form.Width = 640
    GUI_Form.Height = 420
    GUI_EventsEnabled = -1

    EdRunning = -1
    EdPreviewMode = 0
    EdSnapGrid = -1
    EdGridSize = 8
    EdActiveTool = 0
    EdSelectedId = 0
    EdEditPropIdx = 0
    EdEditBuf = ""
    EdCurrentFile = ""
    EdStatusMsg = "Ready - New blank project. Pick a control from the Toolbox and click the Form canvas"

    EdCtrlNames(1) = "Button"
    EdCtrlNames(2) = "Label"
    EdCtrlNames(3) = "TextBox"
    EdCtrlNames(4) = "CheckBox"
    EdCtrlNames(5) = "RadioButton"
    EdCtrlNames(6) = "Frame"
    EdCtrlNames(7) = "ListBox"
    EdCtrlNames(8) = "DropDown"
    EdCtrlNames(9) = "Slider"
    EdCtrlNames(10) = "ProgressBar"
    EdCtrlNames(11) = "PictureBox"
    EdCtrlNames(12) = "Toggle"

    ' Setup Toolbar Buttons (Single unified Save + Fullscreen button)
    EdToolBtns(1).X = 12:  EdToolBtns(1).W = 64:  EdToolBtns(1).Label = "New"
    EdToolBtns(2).X = 82:  EdToolBtns(2).W = 82:  EdToolBtns(2).Label = "Open .frm"
    EdToolBtns(3).X = 170: EdToolBtns(3).W = 78:  EdToolBtns(3).Label = "Save"
    EdToolBtns(4).X = 262: EdToolBtns(4).W = 108: EdToolBtns(4).Label = "Preview: OFF"
    EdToolBtns(5).X = 376: EdToolBtns(5).W = 82:  EdToolBtns(5).Label = "Grid: ON"
    EdToolBtns(6).X = 464: EdToolBtns(6).W = 104: EdToolBtns(6).Label = "Theme: Dark"
    EdToolBtns(7).X = 574: EdToolBtns(7).W = 86:  EdToolBtns(7).Label = "Duplicate"
    EdToolBtns(8).X = 666: EdToolBtns(8).W = 72:  EdToolBtns(8).Label = "Delete"
    EdToolBtns(9).X = 744: EdToolBtns(9).W = 86:  EdToolBtns(9).Label = "Code: OFF"
    EdToolBtns(10).X = 836: EdToolBtns(10).W = 94: EdToolBtns(10).Label = "Fullscreen"

    ' Apply default Dark theme to the Editor UI
    Ed_ApplyEditorTheme THEME_DARK

    ' Initialize floating Built-In QB64-PE IDE window
    EdShowCodeWin = 0
    EdTopWindow = 0
    EdCodeW = 660
    EdCodeH = 480
    EdCodeX = ED_TOOLBOX_W + 40
    EdCodeY = ED_TOOLBAR_H + ED_TITLEBAR_H + 36
    EdCodeTab = 0
    EdCodeScroll = 0
    EdCodeScrollX = 0
    EdCodeFocused = 0
    EdCodeCurLine = 1
    EdCodeCurCol = 0
    EdCodeBlinkTimer = TIMER
    EdBasLineCount = 0
    EdBasDirty = 0
    EdFrmLineCount = 0
    EdCodeSelActive = 0
    EdCodeSelecting = 0
    EdCodeFindOpen = 0
    EdCodeFindQuery = ""
    EdCodeErrLine = 0
    EdCodeErrMsg = "OK"
    EdUndoCount = 0
    EdLastClickId = 0
    EdLastClickTime = 0

    ' Locate headless qb64pe compiler for Check (-z) and Run F5 (-x)
    EdQB64ExePath = Ed_FindQB64Exe$

    ' Start with a clean blank project (just like clicking New)
    Ed_InitBlankProject
END SUB

SUB Ed_InitBlankProject
    GUI_ClearAllControls
    DIM i AS INTEGER
    FOR i = 1 TO 12: EdCtrlCounters(i) = 0: NEXT i

    GUI_Form.Title = "Untitled Form"
    GUI_Form.Width = 640
    GUI_Form.Height = 420
    EdSelectedId = 0
    EdEditPropIdx = 0
    EdCurrentFile = ""
    EdCodeSelActive = 0
    EdCodeSelecting = 0
    EdCodeScroll = 0
    EdCodeScrollX = 0
    EdCodeErrLine = 0
    EdCodeErrMsg = "OK"
    EdUndoCount = 0
    Ed_GenerateDefaultBasCode
    Ed_CenterFormInCanvas
END SUB

SUB Ed_CenterFormInCanvas
    DIM canvasW AS INTEGER, canvasH AS INTEGER
    canvasW = EdWinW - ED_TOOLBOX_W - ED_PROPS_W
    canvasH = EdWinH - ED_TOOLBAR_H - ED_STATUS_H
    EdFormX = ED_TOOLBOX_W + (canvasW - GUI_Form.Width) \ 2
    EdFormY = ED_TOOLBAR_H + ED_TITLEBAR_H + (canvasH - GUI_Form.Height - ED_TITLEBAR_H) \ 2
    IF EdFormX < ED_TOOLBOX_W + 16 THEN EdFormX = ED_TOOLBOX_W + 16
    IF EdFormY < ED_TOOLBAR_H + ED_TITLEBAR_H + 12 THEN EdFormY = ED_TOOLBAR_H + ED_TITLEBAR_H + 12
END SUB

' =============================================================================
' MAIN LOOP
' =============================================================================
SUB Ed_MainLoop
    DO WHILE EdRunning
        IF _EXIT THEN EdRunning = 0

        Ed_HandleResize
        Ed_HandleInput
        Ed_Render
        _DISPLAY
        _LIMIT 60
    LOOP
END SUB

SUB Ed_HandleResize
    IF _RESIZE THEN
        DIM nw AS INTEGER, nh AS INTEGER, newScr AS LONG, oldScr AS LONG
        nw = _RESIZEWIDTH
        nh = _RESIZEHEIGHT
        IF nw < 900 THEN nw = 900
        IF nh < 560 THEN nh = 560
        IF nw <> EdWinW OR nh <> EdWinH THEN
            oldScr = EdScreen
            newScr = _NEWIMAGE(nw, nh, 32)
            SCREEN newScr
            IF oldScr < -1 THEN _FREEIMAGE oldScr
            EdScreen = newScr
            EdWinW = nw
            EdWinH = nh
            Ed_CenterFormInCanvas
        END IF
    END IF
END SUB

' =============================================================================
' INPUT & INTERACTION
' =============================================================================
SUB Ed_HandleInput
    IF EdPreviewMode THEN
        ' Read mouse once and check if user clicked Toolbar while in Preview mode
        DIM edWheel AS INTEGER
        edWheel = 0
        DO WHILE _MOUSEINPUT
            EdMX = _MOUSEX
            EdMY = _MOUSEY
            EdMB = _MOUSEBUTTON(1)
            edWheel = edWheel + _MOUSEWHEEL
        LOOP
        IF EdMB AND NOT EdPrevMB THEN
            IF EdMY < ED_TOOLBAR_H THEN
                Ed_ClickToolbar EdMX, EdMY
                EdPrevMB = EdMB
                EXIT SUB
            END IF
        END IF
        EdPrevMB = EdMB

        ' Pass mouse/keyboard to the live GUI runtime inside the canvas
        GUI_UpdateInput EdMX - EdFormX, EdMY - EdFormY, EdMB, edWheel
        EXIT SUB
    END IF

    ' --- DESIGN MODE INPUT ---
    DIM designWheel AS INTEGER
    designWheel = 0
    DO WHILE _MOUSEINPUT
        EdMX = _MOUSEX
        EdMY = _MOUSEY
        EdMB = _MOUSEBUTTON(1)
        designWheel = designWheel + _MOUSEWHEEL
    LOOP

    ' Mouse wheel scrolling inside the floating Code Editor (only if under cursor and not occluded by Form)
    IF EdShowCodeWin AND designWheel <> 0 THEN
        IF Ed_PointInCodeWin%(EdMX, EdMY) THEN
            IF EdTopWindow = 1 OR NOT Ed_PointInFormWin%(EdMX, EdMY) THEN
                EdCodeScroll = EdCodeScroll + designWheel * 3
                DIM maxVisLines AS INTEGER, maxScr AS INTEGER, totalLines AS INTEGER
                IF EdCodeTab = 0 THEN totalLines = EdBasLineCount ELSE totalLines = EdFrmLineCount
                maxVisLines = (EdCodeH - 36) \ 18
                IF maxVisLines < 1 THEN maxVisLines = 1
                maxScr = totalLines - maxVisLines
                IF maxScr < 0 THEN maxScr = 0
                IF EdCodeScroll > maxScr THEN EdCodeScroll = maxScr
                IF EdCodeScroll < 0 THEN EdCodeScroll = 0
            END IF
        END IF
    END IF

    DIM clicked AS INTEGER, released AS INTEGER
    clicked = (EdMB AND NOT EdPrevMB)
    released = (NOT EdMB AND EdPrevMB)

    ' Update hover cursor across entire app window
    IF NOT EdDragging THEN
        Ed_UpdateDesignCursor
    END IF

    ' Handle mouse-drag text selection inside built-in Code Editor
    IF EdCodeSelecting THEN
        IF EdMB THEN
            Ed_CodeSelectAtPoint EdMX, EdMY
        ELSE
            EdCodeSelecting = 0
        END IF
        EdPrevMB = EdMB
        EXIT SUB
    END IF

    ' Handle active drag or resize
    IF EdDragging THEN
        IF EdMB THEN
            Ed_ProcessDrag EdMX, EdMY
        ELSE
            EdDragging = 0
            EdDragHandle = HANDLE_NONE
        END IF
        EdPrevMB = EdMB
        EXIT SUB
    END IF

    IF clicked THEN
        ' Check if click lands on a floating window (Form or Code Editor) on top of ANY part of the app
        DIM inForm AS INTEGER, inCode AS INTEGER
        inForm = Ed_PointInFormWin%(EdMX, EdMY)
        inCode = Ed_PointInCodeWin%(EdMX, EdMY)

        IF inForm OR inCode THEN
            IF EdEditPropIdx > 0 THEN Ed_CommitPropertyEdit
            IF EdActiveTool > 0 AND inForm THEN
                EdTopWindow = 0
                EdCodeFocused = 0
                Ed_ClickCanvas EdMX, EdMY
            ELSEIF EdTopWindow = 1 THEN
                IF inCode THEN
                    Ed_ClickCanvas EdMX, EdMY
                ELSE
                    EdTopWindow = 0
                    EdCodeFocused = 0
                    Ed_ClickCanvas EdMX, EdMY
                END IF
            ELSE
                IF inForm THEN
                    EdCodeFocused = 0
                    Ed_ClickCanvas EdMX, EdMY
                ELSE
                    EdTopWindow = 1
                    Ed_ClickCanvas EdMX, EdMY
                END IF
            END IF
        ELSE
            EdCodeFocused = 0
            ' Commit any active property edit if clicking outside properties panel
            IF EdEditPropIdx > 0 AND EdMX < EdWinW - ED_PROPS_W THEN
                Ed_CommitPropertyEdit
            END IF

            IF EdMY < ED_TOOLBAR_H THEN
                Ed_ClickToolbar EdMX, EdMY
            ELSEIF EdMX < ED_TOOLBOX_W AND EdMY < EdWinH - ED_STATUS_H THEN
                Ed_ClickToolbox EdMX, EdMY
            ELSEIF EdMX >= EdWinW - ED_PROPS_W AND EdMY < EdWinH - ED_STATUS_H THEN
                Ed_ClickProperties EdMX, EdMY
            ELSEIF EdMY < EdWinH - ED_STATUS_H THEN
                Ed_ClickCanvas EdMX, EdMY
            END IF
        END IF
    END IF

    IF released THEN
        EdDragging = 0
        EdDragHandle = HANDLE_NONE
    END IF

    EdPrevMB = EdMB

    ' Handle Keyboard Input
    Ed_HandleKeyboard
END SUB

FUNCTION Ed_PointInFormWin% (mx AS INTEGER, my AS INTEGER)
    IF mx >= EdFormX - 5 AND mx <= EdFormX + GUI_Form.Width + 5 AND my >= EdFormY - ED_TITLEBAR_H - 2 AND my <= EdFormY + GUI_Form.Height + 5 THEN
        Ed_PointInFormWin% = -1
    ELSE
        Ed_PointInFormWin% = 0
    END IF
END FUNCTION

FUNCTION Ed_PointInCodeWin% (mx AS INTEGER, my AS INTEGER)
    IF NOT EdShowCodeWin THEN
        Ed_PointInCodeWin% = 0
        EXIT FUNCTION
    END IF
    IF mx >= EdCodeX - 2 AND mx <= EdCodeX + EdCodeW + 5 AND my >= EdCodeY - ED_TITLEBAR_H - 2 AND my <= EdCodeY + EdCodeH + 5 THEN
        Ed_PointInCodeWin% = -1
    ELSE
        Ed_PointInCodeWin% = 0
    END IF
END FUNCTION

SUB Ed_UpdateDesignCursor
    DIM cur AS LONG
    cur = WIN_IDC_ARROW

    DIM inForm AS INTEGER, inCode AS INTEGER
    inForm = Ed_PointInFormWin%(EdMX, EdMY)
    inCode = Ed_PointInCodeWin%(EdMX, EdMY)

    IF inForm OR inCode THEN
        IF EdActiveTool > 0 AND inForm THEN
            cur = WIN_IDC_CROSS
        ELSE
            DIM h AS INTEGER
            h = Ed_HitTestHandles%(EdMX, EdMY)
            SELECT CASE h
                CASE HANDLE_NW, HANDLE_SE, HANDLE_FORM_SE, HANDLE_CODE_SE: cur = WIN_IDC_SIZENWSE
                CASE HANDLE_NE, HANDLE_SW: cur = WIN_IDC_SIZENESW
                CASE HANDLE_N, HANDLE_S: cur = WIN_IDC_SIZENS
                CASE HANDLE_E, HANDLE_W: cur = WIN_IDC_SIZEWE
                CASE HANDLE_FORM_MOVE, HANDLE_CODE_MOVE: cur = WIN_IDC_SIZEALL
                CASE ELSE
                    IF inCode AND (EdTopWindow = 1 OR NOT inForm) THEN
                        cur = WIN_IDC_IBEAM
                    ELSEIF inForm AND Ed_HitTestControl%(EdMX - EdFormX, EdMY - EdFormY) > 0 THEN
                        cur = WIN_IDC_SIZEALL
                    END IF
            END SELECT
        END IF
    ELSEIF EdMY < ED_TOOLBAR_H OR EdMX < ED_TOOLBOX_W THEN
        cur = WIN_IDC_HAND
    END IF

    Win_SetCursor cur
END SUB

SUB Ed_ClickToolbar (mx AS INTEGER, my AS INTEGER)
    DIM i AS INTEGER
    FOR i = 1 TO 10
        IF mx >= EdToolBtns(i).X AND mx <= EdToolBtns(i).X + EdToolBtns(i).W AND my >= 6 AND my <= 35 THEN
            SELECT CASE i
                CASE 1: Ed_ActionNew
                CASE 2: Ed_ActionOpen
                CASE 3: Ed_ActionSave
                CASE 4: Ed_ActionTogglePreview
                CASE 5
                    EdSnapGrid = NOT EdSnapGrid
                    IF EdSnapGrid THEN EdToolBtns(5).Label = "Grid: ON" ELSE EdToolBtns(5).Label = "Grid: OFF"
                CASE 6: Ed_ActionCycleEditorTheme
                CASE 7: Ed_ActionDuplicate
                CASE 8: Ed_ActionDelete
                CASE 9
                    EdShowCodeWin = NOT EdShowCodeWin
                    IF EdShowCodeWin THEN
                        EdToolBtns(9).Label = "Code: ON"
                        EdTopWindow = 1
                        EdCodeFocused = -1
                        EdCodeBlinkTimer = TIMER
                        IF EdBasLineCount = 0 THEN Ed_GenerateDefaultBasCode
                        Ed_RebuildFrmPreview
                        EdStatusMsg = "Built-In IDE ON - Click inside .bas to edit code (Ctrl+S saves .bas + .frm)"
                    ELSE
                        EdToolBtns(9).Label = "Code: OFF"
                        EdTopWindow = 0
                        EdCodeFocused = 0
                        EdStatusMsg = "Built-In IDE hidden"
                    END IF
                CASE 10: Ed_ActionToggleFullScreen
            END SELECT
            EXIT SUB
        END IF
    NEXT i
END SUB

SUB Ed_ClickToolbox (mx AS INTEGER, my AS INTEGER)
    DIM startY AS INTEGER, rowH AS INTEGER, idx AS INTEGER
    startY = ED_TOOLBAR_H + 34
    rowH = 34

    ' Row 0 = Pointer tool
    IF my >= startY AND my < startY + rowH THEN
        EdActiveTool = 0
        EdStatusMsg = "Tool: Pointer (Select / Move / Resize)"
        EXIT SUB
    END IF

    idx = ((my - (startY + rowH + 6)) \ rowH) + 1
    IF idx >= 1 AND idx <= 12 THEN
        EdActiveTool = idx
        EdStatusMsg = "Click on the Form canvas to place a new " + EdCtrlNames(idx)
    END IF
END SUB

SUB Ed_ClickCanvas (mx AS INTEGER, my AS INTEGER)
    ' Handle floating Code Editor clicks when Code Editor is on top
    IF EdShowCodeWin AND EdTopWindow = 1 THEN
        ' Red X close button on Code Editor titlebar
        IF mx >= EdCodeX + EdCodeW - 24 AND mx <= EdCodeX + EdCodeW - 8 AND my >= EdCodeY - ED_TITLEBAR_H + 6 AND my <= EdCodeY - 7 THEN
            EdShowCodeWin = 0
            EdTopWindow = 0
            EdCodeFocused = 0
            EdToolBtns(9).Label = "Code: OFF"
            EdStatusMsg = "Built-In IDE hidden"
            EXIT SUB
        END IF

        ' .bas / .frm / +Sync / Format / Check / Run F5 tab bar inside Built-In IDE (top 26px of body)
        IF mx >= EdCodeX AND mx <= EdCodeX + EdCodeW - 1 AND my >= EdCodeY AND my <= EdCodeY + 25 THEN
            IF mx >= EdCodeX + 6 AND mx <= EdCodeX + 88 THEN
                EdCodeTab = 0
                EdCodeFocused = -1
                EdCodeBlinkTimer = TIMER
            ELSEIF mx >= EdCodeX + 92 AND mx <= EdCodeX + 174 THEN
                EdCodeTab = 1
                EdCodeScroll = 0
                Ed_RebuildFrmPreview
            ELSEIF mx >= EdCodeX + 180 AND mx <= EdCodeX + 240 THEN
                Ed_SyncMissingHandlers
            ELSEIF mx >= EdCodeX + 246 AND mx <= EdCodeX + 308 THEN
                Ed_FormatAllBasCode
            ELSEIF mx >= EdCodeX + 314 AND mx <= EdCodeX + 374 THEN
                Ed_ActionCheckSyntax
            ELSEIF mx >= EdCodeX + 380 AND mx <= EdCodeX + 448 THEN
                Ed_ActionRunApp
            END IF
            EXIT SUB
        END IF
    END IF

    DIM fx AS INTEGER, fy AS INTEGER
    fx = mx - EdFormX
    fy = my - EdFormY

    ' Placing a new control from the toolbox
    IF EdActiveTool > 0 THEN
        IF fx >= 0 AND fy >= 0 AND fx <= GUI_Form.Width AND fy <= GUI_Form.Height THEN
            Ed_PlaceNewControl EdActiveTool, fx, fy
            EdActiveTool = 0
        END IF
        EXIT SUB
    END IF

    ' Check resize/move handles first (respects EdTopWindow Z-order)
    DIM h AS INTEGER
    h = Ed_HitTestHandles%(mx, my)
    IF h <> HANDLE_NONE THEN
        EdDragging = -1
        EdDragHandle = h
        EdDragStartMX = mx
        EdDragStartMY = my
        IF h = HANDLE_FORM_SE THEN
            EdDragOrigW = GUI_Form.Width
            EdDragOrigH = GUI_Form.Height
        ELSEIF h = HANDLE_FORM_MOVE THEN
            EdSelectedId = 0
            EdEditPropIdx = 0
            EdDragOrigX = EdFormX
            EdDragOrigY = EdFormY
            EdStatusMsg = "Moving Form (" + RTRIM$(GUI_Form.Title) + ")"
        ELSEIF h = HANDLE_CODE_MOVE THEN
            EdDragOrigX = EdCodeX
            EdDragOrigY = EdCodeY
            EdStatusMsg = "Moving QB64-PE IDE"
        ELSEIF h = HANDLE_CODE_SE THEN
            EdDragOrigW = EdCodeW
            EdDragOrigH = EdCodeH
        ELSEIF EdSelectedId > 0 THEN
            EdDragOrigX = GUI_Controls(EdSelectedId).X
            EdDragOrigY = GUI_Controls(EdSelectedId).Y
            EdDragOrigW = GUI_Controls(EdSelectedId).W
            EdDragOrigH = GUI_Controls(EdSelectedId).H
        END IF
        EXIT SUB
    END IF

    ' Click inside the Built-In IDE body: focus, place cursor, and start selection!
    IF EdShowCodeWin AND EdTopWindow = 1 THEN
        IF Ed_PointInCodeWin%(mx, my) THEN
            DIM bodyTop AS INTEGER
            IF EdCodeFindOpen THEN bodyTop = EdCodeY + 52 ELSE bodyTop = EdCodeY + 26
            IF EdCodeTab = 0 AND my >= bodyTop AND my <= EdCodeY + EdCodeH - 22 THEN
                EdCodeFocused = -1
                EdCodeBlinkTimer = TIMER
                DIM clickLine AS INTEGER, clickCol AS INTEGER
                clickLine = EdCodeScroll + ((my - (bodyTop + 4)) \ 18) + 1
                IF clickLine < 1 THEN clickLine = 1
                IF clickLine > EdBasLineCount THEN clickLine = EdBasLineCount
                IF clickLine < 1 THEN clickLine = 1
                clickCol = EdCodeScrollX + ((mx - (EdCodeX + 45) + 4) \ 8)
                IF clickCol < 0 THEN clickCol = 0
                IF clickCol > LEN(EdBasLines(clickLine)) THEN clickCol = LEN(EdBasLines(clickLine))

                IF Win_IsKeyDown%(WIN_VK_SHIFT) THEN
                    IF NOT EdCodeSelActive THEN
                        EdCodeSelStartLine = EdCodeCurLine
                        EdCodeSelStartCol = EdCodeCurCol
                    END IF
                    EdCodeCurLine = clickLine
                    EdCodeCurCol = clickCol
                    EdCodeSelEndLine = clickLine
                    EdCodeSelEndCol = clickCol
                    EdCodeSelActive = -1
                ELSE
                    EdCodeCurLine = clickLine
                    EdCodeCurCol = clickCol
                    EdCodeSelStartLine = clickLine
                    EdCodeSelStartCol = clickCol
                    EdCodeSelEndLine = clickLine
                    EdCodeSelEndCol = clickCol
                    EdCodeSelActive = 0
                    EdCodeSelecting = -1
                END IF
                EdStatusMsg = "Editing .bas (Ln " + _TRIM$(STR$(EdCodeCurLine)) + ", Col " + _TRIM$(STR$(EdCodeCurCol + 1)) + ")"
            END IF
            EXIT SUB
        END IF
    END IF

    ' Check hit on any control (double-click opens Built-In IDE at its event handler!)
    DIM hitId AS INTEGER
    hitId = Ed_HitTestControl%(fx, fy)
    IF hitId > 0 THEN
        DIM nowT AS DOUBLE
        nowT = TIMER
        IF hitId = EdLastClickId AND (nowT - EdLastClickTime) < 0.4 THEN
            EdLastClickId = 0
            EdSelectedId = hitId
            Ed_JumpToControlHandler hitId
            EXIT SUB
        END IF
        EdLastClickId = hitId
        EdLastClickTime = nowT

        EdSelectedId = hitId
        EdEditPropIdx = 0
        EdDragging = -1
        EdDragHandle = HANDLE_NONE
        EdDragStartMX = mx
        EdDragStartMY = my
        EdDragOrigX = GUI_Controls(hitId).X
        EdDragOrigY = GUI_Controls(hitId).Y
        EdDragOrigW = GUI_Controls(hitId).W
        EdDragOrigH = GUI_Controls(hitId).H
        EdStatusMsg = "Selected: " + RTRIM$(GUI_Controls(hitId).Name) + " (Double-click to edit code)"
    ELSE
        EdLastClickId = 0
        EdSelectedId = 0
        EdEditPropIdx = 0
        EdStatusMsg = "Selected: Form (" + RTRIM$(GUI_Form.Title) + ")"
    END IF
END SUB

SUB Ed_PlaceNewControl (ctrlType AS INTEGER, x AS INTEGER, y AS INTEGER)
    IF EdSnapGrid THEN
        x = (x \ EdGridSize) * EdGridSize
        y = (y \ EdGridSize) * EdGridSize
    END IF

    EdCtrlCounters(ctrlType) = EdCtrlCounters(ctrlType) + 1
    DIM cname AS STRING, id AS INTEGER
    cname = LCASE$(LEFT$(EdCtrlNames(ctrlType), 3)) + _TRIM$(STR$(EdCtrlCounters(ctrlType)))

    SELECT CASE ctrlType
        CASE CTRL_BUTTON:      id = GUI_AddButton%(cname, "Button", x, y, 112, 32)
        CASE CTRL_LABEL:       id = GUI_AddLabel%(cname, "Label Text", x, y, 120, 24)
        CASE CTRL_TEXTBOX:     id = GUI_AddTextBox%(cname, "", x, y, 180, 28)
        CASE CTRL_CHECKBOX:    id = GUI_AddCheckBox%(cname, "CheckBox", x, y, 140, 24)
        CASE CTRL_RADIOBUTTON: id = GUI_AddRadioButton%(cname, "Radio", x, y, 120, 24, 1)
        CASE CTRL_FRAME:       id = GUI_AddFrame%(cname, "Group Frame", x, y, 220, 140)
        CASE CTRL_LISTBOX
            id = GUI_AddListBox%(cname, x, y, 160, 110)
            GUI_AddItem id, "Item 1"
            GUI_AddItem id, "Item 2"
            GUI_AddItem id, "Item 3"
        CASE CTRL_DROPDOWN
            id = GUI_AddDropDown%(cname, x, y, 160, 28)
            GUI_AddItem id, "Choice 1"
            GUI_AddItem id, "Choice 2"
            GUI_AddItem id, "Choice 3"
        CASE CTRL_SLIDER:      id = GUI_AddSlider%(cname, x, y, 180, 26, 0, 100, 50)
        CASE CTRL_PROGRESSBAR: id = GUI_AddProgressBar%(cname, x, y, 180, 24, 0, 100, 50)
        CASE CTRL_PICTUREBOX:  id = GUI_AddPictureBox%(cname, x, y, 120, 96)
        CASE CTRL_TOGGLE:      id = GUI_AddToggle%(cname, "Toggle", x, y, 140, 24)
    END SELECT

    IF id > 0 THEN
        EdSelectedId = id
        EdStatusMsg = "Placed " + EdCtrlNames(ctrlType) + " '" + cname + "'"
    END IF
END SUB

FUNCTION Ed_HitTestControl% (fx AS INTEGER, fy AS INTEGER)
    DIM i AS INTEGER
    ' Non-frames first (reverse z-order)
    FOR i = GUI_CtrlCount TO 1 STEP -1
        IF GUI_Controls(i).InUse AND GUI_Controls(i).CtrlType <> CTRL_FRAME THEN
            IF fx >= GUI_Controls(i).X AND fx <= GUI_Controls(i).X + GUI_Controls(i).W AND fy >= GUI_Controls(i).Y AND fy <= GUI_Controls(i).Y + GUI_Controls(i).H THEN
                Ed_HitTestControl% = i
                EXIT FUNCTION
            END IF
        END IF
    NEXT i
    ' Frames second (click near border or title)
    FOR i = GUI_CtrlCount TO 1 STEP -1
        IF GUI_Controls(i).InUse AND GUI_Controls(i).CtrlType = CTRL_FRAME THEN
            IF fx >= GUI_Controls(i).X AND fx <= GUI_Controls(i).X + GUI_Controls(i).W AND fy >= GUI_Controls(i).Y AND fy <= GUI_Controls(i).Y + GUI_Controls(i).H THEN
                Ed_HitTestControl% = i
                EXIT FUNCTION
            END IF
        END IF
    NEXT i
    Ed_HitTestControl% = 0
END FUNCTION

FUNCTION Ed_NearPt% (mx AS INTEGER, my AS INTEGER, px AS INTEGER, py AS INTEGER)
    IF ABS(mx - px) <= 5 AND ABS(my - py) <= 5 THEN Ed_NearPt% = -1 ELSE Ed_NearPt% = 0
END FUNCTION

FUNCTION Ed_HitTestHandles% (mx AS INTEGER, my AS INTEGER)
    ' Check floating Code Window handles first ONLY when Code Window is on top
    IF EdShowCodeWin AND EdTopWindow = 1 THEN
        IF Ed_NearPt%(mx, my, EdCodeX + EdCodeW, EdCodeY + EdCodeH) THEN
            Ed_HitTestHandles% = HANDLE_CODE_SE
            EXIT FUNCTION
        END IF
        IF mx >= EdCodeX AND mx <= EdCodeX + EdCodeW - 26 AND my >= EdCodeY - ED_TITLEBAR_H AND my <= EdCodeY - 1 THEN
            Ed_HitTestHandles% = HANDLE_CODE_MOVE
            EXIT FUNCTION
        END IF
        IF Ed_PointInCodeWin%(mx, my) THEN
            Ed_HitTestHandles% = HANDLE_NONE
            EXIT FUNCTION
        END IF
    END IF

    ' Check Form bottom-right resize handle
    IF Ed_NearPt%(mx, my, EdFormX + GUI_Form.Width, EdFormY + GUI_Form.Height) THEN
        Ed_HitTestHandles% = HANDLE_FORM_SE
        EXIT FUNCTION
    END IF

    ' Check Form titlebar for dragging/moving the Form anywhere over the app
    IF mx >= EdFormX AND mx <= EdFormX + GUI_Form.Width - 1 AND my >= EdFormY - ED_TITLEBAR_H AND my <= EdFormY - 1 THEN
        Ed_HitTestHandles% = HANDLE_FORM_MOVE
        EXIT FUNCTION
    END IF

    IF EdSelectedId > 0 THEN
        IF GUI_ValidId%(EdSelectedId) THEN
            DIM x1 AS INTEGER, y1 AS INTEGER, x2 AS INTEGER, y2 AS INTEGER, xm AS INTEGER, ym AS INTEGER
            x1 = EdFormX + GUI_Controls(EdSelectedId).X
            y1 = EdFormY + GUI_Controls(EdSelectedId).Y
            x2 = x1 + GUI_Controls(EdSelectedId).W
            y2 = y1 + GUI_Controls(EdSelectedId).H
            xm = (x1 + x2) \ 2
            ym = (y1 + y2) \ 2

            IF Ed_NearPt%(mx, my, x1, y1) THEN Ed_HitTestHandles% = HANDLE_NW: EXIT FUNCTION
            IF Ed_NearPt%(mx, my, xm, y1) THEN Ed_HitTestHandles% = HANDLE_N:  EXIT FUNCTION
            IF Ed_NearPt%(mx, my, x2, y1) THEN Ed_HitTestHandles% = HANDLE_NE: EXIT FUNCTION
            IF Ed_NearPt%(mx, my, x2, ym) THEN Ed_HitTestHandles% = HANDLE_E:  EXIT FUNCTION
            IF Ed_NearPt%(mx, my, x2, y2) THEN Ed_HitTestHandles% = HANDLE_SE: EXIT FUNCTION
            IF Ed_NearPt%(mx, my, xm, y2) THEN Ed_HitTestHandles% = HANDLE_S:  EXIT FUNCTION
            IF Ed_NearPt%(mx, my, x1, y2) THEN Ed_HitTestHandles% = HANDLE_SW: EXIT FUNCTION
            IF Ed_NearPt%(mx, my, x1, ym) THEN Ed_HitTestHandles% = HANDLE_W:  EXIT FUNCTION
        END IF
    END IF

    ' If Form is on top, still check Code Window handles when cursor is outside the Form
    IF EdShowCodeWin AND EdTopWindow = 0 AND NOT Ed_PointInFormWin%(mx, my) THEN
        IF Ed_NearPt%(mx, my, EdCodeX + EdCodeW, EdCodeY + EdCodeH) THEN
            Ed_HitTestHandles% = HANDLE_CODE_SE
            EXIT FUNCTION
        END IF
        IF mx >= EdCodeX AND mx <= EdCodeX + EdCodeW - 26 AND my >= EdCodeY - ED_TITLEBAR_H AND my <= EdCodeY - 1 THEN
            Ed_HitTestHandles% = HANDLE_CODE_MOVE
            EXIT FUNCTION
        END IF
    END IF

    Ed_HitTestHandles% = HANDLE_NONE
END FUNCTION

SUB Ed_ProcessDrag (mx AS INTEGER, my AS INTEGER)
    DIM dx AS INTEGER, dy AS INTEGER
    dx = mx - EdDragStartMX
    dy = my - EdDragStartMY
    IF dx = 0 AND dy = 0 THEN EXIT SUB

    IF EdDragHandle = HANDLE_CODE_MOVE THEN
        DIM ncx AS INTEGER, ncy AS INTEGER
        ncx = EdDragOrigX + dx
        ncy = EdDragOrigY + dy
        IF ncx < -EdCodeW + 80 THEN ncx = -EdCodeW + 80
        IF ncx > EdWinW - 80 THEN ncx = EdWinW - 80
        IF ncy < ED_TITLEBAR_H THEN ncy = ED_TITLEBAR_H
        IF ncy > EdWinH - 24 THEN ncy = EdWinH - 24
        EdCodeX = ncx
        EdCodeY = ncy
        EXIT SUB
    END IF

    IF EdDragHandle = HANDLE_CODE_SE THEN
        DIM ncw AS INTEGER, nch AS INTEGER
        ncw = EdDragOrigW + dx
        nch = EdDragOrigH + dy
        IF ncw < 320 THEN ncw = 320
        IF ncw > EdWinW - 16 THEN ncw = EdWinW - 16
        IF nch < 200 THEN nch = 200
        IF nch > EdWinH - ED_TITLEBAR_H - 16 THEN nch = EdWinH - ED_TITLEBAR_H - 16
        EdCodeW = ncw
        EdCodeH = nch
        EXIT SUB
    END IF

    IF EdDragHandle = HANDLE_FORM_MOVE THEN
        DIM newFX AS INTEGER, newFY AS INTEGER
        newFX = EdDragOrigX + dx
        newFY = EdDragOrigY + dy
        IF newFX < -GUI_Form.Width + 80 THEN newFX = -GUI_Form.Width + 80
        IF newFX > EdWinW - 80 THEN newFX = EdWinW - 80
        IF newFY < ED_TITLEBAR_H THEN newFY = ED_TITLEBAR_H
        IF newFY > EdWinH - 24 THEN newFY = EdWinH - 24
        EdFormX = newFX
        EdFormY = newFY
        EXIT SUB
    END IF

    IF EdDragHandle = HANDLE_FORM_SE THEN
        DIM nw AS INTEGER, nh AS INTEGER
        nw = EdDragOrigW + dx
        nh = EdDragOrigH + dy
        IF EdSnapGrid THEN
            nw = (nw \ EdGridSize) * EdGridSize
            nh = (nh \ EdGridSize) * EdGridSize
        END IF
        DIM maxW AS INTEGER, maxH AS INTEGER
        maxW = EdWinW - 24
        maxH = EdWinH - ED_TITLEBAR_H - 24
        IF maxW < 760 THEN maxW = 760
        IF maxH < 620 THEN maxH = 620
        IF nw < 240 THEN nw = 240
        IF nw > maxW THEN nw = maxW
        IF nh < 160 THEN nh = 160
        IF nh > maxH THEN nh = maxH
        GUI_Form.Width = nw
        GUI_Form.Height = nh
        EXIT SUB
    END IF

    IF EdSelectedId <= 0 THEN EXIT SUB
    IF NOT GUI_ValidId%(EdSelectedId) THEN EXIT SUB

    DIM nx AS INTEGER, ny AS INTEGER, cw AS INTEGER, ch AS INTEGER
    nx = EdDragOrigX
    ny = EdDragOrigY
    cw = EdDragOrigW
    ch = EdDragOrigH

    IF EdDragHandle = HANDLE_NONE THEN
        nx = EdDragOrigX + dx
        ny = EdDragOrigY + dy
        IF EdSnapGrid THEN
            nx = (nx \ EdGridSize) * EdGridSize
            ny = (ny \ EdGridSize) * EdGridSize
        END IF
        GUI_Controls(EdSelectedId).X = nx
        GUI_Controls(EdSelectedId).Y = ny
        EXIT SUB
    END IF

    SELECT CASE EdDragHandle
        CASE HANDLE_E:  cw = EdDragOrigW + dx
        CASE HANDLE_S:  ch = EdDragOrigH + dy
        CASE HANDLE_SE: cw = EdDragOrigW + dx: ch = EdDragOrigH + dy
        CASE HANDLE_W:  nx = EdDragOrigX + dx: cw = EdDragOrigW - dx
        CASE HANDLE_N:  ny = EdDragOrigY + dy: ch = EdDragOrigH - dy
        CASE HANDLE_NW: nx = EdDragOrigX + dx: ny = EdDragOrigY + dy: cw = EdDragOrigW - dx: ch = EdDragOrigH - dy
        CASE HANDLE_NE: ny = EdDragOrigY + dy: cw = EdDragOrigW + dx: ch = EdDragOrigH - dy
        CASE HANDLE_SW: nx = EdDragOrigX + dx: cw = EdDragOrigW - dx: ch = EdDragOrigH + dy
    END SELECT

    IF EdSnapGrid THEN
        nx = (nx \ EdGridSize) * EdGridSize
        ny = (ny \ EdGridSize) * EdGridSize
        cw = (cw \ EdGridSize) * EdGridSize
        ch = (ch \ EdGridSize) * EdGridSize
    END IF

    IF cw < 16 THEN cw = 16
    IF ch < 16 THEN ch = 16
    GUI_Controls(EdSelectedId).X = nx
    GUI_Controls(EdSelectedId).Y = ny
    GUI_Controls(EdSelectedId).W = cw
    GUI_Controls(EdSelectedId).H = ch
END SUB

' =============================================================================
' PROPERTIES INSPECTOR
' =============================================================================
SUB Ed_ClickProperties (mx AS INTEGER, my AS INTEGER)
    DIM startY AS INTEGER, rowH AS INTEGER, row AS INTEGER
    startY = ED_TOOLBAR_H + 34
    rowH = 28
    row = ((my - startY) \ rowH) + 1

    IF EdEditPropIdx > 0 THEN Ed_CommitPropertyEdit

    IF EdSelectedId = 0 THEN
        ' Form Properties
        SELECT CASE row
            CASE 1: EdEditPropIdx = 1: EdEditBuf = RTRIM$(GUI_Form.Title)
            CASE 2: EdEditPropIdx = 2: EdEditBuf = _TRIM$(STR$(GUI_Form.Width))
            CASE 3: EdEditPropIdx = 3: EdEditBuf = _TRIM$(STR$(GUI_Form.Height))
            CASE 4: Ed_ActionCycleFormTheme
            CASE 5: GUI_Form.Resizable = NOT GUI_Form.Resizable
            CASE 6: GUI_Form.TopMost = NOT GUI_Form.TopMost
        END SELECT
    ELSE
        ' Control Properties
        SELECT CASE row
            CASE 1: EdEditPropIdx = 1: EdEditBuf = RTRIM$(GUI_Controls(EdSelectedId).Name)
            CASE 2: EdEditPropIdx = 2: EdEditBuf = GUI_CtrlText(EdSelectedId)
            CASE 3: EdEditPropIdx = 3: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).X))
            CASE 4: EdEditPropIdx = 4: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).Y))
            CASE 5: EdEditPropIdx = 5: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).W))
            CASE 6: EdEditPropIdx = 6: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).H))
            CASE 7: EdEditPropIdx = 7: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).Value))
            CASE 8: EdEditPropIdx = 8: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).MinVal))
            CASE 9: EdEditPropIdx = 9: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).MaxVal))
            CASE 10: EdEditPropIdx = 10: EdEditBuf = _TRIM$(STR$(GUI_Controls(EdSelectedId).GroupId))
            CASE 11: EdEditPropIdx = 11: EdEditBuf = GUI_CtrlItems(EdSelectedId)
            CASE 12: GUI_Controls(EdSelectedId).Visible = NOT GUI_Controls(EdSelectedId).Visible
            CASE 13: GUI_Controls(EdSelectedId).Enabled = NOT GUI_Controls(EdSelectedId).Enabled
            CASE 14: GUI_SetChecked EdSelectedId, NOT GUI_Controls(EdSelectedId).Checked
            CASE 15: GUI_Controls(EdSelectedId).PasswordMode = NOT GUI_Controls(EdSelectedId).PasswordMode
        END SELECT
    END IF
END SUB

SUB Ed_CommitPropertyEdit
    IF EdEditPropIdx = 0 THEN EXIT SUB
    IF EdSelectedId = 0 THEN
        SELECT CASE EdEditPropIdx
            CASE 1: GUI_Form.Title = EdEditBuf
            CASE 2
                DIM fw AS INTEGER: fw = VAL(EdEditBuf)
                IF fw >= 200 AND fw <= 1920 THEN GUI_Form.Width = fw: Ed_CenterFormInCanvas
            CASE 3
                DIM fh AS INTEGER: fh = VAL(EdEditBuf)
                IF fh >= 140 AND fh <= 1080 THEN GUI_Form.Height = fh: Ed_CenterFormInCanvas
        END SELECT
    ELSEIF GUI_ValidId%(EdSelectedId) THEN
        SELECT CASE EdEditPropIdx
            CASE 1: IF LEN(_TRIM$(EdEditBuf)) > 0 THEN GUI_Controls(EdSelectedId).Name = _TRIM$(EdEditBuf)
            CASE 2: GUI_CtrlText(EdSelectedId) = EdEditBuf
            CASE 3: GUI_Controls(EdSelectedId).X = VAL(EdEditBuf)
            CASE 4: GUI_Controls(EdSelectedId).Y = VAL(EdEditBuf)
            CASE 5: GUI_SetSize EdSelectedId, VAL(EdEditBuf), GUI_Controls(EdSelectedId).H
            CASE 6: GUI_SetSize EdSelectedId, GUI_Controls(EdSelectedId).W, VAL(EdEditBuf)
            CASE 7: GUI_SetValue EdSelectedId, VAL(EdEditBuf)
            CASE 8: GUI_Controls(EdSelectedId).MinVal = VAL(EdEditBuf)
            CASE 9: GUI_Controls(EdSelectedId).MaxVal = VAL(EdEditBuf)
            CASE 10: GUI_Controls(EdSelectedId).GroupId = VAL(EdEditBuf)
            CASE 11
                GUI_CtrlItems(EdSelectedId) = EdEditBuf
                IF GUI_GetItemCount%(EdSelectedId) > 0 THEN GUI_Controls(EdSelectedId).SelectedIndex = 1
        END SELECT
    END IF
    EdEditPropIdx = 0
END SUB

SUB Ed_HandleKeyboard
    DIM k AS LONG
    k = _KEYHIT
    DO WHILE k <> 0
        IF EdEditPropIdx > 0 THEN
            SELECT CASE k
                CASE 13: Ed_CommitPropertyEdit
                CASE 27: EdEditPropIdx = 0
                CASE 8
                    IF LEN(EdEditBuf) > 0 THEN EdEditBuf = LEFT$(EdEditBuf, LEN(EdEditBuf) - 1)
                CASE 32 TO 126
                    EdEditBuf = EdEditBuf + CHR$(k)
            END SELECT
        ELSEIF EdShowCodeWin AND EdTopWindow = 1 AND EdCodeFocused AND EdCodeTab = 0 THEN
            Ed_HandleCodeEditorKey k
        ELSE
            DIM ctrlDown AS INTEGER, shiftDown AS INTEGER, stepPx AS INTEGER
            ctrlDown = Win_IsKeyDown%(WIN_VK_CONTROL)
            shiftDown = Win_IsKeyDown%(WIN_VK_SHIFT)
            IF shiftDown THEN stepPx = 1 ELSE stepPx = EdGridSize

            IF ctrlDown THEN
                SELECT CASE k
                    CASE 4, 68, 100: Ed_ActionDuplicate   ' Ctrl+D
                    CASE 19, 83, 115: Ed_ActionSave       ' Ctrl+S
                END SELECT
            ELSE
                SELECT CASE k
                    CASE 16128: Ed_ActionRunApp           ' F5: Compile & Run with QB64-PE
                    CASE 34048: Ed_ActionToggleFullScreen ' F11: Toggle Fullscreen
                    CASE 27: EdActiveTool = 0: EdSelectedId = 0
                    CASE 21248: Ed_ActionDelete ' Delete
                    CASE 19200: IF EdSelectedId > 0 THEN GUI_Controls(EdSelectedId).X = GUI_Controls(EdSelectedId).X - stepPx
                    CASE 19712: IF EdSelectedId > 0 THEN GUI_Controls(EdSelectedId).X = GUI_Controls(EdSelectedId).X + stepPx
                    CASE 18432: IF EdSelectedId > 0 THEN GUI_Controls(EdSelectedId).Y = GUI_Controls(EdSelectedId).Y - stepPx
                    CASE 20480: IF EdSelectedId > 0 THEN GUI_Controls(EdSelectedId).Y = GUI_Controls(EdSelectedId).Y + stepPx
                END SELECT
            END IF
        END IF
        k = _KEYHIT
    LOOP
END SUB

' =============================================================================
' EDITOR ACTIONS (NEW, OPEN, SAVE, EXPORT .BAS, PREVIEW, DUPLICATE, DELETE)
' =============================================================================
SUB Ed_ActionNew
    DIM ans AS LONG
    ans = Win_MessageBox&("New Form", "Clear the current form and start fresh?", WIN_MB_YESNO OR WIN_MB_ICONQUESTION)
    IF ans = WIN_IDYES THEN
        Ed_InitBlankProject
        EdStatusMsg = "Created new blank form"
    END IF
END SUB

FUNCTION Ed_StripExt$ (fullPath AS STRING)
    DIM i AS INTEGER, dotPos AS INTEGER, sepPos AS INTEGER, ch AS STRING
    dotPos = 0
    sepPos = 0
    FOR i = LEN(fullPath) TO 1 STEP -1
        ch = MID$(fullPath, i, 1)
        IF ch = "\" OR ch = "/" THEN
            sepPos = i
            EXIT FOR
        ELSEIF ch = "." AND dotPos = 0 THEN
            dotPos = i
        END IF
    NEXT i
    IF dotPos > sepPos THEN
        Ed_StripExt$ = LEFT$(fullPath, dotPos - 1)
    ELSE
        Ed_StripExt$ = fullPath
    END IF
END FUNCTION

FUNCTION Ed_BaseName$ (fullPath AS STRING)
    DIM i AS INTEGER, sepPos AS INTEGER, ch AS STRING
    sepPos = 0
    FOR i = LEN(fullPath) TO 1 STEP -1
        ch = MID$(fullPath, i, 1)
        IF ch = "\" OR ch = "/" THEN
            sepPos = i
            EXIT FOR
        END IF
    NEXT i
    IF sepPos > 0 THEN
        Ed_BaseName$ = MID$(fullPath, sepPos + 1)
    ELSE
        Ed_BaseName$ = fullPath
    END IF
END FUNCTION

FUNCTION Ed_LibDir$
    DIM d AS STRING
    d = _STARTDIR$
    IF LEN(d) > 0 THEN
        IF RIGHT$(d, 1) <> "\" AND RIGHT$(d, 1) <> "/" THEN d = d + "/"
    END IF
    Ed_LibDir$ = d + "lib/"
END FUNCTION

SUB Ed_AppendLibFile (outFh AS INTEGER, libFileName AS STRING)
    DIM fullPath AS STRING, inFh AS INTEGER, lineIn AS STRING, trimmed AS STRING
    fullPath = Ed_LibDir$ + libFileName
    IF NOT _FILEEXISTS(fullPath) THEN
        fullPath = "lib/" + libFileName
    END IF
    IF NOT _FILEEXISTS(fullPath) THEN
        PRINT #outFh, "' [WARNING] Could not locate " + libFileName + " while bundling"
        EXIT SUB
    END IF

    inFh = FREEFILE
    OPEN fullPath FOR INPUT AS #inFh
    DO WHILE NOT EOF(inFh)
        LINE INPUT #inFh, lineIn
        trimmed = UCASE$(LTRIM$(lineIn))
        IF LEFT$(trimmed, 10) <> "'$INCLUDE:" AND LEFT$(trimmed, 12) <> "$INCLUDEONCE" THEN
            PRINT #outFh, lineIn
        END IF
    LOOP
    CLOSE #inFh
    PRINT #outFh, ""
END SUB

SUB Ed_ActionOpen
    DIM fn AS STRING
    fn = Win_OpenFileDialog$("Open QBForm-PE Form", "QBForm Files (*.frm;*.qbf)|*.frm;*.qbf|All Files (*.*)|*.*", "frm")
    IF LEN(fn) = 0 THEN EXIT SUB

    DIM fh AS INTEGER, content AS STRING, b64Extracted AS STRING, lineIn AS STRING
    DIM q1 AS INTEGER, q2 AS INTEGER, isFrmCode AS INTEGER
    fh = FREEFILE
    OPEN fn FOR INPUT AS #fh
    content = ""
    b64Extracted = ""
    isFrmCode = 0
    DO WHILE NOT EOF(fh)
        LINE INPUT #fh, lineIn
        IF INSTR(lineIn, "FORM_B64 = FORM_B64 + " + CHR$(34)) > 0 THEN
            isFrmCode = -1
            q1 = INSTR(lineIn, CHR$(34))
            IF q1 > 0 THEN
                q2 = INSTR(q1 + 1, lineIn, CHR$(34))
                IF q2 > q1 THEN
                    b64Extracted = b64Extracted + MID$(lineIn, q1 + 1, q2 - q1 - 1)
                END IF
            END IF
        ELSE
            content = content + lineIn
        END IF
    LOOP
    CLOSE #fh

    IF isFrmCode THEN
        GUI_LoadFormB64 b64Extracted, 0
    ELSE
        GUI_LoadFormB64 content, 0
    END IF

    EdCurrentFile = Ed_StripExt$(fn)
    EdSelectedId = 0
    Ed_CenterFormInCanvas

    ' Load companion .bas file into the Built-In IDE if it exists
    DIM basFile AS STRING
    basFile = EdCurrentFile + ".bas"
    IF _FILEEXISTS(basFile) THEN
        EdBasLineCount = 0
        fh = FREEFILE
        OPEN basFile FOR INPUT AS #fh
        DO WHILE NOT EOF(fh) AND EdBasLineCount < ED_MAX_BAS_LINES
            LINE INPUT #fh, lineIn
            EdBasLineCount = EdBasLineCount + 1
            EdBasLines(EdBasLineCount) = lineIn
        LOOP
        CLOSE #fh
        IF EdBasLineCount = 0 THEN EdBasLineCount = 1: EdBasLines(1) = ""
        EdBasDirty = 0
        EdCodeCurLine = 1
        EdCodeCurCol = 0
        EdCodeScroll = 0
        EdCodeScrollX = 0
        EdCodeSelActive = 0
        EdCodeErrLine = 0
        EdCodeErrMsg = "OK"
    ELSE
        Ed_GenerateDefaultBasCode
    END IF

    EdStatusMsg = "Loaded project: " + fn
END SUB

SUB Ed_SaveProjectFiles (basePath AS STRING, forceBasOverwrite AS INTEGER, silent AS INTEGER)
    DIM biPath AS STRING, frmPath AS STRING, basPath AS STRING
    DIM stemName AS STRING, b64 AS STRING
    DIM fh AS INTEGER, i AS INTEGER, posIdx AS LONG, chunk AS STRING
    DIM writeBas AS INTEGER, ans AS LONG

    biPath = basePath + ".bi"
    frmPath = basePath + ".frm"
    basPath = basePath + ".bas"
    stemName = Ed_BaseName$(basePath)
    b64 = GUI_SaveFormB64$

    ' --- 1. Write <project>.bi (Declarations, WinAPI, Base64 PNG icons, Control Handles) ---
    fh = FREEFILE
    OPEN biPath FOR OUTPUT AS #fh
    PRINT #fh, "' ============================================================================="
    PRINT #fh, "' " + stemName + ".bi - Auto-generated by QBForm-PE Visual GUI Editor"
    PRINT #fh, "' Do not edit manually; re-saving in QBForm-PE regenerates this file."
    PRINT #fh, "' ============================================================================="
    PRINT #fh, "$INCLUDEONCE"
    PRINT #fh, ""
    Ed_AppendLibFile fh, "qbform_winapi.bi"
    Ed_AppendLibFile fh, "qbform_b64.bi"
    Ed_AppendLibFile fh, "qbform.bi"
    PRINT #fh, "' --- Form Control Handle Variables ---"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            PRINT #fh, "DIM SHARED " + RTRIM$(GUI_Controls(i).Name) + " AS INTEGER"
        END IF
    NEXT i
    CLOSE #fh

    ' --- 2. Write <project>.frm (Form_Init with Base64 Form + Full Pure QB64-PE Runtime) ---
    fh = FREEFILE
    OPEN frmPath FOR OUTPUT AS #fh
    PRINT #fh, "' ============================================================================="
    PRINT #fh, "' " + stemName + ".frm - Auto-generated by QBForm-PE Visual GUI Editor"
    PRINT #fh, "' Contains Form_Init (Base64-embedded form & controls) + QBForm-PE Runtime."
    PRINT #fh, "' Do not edit manually; re-saving in QBForm-PE regenerates this file."
    PRINT #fh, "' ============================================================================="
    PRINT #fh, "$INCLUDEONCE"
    PRINT #fh, ""
    PRINT #fh, "SUB Form_Init"
    PRINT #fh, "    DIM FORM_B64 AS STRING"
    PRINT #fh, "    FORM_B64 = " + CHR$(34) + CHR$(34)
    posIdx = 1
    DO WHILE posIdx <= LEN(b64)
        chunk = MID$(b64, posIdx, 76)
        PRINT #fh, "    FORM_B64 = FORM_B64 + " + CHR$(34) + chunk + CHR$(34)
        posIdx = posIdx + 76
    LOOP
    PRINT #fh, ""
    PRINT #fh, "    GUI_Init " + _TRIM$(STR$(GUI_Form.ThemeId))
    PRINT #fh, "    GUI_LoadFormB64 FORM_B64, -1"
    PRINT #fh, ""
    PRINT #fh, "    ' Bind named control handles"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            PRINT #fh, "    " + RTRIM$(GUI_Controls(i).Name) + " = GUI_FindControl%(" + CHR$(34) + RTRIM$(GUI_Controls(i).Name) + CHR$(34) + ")"
        END IF
    NEXT i
    PRINT #fh, "END SUB"
    PRINT #fh, ""
    Ed_AppendLibFile fh, "qbform_winapi.bm"
    Ed_AppendLibFile fh, "qbform_b64.bm"
    Ed_AppendLibFile fh, "qbform.bm"
    CLOSE #fh

    ' --- 3. Write <project>.bas (Saves your live Built-In IDE buffer together with .frm & .bi!) ---
    IF EdBasLineCount = 0 THEN Ed_GenerateDefaultBasCode

    writeBas = -1
    IF NOT forceBasOverwrite AND _FILEEXISTS(basPath) AND NOT EdBasDirty THEN
        writeBas = 0
    END IF

    IF writeBas THEN
        ' Update '$INCLUDE:'<stem>.bi' and '$INCLUDE:'<stem>.frm' lines if project was renamed
        DIM outLine AS STRING, uLine AS STRING
        fh = FREEFILE
        OPEN basPath FOR OUTPUT AS #fh
        FOR i = 1 TO EdBasLineCount
            outLine = EdBasLines(i)
            uLine = UCASE$(LTRIM$(outLine))
            IF LEFT$(uLine, 11) = "'$INCLUDE:'" AND RIGHT$(RTRIM$(uLine), 4) = ".BI'" THEN
                outLine = "'$INCLUDE:'" + stemName + ".bi'"
                EdBasLines(i) = outLine
            ELSEIF LEFT$(uLine, 11) = "'$INCLUDE:'" AND RIGHT$(RTRIM$(uLine), 5) = ".FRM'" THEN
                outLine = "'$INCLUDE:'" + stemName + ".frm'"
                EdBasLines(i) = outLine
            END IF
            PRINT #fh, outLine
        NEXT i
        CLOSE #fh
        EdBasDirty = 0
    END IF

    EdCurrentFile = basePath
    IF writeBas THEN
        EdStatusMsg = "Saved project: " + stemName + ".bas + .frm + .bi"
        IF NOT silent THEN
            ans = Win_MessageBox&("Project Saved", "Saved both .bas and .frm project files:" + CHR$(10) + basPath + CHR$(10) + frmPath + CHR$(10) + biPath + CHR$(10) + CHR$(10) + "Ready to compile & run in QB64-PE!", WIN_MB_OK OR WIN_MB_ICONINFO)
        END IF
    ELSE
        EdStatusMsg = "Updated " + stemName + ".frm & .bi"
    END IF
END SUB

SUB Ed_ActionSave
    DIM fn AS STRING, defName AS STRING
    IF LEN(EdCurrentFile) > 0 THEN defName = Ed_BaseName$(EdCurrentFile) + ".bas" ELSE defName = "my_app.bas"
    fn = Win_SaveFileDialog$("Save QBForm-PE Project (.bas + .frm)", defName, "QB64-PE Project (*.bas;*.frm)|*.bas;*.frm|QB64-PE Source (*.bas)|*.bas|QBForm File (*.frm)|*.frm|All Files (*.*)|*.*", "bas")
    IF LEN(fn) = 0 THEN EXIT SUB
    Ed_SaveProjectFiles Ed_StripExt$(fn), -1, 0
END SUB

SUB Ed_ActionTogglePreview
    EdEditPropIdx = 0
    EdPreviewMode = NOT EdPreviewMode
    IF EdPreviewMode THEN
        EdToolBtns(4).Label = "Preview: ON"
        EdSelectedId = 0
        EdActiveTool = 0
        GUI_LastMouseBtn = EdMB
        EdStatusMsg = "PREVIEW MODE - Interact with your controls live! Click 'Preview: ON' to return to Design."
    ELSE
        EdToolBtns(4).Label = "Preview: OFF"
        GUI_FocusedId = 0
        GUI_OpenDropId = 0
        GUI_ActiveSliderId = 0
        EdStatusMsg = "Returned to Design Mode"
    END IF
END SUB

SUB Ed_ApplyEditorTheme (tId AS INTEGER)
    EdThemeId = tId
    SELECT CASE tId
        CASE THEME_LIGHT
            EdPal.WorkspaceBg = _RGB32(226, 232, 240)
            EdPal.WorkspaceDot = _RGB32(190, 200, 214)
            EdPal.BarBg = _RGB32(241, 245, 249)
            EdPal.PanelBg = _RGB32(248, 250, 252)
            EdPal.Border = _RGB32(203, 213, 225)
            EdPal.BtnBg = _RGB32(226, 232, 240)
            EdPal.BtnHover = _RGB32(203, 213, 225)
            EdPal.BtnBorder = _RGB32(148, 163, 184)
            EdPal.BtnText = _RGB32(15, 23, 42)
            EdPal.RowBg = _RGB32(238, 242, 247)
            EdPal.RowHover = _RGB32(219, 228, 240)
            EdPal.RowActive = _RGB32(37, 99, 235)
            EdPal.RowActiveText = _RGB32(255, 255, 255)
            EdPal.InputBg = _RGB32(255, 255, 255)
            EdPal.InputEditBg = _RGB32(239, 246, 255)
            EdPal.TextPrimary = _RGB32(15, 23, 42)
            EdPal.TextMuted = _RGB32(71, 85, 105)
            EdPal.StatusBg = _RGB32(241, 245, 249)
            EdPal.ShadowCol = _RGB32(148, 163, 184)
            EdToolBtns(6).Label = "Theme: Light"

        CASE THEME_CLASSIC
            EdPal.WorkspaceBg = _RGB32(128, 128, 128)
            EdPal.WorkspaceDot = _RGB32(150, 150, 150)
            EdPal.BarBg = _RGB32(192, 192, 192)
            EdPal.PanelBg = _RGB32(192, 192, 192)
            EdPal.Border = _RGB32(128, 128, 128)
            EdPal.BtnBg = _RGB32(212, 208, 200)
            EdPal.BtnHover = _RGB32(230, 226, 218)
            EdPal.BtnBorder = _RGB32(96, 96, 96)
            EdPal.BtnText = _RGB32(0, 0, 0)
            EdPal.RowBg = _RGB32(212, 208, 200)
            EdPal.RowHover = _RGB32(228, 224, 216)
            EdPal.RowActive = _RGB32(0, 0, 128)
            EdPal.RowActiveText = _RGB32(255, 255, 255)
            EdPal.InputBg = _RGB32(255, 255, 255)
            EdPal.InputEditBg = _RGB32(255, 255, 224)
            EdPal.TextPrimary = _RGB32(0, 0, 0)
            EdPal.TextMuted = _RGB32(64, 64, 64)
            EdPal.StatusBg = _RGB32(192, 192, 192)
            EdPal.ShadowCol = _RGB32(64, 64, 64)
            EdToolBtns(6).Label = "Theme: Win95"

        CASE ELSE ' THEME_DARK
            EdPal.WorkspaceBg = _RGB32(13, 16, 22)
            EdPal.WorkspaceDot = _RGB32(28, 34, 46)
            EdPal.BarBg = _RGB32(22, 27, 36)
            EdPal.PanelBg = _RGB32(20, 24, 33)
            EdPal.Border = _RGB32(45, 55, 72)
            EdPal.BtnBg = _RGB32(36, 44, 58)
            EdPal.BtnHover = _RGB32(56, 70, 94)
            EdPal.BtnBorder = _RGB32(71, 85, 105)
            EdPal.BtnText = _RGB32(241, 245, 249)
            EdPal.RowBg = _RGB32(28, 34, 46)
            EdPal.RowHover = _RGB32(40, 49, 66)
            EdPal.RowActive = _RGB32(37, 99, 235)
            EdPal.RowActiveText = _RGB32(255, 255, 255)
            EdPal.InputBg = _RGB32(18, 22, 30)
            EdPal.InputEditBg = _RGB32(15, 23, 42)
            EdPal.TextPrimary = _RGB32(241, 245, 249)
            EdPal.TextMuted = _RGB32(148, 163, 184)
            EdPal.StatusBg = _RGB32(17, 21, 29)
            EdPal.ShadowCol = _RGB32(6, 8, 12)
            EdToolBtns(6).Label = "Theme: Dark"
    END SELECT
END SUB

SUB Ed_ActionCycleEditorTheme
    DIM nextTheme AS INTEGER
    nextTheme = (EdThemeId + 1) MOD 3
    Ed_ApplyEditorTheme nextTheme
    EdStatusMsg = "Editor Theme: " + RTRIM$(EdToolBtns(6).Label)
END SUB

SUB Ed_ActionCycleFormTheme
    DIM nextTheme AS INTEGER
    nextTheme = (GUI_Form.ThemeId + 1) MOD 3
    GUI_SetTheme nextTheme
    EdStatusMsg = "Form Theme updated"
END SUB

SUB Ed_ActionDuplicate
    IF EdSelectedId <= 0 OR NOT GUI_ValidId%(EdSelectedId) THEN EXIT SUB
    DIM src AS INTEGER, dst AS INTEGER, ctype AS INTEGER
    src = EdSelectedId
    ctype = GUI_Controls(src).CtrlType
    EdCtrlCounters(ctype) = EdCtrlCounters(ctype) + 1
    dst = GUI_AllocControl%(ctype, RTRIM$(GUI_Controls(src).Name) + "_copy", GUI_Controls(src).X + 16, GUI_Controls(src).Y + 16, GUI_Controls(src).W, GUI_Controls(src).H, GUI_CtrlText(src))
    IF dst > 0 THEN
        GUI_Controls(dst).Value = GUI_Controls(src).Value
        GUI_Controls(dst).MinVal = GUI_Controls(src).MinVal
        GUI_Controls(dst).MaxVal = GUI_Controls(src).MaxVal
        GUI_Controls(dst).Checked = GUI_Controls(src).Checked
        GUI_Controls(dst).GroupId = GUI_Controls(src).GroupId
        GUI_CtrlItems(dst) = GUI_CtrlItems(src)
        GUI_Controls(dst).SelectedIndex = GUI_Controls(src).SelectedIndex
        EdSelectedId = dst
        EdStatusMsg = "Duplicated control"
    END IF
END SUB

SUB Ed_ActionDelete
    IF EdSelectedId <= 0 OR NOT GUI_ValidId%(EdSelectedId) THEN EXIT SUB
    GUI_DeleteControl EdSelectedId
    EdSelectedId = 0
    EdEditPropIdx = 0
    EdStatusMsg = "Deleted control"
END SUB

SUB Ed_ActionToggleFullScreen
    IF EdFullScreen = 0 THEN
        _FULLSCREEN
        EdFullScreen = -1
        EdToolBtns(10).Label = "Windowed"
        EdStatusMsg = "Fullscreen ON - Click 'Windowed' or press F11 to exit"
    ELSE
        _FULLSCREEN _OFF
        EdFullScreen = 0
        EdToolBtns(10).Label = "Fullscreen"
        EdStatusMsg = "Returned to Windowed Mode"
    END IF
    _DELAY 0.05
    Ed_HandleResize
    Ed_Render
    _DISPLAY
END SUB

' =============================================================================
' EDITOR RENDERING
' =============================================================================
SUB Ed_Render
    ' Workspace background
    CLS , EdPal.WorkspaceBg

    ' --- 1. CENTER CANVAS WORKSPACE ---
    DIM canvasX1 AS INTEGER, canvasX2 AS INTEGER, canvasY1 AS INTEGER, canvasY2 AS INTEGER
    canvasX1 = ED_TOOLBOX_W
    canvasX2 = EdWinW - ED_PROPS_W - 1
    canvasY1 = ED_TOOLBAR_H
    canvasY2 = EdWinH - ED_STATUS_H - 1
    LINE (canvasX1, canvasY1)-(canvasX2, canvasY2), EdPal.WorkspaceBg, BF

    ' Subtle workspace dot background
    DIM gx AS INTEGER, gy AS INTEGER
    FOR gy = canvasY1 + 16 TO canvasY2 STEP 24
        FOR gx = canvasX1 + 16 TO canvasX2 STEP 24
            PSET (gx, gy), EdPal.WorkspaceDot
        NEXT gx
    NEXT gy

    ' --- 2. TOP TOOLBAR ---
    LINE (0, 0)-(EdWinW - 1, ED_TOOLBAR_H - 1), EdPal.BarBg, BF
    LINE (0, ED_TOOLBAR_H - 1)-(EdWinW - 1, ED_TOOLBAR_H - 1), EdPal.Border

    DIM i AS INTEGER, btnBg AS _UNSIGNED LONG, btnFg AS _UNSIGNED LONG
    FOR i = 1 TO 10
        btnBg = EdPal.BtnBg
        btnFg = EdPal.BtnText
        IF i = 3 THEN btnBg = _RGB32(37, 99, 235): btnFg = _RGB32(255, 255, 255)
        IF i = 4 AND EdPreviewMode THEN btnBg = _RGB32(22, 163, 74): btnFg = _RGB32(255, 255, 255)
        IF i = 9 AND EdShowCodeWin THEN btnBg = _RGB32(14, 116, 144): btnFg = _RGB32(255, 255, 255)
        IF i = 10 AND EdFullScreen THEN btnBg = _RGB32(109, 40, 217): btnFg = _RGB32(255, 255, 255)
        IF EdMX >= EdToolBtns(i).X AND EdMX <= EdToolBtns(i).X + EdToolBtns(i).W AND EdMY >= 6 AND EdMY <= 35 THEN
            IF btnFg = EdPal.BtnText THEN btnBg = EdPal.BtnHover
        END IF
        LINE (EdToolBtns(i).X, 6)-(EdToolBtns(i).X + EdToolBtns(i).W, 35), btnBg, BF
        LINE (EdToolBtns(i).X, 6)-(EdToolBtns(i).X + EdToolBtns(i).W, 35), EdPal.BtnBorder, B
        GUI_DrawTextClipped EdToolBtns(i).X + 4, 13, EdToolBtns(i).W - 8, RTRIM$(EdToolBtns(i).Label), btnFg, ALIGN_CENTER
    NEXT i

    GUI_DrawTextClipped EdWinW - 260, 13, 248, "QBForm-PE v1.0 (Pure QB64-PE)", EdPal.TextMuted, ALIGN_RIGHT

    ' --- 3. LEFT TOOLBOX PANEL (with Base64-decoded PNG icons!) ---
    LINE (0, ED_TOOLBAR_H)-(ED_TOOLBOX_W - 1, EdWinH - ED_STATUS_H - 1), EdPal.PanelBg, BF
    LINE (ED_TOOLBOX_W - 1, ED_TOOLBAR_H)-(ED_TOOLBOX_W - 1, EdWinH - ED_STATUS_H - 1), EdPal.Border
    GUI_DrawTextClipped 12, ED_TOOLBAR_H + 10, ED_TOOLBOX_W - 24, "TOOLBOX (Base64)", EdPal.TextMuted, ALIGN_LEFT

    DIM ty AS INTEGER, rowFg AS _UNSIGNED LONG
    ty = ED_TOOLBAR_H + 34
    ' Pointer Tool
    IF EdActiveTool = 0 THEN
        LINE (8, ty)-(ED_TOOLBOX_W - 10, ty + 30), EdPal.RowActive, BF
        rowFg = EdPal.RowActiveText
    ELSE
        LINE (8, ty)-(ED_TOOLBOX_W - 10, ty + 30), EdPal.RowBg, BF
        rowFg = EdPal.TextPrimary
    END IF
    GUI_DrawTextClipped 20, ty + 8, ED_TOOLBOX_W - 36, "Pointer (Select)", rowFg, ALIGN_LEFT

    ' 12 Control Tools with Base64-decoded 16x16 icons
    ty = ty + 40
    FOR i = 1 TO 12
        IF EdActiveTool = i THEN
            LINE (8, ty)-(ED_TOOLBOX_W - 10, ty + 30), EdPal.RowActive, BF
            rowFg = EdPal.RowActiveText
        ELSEIF EdMX < ED_TOOLBOX_W AND EdMY >= ty AND EdMY <= ty + 30 THEN
            LINE (8, ty)-(ED_TOOLBOX_W - 10, ty + 30), EdPal.RowHover, BF
            rowFg = EdPal.TextPrimary
        ELSE
            LINE (8, ty)-(ED_TOOLBOX_W - 10, ty + 30), EdPal.RowBg, BF
            rowFg = EdPal.TextPrimary
        END IF
        IF GUI_ToolboxIcon(i) < -1 THEN
            _PUTIMAGE (16, ty + 7), GUI_ToolboxIcon(i)
        END IF
        GUI_DrawTextClipped 40, ty + 8, ED_TOOLBOX_W - 52, EdCtrlNames(i), rowFg, ALIGN_LEFT
        ty = ty + 34
    NEXT i

    ' --- 4. RIGHT PROPERTIES INSPECTOR ---
    DIM px AS INTEGER
    px = EdWinW - ED_PROPS_W
    LINE (px, ED_TOOLBAR_H)-(EdWinW - 1, EdWinH - ED_STATUS_H - 1), EdPal.PanelBg, BF
    LINE (px, ED_TOOLBAR_H)-(px, EdWinH - ED_STATUS_H - 1), EdPal.Border

    IF EdSelectedId = 0 THEN
        GUI_DrawTextClipped px + 12, ED_TOOLBAR_H + 10, ED_PROPS_W - 24, "PROPERTIES :: FORM", EdPal.TextMuted, ALIGN_LEFT
        Ed_DrawPropRow px, 1, "Title", RTRIM$(GUI_Form.Title)
        Ed_DrawPropRow px, 2, "Width", _TRIM$(STR$(GUI_Form.Width))
        Ed_DrawPropRow px, 3, "Height", _TRIM$(STR$(GUI_Form.Height))
        DIM tName AS STRING
        SELECT CASE GUI_Form.ThemeId
            CASE THEME_DARK:    tName = "Dark Modern"
            CASE THEME_LIGHT:   tName = "Light Clean"
            CASE THEME_CLASSIC: tName = "Classic Win95"
        END SELECT
        Ed_DrawPropRow px, 4, "Theme", tName
        Ed_DrawPropRow px, 5, "Resizable", Ed_BoolStr$(GUI_Form.Resizable)
        Ed_DrawPropRow px, 6, "TopMost", Ed_BoolStr$(GUI_Form.TopMost)
    ELSEIF GUI_ValidId%(EdSelectedId) THEN
        GUI_DrawTextClipped px + 12, ED_TOOLBAR_H + 10, ED_PROPS_W - 24, "PROPERTIES :: " + UCASE$(EdCtrlNames(GUI_Controls(EdSelectedId).CtrlType)), EdPal.RowActive, ALIGN_LEFT
        Ed_DrawPropRow px, 1, "Name", RTRIM$(GUI_Controls(EdSelectedId).Name)
        Ed_DrawPropRow px, 2, "Text", GUI_CtrlText(EdSelectedId)
        Ed_DrawPropRow px, 3, "X", _TRIM$(STR$(GUI_Controls(EdSelectedId).X))
        Ed_DrawPropRow px, 4, "Y", _TRIM$(STR$(GUI_Controls(EdSelectedId).Y))
        Ed_DrawPropRow px, 5, "Width", _TRIM$(STR$(GUI_Controls(EdSelectedId).W))
        Ed_DrawPropRow px, 6, "Height", _TRIM$(STR$(GUI_Controls(EdSelectedId).H))
        Ed_DrawPropRow px, 7, "Value", _TRIM$(STR$(GUI_Controls(EdSelectedId).Value))
        Ed_DrawPropRow px, 8, "MinVal", _TRIM$(STR$(GUI_Controls(EdSelectedId).MinVal))
        Ed_DrawPropRow px, 9, "MaxVal", _TRIM$(STR$(GUI_Controls(EdSelectedId).MaxVal))
        Ed_DrawPropRow px, 10, "GroupId", _TRIM$(STR$(GUI_Controls(EdSelectedId).GroupId))
        Ed_DrawPropRow px, 11, "Items (|)", GUI_CtrlItems(EdSelectedId)
        Ed_DrawPropRow px, 12, "Visible", Ed_BoolStr$(GUI_Controls(EdSelectedId).Visible)
        Ed_DrawPropRow px, 13, "Enabled", Ed_BoolStr$(GUI_Controls(EdSelectedId).Enabled)
        Ed_DrawPropRow px, 14, "Checked", Ed_BoolStr$(GUI_Controls(EdSelectedId).Checked)
        Ed_DrawPropRow px, 15, "Password", Ed_BoolStr$(GUI_Controls(EdSelectedId).PasswordMode)
    END IF

    ' --- 5. BOTTOM STATUS BAR ---
    DIM sy AS INTEGER
    sy = EdWinH - ED_STATUS_H
    LINE (0, sy)-(EdWinW - 1, EdWinH - 1), EdPal.StatusBg, BF
    LINE (0, sy)-(EdWinW - 1, sy), EdPal.Border
    GUI_DrawTextClipped 12, sy + 6, EdWinW - 300, EdStatusMsg, EdPal.TextPrimary, ALIGN_LEFT

    DIM rightInfo AS STRING
    rightInfo = "Form: " + _TRIM$(STR$(GUI_Form.Width)) + "x" + _TRIM$(STR$(GUI_Form.Height)) + " | Controls: " + _TRIM$(STR$(Ed_CountActiveControls%))
    GUI_DrawTextClipped EdWinW - 280, sy + 6, 268, rightInfo, EdPal.TextMuted, ALIGN_RIGHT

    ' --- 6. FLOATING FORM & CODE EDITOR WINDOWS (drawn last so they float on top of ANY panel!) ---
    IF EdShowCodeWin AND EdCodeTab = 1 THEN Ed_RebuildFrmPreview

    IF EdTopWindow = 1 AND EdShowCodeWin THEN
        Ed_DrawFormWindow
        Ed_DrawCodeWindow
    ELSE
        IF EdShowCodeWin THEN Ed_DrawCodeWindow
        Ed_DrawFormWindow
    END IF
END SUB

SUB Ed_DrawFormWindow
    DIM gx AS INTEGER, gy AS INTEGER
    ' Drop shadow
    LINE (EdFormX + 6, EdFormY - ED_TITLEBAR_H + 6)-(EdFormX + GUI_Form.Width + 6, EdFormY + GUI_Form.Height + 6), EdPal.ShadowCol, BF

    ' Simulated Titlebar
    DIM tbCol AS _UNSIGNED LONG
    IF EdPreviewMode THEN
        tbCol = _RGB32(22, 163, 74)
    ELSEIF EdTopWindow = 0 OR NOT EdShowCodeWin THEN
        tbCol = _RGB32(37, 99, 235)
    ELSE
        tbCol = _RGB32(45, 65, 110)
    END IF
    LINE (EdFormX, EdFormY - ED_TITLEBAR_H)-(EdFormX + GUI_Form.Width - 1, EdFormY - 1), tbCol, BF
    GUI_DrawTextClipped EdFormX + 10, EdFormY - ED_TITLEBAR_H + 6, GUI_Form.Width - 64, RTRIM$(GUI_Form.Title), _RGB32(255, 255, 255), ALIGN_LEFT
    ' Window close button mock
    LINE (EdFormX + GUI_Form.Width - 24, EdFormY - ED_TITLEBAR_H + 6)-(EdFormX + GUI_Form.Width - 8, EdFormY - 7), _RGB32(239, 68, 68), BF
    GUI_DrawTextClipped EdFormX + GUI_Form.Width - 24, EdFormY - ED_TITLEBAR_H + 6, 16, "X", _RGB32(255, 255, 255), ALIGN_CENTER

    ' Render the actual QBForm-PE Form & all its controls!
    GUI_Render EdFormX, EdFormY

    ' Grid overlay inside Form (Design Mode only)
    IF NOT EdPreviewMode AND EdSnapGrid THEN
        FOR gy = EdGridSize TO GUI_Form.Height - 1 STEP EdGridSize * 2
            FOR gx = EdGridSize TO GUI_Form.Width - 1 STEP EdGridSize * 2
                PSET (EdFormX + gx, EdFormY + gy), _RGBA32(148, 163, 184, 70)
            NEXT gx
        NEXT gy
    END IF

    ' Form outer border
    LINE (EdFormX - 1, EdFormY - ED_TITLEBAR_H - 1)-(EdFormX + GUI_Form.Width, EdFormY + GUI_Form.Height), EdPal.BtnBorder, B

    ' Form SE resize grip (Design Mode)
    IF NOT EdPreviewMode THEN
        Ed_DrawHandle EdFormX + GUI_Form.Width, EdFormY + GUI_Form.Height, _RGB32(250, 204, 21)
    END IF

    ' Selection outline & 8 resize handles on selected control (Design Mode)
    IF NOT EdPreviewMode AND EdSelectedId > 0 AND GUI_ValidId%(EdSelectedId) THEN
        DIM sx1 AS INTEGER, sy1 AS INTEGER, sx2 AS INTEGER, sy2 AS INTEGER, sxm AS INTEGER, sym AS INTEGER
        sx1 = EdFormX + GUI_Controls(EdSelectedId).X
        sy1 = EdFormY + GUI_Controls(EdSelectedId).Y
        sx2 = sx1 + GUI_Controls(EdSelectedId).W
        sy2 = sy1 + GUI_Controls(EdSelectedId).H
        sxm = (sx1 + sx2) \ 2
        sym = (sy1 + sy2) \ 2

        LINE (sx1 - 1, sy1 - 1)-(sx2 + 1, sy2 + 1), _RGB32(56, 189, 248), B
        Ed_DrawHandle sx1, sy1, _RGB32(56, 189, 248)
        Ed_DrawHandle sxm, sy1, _RGB32(56, 189, 248)
        Ed_DrawHandle sx2, sy1, _RGB32(56, 189, 248)
        Ed_DrawHandle sx2, sym, _RGB32(56, 189, 248)
        Ed_DrawHandle sx2, sy2, _RGB32(56, 189, 248)
        Ed_DrawHandle sxm, sy2, _RGB32(56, 189, 248)
        Ed_DrawHandle sx1, sy2, _RGB32(56, 189, 248)
        Ed_DrawHandle sx1, sym, _RGB32(56, 189, 248)
    END IF
END SUB

SUB Ed_DrawHandle (cx AS INTEGER, cy AS INTEGER, col AS _UNSIGNED LONG)
    LINE (cx - 4, cy - 4)-(cx + 4, cy + 4), col, BF
    LINE (cx - 4, cy - 4)-(cx + 4, cy + 4), _RGB32(15, 23, 42), B
END SUB

SUB Ed_DrawPropRow (px AS INTEGER, rowIdx AS INTEGER, propLabel AS STRING, propVal AS STRING)
    DIM ry AS INTEGER
    ry = ED_TOOLBAR_H + 34 + (rowIdx - 1) * 28
    LINE (px + 8, ry)-(EdWinW - 10, ry + 25), EdPal.RowBg, BF
    GUI_DrawTextClipped px + 14, ry + 5, 86, propLabel, EdPal.TextMuted, ALIGN_LEFT

    IF EdEditPropIdx = rowIdx THEN
        LINE (px + 104, ry + 1)-(EdWinW - 12, ry + 24), EdPal.InputEditBg, BF
        LINE (px + 104, ry + 1)-(EdWinW - 12, ry + 24), _RGB32(59, 130, 246), B
        GUI_DrawTextClipped px + 109, ry + 5, ED_PROPS_W - 126, EdEditBuf + "_", EdPal.TextPrimary, ALIGN_LEFT
    ELSE
        LINE (px + 104, ry + 1)-(EdWinW - 12, ry + 24), EdPal.InputBg, BF
        GUI_DrawTextClipped px + 109, ry + 5, ED_PROPS_W - 126, propVal, EdPal.TextPrimary, ALIGN_LEFT
    END IF
END SUB

FUNCTION Ed_BoolStr$ (v AS INTEGER)
    IF v <> 0 THEN Ed_BoolStr$ = "TRUE" ELSE Ed_BoolStr$ = "FALSE"
END FUNCTION

FUNCTION Ed_CountActiveControls%
    DIM i AS INTEGER, c AS INTEGER
    c = 0
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN c = c + 1
    NEXT i
    Ed_CountActiveControls% = c
END FUNCTION

' =============================================================================
' FLOATING QB64-PE IDE CODE EDITOR (INTERACTIVE EDITING + SYNTAX HIGHLIGHTING)
' =============================================================================
SUB Ed_AddBasLine (txt AS STRING)
    IF EdBasLineCount < ED_MAX_BAS_LINES THEN
        EdBasLineCount = EdBasLineCount + 1
        EdBasLines(EdBasLineCount) = txt
    END IF
END SUB

SUB Ed_AddFrmLine (txt AS STRING)
    IF EdFrmLineCount < 512 THEN
        EdFrmLineCount = EdFrmLineCount + 1
        EdFrmLines(EdFrmLineCount) = txt
    END IF
END SUB

SUB Ed_GenerateDefaultBasCode
    EdBasLineCount = 0
    DIM stem AS STRING, i AS INTEGER
    IF LEN(EdCurrentFile) > 0 THEN stem = Ed_BaseName$(EdCurrentFile) ELSE stem = "my_app"

    Ed_AddBasLine "' ============================================================="
    Ed_AddBasLine "' " + stem + ".bas - Created by QBForm-PE Built-In IDE"
    Ed_AddBasLine "' Write your application logic in the event handlers below."
    Ed_AddBasLine "' ============================================================="
    Ed_AddBasLine "OPTION _EXPLICIT"
    Ed_AddBasLine ""
    Ed_AddBasLine "'$INCLUDE:'" + stem + ".bi'"
    Ed_AddBasLine ""
    Ed_AddBasLine "' --- Start Application ---"
    Ed_AddBasLine "Form_Init"
    Ed_AddBasLine "GUI_Run"
    Ed_AddBasLine "SYSTEM"
    Ed_AddBasLine ""
    Ed_AddBasLine "' ============================================================="
    Ed_AddBasLine "' EVENT HANDLERS (Edit your code right here!)"
    Ed_AddBasLine "' ============================================================="
    Ed_AddBasLine "SUB GUI_OnLoad"
    Ed_AddBasLine "    ' Runs once when the window opens"
    Ed_AddBasLine "END SUB"
    Ed_AddBasLine ""
    Ed_AddBasLine "SUB GUI_OnClick (ctrlId AS INTEGER)"
    Ed_AddBasLine "    SELECT CASE ctrlId"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            IF GUI_Controls(i).CtrlType = CTRL_BUTTON OR GUI_Controls(i).CtrlType = CTRL_CHECKBOX OR GUI_Controls(i).CtrlType = CTRL_TOGGLE OR GUI_Controls(i).CtrlType = CTRL_RADIOBUTTON OR GUI_Controls(i).CtrlType = CTRL_LISTBOX THEN
                Ed_AddBasLine "        CASE " + RTRIM$(GUI_Controls(i).Name)
                Ed_AddBasLine "            ' Handle click for " + RTRIM$(GUI_Controls(i).Name)
            END IF
        END IF
    NEXT i
    Ed_AddBasLine "    END SELECT"
    Ed_AddBasLine "END SUB"
    Ed_AddBasLine ""
    Ed_AddBasLine "SUB GUI_OnChange (ctrlId AS INTEGER)"
    Ed_AddBasLine "    SELECT CASE ctrlId"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            IF GUI_Controls(i).CtrlType = CTRL_TEXTBOX OR GUI_Controls(i).CtrlType = CTRL_SLIDER OR GUI_Controls(i).CtrlType = CTRL_DROPDOWN OR GUI_Controls(i).CtrlType = CTRL_LISTBOX THEN
                Ed_AddBasLine "        CASE " + RTRIM$(GUI_Controls(i).Name)
                Ed_AddBasLine "            ' Handle change for " + RTRIM$(GUI_Controls(i).Name)
            END IF
        END IF
    NEXT i
    Ed_AddBasLine "    END SELECT"
    Ed_AddBasLine "END SUB"
    Ed_AddBasLine ""
    Ed_AddBasLine "SUB GUI_OnKeyPress (ctrlId AS INTEGER, keyCode AS LONG)"
    Ed_AddBasLine "    DIM unusedId AS INTEGER, unusedKey AS LONG"
    Ed_AddBasLine "    unusedId = ctrlId: unusedKey = keyCode"
    Ed_AddBasLine "END SUB"
    Ed_AddBasLine ""
    Ed_AddBasLine "SUB GUI_OnClose (cancel AS INTEGER)"
    Ed_AddBasLine "    cancel = 0"
    Ed_AddBasLine "END SUB"
    Ed_AddBasLine ""
    Ed_AddBasLine "'$INCLUDE:'" + stem + ".frm'"

    EdBasDirty = 0
    EdCodeSelActive = 0
    EdCodeErrLine = 0
    EdCodeErrMsg = "OK"
    EdCodeCurLine = 18
    IF EdCodeCurLine > EdBasLineCount THEN EdCodeCurLine = 1
    EdCodeCurCol = 4
    IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
END SUB

SUB Ed_RebuildFrmPreview
    EdFrmLineCount = 0
    DIM stem AS STRING, i AS INTEGER
    IF LEN(EdCurrentFile) > 0 THEN stem = Ed_BaseName$(EdCurrentFile) ELSE stem = "my_app"

    DIM b64 AS STRING, posIdx AS LONG, chunk AS STRING
    b64 = GUI_SaveFormB64$
    Ed_AddFrmLine "' ============================================================="
    Ed_AddFrmLine "' " + stem + ".frm - Auto-Generated Form & Base64 Controls"
    Ed_AddFrmLine "' ============================================================="
    Ed_AddFrmLine "$INCLUDEONCE"
    Ed_AddFrmLine ""
    Ed_AddFrmLine "' --- Control Handle Declarations (in " + stem + ".bi) ---"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            Ed_AddFrmLine "DIM SHARED " + RTRIM$(GUI_Controls(i).Name) + " AS INTEGER"
        END IF
    NEXT i
    Ed_AddFrmLine ""
    Ed_AddFrmLine "SUB Form_Init"
    Ed_AddFrmLine "    DIM FORM_B64 AS STRING"
    Ed_AddFrmLine "    FORM_B64 = " + CHR$(34) + CHR$(34)
    posIdx = 1
    DO WHILE posIdx <= LEN(b64)
        chunk = MID$(b64, posIdx, 60)
        Ed_AddFrmLine "    FORM_B64 = FORM_B64 + " + CHR$(34) + chunk + CHR$(34)
        posIdx = posIdx + 60
    LOOP
    Ed_AddFrmLine ""
    Ed_AddFrmLine "    GUI_Init " + _TRIM$(STR$(GUI_Form.ThemeId))
    Ed_AddFrmLine "    GUI_LoadFormB64 FORM_B64, -1"
    Ed_AddFrmLine ""
    Ed_AddFrmLine "    ' Bind named control handles"
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            Ed_AddFrmLine "    " + RTRIM$(GUI_Controls(i).Name) + " = GUI_FindControl%(" + CHR$(34) + RTRIM$(GUI_Controls(i).Name) + CHR$(34) + ")"
        END IF
    NEXT i
    Ed_AddFrmLine "END SUB"
END SUB

' Insert a missing CASE <ctrlName> inside SUB GUI_OnClick or SUB GUI_OnChange non-destructively
FUNCTION Ed_EnsureCaseInSub% (subPrefix AS STRING, ctrlName AS STRING, commentTxt AS STRING)
    DIM i AS INTEGER, j AS INTEGER, inSub AS INTEGER, endSelLine AS INTEGER
    DIM uLine AS STRING, targetCase AS STRING
    targetCase = "CASE " + UCASE$(ctrlName)
    inSub = 0
    endSelLine = 0

    FOR i = 1 TO EdBasLineCount
        uLine = UCASE$(LTRIM$(RTRIM$(EdBasLines(i))))
        IF LEFT$(uLine, LEN(subPrefix)) = UCASE$(subPrefix) THEN
            inSub = -1
        ELSEIF inSub THEN
            IF uLine = targetCase THEN
                IF i + 1 <= EdBasLineCount THEN Ed_EnsureCaseInSub% = i + 1 ELSE Ed_EnsureCaseInSub% = i
                EXIT FUNCTION
            ELSEIF uLine = "END SELECT" AND endSelLine = 0 THEN
                endSelLine = i
            ELSEIF uLine = "END SUB" THEN
                EXIT FOR
            END IF
        END IF
    NEXT i

    IF endSelLine > 0 AND EdBasLineCount + 2 <= ED_MAX_BAS_LINES THEN
        FOR j = EdBasLineCount TO endSelLine STEP -1
            EdBasLines(j + 2) = EdBasLines(j)
        NEXT j
        EdBasLineCount = EdBasLineCount + 2
        EdBasLines(endSelLine) = "        CASE " + ctrlName
        EdBasLines(endSelLine + 1) = "            ' " + commentTxt
        EdBasDirty = -1
        Ed_EnsureCaseInSub% = endSelLine + 1
    ELSE
        Ed_EnsureCaseInSub% = 1
    END IF
END FUNCTION

SUB Ed_SyncMissingHandlers
    IF EdBasLineCount = 0 THEN Ed_GenerateDefaultBasCode
    Ed_PushUndo
    DIM i AS INTEGER, added AS INTEGER, ln AS INTEGER, cname AS STRING, beforeCount AS INTEGER
    beforeCount = EdBasLineCount
    FOR i = 1 TO GUI_CtrlCount
        IF GUI_Controls(i).InUse THEN
            cname = RTRIM$(GUI_Controls(i).Name)
            IF GUI_Controls(i).CtrlType = CTRL_BUTTON OR GUI_Controls(i).CtrlType = CTRL_CHECKBOX OR GUI_Controls(i).CtrlType = CTRL_TOGGLE OR GUI_Controls(i).CtrlType = CTRL_RADIOBUTTON OR GUI_Controls(i).CtrlType = CTRL_LISTBOX THEN
                ln = Ed_EnsureCaseInSub%("SUB GUI_ONCLICK", cname, "Handle click for " + cname)
            END IF
            IF GUI_Controls(i).CtrlType = CTRL_TEXTBOX OR GUI_Controls(i).CtrlType = CTRL_SLIDER OR GUI_Controls(i).CtrlType = CTRL_DROPDOWN OR GUI_Controls(i).CtrlType = CTRL_LISTBOX THEN
                ln = Ed_EnsureCaseInSub%("SUB GUI_ONCHANGE", cname, "Handle change for " + cname)
            END IF
        END IF
    NEXT i
    added = (EdBasLineCount - beforeCount) \ 2
    EdCodeTab = 0
    IF added > 0 THEN
        EdStatusMsg = "Synced " + _TRIM$(STR$(added)) + " new control handler(s) into .bas (existing code preserved)"
    ELSE
        EdStatusMsg = "All Form controls already have handlers in .bas"
    END IF
END SUB

SUB Ed_JumpToControlHandler (ctrlId AS INTEGER)
    IF ctrlId <= 0 THEN EXIT SUB
    IF NOT GUI_ValidId%(ctrlId) THEN EXIT SUB
    IF EdBasLineCount = 0 THEN Ed_GenerateDefaultBasCode

    DIM cname AS STRING, ctype AS INTEGER, targetLine AS INTEGER
    cname = RTRIM$(GUI_Controls(ctrlId).Name)
    ctype = GUI_Controls(ctrlId).CtrlType

    Ed_PushUndo
    IF ctype = CTRL_TEXTBOX OR ctype = CTRL_SLIDER OR ctype = CTRL_DROPDOWN THEN
        targetLine = Ed_EnsureCaseInSub%("SUB GUI_ONCHANGE", cname, "Handle change for " + cname)
    ELSE
        targetLine = Ed_EnsureCaseInSub%("SUB GUI_ONCLICK", cname, "Handle click for " + cname)
    END IF

    EdShowCodeWin = -1
    EdToolBtns(9).Label = "Code: ON"
    EdTopWindow = 1
    EdCodeTab = 0
    EdCodeFocused = -1
    EdCodeSelActive = 0
    EdCodeCurLine = targetLine
    EdCodeCurCol = LEN(EdBasLines(targetLine))
    EdCodeBlinkTimer = TIMER
    Ed_EnsureCodeCursorVisible
    EdStatusMsg = "Jumped to handler for " + cname + " (Ln " + _TRIM$(STR$(targetLine)) + ")"
END SUB

' =============================================================================
' BUILT-IN IDE: UNDO, SELECTION, CLIPBOARD, FIND, AUTO-FORMAT
' =============================================================================
SUB Ed_PushUndo
    DIM i AS INTEGER, snap AS STRING
    snap = ""
    FOR i = 1 TO EdBasLineCount
        IF i > 1 THEN snap = snap + CHR$(10)
        snap = snap + EdBasLines(i)
    NEXT i
    IF EdUndoCount < 16 THEN
        EdUndoCount = EdUndoCount + 1
    ELSE
        FOR i = 1 TO 15
            EdUndoBuf(i) = EdUndoBuf(i + 1)
            EdUndoLine(i) = EdUndoLine(i + 1)
            EdUndoCol(i) = EdUndoCol(i + 1)
        NEXT i
    END IF
    EdUndoBuf(EdUndoCount) = snap
    EdUndoLine(EdUndoCount) = EdCodeCurLine
    EdUndoCol(EdUndoCount) = EdCodeCurCol
END SUB

SUB Ed_DoUndo
    IF EdUndoCount <= 0 THEN
        EdStatusMsg = "Nothing to undo"
        EXIT SUB
    END IF
    DIM snap AS STRING, posStart AS LONG, nlPos AS LONG
    snap = EdUndoBuf(EdUndoCount)
    EdCodeCurLine = EdUndoLine(EdUndoCount)
    EdCodeCurCol = EdUndoCol(EdUndoCount)
    EdUndoCount = EdUndoCount - 1

    EdBasLineCount = 0
    posStart = 1
    DO
        nlPos = INSTR(posStart, snap, CHR$(10))
        IF nlPos = 0 THEN
            Ed_AddBasLine MID$(snap, posStart)
            EXIT DO
        ELSE
            Ed_AddBasLine MID$(snap, posStart, nlPos - posStart)
            posStart = nlPos + 1
        END IF
    LOOP
    IF EdBasLineCount = 0 THEN EdBasLineCount = 1: EdBasLines(1) = ""
    IF EdCodeCurLine > EdBasLineCount THEN EdCodeCurLine = EdBasLineCount
    IF EdCodeCurLine < 1 THEN EdCodeCurLine = 1
    IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
    EdCodeSelActive = 0
    EdBasDirty = -1
    Ed_EnsureCodeCursorVisible
    EdStatusMsg = "Undo (" + _TRIM$(STR$(EdUndoCount)) + " step(s) left)"
END SUB

FUNCTION Ed_HasSelection%
    IF EdCodeSelActive THEN
        IF EdCodeSelStartLine <> EdCodeSelEndLine OR EdCodeSelStartCol <> EdCodeSelEndCol THEN
            Ed_HasSelection% = -1
            EXIT FUNCTION
        END IF
    END IF
    Ed_HasSelection% = 0
END FUNCTION

SUB Ed_NormalizeSelection (sL AS INTEGER, sC AS INTEGER, eL AS INTEGER, eC AS INTEGER)
    sL = EdCodeSelStartLine: sC = EdCodeSelStartCol
    eL = EdCodeSelEndLine:   eC = EdCodeSelEndCol
    IF sL > eL OR (sL = eL AND sC > eC) THEN
        SWAP sL, eL
        SWAP sC, eC
    END IF
END SUB

FUNCTION Ed_GetSelectedText$
    IF NOT Ed_HasSelection% THEN
        Ed_GetSelectedText$ = ""
        EXIT FUNCTION
    END IF
    DIM sL AS INTEGER, sC AS INTEGER, eL AS INTEGER, eC AS INTEGER, i AS INTEGER, outStr AS STRING
    Ed_NormalizeSelection sL, sC, eL, eC
    IF sL = eL THEN
        Ed_GetSelectedText$ = MID$(EdBasLines(sL), sC + 1, eC - sC)
        EXIT FUNCTION
    END IF
    outStr = MID$(EdBasLines(sL), sC + 1)
    FOR i = sL + 1 TO eL - 1
        outStr = outStr + CHR$(13) + CHR$(10) + EdBasLines(i)
    NEXT i
    outStr = outStr + CHR$(13) + CHR$(10) + LEFT$(EdBasLines(eL), eC)
    Ed_GetSelectedText$ = outStr
END FUNCTION

SUB Ed_DeleteSelection
    IF NOT Ed_HasSelection% THEN EXIT SUB
    DIM sL AS INTEGER, sC AS INTEGER, eL AS INTEGER, eC AS INTEGER, removed AS INTEGER, i AS INTEGER
    Ed_NormalizeSelection sL, sC, eL, eC
    IF sL = eL THEN
        EdBasLines(sL) = LEFT$(EdBasLines(sL), sC) + MID$(EdBasLines(sL), eC + 1)
    ELSE
        EdBasLines(sL) = LEFT$(EdBasLines(sL), sC) + MID$(EdBasLines(eL), eC + 1)
        removed = eL - sL
        FOR i = sL + 1 TO EdBasLineCount - removed
            EdBasLines(i) = EdBasLines(i + removed)
        NEXT i
        FOR i = EdBasLineCount - removed + 1 TO EdBasLineCount
            EdBasLines(i) = ""
        NEXT i
        EdBasLineCount = EdBasLineCount - removed
    END IF
    EdCodeCurLine = sL
    EdCodeCurCol = sC
    EdCodeSelActive = 0
    EdBasDirty = -1
END SUB

SUB Ed_InsertText (rawTxt AS STRING)
    IF LEN(rawTxt) = 0 THEN EXIT SUB
    ' Normalize CRLF / CR to LF
    DIM txt AS STRING, i AS LONG, ch AS STRING
    txt = ""
    FOR i = 1 TO LEN(rawTxt)
        ch = MID$(rawTxt, i, 1)
        IF ch = CHR$(13) THEN
            IF i < LEN(rawTxt) THEN
                IF MID$(rawTxt, i + 1, 1) = CHR$(10) THEN i = i + 1
            END IF
            txt = txt + CHR$(10)
        ELSEIF ch = CHR$(9) THEN
            txt = txt + "    "
        ELSEIF ASC(ch) >= 32 OR ch = CHR$(10) THEN
            txt = txt + ch
        END IF
    NEXT i

    DIM posStart AS LONG, nlPos AS LONG, lineSeg AS STRING
    DIM leftPart AS STRING, rightPart AS STRING, j AS INTEGER
    posStart = 1
    DO
        nlPos = INSTR(posStart, txt, CHR$(10))
        IF nlPos = 0 THEN
            lineSeg = MID$(txt, posStart)
            EdBasLines(EdCodeCurLine) = LEFT$(EdBasLines(EdCodeCurLine), EdCodeCurCol) + lineSeg + MID$(EdBasLines(EdCodeCurLine), EdCodeCurCol + 1)
            EdCodeCurCol = EdCodeCurCol + LEN(lineSeg)
            EXIT DO
        ELSE
            lineSeg = MID$(txt, posStart, nlPos - posStart)
            leftPart = LEFT$(EdBasLines(EdCodeCurLine), EdCodeCurCol) + lineSeg
            rightPart = MID$(EdBasLines(EdCodeCurLine), EdCodeCurCol + 1)
            IF EdBasLineCount < ED_MAX_BAS_LINES THEN
                FOR j = EdBasLineCount TO EdCodeCurLine + 1 STEP -1
                    EdBasLines(j + 1) = EdBasLines(j)
                NEXT j
                EdBasLineCount = EdBasLineCount + 1
                EdBasLines(EdCodeCurLine) = leftPart
                EdCodeCurLine = EdCodeCurLine + 1
                EdBasLines(EdCodeCurLine) = rightPart
                EdCodeCurCol = 0
            END IF
            posStart = nlPos + 1
        END IF
    LOOP
    EdBasDirty = -1
END SUB

SUB Ed_CodeSelectAtPoint (mx AS INTEGER, my AS INTEGER)
    DIM bodyTop AS INTEGER, ln AS INTEGER, col AS INTEGER
    IF EdCodeFindOpen THEN bodyTop = EdCodeY + 52 ELSE bodyTop = EdCodeY + 26
    ln = EdCodeScroll + ((my - (bodyTop + 4)) \ 18) + 1
    IF ln < 1 THEN ln = 1
    IF ln > EdBasLineCount THEN ln = EdBasLineCount
    IF ln < 1 THEN ln = 1
    col = EdCodeScrollX + ((mx - (EdCodeX + 45) + 4) \ 8)
    IF col < 0 THEN col = 0
    IF col > LEN(EdBasLines(ln)) THEN col = LEN(EdBasLines(ln))
    EdCodeCurLine = ln
    EdCodeCurCol = col
    EdCodeSelEndLine = ln
    EdCodeSelEndCol = col
    IF EdCodeSelStartLine <> ln OR EdCodeSelStartCol <> col THEN
        EdCodeSelActive = -1
    ELSE
        EdCodeSelActive = 0
    END IF
    Ed_EnsureCodeCursorVisible
END SUB

SUB Ed_FindNextMatch
    IF LEN(EdCodeFindQuery) = 0 THEN EXIT SUB
    DIM uq AS STRING, i AS INTEGER, startL AS INTEGER, startC AS INTEGER, p AS INTEGER
    uq = UCASE$(EdCodeFindQuery)
    startL = EdCodeCurLine
    startC = EdCodeCurCol + 2
    FOR i = startL TO EdBasLineCount
        p = INSTR(startC, UCASE$(EdBasLines(i)), uq)
        IF p > 0 THEN
            EdCodeCurLine = i
            EdCodeCurCol = p - 1 + LEN(EdCodeFindQuery)
            EdCodeSelStartLine = i
            EdCodeSelStartCol = p - 1
            EdCodeSelEndLine = i
            EdCodeSelEndCol = p - 1 + LEN(EdCodeFindQuery)
            EdCodeSelActive = -1
            Ed_EnsureCodeCursorVisible
            EdStatusMsg = "Found '" + EdCodeFindQuery + "' on line " + _TRIM$(STR$(i))
            EXIT SUB
        END IF
        startC = 1
    NEXT i
    ' Wrap around from top
    FOR i = 1 TO startL
        p = INSTR(1, UCASE$(EdBasLines(i)), uq)
        IF p > 0 THEN
            EdCodeCurLine = i
            EdCodeCurCol = p - 1 + LEN(EdCodeFindQuery)
            EdCodeSelStartLine = i
            EdCodeSelStartCol = p - 1
            EdCodeSelEndLine = i
            EdCodeSelEndCol = p - 1 + LEN(EdCodeFindQuery)
            EdCodeSelActive = -1
            Ed_EnsureCodeCursorVisible
            EdStatusMsg = "Found '" + EdCodeFindQuery + "' on line " + _TRIM$(STR$(i)) + " (wrapped)"
            EXIT SUB
        END IF
    NEXT i
    EdStatusMsg = "Not found: '" + EdCodeFindQuery + "'"
END SUB

' Auto-uppercase QB64-PE keywords outside string literals & comments (just like QB64-PE IDE!)
FUNCTION Ed_AutoCaseLine$ (rawLine AS STRING)
    DIM n AS INTEGER, i AS INTEGER, outStr AS STRING, ch AS STRING
    DIM qEnd AS INTEGER, wStart AS INTEGER, tok AS STRING, uTok AS STRING
    n = LEN(rawLine)
    outStr = ""
    i = 1
    DO WHILE i <= n
        ch = MID$(rawLine, i, 1)
        IF ch = "'" THEN
            outStr = outStr + MID$(rawLine, i)
            EXIT DO
        ELSEIF ch = CHR$(34) THEN
            qEnd = INSTR(i + 1, rawLine, CHR$(34))
            IF qEnd = 0 THEN qEnd = n
            outStr = outStr + MID$(rawLine, i, qEnd - i + 1)
            i = qEnd + 1
        ELSEIF (ch >= "A" AND ch <= "Z") OR (ch >= "a" AND ch <= "z") OR ch = "_" THEN
            wStart = i
            DO WHILE i <= n
                ch = MID$(rawLine, i, 1)
                IF (ch >= "A" AND ch <= "Z") OR (ch >= "a" AND ch <= "z") OR (ch >= "0" AND ch <= "9") OR ch = "_" OR ch = "$" OR ch = "%" OR ch = "&" OR ch = "#" THEN
                    i = i + 1
                ELSE
                    EXIT DO
                END IF
            LOOP
            tok = MID$(rawLine, wStart, i - wStart)
            uTok = UCASE$(tok)
            IF Ed_IsQBKeyword%(uTok) THEN
                outStr = outStr + uTok
            ELSE
                outStr = outStr + tok
            END IF
        ELSE
            outStr = outStr + ch
            i = i + 1
        END IF
    LOOP
    Ed_AutoCaseLine$ = outStr
END FUNCTION

SUB Ed_FormatAllBasCode
    IF EdBasLineCount <= 0 THEN EXIT SUB
    Ed_PushUndo
    DIM i AS INTEGER, indentLvl AS INTEGER, inSelect AS INTEGER
    DIM trimmed AS STRING, uTrim AS STRING, curLvl AS INTEGER
    indentLvl = 0
    inSelect = 0

    FOR i = 1 TO EdBasLineCount
        trimmed = LTRIM$(RTRIM$(EdBasLines(i)))
        IF LEN(trimmed) = 0 THEN
            EdBasLines(i) = ""
        ELSE
            trimmed = Ed_AutoCaseLine$(trimmed)
            uTrim = UCASE$(trimmed)

            ' Outdent closing / mid-block statements before writing this line
            IF LEFT$(uTrim, 7) = "END SUB" OR LEFT$(uTrim, 12) = "END FUNCTION" OR LEFT$(uTrim, 8) = "END TYPE" THEN
                indentLvl = 0
                inSelect = 0
            ELSEIF LEFT$(uTrim, 10) = "END SELECT" THEN
                IF inSelect THEN indentLvl = indentLvl - 1: inSelect = 0
                indentLvl = indentLvl - 1
            ELSEIF LEFT$(uTrim, 6) = "END IF" OR LEFT$(uTrim, 5) = "NEXT " OR uTrim = "NEXT" OR LEFT$(uTrim, 5) = "LOOP " OR uTrim = "LOOP" OR uTrim = "WEND" THEN
                indentLvl = indentLvl - 1
            ELSEIF LEFT$(uTrim, 5) = "ELSE " OR uTrim = "ELSE" OR LEFT$(uTrim, 7) = "ELSEIF " THEN
                indentLvl = indentLvl - 1
            ELSEIF LEFT$(uTrim, 5) = "CASE " THEN
                IF inSelect THEN indentLvl = indentLvl - 1
            END IF
            IF indentLvl < 0 THEN indentLvl = 0

            curLvl = indentLvl
            EdBasLines(i) = SPACE$(curLvl * 4) + trimmed

            ' Indent following lines for block-opening statements
            IF LEFT$(uTrim, 4) = "SUB " OR LEFT$(uTrim, 9) = "FUNCTION " OR LEFT$(uTrim, 5) = "TYPE " THEN
                indentLvl = indentLvl + 1
            ELSEIF LEFT$(uTrim, 11) = "SELECT CASE" THEN
                indentLvl = indentLvl + 1
                inSelect = 0
            ELSEIF LEFT$(uTrim, 5) = "CASE " THEN
                indentLvl = indentLvl + 1
                inSelect = -1
            ELSEIF LEFT$(uTrim, 3) = "IF " AND RIGHT$(uTrim, 4) = "THEN" THEN
                indentLvl = indentLvl + 1
            ELSEIF LEFT$(uTrim, 7) = "ELSEIF " AND RIGHT$(uTrim, 4) = "THEN" THEN
                indentLvl = indentLvl + 1
            ELSEIF uTrim = "ELSE" THEN
                indentLvl = indentLvl + 1
            ELSEIF LEFT$(uTrim, 4) = "FOR " OR uTrim = "DO" OR LEFT$(uTrim, 3) = "DO " OR LEFT$(uTrim, 6) = "WHILE " THEN
                indentLvl = indentLvl + 1
            END IF
        END IF
    NEXT i

    EdBasDirty = -1
    IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
    EdStatusMsg = "Formatted & auto-indented " + _TRIM$(STR$(EdBasLineCount)) + " lines"
END SUB

SUB Ed_EnsureCodeCursorVisible
    DIM bodyH AS INTEGER, visRows AS INTEGER, visCols AS INTEGER
    bodyH = EdCodeH - 54
    IF EdCodeFindOpen THEN bodyH = bodyH - 26
    visRows = bodyH \ 18
    IF visRows < 1 THEN visRows = 1
    IF EdCodeCurLine - 1 < EdCodeScroll THEN
        EdCodeScroll = EdCodeCurLine - 1
    ELSEIF EdCodeCurLine > EdCodeScroll + visRows THEN
        EdCodeScroll = EdCodeCurLine - visRows
    END IF
    IF EdCodeScroll < 0 THEN EdCodeScroll = 0

    visCols = (EdCodeW - 64) \ 8
    IF visCols < 10 THEN visCols = 10
    IF EdCodeCurCol < EdCodeScrollX THEN
        EdCodeScrollX = EdCodeCurCol
    ELSEIF EdCodeCurCol > EdCodeScrollX + visCols - 2 THEN
        EdCodeScrollX = EdCodeCurCol - visCols + 2
    END IF
    IF EdCodeScrollX < 0 THEN EdCodeScrollX = 0
END SUB

SUB Ed_HandleCodeEditorKey (k AS LONG)
    IF EdBasLineCount < 1 THEN
        EdBasLineCount = 1
        EdBasLines(1) = ""
        EdCodeCurLine = 1
        EdCodeCurCol = 0
    END IF
    IF EdCodeCurLine < 1 THEN EdCodeCurLine = 1
    IF EdCodeCurLine > EdBasLineCount THEN EdCodeCurLine = EdBasLineCount
    IF EdCodeCurCol < 0 THEN EdCodeCurCol = 0
    IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))

    ' Inline Find Bar input (Ctrl+F)
    IF EdCodeFindOpen THEN
        SELECT CASE k
            CASE 27
                EdCodeFindOpen = 0
                EdStatusMsg = "Closed Find bar"
            CASE 13
                Ed_FindNextMatch
            CASE 8
                IF LEN(EdCodeFindQuery) > 0 THEN EdCodeFindQuery = LEFT$(EdCodeFindQuery, LEN(EdCodeFindQuery) - 1)
            CASE 32 TO 126
                EdCodeFindQuery = EdCodeFindQuery + CHR$(k)
        END SELECT
        EXIT SUB
    END IF

    DIM ctrlDown AS INTEGER, shiftDown AS INTEGER
    ctrlDown = Win_IsKeyDown%(WIN_VK_CONTROL)
    shiftDown = Win_IsKeyDown%(WIN_VK_SHIFT)

    IF ctrlDown THEN
        SELECT CASE k
            CASE 19, 83, 115: Ed_ActionSave     ' Ctrl+S
            CASE 1, 65, 97                      ' Ctrl+A: Select All
                EdCodeSelStartLine = 1: EdCodeSelStartCol = 0
                EdCodeSelEndLine = EdBasLineCount: EdCodeSelEndCol = LEN(EdBasLines(EdBasLineCount))
                EdCodeCurLine = EdBasLineCount: EdCodeCurCol = EdCodeSelEndCol
                EdCodeSelActive = -1
                EdStatusMsg = "Selected all (" + _TRIM$(STR$(EdBasLineCount)) + " lines)"
            CASE 3, 67, 99                      ' Ctrl+C: Copy
                IF Ed_HasSelection% THEN
                    _CLIPBOARD$ = Ed_GetSelectedText$
                    EdStatusMsg = "Copied selection to clipboard"
                ELSE
                    _CLIPBOARD$ = EdBasLines(EdCodeCurLine) + CHR$(13) + CHR$(10)
                    EdStatusMsg = "Copied current line to clipboard"
                END IF
            CASE 24, 88, 120                    ' Ctrl+X: Cut
                Ed_PushUndo
                IF Ed_HasSelection% THEN
                    _CLIPBOARD$ = Ed_GetSelectedText$
                    Ed_DeleteSelection
                    EdStatusMsg = "Cut selection to clipboard"
                ELSE
                    _CLIPBOARD$ = EdBasLines(EdCodeCurLine) + CHR$(13) + CHR$(10)
                    IF EdBasLineCount > 1 THEN
                        DIM ci AS INTEGER
                        FOR ci = EdCodeCurLine TO EdBasLineCount - 1
                            EdBasLines(ci) = EdBasLines(ci + 1)
                        NEXT ci
                        EdBasLines(EdBasLineCount) = ""
                        EdBasLineCount = EdBasLineCount - 1
                        IF EdCodeCurLine > EdBasLineCount THEN EdCodeCurLine = EdBasLineCount
                        EdCodeCurCol = 0
                    ELSE
                        EdBasLines(1) = ""
                        EdCodeCurCol = 0
                    END IF
                    EdBasDirty = -1
                    EdStatusMsg = "Cut current line to clipboard"
                END IF
            CASE 22, 86, 118                    ' Ctrl+V: Paste
                DIM clipStr AS STRING
                clipStr = _CLIPBOARD$
                IF LEN(clipStr) > 0 THEN
                    Ed_PushUndo
                    IF Ed_HasSelection% THEN Ed_DeleteSelection
                    Ed_InsertText clipStr
                    Ed_EnsureCodeCursorVisible
                    EdStatusMsg = "Pasted from clipboard"
                END IF
            CASE 26, 90, 122                    ' Ctrl+Z: Undo
                Ed_DoUndo
            CASE 6, 70, 102                     ' Ctrl+F: Find
                EdCodeFindOpen = -1
                EdStatusMsg = "Find: type search text and press Enter (Esc to close)"
        END SELECT
        EXIT SUB
    END IF

    ' F5: Compile & Run directly from Built-In IDE!
    IF k = 16128 THEN
        Ed_ActionRunApp
        EXIT SUB
    END IF

    DIM curTxt AS STRING, leftPart AS STRING, rightPart AS STRING, indentStr AS STRING, uLeft AS STRING
    DIM i AS INTEGER, j AS INTEGER, visRows AS INTEGER, isNavKey AS INTEGER
    curTxt = EdBasLines(EdCodeCurLine)
    isNavKey = (k = 19200 OR k = 19712 OR k = 18432 OR k = 20480 OR k = 18176 OR k = 20224 OR k = 18688 OR k = 20736)

    IF isNavKey THEN
        IF shiftDown THEN
            IF NOT EdCodeSelActive THEN
                EdCodeSelStartLine = EdCodeCurLine
                EdCodeSelStartCol = EdCodeCurCol
                EdCodeSelActive = -1
            END IF
        ELSE
            EdCodeSelActive = 0
        END IF
    END IF

    SELECT CASE k
        CASE 27 ' Esc: clear selection or unfocus
            IF Ed_HasSelection% THEN
                EdCodeSelActive = 0
            ELSE
                EdCodeFocused = 0
                EdStatusMsg = "Built-In IDE unfocused"
            END IF
            EXIT SUB

        CASE 13 ' Enter: auto-case finished line + smart block auto-indent
            IF EdBasLineCount < ED_MAX_BAS_LINES THEN
                Ed_PushUndo
                IF Ed_HasSelection% THEN Ed_DeleteSelection
                curTxt = EdBasLines(EdCodeCurLine)
                leftPart = Ed_AutoCaseLine$(LEFT$(curTxt, EdCodeCurCol))
                rightPart = MID$(curTxt, EdCodeCurCol + 1)
                indentStr = ""
                FOR j = 1 TO LEN(leftPart)
                    IF MID$(leftPart, j, 1) = " " THEN indentStr = indentStr + " " ELSE EXIT FOR
                NEXT j
                uLeft = UCASE$(LTRIM$(RTRIM$(leftPart)))
                IF LEFT$(uLeft, 4) = "SUB " OR LEFT$(uLeft, 9) = "FUNCTION " OR LEFT$(uLeft, 5) = "TYPE " OR LEFT$(uLeft, 11) = "SELECT CASE" OR LEFT$(uLeft, 5) = "CASE " OR (LEFT$(uLeft, 3) = "IF " AND RIGHT$(uLeft, 4) = "THEN") OR (LEFT$(uLeft, 7) = "ELSEIF " AND RIGHT$(uLeft, 4) = "THEN") OR uLeft = "ELSE" OR LEFT$(uLeft, 4) = "FOR " OR uLeft = "DO" OR LEFT$(uLeft, 3) = "DO " OR LEFT$(uLeft, 6) = "WHILE " THEN
                    indentStr = indentStr + "    "
                END IF
                FOR i = EdBasLineCount TO EdCodeCurLine + 1 STEP -1
                    EdBasLines(i + 1) = EdBasLines(i)
                NEXT i
                EdBasLineCount = EdBasLineCount + 1
                EdBasLines(EdCodeCurLine) = leftPart
                EdCodeCurLine = EdCodeCurLine + 1
                EdBasLines(EdCodeCurLine) = indentStr + rightPart
                EdCodeCurCol = LEN(indentStr)
                EdBasDirty = -1
                EdCodeErrLine = 0
            END IF

        CASE 9 ' Tab / Shift+Tab
            Ed_PushUndo
            IF shiftDown THEN
                IF LEFT$(curTxt, 4) = "    " THEN
                    EdBasLines(EdCodeCurLine) = MID$(curTxt, 5)
                    EdCodeCurCol = EdCodeCurCol - 4
                    IF EdCodeCurCol < 0 THEN EdCodeCurCol = 0
                    EdBasDirty = -1
                END IF
            ELSE
                IF Ed_HasSelection% THEN Ed_DeleteSelection
                curTxt = EdBasLines(EdCodeCurLine)
                EdBasLines(EdCodeCurLine) = LEFT$(curTxt, EdCodeCurCol) + "    " + MID$(curTxt, EdCodeCurCol + 1)
                EdCodeCurCol = EdCodeCurCol + 4
                EdBasDirty = -1
            END IF

        CASE 8 ' Backspace
            Ed_PushUndo
            IF Ed_HasSelection% THEN
                Ed_DeleteSelection
            ELSEIF EdCodeCurCol > 0 THEN
                EdBasLines(EdCodeCurLine) = LEFT$(curTxt, EdCodeCurCol - 1) + MID$(curTxt, EdCodeCurCol + 1)
                EdCodeCurCol = EdCodeCurCol - 1
                EdBasDirty = -1
            ELSEIF EdCodeCurLine > 1 THEN
                DIM prevLen AS INTEGER
                prevLen = LEN(EdBasLines(EdCodeCurLine - 1))
                EdBasLines(EdCodeCurLine - 1) = EdBasLines(EdCodeCurLine - 1) + curTxt
                FOR i = EdCodeCurLine TO EdBasLineCount - 1
                    EdBasLines(i) = EdBasLines(i + 1)
                NEXT i
                EdBasLines(EdBasLineCount) = ""
                EdBasLineCount = EdBasLineCount - 1
                EdCodeCurLine = EdCodeCurLine - 1
                EdCodeCurCol = prevLen
                EdBasDirty = -1
            END IF
            EdCodeErrLine = 0

        CASE 21248 ' Delete
            Ed_PushUndo
            IF Ed_HasSelection% THEN
                Ed_DeleteSelection
            ELSEIF EdCodeCurCol < LEN(curTxt) THEN
                EdBasLines(EdCodeCurLine) = LEFT$(curTxt, EdCodeCurCol) + MID$(curTxt, EdCodeCurCol + 2)
                EdBasDirty = -1
            ELSEIF EdCodeCurLine < EdBasLineCount THEN
                EdBasLines(EdCodeCurLine) = curTxt + EdBasLines(EdCodeCurLine + 1)
                FOR i = EdCodeCurLine + 1 TO EdBasLineCount - 1
                    EdBasLines(i) = EdBasLines(i + 1)
                NEXT i
                EdBasLines(EdBasLineCount) = ""
                EdBasLineCount = EdBasLineCount - 1
                EdBasDirty = -1
            END IF
            EdCodeErrLine = 0

        CASE 19200 ' Left Arrow
            IF EdCodeCurCol > 0 THEN
                EdCodeCurCol = EdCodeCurCol - 1
            ELSEIF EdCodeCurLine > 1 THEN
                EdCodeCurLine = EdCodeCurLine - 1
                EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
            END IF

        CASE 19712 ' Right Arrow
            IF EdCodeCurCol < LEN(curTxt) THEN
                EdCodeCurCol = EdCodeCurCol + 1
            ELSEIF EdCodeCurLine < EdBasLineCount THEN
                EdCodeCurLine = EdCodeCurLine + 1
                EdCodeCurCol = 0
            END IF

        CASE 18432 ' Up Arrow
            IF EdCodeCurLine > 1 THEN
                EdCodeCurLine = EdCodeCurLine - 1
                IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
            END IF

        CASE 20480 ' Down Arrow
            IF EdCodeCurLine < EdBasLineCount THEN
                EdCodeCurLine = EdCodeCurLine + 1
                IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))
            END IF

        CASE 18176 ' Home
            EdCodeCurCol = 0

        CASE 20224 ' End
            EdCodeCurCol = LEN(curTxt)

        CASE 18688 ' PageUp
            visRows = (EdCodeH - 56) \ 18
            IF visRows < 1 THEN visRows = 1
            EdCodeCurLine = EdCodeCurLine - visRows
            IF EdCodeCurLine < 1 THEN EdCodeCurLine = 1
            IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))

        CASE 20736 ' PageDown
            visRows = (EdCodeH - 56) \ 18
            IF visRows < 1 THEN visRows = 1
            EdCodeCurLine = EdCodeCurLine + visRows
            IF EdCodeCurLine > EdBasLineCount THEN EdCodeCurLine = EdBasLineCount
            IF EdCodeCurCol > LEN(EdBasLines(EdCodeCurLine)) THEN EdCodeCurCol = LEN(EdBasLines(EdCodeCurLine))

        CASE 32 TO 126 ' Printable character
            IF Ed_HasSelection% THEN
                Ed_PushUndo
                Ed_DeleteSelection
                curTxt = EdBasLines(EdCodeCurLine)
            END IF
            EdBasLines(EdCodeCurLine) = LEFT$(curTxt, EdCodeCurCol) + CHR$(k) + MID$(curTxt, EdCodeCurCol + 1)
            EdCodeCurCol = EdCodeCurCol + 1
            EdBasDirty = -1
            EdCodeErrLine = 0
    END SELECT

    IF isNavKey AND shiftDown THEN
        EdCodeSelEndLine = EdCodeCurLine
        EdCodeSelEndCol = EdCodeCurCol
    END IF

    EdCodeBlinkTimer = TIMER
    Ed_EnsureCodeCursorVisible
    EdStatusMsg = "Editing .bas (Ln " + _TRIM$(STR$(EdCodeCurLine)) + ", Col " + _TRIM$(STR$(EdCodeCurCol + 1)) + ")"
END SUB

SUB Ed_DrawCodeWindow
    DIM x1 AS INTEGER, y1 AS INTEGER, x2 AS INTEGER, y2 AS INTEGER
    x1 = EdCodeX
    y1 = EdCodeY
    x2 = x1 + EdCodeW - 1
    y2 = y1 + EdCodeH - 1

    ' Drop shadow
    LINE (x1 + 6, y1 - ED_TITLEBAR_H + 6)-(x2 + 6, y2 + 6), _RGB32(6, 8, 12), BF

    ' Classic QB64-PE IDE Titlebar
    DIM barCol AS _UNSIGNED LONG
    IF EdTopWindow = 1 THEN barCol = _RGB32(0, 96, 184) ELSE barCol = _RGB32(30, 58, 102)
    LINE (x1, y1 - ED_TITLEBAR_H)-(x2, y1 - 1), barCol, BF

    DIM stem AS STRING, dirtyStar AS STRING, titleTxt AS STRING
    IF LEN(EdCurrentFile) > 0 THEN stem = Ed_BaseName$(EdCurrentFile) ELSE stem = "my_app"
    IF EdBasDirty THEN dirtyStar = "* " ELSE dirtyStar = ""
    IF EdCodeTab = 0 THEN
        titleTxt = dirtyStar + stem + ".bas - Built-In QB64-PE IDE"
    ELSE
        titleTxt = stem + ".frm - Auto-Generated Form (Read-Only)"
    END IF
    GUI_DrawTextClipped x1 + 10, y1 - ED_TITLEBAR_H + 6, EdCodeW - 44, titleTxt, _RGB32(255, 255, 255), ALIGN_LEFT

    ' Red X close button
    LINE (x2 - 23, y1 - ED_TITLEBAR_H + 6)-(x2 - 7, y1 - 7), _RGB32(239, 68, 68), BF
    GUI_DrawTextClipped x2 - 23, y1 - ED_TITLEBAR_H + 6, 16, "X", _RGB32(255, 255, 255), ALIGN_CENTER

    ' Tab bar (.bas | .frm | +Sync | Format | Check | Run F5)
    LINE (x1, y1)-(x2, y1 + 25), _RGB32(0, 0, 82), BF
    LINE (x1, y1 + 25)-(x2, y1 + 25), _RGB32(56, 130, 210)
    IF EdCodeTab = 0 THEN
        LINE (x1 + 6, y1 + 3)-(x1 + 88, y1 + 24), _RGB32(0, 0, 136), BF
        LINE (x1 + 6, y1 + 3)-(x1 + 88, y1 + 24), _RGB32(85, 255, 255), B
        GUI_DrawTextClipped x1 + 6, y1 + 7, 82, stem + ".bas", _RGB32(255, 255, 85), ALIGN_CENTER
        LINE (x1 + 92, y1 + 4)-(x1 + 174, y1 + 24), _RGB32(0, 0, 64), BF
        GUI_DrawTextClipped x1 + 92, y1 + 7, 82, stem + ".frm", _RGB32(160, 185, 215), ALIGN_CENTER
    ELSE
        LINE (x1 + 6, y1 + 4)-(x1 + 88, y1 + 24), _RGB32(0, 0, 64), BF
        GUI_DrawTextClipped x1 + 6, y1 + 7, 82, stem + ".bas", _RGB32(160, 185, 215), ALIGN_CENTER
        LINE (x1 + 92, y1 + 3)-(x1 + 174, y1 + 24), _RGB32(0, 0, 136), BF
        LINE (x1 + 92, y1 + 3)-(x1 + 174, y1 + 24), _RGB32(85, 255, 255), B
        GUI_DrawTextClipped x1 + 92, y1 + 7, 82, stem + ".frm", _RGB32(255, 255, 85), ALIGN_CENTER
    END IF

    ' +Sync (adds missing handlers non-destructively)
    LINE (x1 + 180, y1 + 4)-(x1 + 240, y1 + 22), _RGB32(22, 85, 145), BF
    LINE (x1 + 180, y1 + 4)-(x1 + 240, y1 + 22), _RGB32(85, 175, 255), B
    GUI_DrawTextClipped x1 + 180, y1 + 6, 60, "+ Sync", _RGB32(235, 245, 255), ALIGN_CENTER

    ' Format (auto-case & auto-indent)
    LINE (x1 + 246, y1 + 4)-(x1 + 308, y1 + 22), _RGB32(30, 64, 128), BF
    LINE (x1 + 246, y1 + 4)-(x1 + 308, y1 + 22), _RGB32(96, 165, 250), B
    GUI_DrawTextClipped x1 + 246, y1 + 6, 62, "Format", _RGB32(235, 245, 255), ALIGN_CENTER

    ' Check (headless qb64pe -z syntax check)
    LINE (x1 + 314, y1 + 4)-(x1 + 374, y1 + 22), _RGB32(15, 118, 110), BF
    LINE (x1 + 314, y1 + 4)-(x1 + 374, y1 + 22), _RGB32(94, 234, 212), B
    GUI_DrawTextClipped x1 + 314, y1 + 6, 60, "Check", _RGB32(240, 253, 250), ALIGN_CENTER

    ' Run F5 (headless qb64pe -x compile & launch)
    LINE (x1 + 380, y1 + 4)-(x1 + 448, y1 + 22), _RGB32(180, 83, 9), BF
    LINE (x1 + 380, y1 + 4)-(x1 + 448, y1 + 22), _RGB32(251, 191, 36), B
    GUI_DrawTextClipped x1 + 380, y1 + 6, 68, "Run F5", _RGB32(255, 255, 255), ALIGN_CENTER

    ' Cursor position readout
    DIM totalLines AS INTEGER, infoRight AS STRING
    IF EdCodeTab = 0 THEN
        totalLines = EdBasLineCount
        infoRight = "Ln " + _TRIM$(STR$(EdCodeCurLine)) + ", Col " + _TRIM$(STR$(EdCodeCurCol + 1))
    ELSE
        totalLines = EdFrmLineCount
        infoRight = "Lines: " + _TRIM$(STR$(EdFrmLineCount))
    END IF
    IF EdCodeW >= 570 THEN
        GUI_DrawTextClipped x2 - 128, y1 + 7, 120, infoRight, _RGB32(140, 200, 240), ALIGN_RIGHT
    END IF

    ' Optional inline Find Bar (Ctrl+F)
    DIM bodyTop AS INTEGER, bodyBot AS INTEGER
    bodyTop = y1 + 26
    bodyBot = y2 - 22
    IF EdCodeFindOpen AND EdCodeTab = 0 THEN
        LINE (x1, y1 + 26)-(x2, y1 + 51), _RGB32(15, 32, 74), BF
        LINE (x1, y1 + 51)-(x2, y1 + 51), _RGB32(85, 175, 255)
        GUI_DrawTextClipped x1 + 10, y1 + 31, 46, "Find:", _RGB32(255, 255, 85), ALIGN_LEFT
        LINE (x1 + 58, y1 + 29)-(x2 - 140, y1 + 48), _RGB32(0, 0, 96), BF
        LINE (x1 + 58, y1 + 29)-(x2 - 140, y1 + 48), _RGB32(85, 255, 255), B
        GUI_DrawTextClipped x1 + 64, y1 + 31, (x2 - 140) - (x1 + 70), EdCodeFindQuery + "_", _RGB32(255, 255, 255), ALIGN_LEFT
        GUI_DrawTextClipped x2 - 134, y1 + 31, 126, "Enter=Next Esc", _RGB32(148, 163, 184), ALIGN_RIGHT
        bodyTop = y1 + 52
    END IF

    ' Classic QB64-PE IDE navy blue editor background + gutter
    LINE (x1, bodyTop)-(x2, bodyBot), _RGB32(0, 0, 128), BF
    LINE (x1, bodyTop)-(x1 + 38, bodyBot), _RGB32(0, 0, 96), BF
    LINE (x1 + 39, bodyTop)-(x1 + 39, bodyBot), _RGB32(35, 85, 165)

    ' Precompute normalized selection bounds
    DIM hasSel AS INTEGER, sL AS INTEGER, sC AS INTEGER, eL AS INTEGER, eC AS INTEGER
    hasSel = (EdCodeTab = 0 AND Ed_HasSelection%)
    IF hasSel THEN Ed_NormalizeSelection sL, sC, eL, eC

    ' Render visible syntax-highlighted lines
    DIM rowH AS INTEGER, visRows AS INTEGER, r AS INTEGER, lineIdx AS INTEGER, drawY AS INTEGER
    DIM curLineStr AS STRING, dispStr AS STRING
    rowH = 18
    visRows = (bodyBot - bodyTop - 4) \ rowH
    FOR r = 0 TO visRows - 1
        lineIdx = EdCodeScroll + r + 1
        IF lineIdx > totalLines THEN EXIT FOR
        drawY = bodyTop + 4 + r * rowH

        ' Error line highlight (red) or active line highlight (bright navy)
        IF EdCodeTab = 0 AND lineIdx = EdCodeErrLine AND EdCodeErrLine > 0 THEN
            LINE (x1 + 40, drawY - 1)-(x2 - 9, drawY + rowH - 2), _RGB32(153, 27, 27), BF
        ELSEIF EdCodeTab = 0 AND lineIdx = EdCodeCurLine THEN
            LINE (x1 + 40, drawY - 1)-(x2 - 9, drawY + rowH - 2), _RGB32(0, 32, 168), BF
        END IF

        ' Selection highlight bar on this line
        IF hasSel THEN
            IF lineIdx >= sL AND lineIdx <= eL THEN
                DIM hlC1 AS INTEGER, hlC2 AS INTEGER, hlX1 AS INTEGER, hlX2 AS INTEGER
                IF lineIdx = sL THEN hlC1 = sC ELSE hlC1 = 0
                IF lineIdx = eL THEN hlC2 = eC ELSE hlC2 = LEN(EdBasLines(lineIdx)) + 1
                hlX1 = x1 + 45 + (hlC1 - EdCodeScrollX) * 8
                hlX2 = x1 + 45 + (hlC2 - EdCodeScrollX) * 8
                IF hlX1 < x1 + 40 THEN hlX1 = x1 + 40
                IF hlX2 > x2 - 10 THEN hlX2 = x2 - 10
                IF hlX2 > hlX1 THEN
                    LINE (hlX1, drawY - 1)-(hlX2, drawY + rowH - 2), _RGB32(0, 128, 192), BF
                END IF
            END IF
        END IF

        ' Line number in gutter
        GUI_DrawTextClipped x1 + 2, drawY, 34, _TRIM$(STR$(lineIdx)), _RGB32(110, 155, 210), ALIGN_RIGHT

        ' Syntax-highlighted QB64-PE line (with horizontal scroll)
        IF EdCodeTab = 0 THEN
            curLineStr = EdBasLines(lineIdx)
            IF EdCodeScrollX > 0 THEN
                IF EdCodeScrollX < LEN(curLineStr) THEN dispStr = MID$(curLineStr, EdCodeScrollX + 1) ELSE dispStr = ""
            ELSE
                dispStr = curLineStr
            END IF
        ELSE
            dispStr = EdFrmLines(lineIdx)
        END IF
        Ed_DrawQB64CodeLine x1 + 45, drawY, x2 - 12, dispStr

        ' Blinking caret on active line when focused
        IF EdCodeTab = 0 AND EdCodeFocused AND EdTopWindow = 1 AND NOT EdCodeFindOpen AND lineIdx = EdCodeCurLine THEN
            IF INT((TIMER - EdCodeBlinkTimer) * 2) MOD 2 = 0 THEN
                DIM caretX AS INTEGER
                caretX = x1 + 45 + (EdCodeCurCol - EdCodeScrollX) * 8
                IF caretX >= x1 + 42 AND caretX < x2 - 10 THEN
                    LINE (caretX, drawY)-(caretX + 1, drawY + 14), _RGB32(255, 255, 85), BF
                END IF
            END IF
        END IF
    NEXT r

    ' Vertical scrollbar on right edge
    IF totalLines > visRows AND visRows > 0 THEN
        DIM trackH AS INTEGER, thumbH AS INTEGER, thumbY AS INTEGER
        trackH = bodyBot - bodyTop - 6
        thumbH = INT((visRows / totalLines) * trackH)
        IF thumbH < 20 THEN thumbH = 20
        thumbY = bodyTop + 3 + INT((EdCodeScroll / (totalLines - visRows)) * (trackH - thumbH))
        LINE (x2 - 7, bodyTop + 2)-(x2 - 2, bodyBot - 2), _RGB32(0, 0, 82), BF
        LINE (x2 - 7, thumbY)-(x2 - 2, thumbY + thumbH), _RGB32(85, 175, 255), BF
    END IF

    ' Classic QB64-PE IDE Bottom Status / Compiler Error Bar
    DIM errBarCol AS _UNSIGNED LONG, errTxtCol AS _UNSIGNED LONG, statusText AS STRING
    IF EdCodeErrLine > 0 THEN
        errBarCol = _RGB32(127, 29, 29)
        errTxtCol = _RGB32(254, 202, 202)
        statusText = "ERROR (Ln " + _TRIM$(STR$(EdCodeErrLine)) + "): " + EdCodeErrMsg
    ELSE
        errBarCol = _RGB32(0, 64, 128)
        errTxtCol = _RGB32(186, 230, 253)
        statusText = EdCodeErrMsg + "  |  Ctrl+C/X/V/Z/F/A  |  Double-click any control to jump to code"
    END IF
    LINE (x1, bodyBot + 1)-(x2, y2), errBarCol, BF
    LINE (x1, bodyBot + 1)-(x2, bodyBot + 1), _RGB32(56, 130, 210)
    GUI_DrawTextClipped x1 + 8, bodyBot + 5, EdCodeW - 22, statusText, errTxtCol, ALIGN_LEFT

    ' Outer border + yellow SE resize grip
    LINE (x1 - 1, y1 - ED_TITLEBAR_H - 1)-(x2 + 1, y2 + 1), _RGB32(85, 175, 255), B
    Ed_DrawHandle x2 + 1, y2 + 1, _RGB32(250, 204, 21)
END SUB

SUB Ed_DrawQB64CodeLine (startX AS INTEGER, drawY AS INTEGER, maxX AS INTEGER, codeLine AS STRING)
    IF LEN(codeLine) = 0 THEN EXIT SUB

    DIM colComment AS _UNSIGNED LONG, colMeta AS _UNSIGNED LONG, colString AS _UNSIGNED LONG
    DIM colKeyword AS _UNSIGNED LONG, colApi AS _UNSIGNED LONG, colNumber AS _UNSIGNED LONG
    DIM colIdent AS _UNSIGNED LONG, colPunct AS _UNSIGNED LONG

    colComment = _RGB32(140, 165, 195)
    colMeta = _RGB32(85, 255, 85)
    colString = _RGB32(255, 255, 85)
    colKeyword = _RGB32(85, 255, 255)
    colApi = _RGB32(255, 205, 95)
    colNumber = _RGB32(255, 130, 255)
    colIdent = _RGB32(240, 245, 255)
    colPunct = _RGB32(195, 215, 240)

    _PRINTMODE _KEEPBACKGROUND

    DIM cx AS INTEGER, i AS INTEGER, n AS INTEGER
    DIM ch AS STRING, tok AS STRING, tokCol AS _UNSIGNED LONG, uTok AS STRING
    cx = startX
    n = LEN(codeLine)
    i = 1

    DO WHILE i <= n AND cx < maxX
        ch = MID$(codeLine, i, 1)

        IF ch = "'" THEN
            tok = MID$(codeLine, i)
            IF UCASE$(LEFT$(tok, 10)) = "'$INCLUDE:" THEN tokCol = colMeta ELSE tokCol = colComment
            GUI_DrawTextClipped cx, drawY, maxX - cx, tok, tokCol, ALIGN_LEFT
            EXIT SUB
        END IF

        IF ch = "$" THEN
            tok = MID$(codeLine, i)
            GUI_DrawTextClipped cx, drawY, maxX - cx, tok, colMeta, ALIGN_LEFT
            EXIT SUB
        END IF

        IF ch = CHR$(34) THEN
            DIM qEnd AS INTEGER
            qEnd = INSTR(i + 1, codeLine, CHR$(34))
            IF qEnd = 0 THEN qEnd = n
            tok = MID$(codeLine, i, qEnd - i + 1)
            tokCol = colString
            i = qEnd + 1
        ELSEIF (ch >= "0" AND ch <= "9") THEN
            DIM numStart AS INTEGER
            numStart = i
            DO WHILE i <= n
                ch = MID$(codeLine, i, 1)
                IF (ch >= "0" AND ch <= "9") OR ch = "." THEN i = i + 1 ELSE EXIT DO
            LOOP
            tok = MID$(codeLine, numStart, i - numStart)
            tokCol = colNumber
        ELSEIF (ch >= "A" AND ch <= "Z") OR (ch >= "a" AND ch <= "z") OR ch = "_" THEN
            DIM wStart AS INTEGER
            wStart = i
            DO WHILE i <= n
                ch = MID$(codeLine, i, 1)
                IF (ch >= "A" AND ch <= "Z") OR (ch >= "a" AND ch <= "z") OR (ch >= "0" AND ch <= "9") OR ch = "_" OR ch = "$" OR ch = "%" OR ch = "&" OR ch = "#" THEN
                    i = i + 1
                ELSE
                    EXIT DO
                END IF
            LOOP
            tok = MID$(codeLine, wStart, i - wStart)
            uTok = UCASE$(tok)
            IF Ed_IsQBKeyword%(uTok) THEN
                tokCol = colKeyword
            ELSEIF LEFT$(uTok, 4) = "GUI_" OR LEFT$(uTok, 4) = "WIN_" OR uTok = "FORM_INIT" THEN
                tokCol = colApi
            ELSE
                tokCol = colIdent
            END IF
        ELSE
            tok = ch
            tokCol = colPunct
            i = i + 1
        END IF

        DIM tw AS INTEGER
        tw = _PRINTWIDTH(tok)
        IF cx + tw > maxX THEN
            GUI_DrawTextClipped cx, drawY, maxX - cx, tok, tokCol, ALIGN_LEFT
            EXIT SUB
        ELSE
            COLOR tokCol, _RGBA32(0, 0, 0, 0)
            _PRINTSTRING (cx, drawY), tok
            cx = cx + tw
        END IF
    LOOP
END SUB

FUNCTION Ed_IsQBKeyword% (uWord AS STRING)
    SELECT CASE uWord
        CASE "OPTION", "_EXPLICIT", "DIM", "REDIM", "SHARED", "STATIC", "AS", "INTEGER", "LONG", "STRING", "DOUBLE", "SINGLE", "_OFFSET", "_UNSIGNED", "_BYTE", "_INTEGER64"
            Ed_IsQBKeyword% = -1
        CASE "SUB", "FUNCTION", "END", "EXIT", "SELECT", "CASE", "IF", "THEN", "ELSE", "ELSEIF", "IS"
            Ed_IsQBKeyword% = -1
        CASE "FOR", "TO", "STEP", "NEXT", "DO", "WHILE", "LOOP", "UNTIL", "WEND", "GOTO", "GOSUB", "RETURN"
            Ed_IsQBKeyword% = -1
        CASE "SYSTEM", "CONST", "TYPE", "AND", "OR", "NOT", "XOR", "MOD", "PRINT", "INPUT", "OPEN", "CLOSE", "OUTPUT", "APPEND", "BINARY", "LINE", "SCREEN", "CLS", "COLOR", "SWAP", "KILL", "MKDIR", "CHDIR", "SHELL"
            Ed_IsQBKeyword% = -1
        CASE "LEN", "LEFT$", "RIGHT$", "MID$", "INSTR", "UCASE$", "LCASE$", "LTRIM$", "RTRIM$", "_TRIM$", "STR$", "VAL", "CHR$", "ASC", "INT", "ABS", "TIMER", "FREEFILE", "EOF", "_FILEEXISTS", "_DIREXISTS", "_RGB32", "_RGBA32", "_LIMIT", "_DISPLAY", "_DELAY", "_CLIPBOARD$"
            Ed_IsQBKeyword% = -1
        CASE ELSE
            Ed_IsQBKeyword% = 0
    END SELECT
END FUNCTION

' =============================================================================
' HEADLESS QB64-PE COMPILER INTEGRATION (Check -z & Run F5 -x, NO external IDE)
' =============================================================================
FUNCTION Ed_JoinPath$ (dirPart AS STRING, filePart AS STRING)
    DIM sep AS STRING
$IF WIN THEN
    sep = "\"
$ELSE
    sep = "/"
$END IF
    IF LEN(dirPart) = 0 THEN
        Ed_JoinPath$ = filePart
    ELSEIF RIGHT$(dirPart, 1) = "\" OR RIGHT$(dirPart, 1) = "/" THEN
        Ed_JoinPath$ = dirPart + filePart
    ELSE
        Ed_JoinPath$ = dirPart + sep + filePart
    END IF
END FUNCTION

FUNCTION Ed_DirOfPath$ (fullPath AS STRING)
    DIM i AS INTEGER, ch AS STRING
    FOR i = LEN(fullPath) TO 1 STEP -1
        ch = MID$(fullPath, i, 1)
        IF ch = "\" OR ch = "/" THEN
            Ed_DirOfPath$ = LEFT$(fullPath, i - 1)
            EXIT FUNCTION
        END IF
    NEXT i
    Ed_DirOfPath$ = ""
END FUNCTION

FUNCTION Ed_FindQB64Exe$
    DIM exeName AS STRING, cand AS STRING, parentDir AS STRING
$IF WIN THEN
    exeName = "qb64pe.exe"
$ELSE
    exeName = "qb64pe"
$END IF
    cand = Ed_JoinPath$(_STARTDIR$, exeName)
    IF _FILEEXISTS(cand) THEN Ed_FindQB64Exe$ = cand: EXIT FUNCTION

    cand = Ed_JoinPath$(_CWD$, exeName)
    IF _FILEEXISTS(cand) THEN Ed_FindQB64Exe$ = cand: EXIT FUNCTION

    parentDir = Ed_DirOfPath$(_STARTDIR$)
    IF LEN(parentDir) > 0 THEN
        cand = Ed_JoinPath$(parentDir, exeName)
        IF _FILEEXISTS(cand) THEN Ed_FindQB64Exe$ = cand: EXIT FUNCTION
    END IF

    Ed_FindQB64Exe$ = ""
END FUNCTION

FUNCTION Ed_EnsureLiveProjectBase$
    IF LEN(EdCurrentFile) > 0 THEN
        Ed_EnsureLiveProjectBase$ = EdCurrentFile
        EXIT FUNCTION
    END IF
    DIM liveDir AS STRING
    liveDir = Ed_JoinPath$(_STARTDIR$, "qbform_live")
    IF NOT _DIREXISTS(liveDir) THEN MKDIR liveDir
    Ed_EnsureLiveProjectBase$ = Ed_JoinPath$(liveDir, "my_app")
END FUNCTION

SUB Ed_ParseCompilerLog (logPath AS STRING, foundErr AS INTEGER)
    foundErr = 0
    EdCodeErrLine = 0
    EdCodeErrMsg = "OK"
    IF NOT _FILEEXISTS(logPath) THEN EXIT SUB

    DIM fh AS INTEGER, ln AS STRING, uLn AS STRING, pLine AS INTEGER, errNum AS INTEGER
    fh = FREEFILE
    OPEN logPath FOR INPUT AS #fh
    DO WHILE NOT EOF(fh)
        LINE INPUT #fh, ln
        uLn = UCASE$(ln)
        IF INSTR(uLn, "ERROR") > 0 OR INSTR(uLn, "EXPECTED") > 0 OR INSTR(uLn, "ILLEGAL") > 0 OR INSTR(uLn, "SYNTAX") > 0 OR INSTR(uLn, "UNDEFINED") > 0 OR INSTR(uLn, "UNDECLARED") > 0 THEN
            foundErr = -1
            EdCodeErrMsg = _TRIM$(ln)
            pLine = INSTR(uLn, "ON LINE ")
            IF pLine > 0 THEN
                errNum = VAL(MID$(ln, pLine + 8))
                IF errNum >= 1 AND errNum <= EdBasLineCount THEN
                    EdCodeErrLine = errNum
                END IF
            END IF
            EXIT DO
        END IF
    LOOP
    CLOSE #fh

    IF foundErr THEN
        IF EdCodeErrLine = 0 THEN EdCodeErrLine = 1
        EdCodeCurLine = EdCodeErrLine
        EdCodeCurCol = 0
        EdCodeTab = 0
        EdShowCodeWin = -1
        EdToolBtns(9).Label = "Code: ON"
        EdTopWindow = 1
        Ed_EnsureCodeCursorVisible
    END IF
END SUB

SUB Ed_ActionCheckSyntax
    EdQB64ExePath = Ed_FindQB64Exe$
    IF LEN(EdQB64ExePath) = 0 THEN
        EdCodeErrLine = 0
        EdCodeErrMsg = "Place qbform_editor inside your QB64-PE folder to enable live syntax Check"
        EdStatusMsg = EdCodeErrMsg
        EXIT SUB
    END IF

    DIM basePath AS STRING, basPath AS STRING, logPath AS STRING, stem AS STRING
    basePath = Ed_EnsureLiveProjectBase$
    Ed_SaveProjectFiles basePath, 0, -1
    basPath = basePath + ".bas"
    stem = Ed_BaseName$(basePath)
    logPath = basePath + "_check.log"
    IF _FILEEXISTS(logPath) THEN KILL logPath

    EdStatusMsg = "Checking syntax of " + stem + ".bas..."
    Ed_Render
    _DISPLAY

    DIM oldDir AS STRING, qbDir AS STRING, cmd AS STRING
    oldDir = _CWD$
    qbDir = Ed_DirOfPath$(EdQB64ExePath)
    IF LEN(qbDir) > 0 AND _DIREXISTS(qbDir) THEN CHDIR qbDir

    cmd = CHR$(34) + EdQB64ExePath + CHR$(34) + " -z " + CHR$(34) + basPath + CHR$(34) + " > " + CHR$(34) + logPath + CHR$(34) + " 2>&1"
    SHELL _HIDE cmd

    IF LEN(oldDir) > 0 AND _DIREXISTS(oldDir) THEN CHDIR oldDir

    DIM hasErr AS INTEGER
    Ed_ParseCompilerLog logPath, hasErr
    IF hasErr THEN
        EdStatusMsg = "Syntax error on line " + _TRIM$(STR$(EdCodeErrLine)) + ": " + EdCodeErrMsg
    ELSE
        EdCodeErrLine = 0
        EdCodeErrMsg = "OK - No syntax errors!"
        EdStatusMsg = "Syntax Check OK for " + stem + ".bas"
    END IF
END SUB

SUB Ed_ActionRunApp
    EdQB64ExePath = Ed_FindQB64Exe$
    IF LEN(EdQB64ExePath) = 0 THEN
        DIM dummyRes AS LONG
        dummyRes = Win_MessageBox&("QB64-PE Compiler Not Found", "Could not find qb64pe.exe to compile your app." + CHR$(10) + CHR$(10) + "Place qbform_editor inside your QB64-PE folder to enable one-click Run F5!", WIN_MB_OK OR WIN_MB_ICONWARNING)
        EXIT SUB
    END IF

    DIM basePath AS STRING, basPath AS STRING, exePath AS STRING, logPath AS STRING, stem AS STRING
    basePath = Ed_EnsureLiveProjectBase$
    Ed_SaveProjectFiles basePath, 0, -1
    basPath = basePath + ".bas"
    stem = Ed_BaseName$(basePath)
$IF WIN THEN
    exePath = basePath + ".exe"
$ELSE
    exePath = basePath
$END IF
    logPath = basePath + "_compile.log"

    IF _FILEEXISTS(exePath) THEN KILL exePath
    IF _FILEEXISTS(logPath) THEN KILL logPath

    EdStatusMsg = "Compiling " + stem + ".bas..."
    Ed_Render
    _DISPLAY

    DIM oldDir AS STRING, qbDir AS STRING, cmd AS STRING
    oldDir = _CWD$
    qbDir = Ed_DirOfPath$(EdQB64ExePath)
    IF LEN(qbDir) > 0 AND _DIREXISTS(qbDir) THEN CHDIR qbDir

    cmd = CHR$(34) + EdQB64ExePath + CHR$(34) + " -x " + CHR$(34) + basPath + CHR$(34) + " -o " + CHR$(34) + exePath + CHR$(34) + " > " + CHR$(34) + logPath + CHR$(34) + " 2>&1"
    SHELL _HIDE cmd

    IF LEN(oldDir) > 0 AND _DIREXISTS(oldDir) THEN CHDIR oldDir

    IF _FILEEXISTS(exePath) THEN
        EdCodeErrLine = 0
        EdCodeErrMsg = "OK - Compiled & running " + stem
        EdStatusMsg = "Compiled & running " + stem + "!"
        SHELL _DONTWAIT CHR$(34) + exePath + CHR$(34)
    ELSE
        DIM hasErr AS INTEGER
        Ed_ParseCompilerLog logPath, hasErr
        IF NOT hasErr THEN
            EdCodeErrLine = 1
            EdCodeErrMsg = "Compilation failed - check your .bas syntax"
        END IF
        EdStatusMsg = "Compile error (Ln " + _TRIM$(STR$(EdCodeErrLine)) + "): " + EdCodeErrMsg
    END IF
END SUB

' =============================================================================
' RUNTIME EVENT HOOKS (used when Preview Mode is ON inside the Editor)
' =============================================================================
SUB GUI_OnLoad
END SUB

SUB GUI_OnClick (ctrlId AS INTEGER)
    EdStatusMsg = "[Preview] Click -> " + RTRIM$(GUI_Controls(ctrlId).Name)
END SUB

SUB GUI_OnChange (ctrlId AS INTEGER)
    EdStatusMsg = "[Preview] Change -> " + RTRIM$(GUI_Controls(ctrlId).Name)
    ' Live-link starter slider to starter progress bar in Preview Mode!
    IF RTRIM$(GUI_Controls(ctrlId).Name) = "sldProgress" THEN
        DIM prgId AS INTEGER
        prgId = GUI_FindControl%("prgStatus")
        IF prgId > 0 THEN GUI_SetValue prgId, GUI_GetValue#(ctrlId)
    END IF
END SUB

SUB GUI_OnKeyPress (ctrlId AS INTEGER, keyCode AS LONG)
    DIM u1 AS INTEGER, u2 AS LONG
    u1 = ctrlId: u2 = keyCode
END SUB

SUB GUI_OnClose (cancel AS INTEGER)
    cancel = 0
END SUB

'$INCLUDE:'lib/qbform.bm'
