# Diagnostic du micro : dit lequel des 3 cas connus est en cours et ouvre la
# bonne page pour le reparer. Ne modifie aucun reglage. Lance via diagnostic_micro.bat.

$ErrorActionPreference = "SilentlyContinue"
function Titre($t) { Write-Host ""; Write-Host "== $t ==" -ForegroundColor Cyan }

# --- 1. Le micro est-il desactive dans Windows ? -----------------------------
Titre "1. Micro autorise dans Windows ?"
$base = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Capture"
$micros = Get-ChildItem $base | ForEach-Object {
    $st = (Get-ItemProperty $_.PSPath).DeviceState
    $nom = (Get-ItemProperty "$($_.PSPath)\Properties").'{a45c254e-df1c-4efd-8020-67d146a850e0},2'
    if ($nom -eq "Microphone Array" -and (($st -band 0xF) -eq 1)) { [pscustomobject]@{ Etat = $st } }
}
$desactive = $micros | Where-Object { $_.Etat -ne 1 }
$actif     = $micros | Where-Object { $_.Etat -eq 1 }
if ($actif) {
    Write-Host "OK : 'Microphone Array' est autorise." -ForegroundColor Green
} elseif ($desactive) {
    Write-Host "PROBLEME : 'Microphone Array' est DESACTIVE dans Windows." -ForegroundColor Red
    Write-Host "-> J'ouvre la page. Clique 'Microphone Array' (marque Disabled), puis le bouton 'Allow'."
    Write-Host "   Ne clique rien d'autre et reste sur cette page."
    Start-Process "ms-settings:sound-devices"
    Read-Host "Appuie sur Entree quand tu as clique 'Allow'"
} else {
    Write-Host "PROBLEME : Windows ne trouve aucun 'Microphone Array'." -ForegroundColor Red
    Write-Host "-> Redemarre le PC (Demarrer > Alimentation > Redemarrer, pas 'Arreter')."
    Write-Host "   Si ca persiste : Gestionnaire de peripheriques > Entrees et sorties audio >"
    Write-Host "   'Intel Smart Sound Technology for Digital Microphones' > Desactiver puis Activer."
}

# --- 2. Coupe (mute) dans Windows ? --------------------------------------------
Titre "2. Micros coupes (mute) dans Windows ? (TOUS les micros)"
# Cause n.1 constatee (decembre 2026) : la touche micro de Lenovo (F4) coupe les
# micros ; le micro par defaut peut etre reactive et les autres rester muets.
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.Collections.Generic;
[Guid("5CDF2C82-841E-4546-9722-0CF74078229A"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IAEVd { int a(); int b(); int c(); int d(); int e(); int f(); int GetMasterVolumeLevelScalar(out float v); int g(); int h(); int i(); int j(); int SetMute(bool m, Guid g); int GetMute(out bool m); }
[Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDd { int Activate(ref Guid id, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); int OpenPropertyStore(int a, out IntPtr p); int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id); }
[Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDCd { int GetCount(out int n); int Item(int i, out IMMDd d); }
[Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IMMDEd { int EnumAudioEndpoints(int flow, int mask, out IMMDCd c); }
[ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDEd {}
public static class MicDiag {
  static List<IAEVd> Tous(List<string> ids) { var r = new List<IAEVd>(); var en = (IMMDEd)new MMDEd(); IMMDCd c;
    en.EnumAudioEndpoints(1, 1, out c); int n; c.GetCount(out n);
    for (int k = 0; k < n; k++) { IMMDd d; c.Item(k, out d); string id; d.GetId(out id); ids.Add(id);
      var iid = typeof(IAEVd).GUID; object o; d.Activate(ref iid, 23, IntPtr.Zero, out o); r.Add((IAEVd)o); }
    return r; }
  public static List<string> Etat() { var ids = new List<string>(); var r = new List<string>(); var vs = Tous(ids);
    for (int k = 0; k < vs.Count; k++) { bool m; float l; vs[k].GetMute(out m); vs[k].GetMasterVolumeLevelScalar(out l);
      r.Add(ids[k].Substring(ids[k].LastIndexOf('{')) + "|" + m + "|" + Math.Round(l*100)); }
    return r; }
  public static void ToutDemuter() { foreach (var v in Tous(new List<string>())) v.SetMute(false, Guid.Empty); } }
'@
try {
    $cap = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Capture"
    $muets = 0
    foreach ($ligne in [MicDiag]::Etat()) {
        $g, $mute, $vol = $ligne.Split("|")
        $nom = (Get-ItemProperty "$cap\$g\Properties").'{a45c254e-df1c-4efd-8020-67d146a850e0},2'
        if ($mute -eq "True") { $muets++; Write-Host "PROBLEME : '$nom' est COUPE (muet)." -ForegroundColor Red }
        elseif ([int]$vol -lt 30) { Write-Host "ATTENTION : '$nom' a un volume tres bas ($vol %). Monte-le a 70-90 %." -ForegroundColor Yellow }
        else { Write-Host "OK : '$nom' pas coupe, volume $vol %." -ForegroundColor Green }
    }
    if ($muets -gt 0) {
        Write-Host "-> Appuie sur la touche micro (F4 ou Fn+F4), ou laisse-moi les reactiver." -ForegroundColor Yellow
        if ((Read-Host "Reactiver tous les micros maintenant ? (o/n)") -match '^[oOyY]') {
            [MicDiag]::ToutDemuter(); Write-Host "Tous les micros sont reactives." -ForegroundColor Green
        }
    }
} catch { Write-Host "Impossible de lire (aucun micro actif : voir le point 1)." -ForegroundColor Yellow }

# --- 3. Autorisation de confidentialite --------------------------------------
Titre "3. Applications autorisees a utiliser le micro ?"
$cs = "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone"
if ((Get-ItemProperty $cs).Value -eq "Deny" -or (Get-ItemProperty "$cs\NonPackaged").Value -eq "Deny") {
    Write-Host "PROBLEME : l'acces au micro est bloque. -> J'ouvre la page : active 'Acces au microphone' et 'Autoriser les applications de bureau'." -ForegroundColor Red
    Start-Process "ms-settings:privacy-microphone"
} else { Write-Host "OK : acces au micro autorise." -ForegroundColor Green }

# --- 4. Test reel : est-ce qu'il entend ? ---------------------------------------
Titre "4. Test reel (5 s) : parle quand c'est demande"
Write-Host "Si le resultat est 'AUCUN SON' alors que tout est OK au-dessus :"
Write-Host " - attends 10-20 s et relance ce test (juste apres une reactivation, le micro peut etre muet un instant) ;"
Write-Host " - sinon appuie sur la touche micro barre (F4, ou Fn+F4) : son voyant doit s'eteindre."
