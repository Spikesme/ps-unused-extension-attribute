# Welche extensionAttribute (CustomAttribute1..15) werden nirgends genutzt?
# -> Korrigiert: Eigenschaften explizit laden!

Import-Module ExchangeOnlineManagement
Connect-ExchangeOnline -ShowProgress:$true

# Welche Empfänger-Typen zählen für "User"? (hier: UserMailbox + MailUser)
$types = 'UserMailbox','MailUser'   # ggf. erweitern: 'SharedMailbox' etc.

# Eigenschaftsnamen zusammenbauen
$attrProps = 1..15 | ForEach-Object { "CustomAttribute$_" }
$selectProps = @('DisplayName','PrimarySmtpAddress','RecipientTypeDetails') + $attrProps

# EXO V3: CustomAttribute1..15 explizit anfordern!
$recipients = Get-EXORecipient -ResultSize Unlimited -RecipientTypeDetails $types -Properties $attrProps |
              Select-Object $selectProps

if (-not $recipients) {
    Write-Host "Keine passenden Benutzer gefunden." -ForegroundColor Yellow
    Disconnect-ExchangeOnline -Confirm:$false
    return
}

# Zählen, was befüllt ist (Trim gegen Leerzeichen)
$stats = 1..15 | ForEach-Object {
    $name = "CustomAttribute$_"
    $nonEmptyCount = ($recipients | Where-Object {
        $val = $_.$name
        ($null -ne $val) -and (("$val" ).Trim() -ne "")
    }).Count

    [pscustomobject]@{
        Attribute         = $name
        NonEmptyCount     = $nonEmptyCount
        IsCompletelyFree  = ($nonEmptyCount -eq 0)
    }
}

# Übersicht
$stats | Sort-Object Attribute | Format-Table -AutoSize

# Explizit freie Attribute
$free = $stats | Where-Object IsCompletelyFree | Select-Object -ExpandProperty Attribute
Write-Host "`nKomplett unbenutzt:" -ForegroundColor Green
if ($free) { $free -join ", " | Write-Host } else { Write-Host "Keines – alle werden irgendwo verwendet." -ForegroundColor Yellow }

# Optional: CSV
# $stats | Export-Csv -NoTypeInformation -Encoding UTF8 ".\CustomAttribute_Usage.csv"

Disconnect-ExchangeOnline -Confirm:$false
