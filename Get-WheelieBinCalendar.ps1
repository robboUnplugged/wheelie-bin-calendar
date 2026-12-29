
<#
.SYNOPSIS
Generates an iCal (.ics) file for bin collection dates.

.DESCRIPTION
Fetches bin collection data from the North Yorkshire Council website,
parses upcoming collection dates, and generates a calendar file with
reminders (6pm the day before collection).

Each collection is assigned a consistent unique identifier (UID) to
support calendar synchronisation and prevent duplicate events.

The calendar is regenerated when collection dates change. If no
changes are detected, the existing calendar file is retained.

If data retrieval or parsing fails, the existing calendar is
preserved to prevent accidental loss of collection dates.

The bin data URL is provided via the BIN_URL environment variable
to avoid exposing address-specific information.

.EXAMPLE
$env:BIN_URL = "your-url-here"
.\Get-WheelieBinCalendar.ps1

.NOTES
Author: robboUnplugged
Created: 2026-03-17
Updated: 2026-12-29

Do not commit your BIN_URL to source control.
#>

$ErrorActionPreference = 'Stop'

# Configure UK culture and output file
$culture = [System.Globalization.CultureInfo]::GetCultureInfo('en-GB')
$outFile = Join-Path $PSScriptRoot 'bins.ics'

# Get URL from environment (GitHub secret)
$url = $env:BIN_URL

if ([string]::IsNullOrWhiteSpace($url)) {
    throw "BIN_URL environment variable not set"
}

Write-Host "Fetching bin data..."

# Get AJAX data
$response = Invoke-RestMethod -Uri $url -TimeoutSec 60
$html = ($response | Where-Object { $_.command -eq "insert" } | Select-Object -First 1).data

# Validate response
if ([string]::IsNullOrWhiteSpace($html)) {
    throw "No council data returned. Existing calendar retained."
}

# Decode HTML
$html = [System.Net.WebUtility]::HtmlDecode($html)

Write-Host "Parsing bin collection data..."

# Extract table rows
$rows = [regex]::Matches($html,'<tr.*?>(.*?)</tr>','Singleline')

# Get current UK date
$today = [System.TimeZoneInfo]::ConvertTimeBySystemTimeZoneId(
    [DateTimeOffset]::UtcNow,
    'GMT Standard Time'
).Date

# Parse collection dates
$events = @(
    foreach ($row in $rows) {

        $cells = [regex]::Matches($row.Groups[1].Value,'<td.*?>(.*?)</td>','Singleline')

        if ($cells.Count -ge 3) {

            $dateText = ($cells[0].Groups[1].Value -replace '<.*?>','').Trim()
            $type = ($cells[2].Groups[1].Value -replace '<.*?>','')
            $type = ($type -replace '\s+',' ').Trim()

            if ($dateText -and $type) {

                $date = [datetime]::Parse($dateText, $culture).Date

                # Exclude past collections
                if ($date -ge $today) {
                    [PSCustomObject]@{
                        Date = $date
                        Type = $type
                    }
                }
            }
        }
    }
)

# Remove duplicate collections and sort
$events = @($events | Sort-Object Date, Type -Unique)

# Validate collection data
if ($events.Count -eq 0) {
    throw "No upcoming collections found. Existing calendar retained."
}

Write-Host "Found $($events.Count) upcoming collections"

# Escape special characters for iCalendar compatibility
function ConvertTo-IcsText {
    param([string]$Text)

    $Text.Replace('\', '\\').
        Replace(';', '\;').
        Replace(',', '\,').
        Replace("`r`n", '\n').
        Replace("`n", '\n').
        Replace("`r", '\n')
}

# Generate UTC timestamp
$timestamp = [datetime]::UtcNow.ToString("yyyyMMdd'T'HHmmss'Z'")

# Build ICS
$ics = @()
$ics += "BEGIN:VCALENDAR"
$ics += "VERSION:2.0"
$ics += "PRODID:-//Wheelie Bin Calendar//EN"
$ics += "CALSCALE:GREGORIAN"
$ics += "METHOD:PUBLISH"
$ics += "X-WR-CALNAME:Bin Collections"
$ics += "X-WR-TIMEZONE:Europe/London"

foreach ($e in $events) {

    $date = $e.Date.ToString("yyyyMMdd")
    $endDate = $e.Date.AddDays(1).ToString("yyyyMMdd")

    # Generate consistent event UID
    $typeId = $e.Type.ToLowerInvariant() -replace '[^a-z0-9]+','-'
    $uid = "bin-$date-$typeId@wheelie-bin-calendar"

    # Escape event text
    $summary = ConvertTo-IcsText "Bin collection – $($e.Type)"
    $description = ConvertTo-IcsText "Bin collection tomorrow – $($e.Type)"

    $ics += "BEGIN:VEVENT"
    $ics += "UID:$uid"
    $ics += "DTSTAMP:$timestamp"
    $ics += "DTSTART;VALUE=DATE:$date"
    $ics += "DTEND;VALUE=DATE:$endDate"
    $ics += "SUMMARY:$summary"
    $ics += "BEGIN:VALARM"
    $ics += "TRIGGER:-PT6H"
    $ics += "ACTION:DISPLAY"
    $ics += "DESCRIPTION:$description"
    $ics += "END:VALARM"
    $ics += "END:VEVENT"
}

$ics += "END:VCALENDAR"

# Compare existing calendar, ignoring generation timestamps
if (Test-Path $outFile) {

    $existing = (
        Get-Content -LiteralPath $outFile -Encoding utf8 |
        Where-Object { $_ -notmatch '^DTSTAMP:' }
    ) -join "`n"

    $proposed = (
        $ics |
        Where-Object { $_ -notmatch '^DTSTAMP:' }
    ) -join "`n"

    if ($existing -ceq $proposed) {
        Write-Host "No calendar changes detected."
        return
    }
}

# Save file using UTF-8 without BOM and CRLF line endings
$content = ($ics -join "`r`n") + "`r`n"

[System.IO.File]::WriteAllText(
    $outFile,
    $content,
    [System.Text.UTF8Encoding]::new($false)
)

Write-Host "Calendar generated: $outFile"
