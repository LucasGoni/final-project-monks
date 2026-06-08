$ErrorActionPreference = 'Stop'
$project = 'monkdoc-17a9f'
$region  = 'us-central1'

Push-Location "$PSScriptRoot\..\backend\functions"
try {
  Write-Host "==> Installing dependencies..." -ForegroundColor Cyan
  npm ci
  if ($LASTEXITCODE -ne 0) { throw 'npm ci failed' }

  Write-Host "==> Building TypeScript..." -ForegroundColor Cyan
  npm run build
  if ($LASTEXITCODE -ne 0) { throw 'npm run build failed' }

  # --- Gen 1 auth triggers (sin --gen2) ---
  Write-Host "==> Deploying onAuthUserCreated (Gen 1 trigger)..." -ForegroundColor Cyan
  gcloud functions deploy onAuthUserCreated `
    --runtime=nodejs20 --region=$region `
    --source=. --entry-point=onAuthUserCreated `
    --trigger-event=providers/firebase.auth/eventTypes/user.create `
    --trigger-resource=$project --project=$project
  if ($LASTEXITCODE -ne 0) { throw 'onAuthUserCreated deploy failed' }

  Write-Host "==> Deploying onAuthUserDeleted (Gen 1 trigger)..." -ForegroundColor Cyan
  gcloud functions deploy onAuthUserDeleted `
    --runtime=nodejs20 --region=$region `
    --source=. --entry-point=onAuthUserDeleted `
    --trigger-event=providers/firebase.auth/eventTypes/user.delete `
    --trigger-resource=$project --project=$project
  if ($LASTEXITCODE -ne 0) { throw 'onAuthUserDeleted deploy failed' }

  # --- Gen 2 callables (17 funciones) ---
  # --allow-unauthenticated es OBLIGATORIO: el SDK Firebase valida el ID token
  # dentro del handler (no via IAM). Sin esto, el frontend recibe 403 antes de
  # entrar al código.
  $callables = @(
    # Auth / admin
    'bootstrapUserSession',
    'setUserRole',
    'setUserStatus',
    # Documents
    'saveDocument',
    'searchDocuments',
    'createFolder',
    'renameFolder',
    'deleteFolder',
    'moveDocumentToFolder',
    'createDocument',
    'createDocumentFromMarkdownFile',
    'lockDocument',
    'unlockDocument',
    'deleteDocument',
    'restoreDocumentVersion',
    # Reviews
    'sendDocumentToReview',
    'approveReviewRequest',
    'rejectReviewRequest'
  )

  foreach ($fn in $callables) {
    Write-Host "==> Deploying $fn (Gen 2 callable)..." -ForegroundColor Cyan
    gcloud functions deploy $fn `
      --gen2 --runtime=nodejs20 --region=$region `
      --source=. --entry-point=$fn `
      --trigger-http --allow-unauthenticated `
      --project=$project
    if ($LASTEXITCODE -ne 0) { throw "$fn deploy failed" }
  }

  Write-Host ""
  Write-Host "==> Backend deploy completo. 19 funciones deployadas (2 Gen1 + 17 Gen2)." -ForegroundColor Green
  Write-Host "    Verificar: gcloud functions list --regions=$region --project=$project"
}
finally { Pop-Location }
