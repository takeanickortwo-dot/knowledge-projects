#Requires AutoHotkey v2.0

; ─── Hotkey: Win+Shift+V ────────────────────────────────────────
#+v:: {
    ; 1. Get the selected file in File Explorer
    filePath := GetSelectedFile()
    if !filePath {
        ToolTip "No file selected or active window isn't Explorer.", 930, 1
        SetTimer () => ToolTip(), -2000
        return
    }

    ; 2. Upload to 0x0.st using curl (built into Windows)
    ;    -F "file=@full_path"  → multipart form upload
    ;    -s                   → silent mode (no progress)
    ;    -S                   → show error if it fails
    ;    -L                   → follow redirects (just in case)
    SplitPath filePath, &fileName
    cmd := Format('curl -F "file=@{}" -sSL "https://0x0.st"', filePath)

    shell := ComObject("WScript.Shell")
    exec := shell.Exec(cmd)
    ; Wait for the upload to complete
    while exec.Status = 0
        Sleep 100
    link := exec.StdOut.ReadAll()
    ; Trim trailing newline/carriage return
    link := Trim(link, "`r`n ")

    if (link = "" or InStr(link, "error") or !InStr(link, "http")) {
        ToolTip "Upload failed. Check your internet or file size (max 512MB).", 930, 1
        SetTimer () => ToolTip(), -3000
        return
    }

    ; 3. Put the URL on the clipboard
    A_Clipboard := link

    ; 4. Feedback
    ToolTip "Link copied!`n" link, 930, 1
    SetTimer () => ToolTip(), -4000
}

; ─── Helper: get selected file from Explorer via COM ─────────────
GetSelectedFile() {
    try {
        shellApp := ComObject("Shell.Application")
        for window in shellApp.Windows {
            if (window.hWnd = WinActive("A")) {
                for item in window.Document.SelectedItems
                    return item.Path
            }
        }
    }
    return ""
}