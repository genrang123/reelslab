# ReelsLab: bộ cài một chạm cho Windows 10/11.
#   Bấm đúp ReelsLab-Setup.cmd, hoặc trong PowerShell:
#     powershell -ExecutionPolicy Bypass -File install\windows\install.ps1 [-DryRun] [-NoLaunch]
#   Repo riêng tư genrang123/reelslab: cần đã đăng nhập Git (Git Credential Manager) hoặc chạy:
#     gh auth login && gh auth setup-git
#   Hoặc clone trực tiếp bằng GitHub CLI: gh repo clone genrang123/reelslab ReelsLab
# Làm gì: kiểm rồi cài thiếu (qua winget) Node 22+, ffmpeg, Google Chrome, Git → clone/cập nhật mã vào
#   %LOCALAPPDATA%\ReelsLab\app (giữ nguyên %LOCALAPPDATA%\LumReels\app nếu nâng cấp bản cũ để không hỏng đường dẫn
#   jobs/edits) → npm install → shortcut "ReelsLab" ở Desktop + Start Menu → mở app.
# Nếu đang ở sẵn bản checkout/worktree cục bộ: có thể chạy thẳng install\windows\start.cmd (hoặc npm start),
#   hoặc cài từ repo git cục bộ bằng: install.ps1 -Repo <đường dẫn repo git> [-Ref <nhánh/commit>].
# Chạy lại an toàn: thứ đã có thì bỏ qua, mã đã clone thì chỉ cập nhật (git fetch/pull, không xoá dữ liệu người dùng).
# -Ref: tag/commit/nhánh cần cài. Mặc định: tag phát hành ReelsLab mới nhất (> v0.3.0);
#   bỏ qua các tag <= v0.3.0 (bản LumReels cũ) để không tự chọn bản cũ như thể đã đổi tên.
# -DryRun: chỉ kiểm và in việc sẽ làm, không cài, không tải, không tạo gì (trừ file log).
# Log: %LOCALAPPDATA%\ReelsLab\install.log
# File này phải lưu UTF-8 có BOM (Windows PowerShell 5.1 mới đọc đúng chữ có dấu).
param(
  [switch]$DryRun,
  [switch]$NoLaunch,
  [switch]$NoShortcut,
  [string]$InstallDir = '',
  [string]$Repo = 'https://github.com/genrang123/reelslab.git',
  [string]$Ref = ''
)

# chạy qua `irm | iex` thì các biến này nằm trong phiên của người dùng: nhớ để trả lại ở cuối
$savedEAP = $ErrorActionPreference; $savedPP = $ProgressPreference; $savedOE = $OutputEncoding
$savedCOE = $null; try { $savedCOE = [Console]::OutputEncoding } catch { }
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
try {
  $utf8 = New-Object System.Text.UTF8Encoding $false
  [Console]::OutputEncoding = $utf8
  $OutputEncoding = $utf8
} catch { }

$BaseDir = Join-Path $env:LOCALAPPDATA 'ReelsLab'
$DefaultAppDir = Join-Path $BaseDir 'app'
$LegacyBaseDir = Join-Path $env:LOCALAPPDATA 'LumReels'
$LegacyAppDir = Join-Path $LegacyBaseDir 'app'
$LogFile = Join-Path $BaseDir 'install.log'
$script:Failed = 0
$script:Warned = 0
$MIN_NODE = 22
$MIN_FREE_GB = 3
$LAST_PREREBRAND_VERSION = [version]'0.3.0'
$DEFAULT_REPO = 'https://github.com/genrang123/reelslab.git'

function Format-SafeRepoUrl([string]$url) {
  if (-not $url) { return '' }
  $s = $url -replace '(https?://)[^/@\s]+@', '$1***@'
  $s = $s -replace '(ssh://[^/:@\s]+):[^/@\s]+@', '$1:***@'
  return $s
}

function Test-GitHubRepoUrl([string]$url, [string]$owner, [string]$name) {
  if (-not $url) { return $false }
  $u = $url.Trim()
  $o = [regex]::Escape($owner)
  $n = [regex]::Escape($name)
  return (
    ($u -imatch "^https://github\.com/$o/$n(?:\.git)?/?$") -or
    ($u -imatch "^git@github\.com:$o/$n(?:\.git)?/?$") -or
    ($u -imatch "^ssh://git@github\.com(?::22)?/$o/$n(?:\.git)?/?$")
  )
}

function Test-IsDefaultReelsLabRepo([string]$url) {
  if (-not $url) { return $false }
  return ($url.Trim() -imatch '^https://github\.com/genrang123/reelslab(?:\.git)?/?$')
}

function Test-IsLegacyLumReelsOrigin([string]$url) {
  return (Test-GitHubRepoUrl $url 'lumtekvn' 'lumreels')
}

function Get-GitOriginUrl([string]$dir) {
  $ErrorActionPreference = 'Continue'
  try {
    $out = & git -C $dir config --get remote.origin.url 2>$null
    if ($LASTEXITCODE -eq 0 -and $out) {
      $first = @($out)[0]
      if ($first) { return ([string]$first).Trim() }
    }
  } catch { }
  return ''
}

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

$retainedLegacy = $false
if (-not $InstallDir) {
  $recordedDir = $null
  $appDirFile = Join-Path $BaseDir 'app-dir.txt'
  if (Test-Path -LiteralPath $appDirFile) {
    try {
      $line = Get-Content -LiteralPath $appDirFile -TotalCount 1 -Encoding UTF8
      if ($line) { $recordedDir = $line.Trim() }
    } catch { }
  }
  if (Test-AppDir $DefaultAppDir) {
    $InstallDir = $DefaultAppDir
  } elseif (Test-AppDir $LegacyAppDir) {
    $InstallDir = $LegacyAppDir
    $retainedLegacy = $true
  } elseif ($recordedDir -and (Test-AppDir $recordedDir)) {
    $InstallDir = $recordedDir
  } else {
    $InstallDir = $DefaultAppDir
  }
}

New-Item -ItemType Directory -Force -Path $BaseDir | Out-Null

function Write-Log([string]$line) {
  try { Add-Content -LiteralPath $LogFile -Value ("{0}  {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $line) -Encoding UTF8 } catch { }
}
function Say([string]$kind, [string]$msg, [string]$hint = '') {
  switch ($kind) {
    'ok'   { Write-Host ('  ✓ ' + $msg) -ForegroundColor Green }
    'fail' { Write-Host ('  ✗ ' + $msg) -ForegroundColor Red; $script:Failed++ }
    'warn' { Write-Host ('  ! ' + $msg) -ForegroundColor Yellow; $script:Warned++ }
    'plan' { Write-Host ('  → ' + $msg) -ForegroundColor Cyan }
    'head' { Write-Host ''; Write-Host $msg -ForegroundColor White }
    default { Write-Host ('    ' + $msg) }
  }
  if ($hint) { Write-Host ('      Cách sửa: ' + $hint) -ForegroundColor DarkGray }
  Write-Log ("[{0}] {1}{2}" -f $kind, $msg, $(if ($hint) { ' | Cách sửa: ' + $hint } else { '' }))
}

# Chạy lệnh ngoài (winget/git/npm). PowerShell 5.1 với ErrorActionPreference=Stop biến MỌI dòng stderr (vd "npm warn",
# "From https://github.com/…" của git) thành lỗi dừng khi có 2>&1 → đặt Continue cục bộ, chỉ tin exit code.
# Ghi từng dòng vào log với tiền tố $tag. Trả @{ code; out }.
function Invoke-Native([string]$tag, [string]$exe, [string[]]$argv) {
  $ErrorActionPreference = 'Continue'
  $lines = New-Object System.Collections.Generic.List[string]
  $code = $null
  try {
    & $exe @argv 2>&1 | ForEach-Object { $l = [string]$_; $lines.Add($l); Write-Log ("  ${tag}: " + (Format-SafeRepoUrl $l)) }
    $code = $LASTEXITCODE
  } catch {
    $lines.Add($_.Exception.Message); Write-Log ("  ${tag}: " + $_.Exception.Message); $code = 1
  }
  if ($null -eq $code) { $code = 0 }
  return @{ code = [int]$code; out = $lines }
}

function Parse-SemVerTag([string]$tag) {
  if ($tag -match '^v(\d+)\.(\d+)(?:\.(\d+))?(?:[-+].*)?$') {
    $patch = $(if ($Matches[3]) { [int]$Matches[3] } else { 0 })
    return (New-Object System.Version ([int]$Matches[1]), ([int]$Matches[2]), $patch)
  }
  return $null
}

# Tag phát hành ReelsLab mới nhất (v*, > v0.3.0) trên repo, hoặc '' nếu chưa có.
# Bỏ qua các tag <= v0.3.0 (bản LumReels cũ trước khi đổi tên) để không tự cài bản cũ như thể đã đổi tên.
function Get-LatestTag([string]$targetRepo = $Repo) {
  $prevPrompt = $env:GIT_TERMINAL_PROMPT
  $env:GIT_TERMINAL_PROMPT = '0'
  try {
    $r = Invoke-Native 'git' 'git' @('ls-remote', '--tags', '--refs', '--sort=-v:refname', $targetRepo, 'v*')
  } finally {
    if ($null -eq $prevPrompt) { Remove-Item Env:GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue }
    else { $env:GIT_TERMINAL_PROMPT = $prevPrompt }
  }
  if ($r.code -ne 0) {
    $msg = ($r.out -join "`n")
    $authErr = ($msg -match 'Authentication failed|could not read Username|Repository not found|Permission denied|access denied|403|401|terminal prompts disabled')
    return @{ tag = ''; skippedLegacy = ''; failed = $true; authError = $authErr }
  }
  $skippedLegacy = ''
  foreach ($l in $r.out) {
    if ($l -match 'refs/tags/(v\S+)$') {
      $t = $Matches[1]
      $v = Parse-SemVerTag $t
      if ($v -and $v -gt $LAST_PREREBRAND_VERSION) { return @{ tag = $t; skippedLegacy = ''; failed = $false; authError = $false } }
      if ($v -and -not $skippedLegacy) { $skippedLegacy = $t }
    }
  }
  return @{ tag = ''; skippedLegacy = $skippedLegacy; failed = $false; authError = $false }
}

function Test-GitRemoteAccess([string]$targetRepo) {
  $prevPrompt = $env:GIT_TERMINAL_PROMPT
  $env:GIT_TERMINAL_PROMPT = '0'
  try {
    $r = Invoke-Native 'git' 'git' @('ls-remote', '--heads', $targetRepo)
  } finally {
    if ($null -eq $prevPrompt) { Remove-Item Env:GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue }
    else { $env:GIT_TERMINAL_PROMPT = $prevPrompt }
  }
  $msg = ($r.out -join "`n")
  $authErr = ($msg -match 'Authentication failed|could not read Username|Repository not found|Permission denied|access denied|403|401|terminal prompts disabled')
  return @{ ok = ($r.code -eq 0); authError = $authErr }
}

function Update-SessionPath {
  $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
  $user = [Environment]::GetEnvironmentVariable('Path', 'User')
  $links = Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Links'
  $env:Path = (@($machine, $user, $links) | Where-Object { $_ }) -join ';'
}

function Find-Exe([string]$name) {
  $c = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($c) { return $c.Source }
  return $null
}

function Get-NodeMajor {
  $exe = Find-Exe 'node'
  if (-not $exe) { return $null }
  try {
    $v = (& $exe --version 2>$null | Select-Object -First 1)
    if ($v -match '^v(\d+)\.') { return @{ major = [int]$Matches[1]; text = $v.Trim(); path = $exe } }
  } catch { }
  return $null
}

function Find-Chrome {
  $cands = @(
    $env:CHROME_PATH,
    (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
    (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
    (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
  )
  foreach ($c in $cands) { if ($c -and (Test-Path -LiteralPath $c)) { return $c } }
  return $null
}

function Test-Winget { return [bool](Find-Exe 'winget') }

# Cài 1 gói qua winget: thử --scope user trước (không cần quyền admin), không được thì cài bình thường (có thể hiện hộp UAC).
function Install-WingetPackage([string]$id, [string]$label) {
  $common = @('install', '--id', $id, '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
  Say 'info' ("Đang cài $label qua winget ($id)…")
  Write-Log ("winget " + ($common -join ' ') + ' --scope user')
  $code = (Invoke-Native 'winget' 'winget' ($common + @('--scope', 'user'))).code
  if ($code -ne 0) {
    Write-Log ("winget --scope user thoát mã $code, thử cài cho cả máy")
    Say 'info' ("Bản cho riêng người dùng không có, cài cho cả máy (Windows có thể hỏi quyền admin, bấm Yes)…")
    $code = (Invoke-Native 'winget' 'winget' $common).code
  }
  Update-SessionPath
  return $code
}

function Test-Online {
  try {
    $r = Invoke-WebRequest -Uri 'https://github.com' -Method Head -UseBasicParsing -TimeoutSec 8
    return ($r.StatusCode -ge 200 -and $r.StatusCode -lt 400)
  } catch { return $false }
}

function New-ReelsLabIcon([string]$file) {
  if (Test-Path -LiteralPath $file) { return $true }
  try {
    Add-Type -AssemblyName System.Drawing
    $bmp = New-Object System.Drawing.Bitmap 64, 64
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::FromArgb(255, 17, 17, 16))
    $brush = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 255, 107, 44))
    $g.FillRectangle($brush, 22, 10, 20, 44)
    $g.Dispose()
    $icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    $fs = [System.IO.File]::Create($file)
    $icon.Save($fs)
    $fs.Close()
    return $true
  } catch { Write-Log ("tạo icon lỗi: " + $_.Exception.Message); return $false }
}

function New-Shortcut([string]$lnk, [string]$target, [string]$workDir, [string]$icon) {
  $sh = New-Object -ComObject WScript.Shell
  $s = $sh.CreateShortcut($lnk)
  $s.TargetPath = $target
  $s.WorkingDirectory = $workDir
  $s.WindowStyle = 7
  $s.Description = 'ReelsLab: dựng video dọc từ mẫu'
  if ($icon -and (Test-Path -LiteralPath $icon)) { $s.IconLocation = $icon }
  $s.Save()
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

function Invoke-Main {
  Write-Log '================================================================'
  Write-Log ("Bắt đầu cài ReelsLab{0}. InstallDir=$InstallDir" -f $(if ($DryRun) { ' (DryRun)' } else { '' }))
  Write-Host ''
  Write-Host 'ReelsLab: bộ cài cho Windows' -ForegroundColor White
  if ($DryRun) { Write-Host '(chạy thử -DryRun: chỉ kiểm, không cài gì)' -ForegroundColor Cyan }
  if ($retainedLegacy) { Say 'info' "Phát hiện bản cài cũ → giữ nguyên thư mục $InstallDir để không làm hỏng đường dẫn jobs/edits hiện có" }
  Write-Host ("Log: $LogFile") -ForegroundColor DarkGray

  # ---- 1. Máy ----
  Say 'head' '1. Kiểm máy'
  $os = [Environment]::OSVersion.Version
  if ($os.Major -ge 10) { Say 'ok' ("Windows $($os.Major).$($os.Minor) build $($os.Build)") }
  else { Say 'fail' "Windows quá cũ ($os)" 'Cần Windows 10 hoặc 11.' }
  Say 'ok' ("PowerShell $($PSVersionTable.PSVersion)")
  if (-not [Environment]::Is64BitOperatingSystem) { Say 'fail' 'Windows 32-bit' 'ReelsLab cần Windows 64-bit.' }

  $drive = (Split-Path -Qualifier ([System.IO.Path]::GetFullPath($InstallDir)))
  try {
    $disk = Get-CimInstance -ClassName Win32_LogicalDisk -Filter ("DeviceID='{0}'" -f $drive)
    $freeGB = [math]::Round($disk.FreeSpace / 1GB, 1)
    if ($freeGB -ge $MIN_FREE_GB) { Say 'ok' ("Ổ $drive còn trống $freeGB GB") }
    else { Say 'fail' ("Ổ $drive chỉ còn $freeGB GB (cần ít nhất $MIN_FREE_GB GB)") 'Dọn bớt file, hoặc cài vào ổ khác: install.ps1 -InstallDir D:\ReelsLab\app' }
  } catch { Say 'warn' 'Không đọc được dung lượng ổ đĩa' }

  $safeRepo = Format-SafeRepoUrl $Repo
  if ($Repo -imatch '^https?://(?:www\.)?github\.com(?:/|$)') {
    $online = Test-Online
    if ($online) { Say 'ok' 'Có mạng, vào được GitHub' }
    else { Say 'fail' 'Không vào được github.com' 'Kiểm tra mạng / proxy / VPN rồi chạy lại bộ cài.' }
  } elseif ($Repo -imatch '^(?:https?|ssh|git|file)://|^[^\\/:@]+@[^\\/:]+:') {
    Say 'ok' "Dùng nguồn Git tùy chỉnh ($safeRepo) — bỏ qua kiểm tra github.com"
  } else {
    Say 'ok' "Dùng repo cục bộ ($safeRepo) — không cần kiểm tra GitHub"
  }

  $hasWinget = Test-Winget
  if ($hasWinget) { Say 'ok' 'Có winget (trình cài gói của Windows)' }
  else {
    Say 'warn' 'Máy chưa có winget' 'Mở Microsoft Store, tìm "App Installer" (Trình cài đặt ứng dụng), bấm Cập nhật/Cài, rồi chạy lại bộ cài. Hoặc tự cài tay: Node 22+ (nodejs.org), ffmpeg (gyan.dev/ffmpeg), Chrome, Git (git-scm.com).'
  }

  # ---- 2. Phần mềm cần có ----
  Say 'head' '2. Phần mềm cần có'
  Update-SessionPath
  $deps = @(
    @{ key = 'node'; label = 'Node.js 22+'; id = 'OpenJS.NodeJS.LTS'; manual = 'Tải bản LTS ở https://nodejs.org rồi cài.' },
    @{ key = 'ffmpeg'; label = 'ffmpeg'; id = 'Gyan.FFmpeg'; manual = 'Tải ở https://www.gyan.dev/ffmpeg/builds/ và thêm thư mục bin vào PATH.' },
    @{ key = 'chrome'; label = 'Google Chrome'; id = 'Google.Chrome'; manual = 'Tải ở https://www.google.com/chrome/' },
    @{ key = 'git'; label = 'Git'; id = 'Git.Git'; manual = 'Tải ở https://git-scm.com/download/win' }
  )
  foreach ($d in $deps) {
    $found = $null; $detail = ''
    switch ($d.key) {
      'node' { $n = Get-NodeMajor; if ($n -and $n.major -ge $MIN_NODE) { $found = $n.path; $detail = $n.text } elseif ($n) { $detail = "đang có $($n.text), cần v$MIN_NODE trở lên" } }
      'ffmpeg' { $found = Find-Exe 'ffmpeg' }
      'chrome' { $found = Find-Chrome }
      'git' { $found = Find-Exe 'git' }
    }
    if ($found) { Say 'ok' ("$($d.label): có ($(if ($detail) { $detail } else { $found }))"); continue }
    $why = $(if ($detail) { " ($detail)" } else { '' })
    if ($DryRun) {
      if ($hasWinget) { Say 'plan' ("$($d.label): thiếu$why → sẽ cài: winget install --id $($d.id) -e --scope user") }
      else { Say 'fail' ("$($d.label): thiếu$why") $d.manual }
      continue
    }
    if (-not $hasWinget) { Say 'fail' ("$($d.label): thiếu$why") $d.manual; continue }
    $code = Install-WingetPackage $d.id $d.label
    $ok = $false
    switch ($d.key) {
      'node' { $n = Get-NodeMajor; $ok = [bool]($n -and $n.major -ge $MIN_NODE) }
      'ffmpeg' { $ok = [bool](Find-Exe 'ffmpeg') }
      'chrome' { $ok = [bool](Find-Chrome) }
      'git' { $ok = [bool](Find-Exe 'git') }
    }
    if ($ok) { Say 'ok' ("$($d.label): đã cài") }
    else { Say 'fail' ("$($d.label): cài không xong (winget mã $code)") ("Đóng cửa sổ này, mở lại ReelsLab-Setup.cmd (PATH mới chỉ có ở cửa sổ mới). Vẫn lỗi thì cài tay: " + $d.manual) }
  }

  $n = Get-NodeMajor
  $needCore = (-not (Find-Exe 'git')) -or (-not $n) -or ($n.major -lt $MIN_NODE)
  if ($needCore -and -not $DryRun) {
    Say 'head' 'Dừng lại'
    Say 'fail' "Thiếu Git hoặc Node $MIN_NODE+ nên chưa lấy mã được" 'Sửa các mục ✗ ở trên rồi chạy lại bộ cài (chạy lại an toàn).'
    return 1
  }

  # ---- 3. Mã ReelsLab ----
  Say 'head' '3. Mã ReelsLab'
  $isGit = (Test-Path -LiteralPath (Join-Path $InstallDir '.git')) -and (Test-AppDir $InstallDir)
  $isEmpty = -not (Test-Path -LiteralPath $InstallDir) -or -not (Get-ChildItem -LiteralPath $InstallDir -Force -ErrorAction SilentlyContinue | Select-Object -First 1)
  $usingDefaultRepo = Test-IsDefaultReelsLabRepo $Repo
  $originUrl = ''
  $safeOriginUrl = ''
  $needsOriginMigration = $false
  $hasCustomOrigin = $false
  if ($isGit -and (Find-Exe 'git')) {
    $originUrl = Get-GitOriginUrl $InstallDir
    $safeOriginUrl = Format-SafeRepoUrl $originUrl
    if ($originUrl) {
      if ($usingDefaultRepo -and (Test-IsLegacyLumReelsOrigin $originUrl)) {
        $needsOriginMigration = $true
      } elseif (-not (Test-GitHubRepoUrl $originUrl 'genrang123' 'reelslab') -and ($originUrl -ine $Repo.Trim())) {
        $hasCustomOrigin = $true
      }
    }
  }
  $tagRepo = $(if ($needsOriginMigration) { $DEFAULT_REPO } elseif ($isGit -and $originUrl) { $originUrl } else { $Repo })
  $safeTagRepo = Format-SafeRepoUrl $tagRepo
  $want = $Ref
  $tagInfo = @{ tag = ''; skippedLegacy = ''; failed = $false; authError = $false }
  if (-not $want) {
    if (Find-Exe 'git') { $tagInfo = Get-LatestTag $tagRepo }
    $want = $tagInfo.tag
    if ($want) { Say 'ok' "Bản phát hành mới nhất: $want" }
    elseif ($tagInfo.skippedLegacy) {
      Say 'warn' ("Tag phát hành mới nhất trên repo ($($tagInfo.skippedLegacy)) là bản LumReels cũ trước khi đổi tên → bỏ qua, dùng nhánh mặc định thay thế") 'Đang ở bản checkout/worktree cục bộ thì mở thẳng install\windows\start.cmd (hoặc npm start), hoặc cài từ repo git cục bộ: install.ps1 -Repo <đường dẫn repo> [-Ref <nhánh/commit>].'
    }
    elseif ($tagInfo.failed) {
      if ($needsOriginMigration) {
        # Xử lý rõ ràng ở bước kiểm tra chuyển nguồn bên dưới, tránh báo sẽ thử nhánh mặc định gây hiểu nhầm.
      } elseif ($tagInfo.authError) {
        Say 'warn' "Không xác thực được với repo Git ($safeTagRepo) khi kiểm tag → sẽ thử nhánh mặc định" 'Với repo riêng tư, đăng nhập Git (Git Credential Manager) hoặc chạy: gh auth login rồi gh auth setup-git.'
      } else {
        Say 'warn' "Không đọc được danh sách tag từ $safeTagRepo → sẽ thử nhánh mặc định" 'Kiểm tra mạng và quyền truy cập Git (với repo riêng tư: đăng nhập Git hoặc chạy gh auth login rồi gh auth setup-git).'
      }
    }
    else { Say 'warn' 'Repo chưa có tag phát hành ReelsLab (v*): dùng nhánh mặc định, là mã mới nhất chưa qua phát hành' 'Muốn ghim bản cố định: install.ps1 -Ref <tag hoặc commit>' }
  } else { Say 'info' "Cài theo -Ref $want" }
  if ($isGit) {
    if ($hasCustomOrigin) {
      Say 'info' "Giữ nguyên nguồn Git tùy chỉnh (origin: $safeOriginUrl) tại $InstallDir"
    }
    if ($DryRun) {
      if ($needsOriginMigration) {
        $canReachNew = $false
        if (Find-Exe 'git') {
          if (-not $Ref) { $canReachNew = (-not $tagInfo.failed) }
          else { $canReachNew = (Test-GitRemoteAccess $DEFAULT_REPO).ok }
        }
        if ($canReachNew) {
          Say 'plan' ("Phát hiện nguồn Git cũ (lumtekvn/lumreels) ở $InstallDir → sẽ chuyển origin sang $DEFAULT_REPO rồi cập nhật " + $(if ($want) { "về $want (git fetch + checkout)" } else { '(git fetch + pull --ff-only)' }))
        } else {
          Say 'fail' "Phát hiện nguồn Git cũ (lumtekvn/lumreels) ở $InstallDir nhưng chưa truy cập được repo ReelsLab mới ($DEFAULT_REPO) → chưa thể chuyển nguồn (không đổi cấu hình Git, không cập nhật nguồn cũ)" 'Với repo riêng tư, đăng nhập Git (Git Credential Manager) hoặc chạy "gh auth login" rồi "gh auth setup-git", sau đó chạy lại bộ cài.'
        }
      } else {
        $originNote = $(if ($safeOriginUrl) { " (origin: $safeOriginUrl)" } else { '' })
        Say 'plan' ("Đã có ở $InstallDir$originNote → sẽ cập nhật " + $(if ($want) { "về $want (git fetch + checkout)" } else { '(git pull --ff-only)' }))
      }
    } else {
      $migratedOrigin = $false
      if ($needsOriginMigration) {
        $access = $(if (-not $Ref -and $tagInfo.failed) { @{ ok = $false; authError = $tagInfo.authError } } else { Test-GitRemoteAccess $DEFAULT_REPO })
        if (-not $access.ok) {
          Say 'fail' "Không truy cập được repo ReelsLab mới ($DEFAULT_REPO) — chưa chuyển origin từ nguồn LumReels cũ và không cập nhật từ nguồn cũ" 'Với repo riêng tư, đăng nhập Git (Git Credential Manager) hoặc chạy "gh auth login" rồi "gh auth setup-git", sau đó chạy lại bộ cài.'
          return 1
        }
        $setRes = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'remote', 'set-url', 'origin', $DEFAULT_REPO)
        if ($setRes.code -ne 0) {
          Say 'fail' "Không đổi được origin sang $DEFAULT_REPO — không cập nhật từ nguồn LumReels cũ" "Kiểm tra quyền ghi file .git/config trong `"$InstallDir`" rồi chạy lại bộ cài."
          return 1
        }
        $prevPrompt = $env:GIT_TERMINAL_PROMPT
        $env:GIT_TERMINAL_PROMPT = '0'
        try {
          $fetchNew = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'fetch', '--quiet', '--tags', 'origin')
        } finally {
          if ($null -eq $prevPrompt) { Remove-Item Env:GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue }
          else { $env:GIT_TERMINAL_PROMPT = $prevPrompt }
        }
        if ($fetchNew.code -ne 0) {
          Invoke-Native 'git' 'git' @('-C', $InstallDir, 'remote', 'set-url', 'origin', $originUrl) | Out-Null
          Say 'fail' "Không tải được mã từ repo ReelsLab mới ($DEFAULT_REPO) — đã giữ lại cấu hình cũ và không cập nhật từ nguồn LumReels cũ" 'Với repo riêng tư, đăng nhập Git (Git Credential Manager) hoặc chạy "gh auth login" rồi "gh auth setup-git", sau đó chạy lại bộ cài.'
          return 1
        }
        Invoke-Native 'git' 'git' @('-C', $InstallDir, 'remote', 'set-head', 'origin', '-a') | Out-Null
        $migratedOrigin = $true
        Say 'ok' "Đã chuyển nguồn Git (origin) ở $InstallDir từ lumtekvn/lumreels sang $DEFAULT_REPO"
      }
      if ($want) {
        $c = $(if ($migratedOrigin) { @{ code = 0 } } else { Invoke-Native 'git' 'git' @('-C', $InstallDir, 'fetch', '--quiet', '--tags', 'origin') })
        if ($c.code -eq 0) { $c = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'checkout', '--quiet', $want) }
        # -Ref là tên nhánh: checkout xong thì kéo bản mới của nhánh đó
        if ($c.code -eq 0 -and (Invoke-Native 'git' 'git' @('-C', $InstallDir, 'symbolic-ref', '-q', 'HEAD')).code -eq 0) { $c = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'pull', '--ff-only', '--quiet') }
      } else {
        if ((Invoke-Native 'git' 'git' @('-C', $InstallDir, 'symbolic-ref', '-q', 'HEAD')).code -ne 0) {
          $c = $(if ($migratedOrigin) { @{ code = 0 } } else { Invoke-Native 'git' 'git' @('-C', $InstallDir, 'fetch', '--quiet', '--tags', 'origin') })
          if ($c.code -eq 0) {
            $headRef = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'symbolic-ref', '--short', 'refs/remotes/origin/HEAD')
            $branch = 'main'
            if ($headRef.code -eq 0 -and $headRef.out.Count -gt 0 -and $headRef.out[0] -match '^origin/(.+)$') { $branch = $Matches[1] }
            $c = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'checkout', '--quiet', $branch)
          }
          if ($c.code -eq 0) { $c = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'pull', '--ff-only', '--quiet') }
        } else {
          $c = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'pull', '--ff-only')
        }
      }
      if ($c.code -eq 0) { Say 'ok' ("Đã cập nhật mã ở $InstallDir" + $(if ($want) { " ($want)" } else { '' })) }
      else { Say 'warn' 'Không cập nhật được (máy có sửa tay, thiếu quyền Git, hoặc mất mạng), dùng bản đang có' "Kiểm tra đăng nhập Git (hoặc chạy gh auth setup-git), hoặc tự gộp: cd `"$InstallDir`"; git stash; git pull; git stash pop" }
    }
  } elseif ($isEmpty) {
    if ($DryRun) { Say 'plan' ("Sẽ tải mã: git clone $safeRepo `"$InstallDir`"" + $(if ($want) { " rồi checkout $want" } else { '' })) }
    else {
      New-Item -ItemType Directory -Force -Path (Split-Path -Parent $InstallDir) | Out-Null
      $r = Invoke-Native 'git' 'git' @('clone', '--quiet', $Repo, $InstallDir)
      if ($r.code -eq 0 -and $want) { $r = Invoke-Native 'git' 'git' @('-C', $InstallDir, 'checkout', '--quiet', $want) }
      if ($r.code -eq 0) { Say 'ok' ("Đã tải mã vào $InstallDir" + $(if ($want) { " ($want)" } else { '' })) }
      else { Say 'fail' "Tải mã từ nguồn Git ($safeRepo) lỗi" 'Với repo riêng tư, đăng nhập Git (Git Credential Manager) hoặc chạy "gh auth login" rồi "gh auth setup-git", sau đó chạy lại. Cũng kiểm tra mạng và -Ref. Xem chi tiết trong install.log.'; return 1 }
    }
  } else {
    Say 'fail' "Thư mục $InstallDir đã có file nhưng không phải bản clone git của ReelsLab/LumReels" 'Đổi tên/xoá thư mục đó, hoặc cài chỗ khác: install.ps1 -InstallDir <thư mục trống>'
    if (-not $DryRun) { return 1 }
  }

  # ---- 4. Thư viện ----
  Say 'head' '4. Thư viện (npm install)'
  if ($DryRun) {
    if (Test-Path -LiteralPath (Join-Path $InstallDir 'node_modules\hyperframes')) { Say 'plan' 'Đã có node_modules → sẽ chạy lại npm install (nhanh, chỉ bù phần thiếu)' }
    else { Say 'plan' 'Sẽ chạy: npm install (tải khoảng 300 MB, 2–5 phút)' }
  } else {
    Push-Location $InstallDir
    try {
      Say 'info' 'Đang chạy npm install (lần đầu mất 2–5 phút)…'
      $code = (Invoke-Native 'npm' 'npm.cmd' @('install', '--no-audit', '--no-fund')).code
      if ($code -eq 0) { Say 'ok' 'Đã cài thư viện + font tiếng Việt' }
      else { Say 'fail' "npm install lỗi (mã $code)" "Xem install.log. Thử lại: cd `"$InstallDir`"; npm install" ; return 1 }
    } finally { Pop-Location }
  }

  # ---- 5. Shortcut ----
  Say 'head' '5. Shortcut'
  if (-not $DryRun) {
    try {
      [System.IO.File]::WriteAllText((Join-Path $BaseDir 'app-dir.txt'), (Normalize-Path $InstallDir), (New-Object System.Text.UTF8Encoding $false))
    } catch { Write-Log ("ghi app-dir.txt lỗi: " + $_.Exception.Message) }
  }
  $launcher = Join-Path $InstallDir 'install\windows\start.cmd'
  if (-not $DryRun -and -not (Test-Path -LiteralPath $launcher)) {
    # bản mã chưa có launcher (cũ hơn bộ cài này): chép launcher đi kèm bộ cài ra thư mục riêng
    $ownCmd = $(if ($PSScriptRoot) { Join-Path $PSScriptRoot 'start.cmd' } else { $null })
    $ownPs1 = $(if ($PSScriptRoot) { Join-Path $PSScriptRoot 'start.ps1' } else { $null })
    if ($ownCmd -and $ownPs1 -and (Test-Path -LiteralPath $ownCmd) -and (Test-Path -LiteralPath $ownPs1)) {
      $ldir = Join-Path $BaseDir 'launcher'
      New-Item -ItemType Directory -Force -Path $ldir | Out-Null
      Copy-Item -LiteralPath $ownCmd, $ownPs1 -Destination $ldir -Force
      $launcher = Join-Path $ldir 'start.cmd'
    }
  }
  $icon = Join-Path $BaseDir 'reelslab.ico'
  $desktop = [Environment]::GetFolderPath('Desktop')
  $programs = [Environment]::GetFolderPath('Programs')
  $startMenu = $(if ($programs) { Join-Path $programs 'ReelsLab.lnk' } else { '' })
  $desk = $(if ($desktop) { Join-Path $desktop 'ReelsLab.lnk' } else { '' })
  $targetLinks = @($desk, $startMenu) | Where-Object { $_ }
  $legacyLinks = @()
  if ($desktop) { $legacyLinks += (Join-Path $desktop 'LumReels.lnk') }
  if ($programs) { $legacyLinks += (Join-Path $programs 'LumReels.lnk') }
  $ownedRoots = @($BaseDir, $LegacyBaseDir, $InstallDir)
  if ($NoShortcut) { Say 'info' 'Bỏ qua shortcut (-NoShortcut)' }
  elseif ($DryRun) {
    foreach ($l in $targetLinks) {
      if (Test-Path -LiteralPath $l) { Say 'ok' "Đã có: $l (sẽ ghi lại cho đúng đích)" } else { Say 'plan' "Sẽ tạo: $l → $launcher" }
    }
    foreach ($old in $legacyLinks) {
      if ((Test-Path -LiteralPath $old) -and (Test-ShortcutOwned $old $ownedRoots)) {
        Say 'plan' "Sẽ dọn shortcut cũ: $old"
      }
    }
  } elseif (-not (Test-Path -LiteralPath $launcher)) {
    Say 'fail' 'Không thấy launcher start.cmd' 'Chạy tay: cd vào thư mục app rồi gõ npm start'
  } else {
    New-ReelsLabIcon $icon | Out-Null
    try {
      foreach ($l in $targetLinks) { New-Shortcut $l $launcher $InstallDir $icon }
      foreach ($old in $legacyLinks) {
        if ((Test-Path -LiteralPath $old) -and (Test-ShortcutOwned $old $ownedRoots)) {
          try { Remove-Item -LiteralPath $old -Force } catch { Write-Log ("xoá shortcut cũ lỗi ($old): " + $_.Exception.Message) }
        }
      }
      Say 'ok' 'Đã tạo shortcut "ReelsLab" ở Desktop và Start Menu'
    } catch { Say 'warn' ('Tạo shortcut lỗi: ' + $_.Exception.Message) "Mở app bằng: `"$launcher`"" }
  }

  # ---- Tổng kết ----
  Say 'head' 'Kết quả'
  if ($DryRun) {
    if ($script:Failed) { Say 'fail' "Có $($script:Failed) mục cần sửa tay trước khi cài (xem ✗ ở trên)" }
    else { Say 'ok' 'Máy cài được. Chạy lại không có -DryRun để cài thật.' }
    return [int]($script:Failed -gt 0)
  }
  if ($script:Failed) {
    Say 'fail' "Cài xong nhưng còn $($script:Failed) mục lỗi (xem ✗ ở trên, chi tiết trong $LogFile)"
    return 1
  }
  Say 'ok' 'Cài xong. Mở ReelsLab bằng shortcut "ReelsLab" trên Desktop.'
  Write-Host '    Lần đầu mở, app hiện màn "Kiểm tra máy" để nhập khoá AI hoặc nối Claude Code.' -ForegroundColor DarkGray
  if (-not $NoLaunch -and (Test-Path -LiteralPath $launcher)) {
    Say 'info' 'Đang mở ReelsLab…'
    Start-Process -FilePath $launcher -WorkingDirectory $InstallDir -WindowStyle Minimized
  }
  return 0
}

$code = 1
try { $code = Invoke-Main }
catch {
  Say 'fail' ('Lỗi không lường trước: ' + $_.Exception.Message) "Gửi file $LogFile khi báo lỗi."
  Write-Log ($_ | Out-String)
}
Write-Log ("Kết thúc, mã $code")
# chạy qua `irm | iex` thì không exit (sẽ đóng luôn cửa sổ PowerShell của người dùng)
$ErrorActionPreference = $savedEAP; $ProgressPreference = $savedPP; $OutputEncoding = $savedOE
if ($savedCOE) { try { [Console]::OutputEncoding = $savedCOE } catch { } }
if ($PSCommandPath) { exit $code }
