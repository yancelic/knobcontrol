# Spotify Web API tek seferlik giriş. Sonuç: spotify.ini (knob.ahk bunu okur).
$ErrorActionPreference = 'Stop'
# 'PowerShell ile çalıştır' penceresi hata olunca hemen kapanmasın
trap { Write-Host "`nHata: $_" -ForegroundColor Red; Read-Host 'Kapatmak için Enter'; exit 1 }
$ini      = Join-Path $PSScriptRoot 'spotify.ini'
$redirect = 'http://127.0.0.1:8888/callback'
$scope    = 'user-read-playback-state user-modify-playback-state'

$id  = (Read-Host 'Client ID').Trim()
$sec = Read-Host 'Client Secret (yazarken görünmez)' -AsSecureString
$secret = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($sec)).Trim()
$basic  = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes("${id}:${secret}"))
$state  = [guid]::NewGuid().ToString('N')

$url = 'https://accounts.spotify.com/authorize?response_type=code' +
       "&client_id=$id&state=$state" +
       '&scope=' + [uri]::EscapeDataString($scope) +
       '&redirect_uri=' + [uri]::EscapeDataString($redirect)

# Spotify'ın izin sonrası yönlendirmesini yakalamak için yerel mini sunucu (sadece bu bilgisayardan erişilir)
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 8888)
$listener.Start()
Start-Process $url
Write-Host "`nTarayıcıda Spotify izin sayfası açıldı. 'Kabul et' / 'Agree' butonuna bas..." -ForegroundColor Cyan

$code = $null
try {
    while (-not $code) {
        $client = $listener.AcceptTcpClient()
        $stream = $client.GetStream()
        $line   = [IO.StreamReader]::new($stream).ReadLine()   # GET /callback?code=...&state=... HTTP/1.1
        $ok     = $line -match '^GET /callback\?'
        $body   = if ($ok) { 'Tamam! Bu sekmeyi kapatabilirsin.' } else { '' }
        $resp   = "HTTP/1.1 200 OK`r`nContent-Type: text/plain; charset=utf-8`r`nContent-Length: $([Text.Encoding]::UTF8.GetByteCount($body))`r`nConnection: close`r`n`r`n$body"
        $bytes  = [Text.Encoding]::UTF8.GetBytes($resp)
        $stream.Write($bytes, 0, $bytes.Length); $client.Close()
        if (-not $ok) { continue }   # tarayıcının boş/favicon bağlantıları
        if ($line -match '[?&]error=([^&\s]+)') { throw "Spotify izni vermedi: $($Matches[1])" }
        if ($line -notmatch "[?&]state=$state(&|\s)") { throw 'Güvenlik kontrolü tutmadı (state). Tekrar çalıştır.' }
        if ($line -match '[?&]code=([^&\s]+)') { $code = $Matches[1] }
    }
} finally { $listener.Stop() }

$tok = Invoke-RestMethod -Method Post -Uri 'https://accounts.spotify.com/api/token' `
    -Headers @{ Authorization = "Basic $basic" } `
    -Body @{ grant_type = 'authorization_code'; code = $code; redirect_uri = $redirect }

"[spotify]`r`nbasic=$basic`r`nrefresh_token=$($tok.refresh_token)`r`n" | Set-Content -Path $ini -Encoding ascii

# Kontrol: şu anki Spotify sesini oku
$player = Invoke-WebRequest -UseBasicParsing -Uri 'https://api.spotify.com/v1/me/player' -Headers @{ Authorization = "Bearer $($tok.access_token)" }
if ($player.StatusCode -eq 204) {
    Write-Host "`nKurulum tamam. (Şu an Spotify'da çalan bir şey yok, o yüzden ses okunamadı.)" -ForegroundColor Green
} else {
    $vol = ($player.Content | ConvertFrom-Json).device.volume_percent
    Write-Host "`nKurulum tamam. Spotify sesi şu an: %$vol" -ForegroundColor Green
}
Read-Host 'Kapatmak için Enter'
