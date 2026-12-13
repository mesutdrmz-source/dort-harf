<#
.SYNOPSIS
  Tek komutla Dört Harf release paketi derler (Android AAB / APK veya Web).
.EXAMPLE
  .\scripts\build_release.ps1 -Target appbundle
  .\scripts\build_release.ps1 -Target apk
  .\scripts\build_release.ps1 -Target web
#>
param(
    [ValidateSet('appbundle', 'apk', 'web')]
    [string]$Target = 'appbundle',
    [string]$EnvFile = 'release_env.json'
)

$ErrorActionPreference = 'Stop'

$defineArgs = @()
if (Test-Path $EnvFile) {
    Write-Host "[Dört Harf] Canlı ortam anahtarları yükleniyor: $EnvFile" -ForegroundColor Green
    $defineArgs = @("--dart-define-from-file=$EnvFile")
} else {
    Write-Host "[Dört Harf] UYARI: '$EnvFile' bulunamadı; varsayılan test/yerel ayarlarla derleniyor." -ForegroundColor Yellow
}

Write-Host "[Dört Harf] flutter build $Target --release başlatılıyor..." -ForegroundColor Cyan
& flutter build $Target --release @defineArgs
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[Dört Harf] Derleme başarıyla tamamlandı!" -ForegroundColor Green
