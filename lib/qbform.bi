' =============================================================================
' QBForm-PE :: Core GUI Runtime Framework Header
' Pure QB64-PE event-driven GUI engine with Base64 form/control embedding
' =============================================================================
$INCLUDEONCE

'$INCLUDE:'qbform_winapi.bi'
'$INCLUDE:'qbform_b64.bi'

' --- Limits ---
CONST GUI_MAX_CONTROLS = 256
CONST GUI_MAX_ITEMS = 64

' --- Control Type IDs ---
CONST CTRL_NONE = 0
CONST CTRL_BUTTON = 1
CONST CTRL_LABEL = 2
CONST CTRL_TEXTBOX = 3
CONST CTRL_CHECKBOX = 4
CONST CTRL_RADIOBUTTON = 5
CONST CTRL_FRAME = 6
CONST CTRL_LISTBOX = 7
CONST CTRL_DROPDOWN = 8
CONST CTRL_SLIDER = 9
CONST CTRL_PROGRESSBAR = 10
CONST CTRL_PICTUREBOX = 11
CONST CTRL_TOGGLE = 12

' --- Text Alignment Constants ---
CONST ALIGN_LEFT = 0
CONST ALIGN_CENTER = 1
CONST ALIGN_RIGHT = 2

' --- Built-in Themes ---
CONST THEME_DARK = 0
CONST THEME_LIGHT = 1
CONST THEME_CLASSIC = 2

' --- Form Structure (fixed-length strings for 100% QB64-PE compatibility) ---
TYPE GUI_FormType
    Title AS STRING * 128
    Width AS INTEGER
    Height AS INTEGER
    BackColor AS _UNSIGNED LONG
    ForeColor AS _UNSIGNED LONG
    Resizable AS INTEGER
    TopMost AS INTEGER
    ThemeId AS INTEGER
    ScreenHandle AS LONG
    Running AS INTEGER
END TYPE

' --- Control Structure ---
TYPE GUI_ControlType
    InUse AS INTEGER
    CtrlType AS INTEGER
    Name AS STRING * 48
    X AS INTEGER
    Y AS INTEGER
    W AS INTEGER
    H AS INTEGER
    ForeColor AS _UNSIGNED LONG
    BackColor AS _UNSIGNED LONG
    UseCustomColors AS INTEGER
    Visible AS INTEGER
    Enabled AS INTEGER
    Checked AS INTEGER
    Value AS DOUBLE
    MinVal AS DOUBLE
    MaxVal AS DOUBLE
    GroupId AS INTEGER
    Align AS INTEGER
    PasswordMode AS INTEGER
    SelectedIndex AS INTEGER
    ScrollOffset AS INTEGER
    DropOpen AS INTEGER
    ImageHandle AS LONG
    Hovered AS INTEGER
    Pressed AS INTEGER
    Tag AS INTEGER
END TYPE

' --- Theme Color Palette ---
TYPE GUI_ThemeType
    FormBg AS _UNSIGNED LONG
    FormFg AS _UNSIGNED LONG
    CtrlBg AS _UNSIGNED LONG
    CtrlHoverBg AS _UNSIGNED LONG
    CtrlPressBg AS _UNSIGNED LONG
    CtrlBorder AS _UNSIGNED LONG
    CtrlFocusBorder AS _UNSIGNED LONG
    InputBg AS _UNSIGNED LONG
    InputFg AS _UNSIGNED LONG
    Accent AS _UNSIGNED LONG
    AccentText AS _UNSIGNED LONG
    DisabledBg AS _UNSIGNED LONG
    DisabledFg AS _UNSIGNED LONG
    FrameBorder AS _UNSIGNED LONG
END TYPE

' --- Global Shared GUI State ---
DIM SHARED GUI_Form AS GUI_FormType
DIM SHARED GUI_Theme AS GUI_ThemeType
DIM SHARED GUI_Controls(1 TO GUI_MAX_CONTROLS) AS GUI_ControlType
DIM SHARED GUI_CtrlText(1 TO GUI_MAX_CONTROLS) AS STRING
DIM SHARED GUI_CtrlItems(1 TO GUI_MAX_CONTROLS) AS STRING   ' Pipe '|' separated list items
DIM SHARED GUI_CtrlPicB64(1 TO GUI_MAX_CONTROLS) AS STRING  ' Base64 image for PictureBox
DIM SHARED GUI_CtrlCount AS INTEGER

DIM SHARED GUI_FocusedId AS INTEGER
DIM SHARED GUI_ActiveSliderId AS INTEGER
DIM SHARED GUI_OpenDropId AS INTEGER
DIM SHARED GUI_CaretPos AS INTEGER
DIM SHARED GUI_CaretTimer AS DOUBLE
DIM SHARED GUI_LastMouseBtn AS INTEGER
DIM SHARED GUI_LastMouseX AS INTEGER
DIM SHARED GUI_LastMouseY AS INTEGER
DIM SHARED GUI_EventsEnabled AS INTEGER
