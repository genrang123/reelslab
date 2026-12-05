# Gỡ ReelsLab khỏi Windows (hỗ trợ cả bản cài cũ LumReels).
#   powershell -ExecutionPolicy Bypass -File install\windows\uninstall.ps1 [-Purge] [-Yes] [-DryRun]
# Xoá: %LOCALAPPDATA%\ReelsLab (và %LOCALAPPDATA%\LumReels nếu là bản cài cũ/nâng cấp tại chỗ) + shortcut
#   ReelsLab/LumReels tương ứng; tắt server đang chạy từ đó.
# GIỮ LẠI (trừ khi -Purge): ~/.reelslab / ~/.lumreels (hoặc REELSLAB_HOME / LUMREELS_HOME: khoá AI, giọng, gói mẫu, nháp)
#   và video đã dựng: jobs/, edits/ trong thư mục app được chuyển sang <thư mục dữ liệu>/backup-<ngày giờ>/ trước khi xoá.
# -Purge: xoá luôn thư mục dữ liệu người dùng đang gắn với bản cài này và không giữ video đã dựng. Chỉ xoá khi đường dẫn
#   đúng dạng thư mục ReelsLab/LumReels (tên chứa "reelslab" hoặc "lumreels", không phải gốc ổ / thư mục người dùng / hệ thống);
#   REELSLAB_HOME/LUMREELS_HOME đặt chỗ khác thì từ chối, tự xoá tay. Thư mục dữ liệu cũ có thể dùng chung sẽ được giữ lại.
# Có bước lỗi → thoát mã 1.
# Không gỡ Node, ffmpeg, Chrome, Git (máy có thể đang dùng cho việc khác): gỡ trong Settings > Apps nếu muốn.
# File này phải lưu UTF-8 có BOM (Windows PowerShell 5.1 mới đọc đúng chữ có dấu).
param([switch]$Purge, [switch]$Yes, [switch]$DryRun)

$ErrorActionPreference = 'Stop'
try { $utf8 = New-Object System.Text.UTF8Encoding $false; [Console]::OutputEncoding = $utf8; $OutputEncoding = $utf8 } catch { }

function Normalize-Path([string]$p) {
  return [System.IO.Path]::GetFullPath($p).TrimEnd('\', '/')
}
function Test-PathWithin([string]$path, [string]$root) {
  try {
    $np = Normalize-Path $path
    $nr = Normalize-Path $root
    return ($np -ieq $nr) -or $np.StartsWith($nr + '\', [System.StringComparison]::OrdinalIgnoreCase)
  } catch { return $false }
}
function Test-AppDir([string]$dir) {
  if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return $false }
  if (-not (Test-Path -LiteralPath (Join-Path $dir 'server\server.mjs'))) { return $false }
  $pkg = Join-Path $dir 'package.json'
  if (-not (Test-Path -LiteralPath $pkg)) { return $false }
  try {
    $raw = Get-Content -LiteralPath $pkg -Raw -Encoding UTF8
    return ($raw -match '"name"\s*:\s*"(reelslab|lumreels)"')
  } catch { return $false }
}
function Test-ShortcutOwned([string]$lnk, [string[]]$roots) {
  try {
    $sh = New-Object -ComObject WScript.Shell
    $target = $sh.CreateShortcut($lnk).TargetPath
    if (-not $target) { return $false }
    foreach ($r in $roots) {
      if ($r -and (Test-PathWithin $target $r)) { return $true }
    }
  } catch { }
  return $false
}

$NewBaseDir = Join-Path $env:LOCALAPPDATA 'ReelsLab'
$LegacyBaseDir = Join-Path $env:LOCALAPPDATA 'LumReels'
$NewAppDir = Join-Path $NewBaseDir 'app'
$LegacyAppDir = Join-Path $LegacyBaseDir 'app'
$recordedAppDir = $null
$appDirFile = Join-Path $NewBaseDir 'app-dir.txt'
if (Test-Path -LiteralPath $appDirFile) {
  try {
    $line = Get-Content -LiteralPath $appDirFile -TotalCount 1 -Encoding UTF8
    if ($line) { $recordedAppDir = $line.Trim() }
  } catch { }
}

$hasNewBase = Test-Path -LiteralPath $NewBaseDir
$hasLegacyBase = Test-Path -LiteralPath $LegacyBaseDir
$hasNewApp = Test-AppDir $NewAppDir
$hasLegacyApp = Test-AppDir $LegacyAppDir
$scriptRoot = $(if ($PSScriptRoot) { Normalize-Path $PSScriptRoot } else { '' })

$TargetBaseDirs = @()
$AppDirs = @()
$RemovingLegacy = $false
$OtherInstallKept = ''

if ($hasNewApp -and $hasLegacyApp) {
  if ($scriptRoot -and (Test-PathWithin $scriptRoot $LegacyBaseDir)) {
    $TargetBaseDirs = @($LegacyBaseDir)
    $AppDirs = @($LegacyAppDir)
    $RemovingLegacy = $true
    $OtherInstallKept = $NewBaseDir
  } else {
    $TargetBaseDirs = @($NewBaseDir)
    $AppDirs = @($NewAppDir)
    $OtherInstallKept = $LegacyBaseDir
  }
} elseif ($hasLegacyApp) {
  if ($hasNewBase) { $TargetBaseDirs += $NewBaseDir }
  $TargetBaseDirs += $LegacyBaseDir
  $AppDirs = @($LegacyAppDir)
  $RemovingLegacy = $true
} elseif ($hasNewApp -or $hasNewBase) {
  $TargetBaseDirs = @($NewBaseDir)
  if ($hasNewApp) { $AppDirs = @($NewAppDir) }
} elseif ($hasLegacyBase) {
  $TargetBaseDirs = @($LegacyBaseDir)
  if ($hasLegacyApp) { $AppDirs = @($LegacyAppDir) }
  $RemovingLegacy = $true
} else {
  $TargetBaseDirs = @($NewBaseDir)
}

$CustomAppDir = ''
$CustomAppNote = ''
if ($recordedAppDir) {
  try {
    $normRec = Normalize-Path $recordedAppDir
    $isStdNew = ($normRec -ieq (Normalize-Path $NewAppDir))
    $isStdLegacy = ($normRec -ieq (Normalize-Path $LegacyAppDir))
    if (-not $isStdNew -and -not $isStdLegacy -and (Test-Path -LiteralPath $normRec)) {
      $CustomAppDir = $normRec
      $CustomAppNote = "Bản cài tuỳ chỉnh tại $CustomAppDir được giữ nguyên (tự xoá tay nếu muốn)."
    }
  } catch { }
}

$NewHome = Join-Path $HOME '.reelslab'
$LegacyHome = Join-Path $HOME '.lumreels'
$EnvReelsLabHome = $(if ($env:REELSLAB_HOME) { $env:REELSLAB_HOME.Trim() } else { '' })
$EnvLumReelsHome = $(if ($env:LUMREELS_HOME) { $env:LUMREELS_HOME.Trim() } else { '' })

$UserData = ''
$UserDataSource = ''
if ($EnvReelsLabHome) {
  $UserData = $EnvReelsLabHome
  $UserDataSource = 'REELSLAB_HOME'
} elseif ($EnvLumReelsHome) {
  $UserData = $EnvLumReelsHome
  $UserDataSource = 'LUMREELS_HOME'
} elseif (Test-Path -LiteralPath $NewHome) {
  $UserData = $NewHome
  $UserDataSource = 'default-new'
} elseif (Test-Path -LiteralPath $LegacyHome) {
  $UserData = $LegacyHome
  $UserDataSource = 'default-legacy'
} else {
  $UserData = $NewHome
  $UserDataSource = 'default-new'
}

$PurgeTarget = ''
$SkippedSharedNote = ''
if ($Purge) {
  if ($UserDataSource -eq 'REELSLAB_HOME' -or $UserDataSource -eq 'LUMREELS_HOME') {
    $PurgeTarget = $UserData
    if ($UserDataSource -eq 'REELSLAB_HOME' -and $EnvLumReelsHome -and -not (Test-PathWithin $EnvLumReelsHome $PurgeTarget) -and -not (Test-PathWithin $PurgeTarget $EnvLumReelsHome)) {
      $SkippedSharedNote = "Giữ lại LUMREELS_HOME ($EnvLumReelsHome) để tránh xoá nhầm dữ liệu dùng chung; tự xoá tay nếu chắc chắn."
    }
  } elseif ($UserDataSource -eq 'default-new') {
    if ($OtherInstallKept -and (Test-PathWithin $OtherInstallKept $NewBaseDir)) {
      $SkippedSharedNote = "Giữ lại $NewHome vì còn bản cài ReelsLab tại $OtherInstallKept."
    } else {
      $PurgeTarget = $NewHome
      if (Test-Path -LiteralPath $LegacyHome) {
        $SkippedSharedNote = "Giữ lại thư mục dữ liệu cũ $LegacyHome để tránh xoá nhầm dữ liệu dùng chung; tự xoá tay nếu chắc chắn."
      }
    }
  } elseif ($UserDataSource -eq 'default-legacy') {
    if ($RemovingLegacy -and -not $OtherInstallKept) {
      $PurgeTarget = $LegacyHome
    } else {
      $SkippedSharedNote = "Giữ lại thư mục dữ liệu cũ $LegacyHome để tránh xoá nhầm dữ liệu dùng chung; tự xoá tay nếu chắc chắn."
    }
  }
}

$desktop = [Environment]::GetFolderPath('Desktop')
$programs = [Environment]::GetFolderPath('Programs')
$links = @()
if ($desktop) { $links += (Join-Path $desktop 'ReelsLab.lnk'), (Join-Path $desktop 'LumReels.lnk') }
if ($programs) { $links += (Join-Path $programs 'ReelsLab.lnk'), (Join-Path $programs 'LumReels.lnk') }
$OwnedShortcutRoots = @($TargetBaseDirs)
if ($recordedAppDir) { $OwnedShortcutRoots += $recordedAppDir }

$script:Failed = 0
function Say([string]$kind, [string]$msg) {
  switch ($kind) {
    'ok' { Write-Host ('  ✓ ' + $msg) -ForegroundColor Green }
    'fail' { Write-Host ('  ✗ ' + $msg) -ForegroundColor Red; $script:Failed++ }
    'plan' { Write-Host ('  → ' + $msg) -ForegroundColor Cyan }
    default { Write-Host ('    ' + $msg) }
  }
}

# Thư mục dữ liệu được phép xoá bằng -Purge? Trả '' nếu được, hoặc lý do từ chối.
function Test-PurgeTarget([string]$dir) {
  try { $full = Normalize-Path $dir } catch { return 'đường dẫn không hợp lệ' }
  if (-not $full -or $full.Length -le 3) { return 'là gốc ổ đĩa' }
  $protected = @($HOME, $env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:SystemRoot, $env:ProgramData, $env:PUBLIC,
    [Environment]::GetFolderPath('Desktop'), [Environment]::GetFolderPath('MyDocuments')) | Where-Object { $_ } | ForEach-Object { Normalize-Path $_ }
  foreach ($p in $protected) {
    if ($full -ieq $p) { return "là thư mục hệ thống/người dùng ($p)" }
    if ($p.StartsWith($full + '\', [System.StringComparison]::OrdinalIgnoreCase)) { return "chứa thư mục hệ thống/người dùng ($p)" }
  }
  if ((Split-Path -Leaf $full) -notmatch '(reelslab|lumreels)') { return 'tên thư mục không có chữ "reelslab" hoặc "lumreels"' }
  return ''
}

$purgeWhy = $(if ($Purge -and $PurgeTarget) { Test-PurgeTarget $PurgeTarget } else { '' })

# Danh sách thư mục dữ liệu người dùng phải bảo vệ khỏi bước xoá
$ProtectedUserDirs = @()
$candUserDirs = @($UserData, $EnvReelsLabHome, $EnvLumReelsHome, $NewHome, $LegacyHome) | Where-Object { $_ }
foreach ($u in $candUserDirs) {
  try { $nu = Normalize-Path $u } catch { continue }
  if ($Purge -and $PurgeTarget -and -not $purgeWhy) {
    try {
      if ($nu -ieq (Normalize-Path $PurgeTarget)) { continue }
    } catch { }
  }
  if ($ProtectedUserDirs -notcontains $nu) { $ProtectedUserDirs += $nu }
}
$ProtectedDirs = @($ProtectedUserDirs)
if ($CustomAppDir -and ($ProtectedDirs -notcontains $CustomAppDir)) { $ProtectedDirs += $CustomAppDir }

$normAppDirs = @($AppDirs | ForEach-Object { Normalize-Path $_ })
$managedEntries = @('app', 'launcher', 'install.log', 'server.log', 'server.err.log', 'server.pid', 'reelslab.ico', 'lumreels.ico', 'app-dir.txt')
$PlannedDeletePaths = @()
foreach ($dir in $TargetBaseDirs) {
  if (-not (Test-Path -LiteralPath $dir)) { continue }
  foreach ($entry in $managedEntries) {
    $p = Join-Path $dir $entry
    if (-not (Test-Path -LiteralPath $p)) { continue }
    $np = Normalize-Path $p
    if ($entry -eq 'app' -and ($normAppDirs -notcontains $np)) { continue }
    $overlaps = $false
    foreach ($prot in $ProtectedDirs) {
      if ((Test-PathWithin $prot $p) -or (Test-PathWithin $p $prot)) { $overlaps = $true; break }
    }
    if (-not $overlaps) { $PlannedDeletePaths += $np }
  }
}
$bk = $(if (-not $Purge) { Join-Path $UserData ('backup-' + (Get-Date -Format 'yyyyMMdd-HHmmss')) } else { '' })

Write-Host ''
Write-Host 'Gỡ ReelsLab' -ForegroundColor White
if ($DryRun) { Write-Host '(chạy thử -DryRun: không xoá gì)' -ForegroundColor Cyan }
Write-Host ("  Sẽ xoá phần quản lý trong: " + ($TargetBaseDirs -join ', ') + ' và shortcut ReelsLab')
if ($OtherInstallKept) { Write-Host ("  Giữ nguyên bản cài riêng tại: $OtherInstallKept") }
if ($CustomAppNote) { Write-Host ("  $CustomAppNote") }

if ($Purge -and $PurgeTarget -and $purgeWhy) {
  Say 'fail' "-Purge: KHÔNG xoá $PurgeTarget vì $purgeWhy. Kiểm tra biến REELSLAB_HOME/LUMREELS_HOME, tự xoá tay nếu chắc chắn. Dừng, chưa gỡ gì."
  if ($PSCommandPath) { exit 1 } else { return }
}
elseif ($Purge -and $PurgeTarget) { Write-Host ("  -Purge: xoá luôn dữ liệu người dùng $PurgeTarget và không giữ video đã dựng") -ForegroundColor Yellow }
elseif ($Purge) { Write-Host '  -Purge: không sao lưu video đã dựng trong thư mục app' -ForegroundColor Yellow }
else { Write-Host ("  Giữ lại: $UserData (khoá AI, giọng, gói mẫu) + video đã dựng") }
if ($SkippedSharedNote) { Write-Host ("  $SkippedSharedNote") -ForegroundColor Yellow }

# Kiểm tra trước: không cho phép gỡ nếu dữ liệu người dùng nằm bên trong thư mục app hoặc đích sao lưu nằm trong vùng xoá
foreach ($app in $AppDirs) {
  foreach ($u in $ProtectedUserDirs) {
    if (Test-PathWithin $u $app) {
      Say 'fail' "KHÔNG gỡ vì thư mục dữ liệu người dùng ($u) nằm bên trong thư mục app ($app). Chuyển dữ liệu ra ngoài rồi chạy lại."
      if ($PSCommandPath) { exit 1 } else { return }
    }
  }
}
if ($bk) {
  foreach ($del in $PlannedDeletePaths) {
    if (Test-PathWithin $bk $del) {
      Say 'fail' "KHÔNG gỡ vì đích sao lưu ($bk) nằm trong vùng sẽ bị xoá ($del). Đặt lại REELSLAB_HOME/LUMREELS_HOME ra ngoài rồi chạy lại."
      if ($PSCommandPath) { exit 1 } else { return }
    }
  }
}

if (-not $Yes -and -not $DryRun) {
  $a = Read-Host '  Gõ Y rồi Enter để gỡ'
  if ($a -notmatch '^\s*[yY]') { Say 'info' 'Đã huỷ, không xoá gì.'; if ($PSCommandPath) { exit 0 } else { return } }
}

# 1. tắt server ReelsLab/LumReels do launcher bật (PID ghi ở server.pid), chỉ khi đúng là node chạy server/server.mjs
$procs = @()
$seenPids = @{}
foreach ($dir in $TargetBaseDirs) {
  $pidFile = Join-Path $dir 'server.pid'
  if (Test-Path -LiteralPath $pidFile) {
    try {
      $id = [int](Get-Content -LiteralPath $pidFile -TotalCount 1)
      if ($seenPids.ContainsKey($id)) { continue }
      $seenPids[$id] = $true
      $found = @(Get-CimInstance Win32_Process -Filter "ProcessId=$id" | Where-Object { $_.Name -eq 'node.exe' -and $_.CommandLine -match 'server[\\/]server\.mjs' })
      if ($found) { $procs += $found }
    } catch { }
  }
}
foreach ($p in $procs) {
  if ($DryRun) { Say 'plan' "Sẽ tắt server ReelsLab (PID $($p.ProcessId))" }
  else { try { Stop-Process -Id $p.ProcessId -Force; Start-Sleep -Milliseconds 500; Say 'ok' "Đã tắt server ReelsLab (PID $($p.ProcessId))" } catch { Say 'fail' "Không tắt được PID $($p.ProcessId): $($_.Exception.Message)" } }
}

# 2. giữ video đã dựng (chỉ từ thư mục app chuẩn sắp gỡ; đích sao lưu đã được kiểm tra nằm ngoài vùng xoá)
if (-not $Purge) {
  foreach ($app in $AppDirs) {
    if (-not (Test-Path -LiteralPath $app)) { continue }
    $keep = @('jobs', 'edits') | ForEach-Object { Join-Path $app $_ } | Where-Object { (Test-Path -LiteralPath $_) -and (Get-ChildItem -LiteralPath $_ -Force | Select-Object -First 1) }
    foreach ($k in $keep) {
      $leaf = Split-Path -Leaf $k
      $destDir = $bk
      if (Test-Path -LiteralPath (Join-Path $destDir $leaf)) {
        $destDir = Join-Path $bk (Split-Path -Leaf (Split-Path -Parent $app))
      }
      if ($DryRun) { Say 'plan' "Sẽ chuyển $k → $destDir" }
      else {
        try {
          New-Item -ItemType Directory -Force -Path $destDir | Out-Null
          Move-Item -LiteralPath $k -Destination $destDir
          Say 'ok' "Đã giữ $leaf ở $destDir"
        } catch { Say 'fail' ("Không chuyển được $k sang $destDir (" + $_.Exception.Message + '). Dừng gỡ để không mất video.'); if ($PSCommandPath) { exit 1 } else { return } }
      }
    }
  }
}

# 3. shortcut + chỉ xoá mục do bộ cài quản lý (không xoá đệ quy dữ liệu người dùng / thư mục tuỳ chỉnh)
foreach ($l in $links) {
  if ((Test-Path -LiteralPath $l) -and (Test-ShortcutOwned $l $OwnedShortcutRoots)) {
    if ($DryRun) { Say 'plan' "Sẽ xoá $l" } else { try { Remove-Item -LiteralPath $l -Force; Say 'ok' "Đã xoá $l" } catch { Say 'fail' "Không xoá được $l" } }
  }
}
$anyBaseFound = $false
foreach ($dir in $TargetBaseDirs) {
  if (-not (Test-Path -LiteralPath $dir)) { continue }
  $anyBaseFound = $true
  $dirNorm = Normalize-Path $dir
  $dirProtected = $false
  foreach ($prot in $ProtectedDirs) {
    if ($dirNorm -ieq $prot) { $dirProtected = $true; break }
  }
  $plannedInDir = @()
  foreach ($entry in $managedEntries) {
    $p = Join-Path $dir $entry
    if (-not (Test-Path -LiteralPath $p)) { continue }
    $np = Normalize-Path $p
    if ($entry -eq 'app' -and ($normAppDirs -notcontains $np)) { continue }
    $overlaps = $false
    foreach ($prot in $ProtectedDirs) {
      if ((Test-PathWithin $prot $p) -or (Test-PathWithin $p $prot)) { $overlaps = $true; break }
    }
    if ($overlaps) { continue }
    $plannedInDir += $entry
    if ($DryRun) { Say 'plan' "Sẽ xoá $p" }
    else {
      try { Remove-Item -LiteralPath $p -Recurse -Force; Say 'ok' "Đã xoá $p" }
      catch { Say 'fail' ("Chưa xoá hết $p (" + $_.Exception.Message + '). Tắt ReelsLab/trình duyệt đang mở file trong đó rồi chạy lại.') }
    }
  }
  if ($DryRun) {
    $others = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue | Where-Object { $plannedInDir -notcontains $_.Name })
    if (-not $dirProtected -and $others.Count -eq 0) { Say 'plan' "Sẽ xoá thư mục rỗng $dir" }
    elseif ($others.Count -gt 0 -or $dirProtected) { Say 'info' "Giữ lại $dir vì còn dữ liệu không thuộc mục quản lý" }
  } else {
    $remaining = @(Get-ChildItem -LiteralPath $dir -Force -ErrorAction SilentlyContinue)
    if (-not $dirProtected -and $remaining.Count -eq 0) {
      try { Remove-Item -LiteralPath $dir -Force; Say 'ok' "Đã xoá $dir" }
      catch { Say 'fail' ("Chưa xoá được $dir (" + $_.Exception.Message + ')') }
    } elseif ($remaining.Count -gt 0 -or $dirProtected) {
      Say 'info' "Giữ lại $dir vì còn dữ liệu người dùng / thư mục tuỳ chỉnh"
    }
  }
}
if (-not $anyBaseFound) { Say 'ok' 'Không còn thư mục app' }

# 4. dữ liệu người dùng
if ($Purge -and $PurgeTarget -and -not $purgeWhy -and (Test-Path -LiteralPath $PurgeTarget)) {
  if ($DryRun) { Say 'plan' "Sẽ xoá $PurgeTarget" }
  else { try { Remove-Item -LiteralPath $PurgeTarget -Recurse -Force; Say 'ok' "Đã xoá $PurgeTarget" } catch { Say 'fail' ("Chưa xoá hết $PurgeTarget (" + $_.Exception.Message + ')') } }
}

Write-Host ''
Say 'info' 'Node, ffmpeg, Chrome, Git vẫn giữ nguyên. Gỡ trong Settings > Apps nếu không dùng nữa.'
$code = $(if ($script:Failed) { 1 } else { 0 })
if ($script:Failed) { Write-Host ("  Có $($script:Failed) bước lỗi (xem ✗ ở trên).") -ForegroundColor Red }
if ($PSCommandPath) { exit $code }
