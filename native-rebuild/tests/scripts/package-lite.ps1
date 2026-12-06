param(
    [string]$OutputDirectory = '',
    [ValidateSet('Quick', 'Full')][string]$VerificationMode = 'Quick'
)
$ErrorActionPreference = 'Stop'
[Console]::InputEncoding = [Text.UTF8Encoding]::new($false)
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..\..')).Path
$nativeRoot = Join-Path $repoRoot 'native-rebuild'
$releaseRoot = Join-Path $repoRoot 'build-artifacts\native-rebuild\release'
$packageRoot = Join-Path $repoRoot ('build-artifacts\native-rebuild\package-lite\' + [DateTime]::Now.ToString('yyyyMMdd-HHmmss-fff'))
$stage = Join-Path $packageRoot 'stage'
$outputRoot = Join-Path $packageRoot 'output'
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
    $OutputDirectory = Join-Path $repoRoot 'artifacts'
}
$OutputDirectory = [IO.Path]::GetFullPath($OutputDirectory)
$outputName = 'LumeLiteSetup-1.1.6.exe'
$output = Join-Path $OutputDirectory $outputName

New-Item -ItemType Directory -Force -Path $packageRoot, $stage, $outputRoot, $OutputDirectory | Out-Null
$configureLog = Join-Path $packageRoot 'configure.log'
$buildLog = Join-Path $packageRoot 'build.log'

& cmake --preset windows-release -S $nativeRoot -DLUME_LITE_BUILD=ON *> $configureLog
if ($LASTEXITCODE -ne 0) { Get-Content -LiteralPath $configureLog -Tail 80; throw 'Lite configure failed.' }
& cmake --build $releaseRoot --target LumeShell LumeLauncher LumeIconHost --parallel 5 *> $buildLog
if ($LASTEXITCODE -ne 0) { Get-Content -LiteralPath $buildLog -Tail 100; throw 'Lite build failed.' }

$products = @(
    'LumeShell.exe',
    'LumeLauncher.exe',
    # Dock and Launchpad extract icons through this out-of-process helper.
    # Without it every Dock slot renders as an empty placeholder.
    'LumeIconHost.exe',
    'LumeGlass.dll',
    'LumeGlass.NOTICE',
    'WebView2Loader.dll',
    'WebView2-LICENSE.txt',
    'WebView2-NOTICE.txt'
)
foreach ($name in $products) {
    $source = Join-Path $releaseRoot $name
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing lite build product: $name" }
    Copy-Item -LiteralPath $source -Destination (Join-Path $stage $name)
}

$assets = Join-Path $releaseRoot 'Assets'
if (Test-Path -LiteralPath $assets) {
    $assetsDestination = Join-Path $stage 'Assets'
    New-Item -ItemType Directory -Force -Path $assetsDestination | Out-Null
    Copy-Item -Path (Join-Path $assets '*') -Destination $assetsDestination -Recurse
}

Copy-Item -LiteralPath (Join-Path $nativeRoot 'platform\windows\widget_ui\LICENSE') -Destination (Join-Path $stage 'WidgetUI-LICENSE.txt')
Copy-Item -LiteralPath (Join-Path $nativeRoot 'platform\windows\widget_ui\SOURCES.md') -Destination (Join-Path $stage 'WidgetUI-SOURCES.md')
$licenseRoot = Join-Path $nativeRoot 'licenses'
if (Test-Path -LiteralPath $licenseRoot) {
    $licenseDestination = Join-Path $stage 'licenses'
    New-Item -ItemType Directory -Force -Path $licenseDestination | Out-Null
    Copy-Item -Path (Join-Path $licenseRoot '*') -Destination $licenseDestination -Recurse
}

$webViewManifestPath = Join-Path $nativeRoot 'packaging\webview2-runtime.json'
$webViewManifest = Get-Content -LiteralPath $webViewManifestPath -Raw | ConvertFrom-Json
if ($webViewManifest.architecture -ne 'bootstrapper' -or
    $webViewManifest.installerFile -ne 'MicrosoftEdgeWebView2Setup.exe' -or
    $webViewManifest.url -notmatch '^https://go\.microsoft\.com/' -or
    $webViewManifest.sha256 -notmatch '^[A-F0-9]{64}$') {
    throw 'Invalid WebView2 runtime provenance manifest'
}
$webViewRuntimeRoot = Join-Path $repoRoot 'build-artifacts\dependencies\webview2-runtime'
$webViewRuntimeInstaller = Join-Path $webViewRuntimeRoot $webViewManifest.installerFile
if (-not (Test-Path -LiteralPath $webViewRuntimeInstaller -PathType Leaf)) {
    New-Item -ItemType Directory -Force -Path $webViewRuntimeRoot | Out-Null
    $download = $webViewRuntimeInstaller + '.download-' + [guid]::NewGuid().ToString('N')
    try {
        Invoke-WebRequest -Uri $webViewManifest.url -OutFile $download -UseBasicParsing
        $signature = Get-AuthenticodeSignature -FilePath $download
        if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'CN=Microsoft Corporation') {
            throw 'Downloaded WebView2 runtime installer is not signed by Microsoft Corporation'
        }
        Move-Item -LiteralPath $download -Destination $webViewRuntimeInstaller
    } finally {
        if (Test-Path -LiteralPath $download -PathType Leaf) { Remove-Item -LiteralPath $download -Force }
    }
}
if ((Get-FileHash -LiteralPath $webViewRuntimeInstaller -Algorithm SHA256).Hash -ne $webViewManifest.sha256) {
    throw 'Unexpected WebView2 runtime installer hash'
}
Copy-Item -LiteralPath $webViewRuntimeInstaller -Destination (Join-Path $stage $webViewManifest.installerFile)

$uiRoot = Join-Path $releaseRoot 'ui'
$manifest = Join-Path $uiRoot 'payload-manifest.txt'
if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) { throw 'Missing staged UI payload manifest.' }
foreach ($relative in Get-Content -LiteralPath $manifest) {
    if ([string]::IsNullOrWhiteSpace($relative)) { continue }
    if ($relative -match '(^/|(^|/)\.\.(/|$)|:|\\)') { throw "Invalid UI manifest entry: $relative" }
    $source = Join-Path $uiRoot $relative
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing staged UI file: $relative" }
    foreach ($destinationRoot in @((Join-Path $stage 'ui'), (Join-Path $stage 'ui-recovery'))) {
        $destination = Join-Path $destinationRoot $relative
        New-Item -ItemType Directory -Force -Path (Split-Path $destination -Parent) | Out-Null
        Copy-Item -LiteralPath $source -Destination $destination
    }
}
'Lume UI integrity boundary' | Set-Content -LiteralPath (Join-Path $stage 'ui-integrity.stamp') -Encoding ascii

$commit = & git -C $repoRoot rev-parse HEAD
if ($LASTEXITCODE -ne 0) { throw 'Unable to resolve source commit.' }
$notes = @(
    'Lume Lite 1.1.6',
    '',
    '保留：Dock、启动台、灵动岛、图标隐藏、设置与账号。',
    '移除：在线/本地音乐、桌面组件、壁纸、任务栏美化、macOS 最小化动画、轮盘菜单、便签。',
    '说明：为降低安装包体积，精简构建不携带对应辅助进程、运行时和 UI 资源。',
    "Source: $commit",
    "VerificationMode: $VerificationMode"
)
$notes | Set-Content -LiteralPath (Join-Path $stage 'AcceptanceNotes.txt') -Encoding utf8

$iscc = if ($env:LUME_ISCC) { $env:LUME_ISCC } else { '' }
if ([string]::IsNullOrWhiteSpace($iscc)) {
    $candidates = @(
        'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
        'C:\Program Files\Inno Setup 6\ISCC.exe',
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
    )
    $iscc = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
}
if ([string]::IsNullOrWhiteSpace($iscc) -or -not (Test-Path -LiteralPath $iscc -PathType Leaf)) {
    throw 'Inno Setup 6 compiler not found. Set LUME_ISCC or install Inno Setup 6.'
}

$iss = Join-Path $nativeRoot 'packaging\LumeSetupLite.iss'
$icon = Join-Path $nativeRoot 'packaging\lume.ico'
$isccArguments = @(
    "/DSourceDir=$stage",
    "/DOutputDir=$outputRoot",
    "/DOutputBaseFilename=$([IO.Path]::GetFileNameWithoutExtension($outputName))",
    "/DIconFile=$icon",
    "/DWebView2RuntimeInstallerFile=$webViewRuntimeInstaller",
    $iss
)
if ($VerificationMode -eq 'Quick') { $isccArguments += '/DLumeParallelCompression=1' }
& $iscc @isccArguments
if ($LASTEXITCODE -ne 0) { throw 'Inno Setup compilation failed.' }

$built = Join-Path $outputRoot $outputName
if (-not (Test-Path -LiteralPath $built -PathType Leaf)) { throw 'Lite installer was not produced.' }
Copy-Item -LiteralPath $built -Destination $output
$size = (Get-Item -LiteralPath $output).Length
$hash = (Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash
[ordered]@{
    file = $output
    bytes = $size
    sha256 = $hash
    source = $commit
} | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $OutputDirectory 'LumeLiteSetup-1.1.6.json') -Encoding utf8
Write-Output $output
