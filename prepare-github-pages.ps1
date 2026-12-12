param(
    [Parameter(Mandatory = $true)]
    [string]$RendererOutput,
    [ValidatePattern('^[a-z0-9][a-z0-9-]*$')]
    [string]$PackId
)

$ErrorActionPreference = 'Stop'
$siteRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
$sourceRoot = (Resolve-Path -LiteralPath $RendererOutput).Path
$validSlots = @('1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', 'prop_0', 'prop_1', 'prop_2', 'prop_6', 'prop_7')
$slotPattern = ($validSlots | ForEach-Object { [regex]::Escape($_) }) -join '|'
$imagePattern = '^(male|female)/(' + $slotPattern + ')/(0|[1-9][0-9]*)\.png$'
$items = New-Object 'System.Collections.Generic.List[object]'
$existingItems = @()
$copied = 0

$manifestPath = Join-Path $siteRoot 'images\manifest.json'
if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
    $parsedManifest = ConvertFrom-Json -InputObject (Get-Content -LiteralPath $manifestPath -Raw)
    if ($parsedManifest -isnot [System.Array]) {
        throw "Le catalogue '$manifestPath' doit contenir un tableau JSON d'images."
    }
    $existingItems = @($parsedManifest)
}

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

        $publicPath = if ($PackId) {
            'images/packs/' + $PackId + '/' + $relativePath
        } else {
            'images/' + $relativePath
        }
        $destination = Join-Path $siteRoot ($publicPath -replace '/', '\')
        $destinationDirectory = Split-Path -Parent $destination
        if (-not (Test-Path -LiteralPath $destinationDirectory)) {
            New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
        }

        if ([System.IO.Path]::GetFullPath($file.FullName) -ne [System.IO.Path]::GetFullPath($destination)) {
            Copy-Item -LiteralPath $file.FullName -Destination $destination -Force
        }

        $parts = $relativePath -split '/'
        $item = [ordered]@{
            path = $publicPath
            sex = $parts[0]
            slot = $parts[1]
            number = [System.IO.Path]::GetFileNameWithoutExtension($parts[2])
        }
        if ($PackId) {
            $item.pack = $PackId
        }
        [void]$items.Add($item)
        $copied++
    }
}

if ($copied -eq 0) {
    throw "Aucun PNG compatible trouvé dans '$sourceRoot'. Vérifie que le renderer a produit male/<emplacement>/<numéro>.png."
}

$preservedItems = if ($PackId) {
    @($existingItems | Where-Object { -not ($_.path -like ('images/packs/' + $PackId + '/*')) })
} else {
    @($existingItems | Where-Object { $_.path -like 'images/packs/*' })
}
$allItems = @($preservedItems) + @($items.ToArray())
$manifestJson = ConvertTo-Json -InputObject $allItems -Depth 4
$utf8WithoutBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($manifestPath, $manifestJson, $utf8WithoutBom)

Write-Host "$copied PNG préparé(s) dans '$publicPath' et images/manifest.json mis à jour."
Write-Host "Le catalogue contient $($allItems.Count) entrée(s). Publie les images et le manifeste dans ton dépôt GitHub."
