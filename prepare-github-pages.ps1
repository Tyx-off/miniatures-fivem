param(
    [Parameter(Mandatory = $true)]
    [string]$RendererOutput
)

$ErrorActionPreference = 'Stop'
$siteRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceRoot = (Resolve-Path -LiteralPath $RendererOutput).Path
$validSlots = @('1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', 'prop_0', 'prop_1', 'prop_2', 'prop_6', 'prop_7')
$slotPattern = ($validSlots | ForEach-Object { [regex]::Escape($_) }) -join '|'
$imagePattern = '^(male|female)/(' + $slotPattern + ')/(0|[1-9][0-9]*)\.png$'
$items = New-Object 'System.Collections.Generic.List[object]'
$copied = 0

foreach ($sex in @('male', 'female')) {
    $sexRoot = Join-Path $sourceRoot $sex
    if (-not (Test-Path -LiteralPath $sexRoot -PathType Container)) {
        continue
    }

    $resolvedSexRoot = (Resolve-Path -LiteralPath $sexRoot).Path.TrimEnd('\', '/')
    foreach ($file in Get-ChildItem -LiteralPath $resolvedSexRoot -Recurse -File -Filter '*.png') {
        $relative = $file.FullName.Substring($resolvedSexRoot.Length).TrimStart([char[]]@('\', '/')) -replace '\\', '/'
        $relativePath = $sex + '/' + $relative
        if ($relativePath -notmatch $imagePattern) {
            continue
        }

        $destination = Join-Path $siteRoot ('images\' + ($relativePath -replace '/', '\'))
        $destinationDirectory = Split-Path -Parent $destination
        if (-not (Test-Path -LiteralPath $destinationDirectory)) {
            New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
        }

        if ([System.IO.Path]::GetFullPath($file.FullName) -ne [System.IO.Path]::GetFullPath($destination)) {
            Copy-Item -LiteralPath $file.FullName -Destination $destination -Force
        }

        $parts = $relativePath -split '/'
        [void]$items.Add([ordered]@{
            path = 'images/' + $relativePath
            sex = $parts[0]
            slot = $parts[1]
            number = [System.IO.Path]::GetFileNameWithoutExtension($parts[2])
        })
        $copied++
    }
}

if ($copied -eq 0) {
    throw "Aucun PNG compatible trouvé dans '$sourceRoot'. Vérifie que le renderer a produit male/<emplacement>/<numéro>.png."
}

$manifestPath = Join-Path $siteRoot 'images\manifest.json'
$manifestJson = ConvertTo-Json -InputObject @($items.ToArray()) -Depth 4
$utf8WithoutBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($manifestPath, $manifestJson, $utf8WithoutBom)

Write-Host "$copied PNG préparé(s) et images/manifest.json mis à jour."
Write-Host "Publie les dossiers images/male et images/female ainsi que le manifeste dans ton dépôt GitHub."
