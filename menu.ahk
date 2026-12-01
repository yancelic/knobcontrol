; ---- Düğme menüsü: GDI+ ile çizilen yumuşak kenarlı yuvarlak menü ----
; Kısa bas: mod menüsü (çevir: seç, bas: onayla).
; Çift bas: ayarlar menüsü (çevir: ayar seç, bas: değiştir, çevir: değer, bas: tamam).
; Menü sadece açılırken ve seçim değişince çizilir; kapalıyken işlemci kullanmaz.
; Pencere odak almaz ve tıklamaları geçirir: oyunda giriş gecikmesi yapmaz.

cfgFile := A_ScriptDir "\ayarlar.ini"
cfgDefs := [
    {name: "Konum", labels: ["Sağ alt", "Sağ üst", "Sol alt", "Sol üst"]},
    {name: "Boyut", labels: ["Küçük", "Orta", "Büyük"]},
    {name: "Renk",  labels: ["Yeşil", "Mavi", "Mor", "Turuncu", "Pembe"]},
    {name: "Ses",   labels: ["Açık", "Kapalı"]},
    {name: "Kapat", labels: [""]},
]
cfgColors := ["1DB954", "3B82F6", "A855F7", "F59E0B", "EC4899"]
cfgSizes  := [170, 200, 240]
cfg := Map()
for d in cfgDefs {
    v := IniRead(cfgFile, "menu", d.name, d.name = "Boyut" ? 2 : 1)
    cfg[d.name] := IsInteger(v) ? Min(Max(Integer(v), 1), d.labels.Length) : 1   ; elle bozulmuş ini'ye karşı
}
menuStep := 150   ; menüde bir sonraki öğeye geçmek için en az bu kadar ms (düğme bir tıkta çok sinyal yolluyor)
ui := ""          ; "" kapalı, "modes", "settings", "edit"
sel := 1

DllCall("LoadLibrary", "str", "gdiplus", "ptr")
_si := Buffer(24, 0), NumPut("uint", 1, _si)
DllCall("gdiplus\GdiplusStartup", "ptr*", &_gdipToken := 0, "ptr", _si, "ptr", 0)
; WS_EX_LAYERED (yarı saydam, yumuşak kenar) + NOACTIVATE + TRANSPARENT (tıklamalar geçer)
knobMenu := Gui("-Caption +AlwaysOnTop +ToolWindow +E0x80000 +E0x08000000 +E0x20")

ShortPress() {
    global ui, mode, sel
    switch ui {
        case "":
            ui := "modes", sel := mode
            MenuShow()
        case "modes":
            mode := sel
            MenuHide()
            if (cfg["Ses"] = 1)
                try SoundPlay(A_ScriptDir "\sounds\" modeSounds[mode])
        case "settings":
            if (cfgDefs[sel].name = "Kapat")
                return MenuHide()
            ui := "edit"
            MenuShow()
        case "edit":
            ui := "settings"
            MenuShow()
    }
}

LongPress() {
    global ui, sel
    if (ui = "settings" || ui = "edit")
        return MenuHide()
    ui := "settings", sel := 1
    MenuShow()
}

MenuTurn(dir) {
    global sel
    static last := 0
    if (A_TickCount - last < menuStep)
        return
    last := A_TickCount
    if (ui = "edit") {
        d := cfgDefs[sel], n := d.labels.Length
        cfg[d.name] := Mod(cfg[d.name] - 1 + dir + n, n) + 1
        IniWrite(cfg[d.name], cfgFile, "menu", d.name)
    } else {
        n := ui = "modes" ? modes.Length : cfgDefs.Length
        sel := Mod(sel - 1 + dir + n, n) + 1
    }
    MenuShow()
}

MenuShow() {
    SetTimer(MenuHide, ui = "modes" ? -4000 : -10000)   ; dokunulmazsa kapanır
    if (ui = "modes")
        return MenuRender(modes, modes[sel], "bas: seç", false)
    labels := []
    for d in cfgDefs
        labels.Push(d.name)
    d := cfgDefs[sel]
    if (d.name = "Kapat")
        MenuRender(labels, "Kapat", "bas: kapat", false)
    else
        MenuRender(labels, d.labels[cfg[d.name]], ui = "edit" ? "bas: tamam" : "bas: değiştir", ui = "edit")
}

MenuHide() {
    global ui
    SetTimer(MenuHide, 0)
    knobMenu.Hide()
    ui := ""
}

MenuRender(labels, title, hint, editing) {
    k := A_ScreenDPI / 96
    S := Round(cfgSizes[cfg["Boyut"]] * k)
    accent := 0xFF000000 | Integer("0x" cfgColors[cfg["Renk"]])

    hdc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    bi := Buffer(40, 0)
    NumPut("uint", 40, "int", S, "int", -S, "ushort", 1, "ushort", 32, bi)
    hbm := DllCall("CreateDIBSection", "ptr", hdc, "ptr", bi, "uint", 0, "ptr*", 0, "ptr", 0, "uint", 0, "ptr")
    obm := DllCall("SelectObject", "ptr", hdc, "ptr", hbm, "ptr")
    DllCall("gdiplus\GdipCreateFromHDC", "ptr", hdc, "ptr*", &g := 0)
    DllCall("gdiplus\GdipSetSmoothingMode", "ptr", g, "int", 4)
    DllCall("gdiplus\GdipSetTextRenderingHint", "ptr", g, "int", 4)

    c := S / 2, n := labels.Length, step := 360 / n
    ; gövde
    G_Fill(g, 0xFF121212, c, c - 1)
    G_Arc(g, 0xFF2C2C2C, c, c - 1.5, 0, 360, 1.2 * k)
    ; dış halka: gri iz + seçili dilim
    ringR := c - 13 * k
    G_Arc(g, 0xFF242424, c, ringR, 0, 360, 5 * k)
    G_Arc(g, accent, c, ringR, -90 + (sel - 1) * step - (step - 16) / 2, step - 16, (editing ? 7 : 5) * k)
    ; iç disk (düğmenin kendisi)
    innerR := S * 0.2
    G_Fill(g, 0xFF1C1C1C, c, innerR)
    G_Arc(g, 0xFF2A2A2A, c, innerR, 0, 360, 1 * k)
    ; çevredeki etiketler
    ; halka ile iç disk arasının tam ortası; yazı bu boşluğa sığacak boyutta
    labelR := (ringR - 3 * k + innerR) / 2
    for i, t in labels {
        a := (-90 + (i - 1) * step) * 0.0174532925
        G_Text(g, t, c + labelR * Cos(a), c + labelR * Sin(a), ringR - innerR - 6 * k, S * 0.044, i = sel ? 0xFFFFFFFF : 0xFF767676, i = sel)
    }
    ; orta: seçili öğe + ipucu
    G_Text(g, title, c, c - S * 0.025, innerR * 2, S * 0.068, editing ? accent : 0xFFFFFFFF, true)
    G_Text(g, hint, c, c + S * 0.065, S * 0.55, S * 0.043, 0xFF707070, false)

    MonitorGetWorkArea(MonitorGetPrimary(), &l, &t, &r, &b)
    p := cfg["Konum"], m := Round(20 * k)   ; 1 sağ alt, 2 sağ üst, 3 sol alt, 4 sol üst
    x := p >= 3 ? l + m : r - S - m
    y := (p = 2 || p = 4) ? t + m : b - S - m
    pt := Buffer(8), NumPut("int", x, "int", y, pt)
    sz := Buffer(8), NumPut("int", S, "int", S, sz)
    src := Buffer(8, 0)
    blend := Buffer(4), NumPut("uchar", 0, "uchar", 0, "uchar", 255, "uchar", 1, blend)   ; piksel bazlı saydamlık
    DllCall("UpdateLayeredWindow", "ptr", knobMenu.Hwnd, "ptr", 0, "ptr", pt, "ptr", sz, "ptr", hdc, "ptr", src, "uint", 0, "ptr", blend, "uint", 2)
    ; Her açılışta en üste geri koy: sonradan açılan "her zaman üstte" pencereler (oyun, sistem araçları,
    ; diğer uygulamalar) menüyü arkada bırakmasın. HWND_TOPMOST + NOMOVE|NOSIZE|NOACTIVATE|SHOWWINDOW
    DllCall("SetWindowPos", "ptr", knobMenu.Hwnd, "ptr", -1, "int", 0, "int", 0, "int", 0, "int", 0, "uint", 0x53)

    DllCall("gdiplus\GdipDeleteGraphics", "ptr", g)
    DllCall("SelectObject", "ptr", hdc, "ptr", obm)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", hdc)
}

G_Fill(g, argb, c, r, cx := c, cy := c) {
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br := 0)
    DllCall("gdiplus\GdipFillEllipse", "ptr", g, "ptr", br, "float", cx - r, "float", cy - r, "float", 2 * r, "float", 2 * r)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
}

G_Arc(g, argb, c, r, start, sweep, w) {
    DllCall("gdiplus\GdipCreatePen1", "uint", argb, "float", w, "int", 2, "ptr*", &pen := 0)
    DllCall("gdiplus\GdipSetPenStartCap", "ptr", pen, "int", 2)   ; yuvarlak uç
    DllCall("gdiplus\GdipSetPenEndCap", "ptr", pen, "int", 2)
    DllCall("gdiplus\GdipDrawArc", "ptr", g, "ptr", pen, "float", c - r, "float", c - r, "float", 2 * r, "float", 2 * r, "float", start, "float", sweep)
    DllCall("gdiplus\GdipDeletePen", "ptr", pen)
}

G_Text(g, str, cx, cy, w, px, argb, bold) {
    DllCall("gdiplus\GdipCreateFontFamilyFromName", "wstr", "Segoe UI", "ptr", 0, "ptr*", &fam := 0)
    DllCall("gdiplus\GdipCreateFont", "ptr", fam, "float", px, "int", bold ? 1 : 0, "int", 2, "ptr*", &font := 0)
    DllCall("gdiplus\GdipCreateStringFormat", "int", 0, "int", 0, "ptr*", &fmt := 0)
    DllCall("gdiplus\GdipSetStringFormatAlign", "ptr", fmt, "int", 1)       ; yatay orta
    DllCall("gdiplus\GdipSetStringFormatLineAlign", "ptr", fmt, "int", 1)   ; dikey orta
    DllCall("gdiplus\GdipCreateSolidFill", "uint", argb, "ptr*", &br := 0)
    h := px * 2
    rc := Buffer(16), NumPut("float", cx - w / 2, "float", cy - h / 2, "float", w, "float", h, rc)
    DllCall("gdiplus\GdipDrawString", "ptr", g, "wstr", str, "int", -1, "ptr", font, "ptr", rc, "ptr", fmt, "ptr", br)
    DllCall("gdiplus\GdipDeleteBrush", "ptr", br)
    DllCall("gdiplus\GdipDeleteStringFormat", "ptr", fmt)
    DllCall("gdiplus\GdipDeleteFont", "ptr", font)
    DllCall("gdiplus\GdipDeleteFontFamily", "ptr", fam)
}
