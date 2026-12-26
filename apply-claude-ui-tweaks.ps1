# Applies the Claude Code panel tweaks:
#   1. hide tab labels in the right side panel   (VS Code setting)
#   2. blank tab icon for the Claude side panel  (package.json + blank.svg)
#   3. blank editor-tab title                    (extension.js)
#   4. neutral input box border + send button    (webview/index.css)
#   5. no "Claude" in the input placeholder      (webview/index.js)
#
# Run it with VS Code open or closed, then run "Developer: Reload Window" in VS Code.
#   powershell -ExecutionPolicy Bypass -File .\apply-claude-ui-tweaks.ps1
# Optional: -ExtensionDir <folder>   -SettingsFile <path>
# Safe to run more than once. Originals are kept as *.bak next to each file.

param(
  [string]$ExtensionDir = "",
  [string]$SettingsFile = "$env:APPDATA\Code\User\settings.json"
)

$ErrorActionPreference = 'Stop'
$utf8 = New-Object System.Text.UTF8Encoding($false)   # UTF-8 without BOM

function Read-Text($p)  { [IO.File]::ReadAllText($p, $utf8) }
function Write-Text($p, $t) { [IO.File]::WriteAllText($p, $t, $utf8) }
function Backup-Once($p) { if (-not (Test-Path "$p.bak")) { Copy-Item $p "$p.bak" } }
function Report($step, $status) {
  $color = @{ 'DONE'='Green'; 'ALREADY DONE'='Cyan'; 'NOT FOUND'='Yellow' }[$status]
  Write-Host ("  [{0}] {1}" -f $status, $step) -ForegroundColor $color
}
# Replace a regex pattern exactly as many times as it matches; report the result.
function Set-Patch([ref]$text, $step, $pattern, $replacement, $donePattern) {
  if ([regex]::IsMatch($text.Value, $pattern)) {
    $text.Value = [regex]::Replace($text.Value, $pattern, $replacement); Report $step 'DONE'
  } elseif ($donePattern -and [regex]::IsMatch($text.Value, $donePattern)) {
    Report $step 'ALREADY DONE'
  } else { Report $step 'NOT FOUND' }
}

# --- find the extension folder (newest installed version) ---
if (-not $ExtensionDir) {
  $ExtensionDir = Get-ChildItem "$env:USERPROFILE\.vscode\extensions" -Directory -Filter 'anthropic.claude-code-*' |
    Sort-Object { [version](($_.Name -replace '^anthropic\.claude-code-', '') -replace '-.*$', '') } |
    Select-Object -Last 1 -ExpandProperty FullName
}
if (-not $ExtensionDir -or -not (Test-Path "$ExtensionDir\extension.js")) {
  throw "Claude Code extension folder not found. Pass it with -ExtensionDir."
}
Write-Host "Extension: $ExtensionDir"

# --- 1. VS Code setting: no text labels on the right side panel tabs ---
Write-Host "`n1. VS Code settings ($SettingsFile)"
if (-not (Test-Path $SettingsFile)) { New-Item -ItemType Directory -Force (Split-Path $SettingsFile) | Out-Null; Write-Text $SettingsFile "{`n}`n" }
$s = Read-Text $SettingsFile
if ($s -match '"workbench\.secondarySideBar\.showLabels"\s*:\s*false') { Report 'secondarySideBar.showLabels = false' 'ALREADY DONE' }
elseif ($s -match '"workbench\.secondarySideBar\.showLabels"') {
  Backup-Once $SettingsFile
  Write-Text $SettingsFile ($s -replace '("workbench\.secondarySideBar\.showLabels"\s*:\s*)true', '${1}false')
  Report 'secondarySideBar.showLabels = false' 'DONE'
} else {
  Backup-Once $SettingsFile
  $i = $s.IndexOf('{'); if ($i -lt 0) { throw "settings.json has no '{'" }
  Write-Text $SettingsFile ($s.Substring(0, $i + 1) + "`n  `"workbench.secondarySideBar.showLabels`": false," + $s.Substring($i + 1))
  Report 'secondarySideBar.showLabels = false' 'DONE'
}

# --- 2. package.json: blank icon for the Claude tab in the right side panel ---
Write-Host "`n2. package.json"
$svg = "$ExtensionDir\resources\blank.svg"
Write-Text $svg '<svg xmlns="http://www.w3.org/2000/svg" width="16" height="16" viewBox="0 0 16 16"></svg>'
$pkgPath = "$ExtensionDir\package.json"; Backup-Once $pkgPath
$pkg = Read-Text $pkgPath
Set-Patch ([ref]$pkg) 'side panel icon -> resources/blank.svg' `
  '("id":\s*"claude-sidebar-secondary",\s*"title":\s*"[^"]*",\s*"icon":\s*)"resources/claude-logo\.svg"' `
  '${1}"resources/blank.svg"' '"claude-sidebar-secondary",\s*"title":\s*"[^"]*",\s*"icon":\s*"resources/blank\.svg"'
Write-Text $pkgPath $pkg

# --- 3. extension.js: blank title on Claude editor tabs ---
Write-Host "`n3. extension.js"
$extPath = "$ExtensionDir\extension.js"; Backup-Once $extPath
$ext = Read-Text $extPath
Set-Patch ([ref]$ext) 'new tab title fallback "Claude Code" -> " "' `
  'return"Claude Code";return e\.length>25' 'return" ";return e.length>25' 'return" ";return e\.length>25'
Set-Patch ([ref]$ext) 'rename_tab always sets " "' `
  'let (\w+)=\w+\(e\.request\.title\);this\.panelTab\.title=this\.distinctTabTitle\?\.\(\1\)\?\?\1,' `
  'let $1=" ";this.panelTab.title=$1,' 'let \w+=" ";this\.panelTab\.title=\w+,'
Write-Text $extPath $ext

# --- 4. webview/index.css: neutral input box border and send button ---
Write-Host "`n4. webview/index.css"
$cssPath = "$ExtensionDir\webview\index.css"; Backup-Once $cssPath
$css = Read-Text $cssPath
if ($css.Contains('=== custom: neutral input box')) { Report 'neutral input/send CSS' 'ALREADY DONE' }
else {
  foreach ($cls in 'inputContainer_cKsPxg', 'sendButton_gGYT1w', 'inputContainer_UCAeZQ') {
    if (-not $css.Contains($cls)) { Write-Host "  warning: class $cls not in index.css (extension version differs?)" -ForegroundColor Yellow }
  }
  $N = ':not([data-permission-mode=plan]):not([data-permission-mode=bypassPermissions])'
  $grey = 'color-mix(in srgb,var(--vscode-foreground,#ccc) 35%,transparent)'
  $css += @"

/* === custom: neutral input box + send button (no Claude orange) === */
.inputContainer_cKsPxg${N}:focus-within,.inputContainer_UCAeZQ:focus-within{--focus-ring-color:${grey}!important;box-shadow:none!important}
.sendButton_gGYT1w${N}{background-color:var(--vscode-button-secondaryBackground,#3a3d41)!important;color:var(--vscode-button-secondaryForeground,#ccc)!important}
.sendButton_gGYT1w${N} .sendIcon_gGYT1w,.sendButton_gGYT1w${N} .stopIcon_gGYT1w{color:var(--vscode-button-secondaryForeground,#ccc)!important}
/* === end custom === */
"@
  Write-Text $cssPath $css; Report 'neutral input/send CSS' 'DONE'
}

# --- 5. webview/index.js: placeholder text without "Claude" ---
Write-Host "`n5. webview/index.js"
$jsPath = "$ExtensionDir\webview\index.js"; Backup-Once $jsPath
$js = Read-Text $jsPath
Set-Patch ([ref]$js) '"Ask Claude" -> "Ask anything"' '"Ask Claude";if\(' '"Ask anything";if(' '"Ask anything";if\('
Set-Patch ([ref]$js) '"Ask Claude to edit..." -> "Ask to edit..."' '"Ask Claude to edit\\u2026"' '"Ask to edit\u2026"' '"Ask to edit\\u2026"'
Set-Patch ([ref]$js) '"... to focus or unfocus Claude" -> "... to focus or unfocus"' 'to focus or unfocus Claude`' 'to focus or unfocus`' 'to focus or unfocus`'
Write-Text $jsPath $js

Write-Host "`nFinished. In VS Code: Ctrl+Shift+P -> 'Developer: Reload Window'." -ForegroundColor Green
Write-Host "Anything marked NOT FOUND: that extension version is different; see README.md for doing it by hand."
