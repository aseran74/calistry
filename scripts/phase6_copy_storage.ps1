<#
.SYNOPSIS
  Copia objetos del bucket InsForge exercises-media → Supabase exercises-media.
.NOTES
  Env: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
  Requiere InsForge UP. Si falla, documentar copia manual (Dashboard / rclone).
#>
$ErrorActionPreference = "Stop"
$Url = $env:SUPABASE_URL
$Key = $env:SUPABASE_SERVICE_ROLE_KEY
if (-not $Url -or -not $Key) { throw "Define SUPABASE_URL y SUPABASE_SERVICE_ROLE_KEY" }

$Tmp = Join-Path $env:TEMP "phase6_exercises_media"
New-Item -ItemType Directory -Force -Path $Tmp | Out-Null

Write-Host "Listando objetos InsForge..."
$list = npx -y @insforge/cli@0.2.8 storage list-objects exercises-media --json 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) { throw "No se pudo listar exercises-media (backend down?). $list" }
Set-Content -Path (Join-Path $Tmp "list.json") -Value $list -Encoding UTF8

# El formato exacto del CLI puede variar; se espera array con key/objectKey/name
$parsed = $list | ConvertFrom-Json
$objects = @()
if ($parsed.objects) { $objects = $parsed.objects }
elseif ($parsed.rows) { $objects = $parsed.rows }
elseif ($parsed -is [System.Array]) { $objects = $parsed }
else { Write-Warning "Formato list-objects desconocido; revisa $Tmp\list.json y copia manual." }

$ok = 0; $fail = 0
foreach ($o in $objects) {
  $objectKey = $o.key; if (-not $objectKey) { $objectKey = $o.objectKey }; if (-not $objectKey) { $objectKey = $o.name }
  if (-not $objectKey) { Write-Warning "skip object sin key: $($o | ConvertTo-Json -Compress)"; continue }
  $local = Join-Path $Tmp ($objectKey -replace '[\\/]', '_')
  Write-Host "download $objectKey"
  npx -y @insforge/cli@0.2.8 storage download $objectKey --bucket exercises-media -o $local
  if ($LASTEXITCODE -ne 0) { $fail++; continue }

  $bytes = [IO.File]::ReadAllBytes($local)
  $contentType = "application/octet-stream"
  if ($objectKey -match '\.png$') { $contentType = "image/png" }
  elseif ($objectKey -match '\.jpe?g$') { $contentType = "image/jpeg" }
  elseif ($objectKey -match '\.webp$') { $contentType = "image/webp" }
  elseif ($objectKey -match '\.mp4$') { $contentType = "video/mp4" }
  elseif ($objectKey -match '\.gif$') { $contentType = "image/gif" }

  $uploadUrl = "$Url/storage/v1/object/exercises-media/$([uri]::EscapeDataString($objectKey).Replace('%2F','/'))"
  # Escape path segments properly
  $escapedKey = ($objectKey -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/'
  $uploadUrl = "$Url/storage/v1/object/exercises-media/$escapedKey"

  $headers = @{
    Authorization = "Bearer $Key"
    apikey = $Key
    "Content-Type" = $contentType
    "x-upsert" = "true"
  }
  try {
    Invoke-RestMethod -Uri $uploadUrl -Method Post -Headers $headers -Body $bytes
    $ok++
    Write-Host "uploaded $objectKey"
  } catch {
    $fail++
    Write-Warning "upload fail $objectKey : $($_.Exception.Message)"
  }
}

Write-Host "Done ok=$ok fail=$fail tmp=$Tmp"
if ($fail -gt 0) { exit 2 }
