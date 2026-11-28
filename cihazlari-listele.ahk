#Requires AutoHotkey v2.0
; Bilgisayardaki ses cihazlarının adlarını gösterir ve panoya kopyalar.
; Sadece okur, hiçbir ayarı değiştirmez. Adları ayarlar.ini'deki [ses] cihazlar= satırına yazabilirsin.
list := ""
loop {
    try name := SoundGetName(, A_Index)
    catch
        break
    list .= name "`n"
}
default := ""
try default := SoundGetName()
A_Clipboard := list
MsgBox("Ses cihazların (panoya da kopyalandı):`n`n" list "`nVarsayılan cihaz: " default
    . "`n`nSanal cihaz kullanıyorsan (Sonar, Voicemeeter, VB-Cable...) gerçek kulaklık/hoparlör adlarını"
    . " ayarlar.ini'ye | ile ayırarak yaz. Mikrofonları yazma.", "Ses cihazları")
