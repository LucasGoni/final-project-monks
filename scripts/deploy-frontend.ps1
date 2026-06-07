$ErrorActionPreference = 'Stop'
$project = 'monkdoc-17a9f'

Push-Location "$PSScriptRoot\..\frontend"
try {
  Write-Host "==> Installing Flutter dependencies..." -ForegroundColor Cyan
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }

  Write-Host "==> Building Flutter web (release)..." -ForegroundColor Cyan
  flutter build web --release
  if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed' }

  Write-Host "==> Deploying to App Engine..." -ForegroundColor Cyan
  gcloud app deploy app.yaml --project=$project --quiet
  if ($LASTEXITCODE -ne 0) { throw 'gcloud app deploy failed' }

  Write-Host ""
  Write-Host "==> Frontend deploy completo." -ForegroundColor Green
  Write-Host "    URL: https://$project.uc.r.appspot.com/"
}
finally { Pop-Location }
