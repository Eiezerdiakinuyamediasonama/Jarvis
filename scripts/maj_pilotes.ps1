param([string]$Journal)
# Installe les mises a jour de PILOTES proposees par Windows Update (et seulement celles-la).
Start-Transcript -Path $Journal -Force | Out-Null
try {
    $session = New-Object -ComObject Microsoft.Update.Session
    $res = $session.CreateUpdateSearcher().Search("IsInstalled=0 and Type='Driver'")
    "Pilotes trouves : $($res.Updates.Count)"
    if ($res.Updates.Count -eq 0) { "Rien a installer."; return }
    $liste = New-Object -ComObject Microsoft.Update.UpdateColl
    foreach ($u in $res.Updates) {
        " - $($u.Title)"
        if (-not $u.EulaAccepted) { $u.AcceptEula() }
        [void]$liste.Add($u)
    }
    "Telechargement..."
    $dl = $session.CreateUpdateDownloader(); $dl.Updates = $liste
    $r1 = $dl.Download(); "Telechargement : code $($r1.ResultCode) (2 = reussi)"
    "Installation..."
    $inst = $session.CreateUpdateInstaller(); $inst.Updates = $liste
    $r2 = $inst.Install()
    "Installation : code $($r2.ResultCode) (2 = reussi, 3 = reussi avec erreurs)"
    for ($i = 0; $i -lt $liste.Count; $i++) { " - $($liste.Item($i).Title) : code $($r2.GetUpdateResult($i).ResultCode)" }
    "Redemarrage necessaire : $($r2.RebootRequired)"
} catch { "ERREUR : $($_.Exception.Message)" }
finally { Stop-Transcript | Out-Null }
