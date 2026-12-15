$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$expected = @{
    'web/favicon.png' = 64
    'web/icons/Icon-192.png' = 192
    'web/icons/Icon-512.png' = 512
    'web/icons/Icon-maskable-192.png' = 192
    'web/icons/Icon-maskable-512.png' = 512
}

foreach ($entry in $expected.GetEnumerator()) {
    if (-not (Test-Path -LiteralPath $entry.Key)) {
        throw "Missing web icon: $($entry.Key)"
    }
    $image = [System.Drawing.Image]::FromFile((Resolve-Path $entry.Key))
    try {
        if ($image.Width -ne $entry.Value -or $image.Height -ne $entry.Value) {
            throw "$($entry.Key) must be $($entry.Value)x$($entry.Value), got $($image.Width)x$($image.Height)"
        }
    } finally {
        $image.Dispose()
    }
}

$manifest = Get-Content -LiteralPath 'web/manifest.json' -Raw | ConvertFrom-Json
if ($manifest.name -ne 'TemuTim' -or $manifest.short_name -ne 'TemuTim') {
    throw 'Web app name must be TemuTim.'
}
if ($manifest.description -ne 'Temukan tim dan kolaborator kampus UPI.') {
    throw 'Web app description is not branded for TemuTim.'
}
if ($manifest.theme_color -ne '#CE263F' -or $manifest.background_color -ne '#FFF4F6') {
    throw 'Web app theme colors do not match the TemuTim design system.'
}

Write-Output 'Web branding verification passed.'
