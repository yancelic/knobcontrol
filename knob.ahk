#Requires AutoHotkey v2.0
#SingleInstance Force
; Düğmeyi hızlı çevirince çıkan "71 hotkeys..." uyarısını kapatır
A_MaxHotkeysPerInterval := 1000

; Düğmeye bas: mod değiştir. Düğmeyi çevir: o modun işini yap.
modes := ["Ses", "Spotify", "Şarkı", "Sekme"]
mode := 1

; Düğme bir tıkta birkaç sinyal yolluyor. Her mod bu kadar ms'de en fazla 1 kez çalışır.
; Çok yavaşsa sayıyı küçült, hâlâ fazla atlıyorsa büyüt.
delay := Map("Ses", 0, "Spotify", 0, "Şarkı", 600, "Sekme", 400)

; Her modun sesi (sırası modes ile aynı): tek nota, yukarı iki nota, aşağı iki nota, çift tık
modeSounds := ["ses.wav", "spotify.wav", "sarki.wav", "sekme.wav"]

; Düğme menüsü ve ayarlar (bkz. menu.ahk)
#Include menu.ahk

; Tek bas: mod menüsü. Çift bas: ayarlar menüsü.
; (Çoğu düğme basılı tutulmayı bildirmiyor, bu yüzden uzun basış yerine çift basış.)
pressPending := false
$Volume_Mute:: {
    global pressPending
    if (ui != "")                 ; menü açıkken her basış anında işler
        return ShortPress()
    if pressPending {             ; ikinci basış 300 ms içinde geldi
        pressPending := false
        SetTimer(SinglePress, 0)
        return LongPress()
    }
    pressPending := true
    SetTimer(SinglePress, -300)
}

SinglePress() {
    global pressPending := false
    ShortPress()
}

$Volume_Up::Turn(1)
$Volume_Down::Turn(-1)

Turn(dir) {
    static last := 0
    if (ui != "")
        return MenuTurn(dir)
    name := modes[mode]
    if (A_TickCount - last < delay[name])
        return
    last := A_TickCount
    switch name {
        case "Ses":           SetRealVolume(dir)
        case "Spotify":       SpotifyApiVolume(dir)
        case "Şarkı":         SkipSong(dir)
        ; Ctrl+Tab Vivaldi'de "son kullanılan sekme"ye gider; PgDn/PgUp sıradaki sekmeye
        case "Sekme":         Send(dir > 0 ? "^{PgDn}" : "^{PgUp}")
    }
}

; Ses modu varsayılan olarak Windows'un normal ses tuşunu gönderir: çoğu bilgisayarda bu yeterli.
; SteelSeries Sonar, Voicemeeter gibi sanal ses cihazı kullanıyorsan Windows sesi gerçek kulaklığını
; değiştirmeyebilir. O zaman ayarlar.ini'ye gerçek cihaz adlarını yaz (README'ye bak):
;   [ses]
;   cihazlar=Kulaklıklar (Örnek Kulaklık)|Hoparlör (Örnek Ses Kartı)
realOutputs := []
for dev in StrSplit(IniRead(A_ScriptDir "\ayarlar.ini", "ses", "cihazlar", ""), "|")
    if (Trim(dev) != "")
        realOutputs.Push(Trim(dev))
volStep := 2
spotifyStep := 2   ; Spotify modunda her sinyalde % kaç değişsin

SetRealVolume(dir) {
    ; Windows'un kendi ses tuşu: ekrandaki ses göstergesi her zamanki gibi çıkar.
    Send(dir > 0 ? "{Volume_Up}" : "{Volume_Down}")
    ; ayarlar.ini'de cihaz yazılıysa onların sesini de değiştir (sanal ses cihazı kullananlar için)
    for dev in realOutputs
        try SoundSetVolume((dir > 0 ? "+" : "-") volStep, , dev)
}

; ---- Spotify ses çubuğu, Spotify Web API ile (pencere önde olmasa da çalışır) ----
; spotify.ini'yi spotify-kurulum.ps1 oluşturur. Ses sürücülerine dokunmaz, sadece internet isteği.
spIni := A_ScriptDir "\spotify.ini"
spPending := ""

SpotifyApiVolume(dir) {
    global spPending
    static vol := "", lastTurn := 0
    if !FileExist(spIni)
        return ShowCorner("Önce Spotify kurulumunu yap")
    ; yeni bir çevirme hareketinde Spotify'daki gerçek sesi bir kez oku, sonra yerelde say
    if (vol = "" || A_TickCount - lastTurn > 3000) {
        vol := SpotifyGetVolume()
        if (vol = "")
            return ShowCorner("Spotify'da çalan bir şey yok")
    }
    lastTurn := A_TickCount
    vol := Min(100, Max(0, vol + dir * spotifyStep))
    ShowCorner("Spotify: %" vol)
    ; çevirme bitince (150 ms sessizlik) tek istek gönder
    spPending := vol
    SetTimer(SpotifyPush, -150)
}

SpotifyPush() {
    try SpotifyApi("PUT", "/me/player/volume?volume_percent=" spPending)
}

SpotifyGetVolume() {
    try {
        req := SpotifyApi("GET", "/me/player")
        if (req.Status = 200 && RegExMatch(req.ResponseText, '"volume_percent"\s*:\s*(\d+)', &m))
            return Integer(m[1])
    }
    return ""
}

SpotifyApi(method, path) {
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.Open(method, "https://api.spotify.com/v1" path, false)
    req.SetRequestHeader("Authorization", "Bearer " SpotifyToken())
    req.Send("")
    return req
}

; Erişim anahtarı 1 saat geçerli; süresi dolunca refresh_token ile yenisini al.
SpotifyToken() {
    static token := "", expires := 0
    if (token != "" && A_TickCount < expires)
        return token
    req := ComObject("WinHttp.WinHttpRequest.5.1")
    req.Open("POST", "https://accounts.spotify.com/api/token", false)
    req.SetRequestHeader("Authorization", "Basic " IniRead(spIni, "spotify", "basic"))
    req.SetRequestHeader("Content-Type", "application/x-www-form-urlencoded")
    req.Send("grant_type=refresh_token&refresh_token=" IniRead(spIni, "spotify", "refresh_token"))
    if !RegExMatch(req.ResponseText, '"access_token"\s*:\s*"([^"]+)"', &m)
        throw Error("Spotify girişi geçersiz, kurulumu tekrar yap")
    if RegExMatch(req.ResponseText, '"refresh_token"\s*:\s*"([^"]+)"', &r)
        IniWrite(r[1], spIni, "spotify", "refresh_token")
    token := m[1], expires := A_TickCount + 50 * 60 * 1000
    return token
}

; Ekranın sağ üst köşesinde kısa yazı (fare yanında değil)
ShowCorner(text) {
    CoordMode("ToolTip", "Screen")
    ToolTip(text, A_ScreenWidth - 200, 10)
    SetTimer(() => ToolTip(), -800)
}

; Spotify açıksa komutu doğrudan ona yolla (arka planda/simge durumunda da çalışır),
; yoksa normal medya tuşu gönder.
SkipSong(dir) {
    DetectHiddenWindows(true)
    for hwnd in WinGetList("ahk_exe Spotify.exe") {
        if (WinGetTitle(hwnd) != "") {
            ; WM_APPCOMMAND: 11 = sonraki şarkı, 12 = önceki şarkı
            PostMessage(0x319, 0, (dir > 0 ? 11 : 12) << 16, , hwnd)
            return
        }
    }
    Send(dir > 0 ? "{Media_Next}" : "{Media_Prev}")
}
