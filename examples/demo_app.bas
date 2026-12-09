' =============================================================================
' QBForm-PE :: Example Application (demo_app.bas)
' Demonstrates Base64-embedded window form controls, QBForm-PE commands,
' and user32/WinAPI features (MessageBox, SetWindowPos TopMost, FlashWindow, Beep)
' =============================================================================
OPTION _EXPLICIT

'$INCLUDE:'../lib/qbform.bi'

' --- Control Handles ---
DIM SHARED txtName AS INTEGER
DIM SHARED btnGreet AS INTEGER
DIM SHARED sldLevel AS INTEGER
DIM SHARED prgLevel AS INTEGER
DIM SHARED togTopMost AS INTEGER
DIM SHARED cmbTheme AS INTEGER
DIM SHARED btnBeep AS INTEGER
DIM SHARED btnFlash AS INTEGER
DIM SHARED btnClose AS INTEGER
DIM SHARED lblStatus AS INTEGER

' --- Base64-Embedded Form & All Window Controls ---
DIM SHARED FORM_B64 AS STRING
FORM_B64 = ""
FORM_B64 = FORM_B64 + "UUJGMQlRQkZvcm0tUEUgRGVtbyBBcHAJNTQwCTM2MAkwCTAJMApDCTIJbGJsSGVhZGVyCTIwCTE2"
FORM_B64 = FORM_B64 + "CTUwMAkyNglRQkZvcm0tUEUgUHVyZSBRQjY0LVBFIEdVSSBEZW1vCS0xCS0xCTAJMAkwCTEwMAkx"
FORM_B64 = FORM_B64 + "CTAJMAkwCTAJMAkJMAkKQwk2CWZyYVVzZXIJMjAJNTAJNTAwCTE3MAlVc2VyIENvbnRyb2xzIChM"
FORM_B64 = FORM_B64 + "b2FkZWQgZnJvbSBCYXNlNjQpCS0xCS0xCTAJMAkwCTEwMAkxCTAJMAkwCTAJMAkJMAkKQwkyCWxi"
FORM_B64 = FORM_B64 + "bE5hbWUJMzYJODIJOTAJMjQJWW91ciBOYW1lOgktMQktMQkwCTAJMAkxMDAJMQkwCTAJMAkwCTAJ"
FORM_B64 = FORM_B64 + "CTAJCkMJMwl0eHROYW1lCTEzMgk4MAkyMjAJMjgJUUI2NC1QRSBVc2VyCS0xCS0xCTAJMAkwCTEw"
FORM_B64 = FORM_B64 + "MAkxCTAJMAkwCTAJMAkJMAkKQwkxCWJ0bkdyZWV0CTM2OAk4MAkxMzIJMjgJR3JlZXQgKFdpbkFQ"
FORM_B64 = FORM_B64 + "SSkJLTEJLTEJMAkwCTAJMTAwCTEJMQkwCTAJMAkwCQkwCQpDCTkJc2xkTGV2ZWwJMzYJMTMwCTIy"
FORM_B64 = FORM_B64 + "MAkyNgkJLTEJLTEJMAk1MAkwCTEwMAkxCTAJMAkwCTAJMAkJMAkKQwkxMAlwcmdMZXZlbAkyNzIJ"
FORM_B64 = FORM_B64 + "MTMwCTIyOAkyNgkJLTEJLTEJMAk1MAkwCTEwMAkxCTAJMAkwCTAJMAkJMAkKQwkxMgl0b2dUb3BN"
FORM_B64 = FORM_B64 + "b3N0CTM2CTE3NgkyMjAJMjQJQWx3YXlzIE9uIFRvcCAodXNlcjMyKQktMQktMQkwCTAJMAkxMDAJ"
FORM_B64 = FORM_B64 + "MQkwCTAJMAkwCTAJCTAJCkMJOAljbWJUaGVtZQkyNzIJMTc0CTIyOAkyOAkJLTEJLTEJMAkwCTAJ"
FORM_B64 = FORM_B64 + "MTAwCTEJMAkwCTAJMAkwCURhcmsgTW9kZXJufExpZ2h0IENsZWFufENsYXNzaWMgV2luOTUJMQkK"
FORM_B64 = FORM_B64 + "QwkxCWJ0bkJlZXAJMjAJMjQwCTE1NgkzMglXaW5BUEkgQmVlcAktMQktMQkwCTAJMAkxMDAJMQkx"
FORM_B64 = FORM_B64 + "CTAJMAkwCTAJCTAJCkMJMQlidG5GbGFzaAkxOTIJMjQwCTE1NgkzMglGbGFzaCBXaW5kb3cJLTEJ"
FORM_B64 = FORM_B64 + "LTEJMAkwCTAJMTAwCTEJMQkwCTAJMAkwCQkwCQpDCTEJYnRuQ2xvc2UJMzY0CTI0MAkxNTYJMzIJ"
FORM_B64 = FORM_B64 + "RXhpdCBBcHAJLTEJLTEJMAkwCTAJMTAwCTEJMQkwCTAJMAkwCQkwCQpDCTIJbGJsU3RhdHVzCTIw"
FORM_B64 = FORM_B64 + "CTMwMAk1MDAJMjQJUmVhZHkuIE1vdmUgdGhlIHNsaWRlciBvciBjbGljayBhIGJ1dHRvbiEJLTEJ"
FORM_B64 = FORM_B64 + "LTEJMAkwCTAJMTAwCTEJMAkwCTAJMAkwCQkwCQo="

' --- Initialize & Load Form ---
GUI_Init THEME_DARK
GUI_LoadFormB64 FORM_B64, -1

txtName = GUI_FindControl%("txtName")
btnGreet = GUI_FindControl%("btnGreet")
sldLevel = GUI_FindControl%("sldLevel")
prgLevel = GUI_FindControl%("prgLevel")
togTopMost = GUI_FindControl%("togTopMost")
cmbTheme = GUI_FindControl%("cmbTheme")
btnBeep = GUI_FindControl%("btnBeep")
btnFlash = GUI_FindControl%("btnFlash")
btnClose = GUI_FindControl%("btnClose")
lblStatus = GUI_FindControl%("lblStatus")

GUI_Run
SYSTEM

' =============================================================================
' EVENT HANDLERS
' =============================================================================
SUB GUI_OnLoad
    GUI_SetText lblStatus, "Form loaded from Base64 (" + _TRIM$(STR$(LEN(FORM_B64))) + " chars)!"
END SUB

SUB GUI_OnClick (ctrlId AS INTEGER)
    DIM res AS LONG
    SELECT CASE ctrlId
        CASE btnGreet
            res = GUI_MsgBox&("QBForm-PE WinAPI", "Hello, " + GUI_GetText$(txtName) + "!", WIN_MB_OK OR WIN_MB_ICONINFO)
            GUI_SetText lblStatus, "Greeted " + GUI_GetText$(txtName)

        CASE togTopMost
            GUI_SetTopMost GUI_GetChecked%(togTopMost)
            IF GUI_GetChecked%(togTopMost) THEN
                GUI_SetText lblStatus, "Window is now Always-On-Top (user32 SetWindowPos)"
            ELSE
                GUI_SetText lblStatus, "Always-On-Top disabled"
            END IF

        CASE btnBeep
            GUI_Beep
            GUI_SetText lblStatus, "Triggered user32 MessageBeep"

        CASE btnFlash
            GUI_Flash
            GUI_SetText lblStatus, "Triggered user32 FlashWindow"

        CASE btnClose
            GUI_Stop
    END SELECT
END SUB

SUB GUI_OnChange (ctrlId AS INTEGER)
    SELECT CASE ctrlId
        CASE sldLevel
            DIM v AS DOUBLE
            v = GUI_GetValue#(sldLevel)
            GUI_SetValue prgLevel, v
            GUI_SetText lblStatus, "Slider Value: " + _TRIM$(STR$(INT(v))) + "%"

        CASE cmbTheme
            SELECT CASE GUI_GetSelectedIndex%(cmbTheme)
                CASE 1: GUI_SetTheme THEME_DARK
                CASE 2: GUI_SetTheme THEME_LIGHT
                CASE 3: GUI_SetTheme THEME_CLASSIC
            END SELECT
            GUI_SetText lblStatus, "Theme switched to: " + GUI_GetSelectedText$(cmbTheme)
    END SELECT
END SUB

SUB GUI_OnKeyPress (ctrlId AS INTEGER, keyCode AS LONG)
    IF ctrlId = txtName AND keyCode = 13 THEN
        GUI_OnClick btnGreet
    END IF
END SUB

SUB GUI_OnClose (cancel AS INTEGER)
    cancel = 0
END SUB

'$INCLUDE:'../lib/qbform.bm'
