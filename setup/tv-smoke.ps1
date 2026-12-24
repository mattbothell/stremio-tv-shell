# Stremio TV release check: drives the installed app with real key presses, like a remote,
# and saves screenshots to out\. Fails if the window, streaming server or playback is missing.
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$exe = "$env:LOCALAPPDATA\Programs\Stremio TV\stremio-shell-ng.exe"
$base = 'https://mattbothell.github.io/stremio-tv-web/'
New-Item out -ItemType Directory -Force | Out-Null
function Shot($n) {
  $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
  $i = New-Object System.Drawing.Bitmap $b.Width, $b.Height
  [System.Drawing.Graphics]::FromImage($i).CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
  $i.Save("$pwd\out\$n.png"); "shot $n $(Get-Date -f HH:mm:ss)"
}
function Key($k) { [System.Windows.Forms.SendKeys]::SendWait($k); Start-Sleep -Milliseconds 700 }
function Info { Get-Process stremio-shell-ng -ErrorAction SilentlyContinue | Format-List Id, MainWindowHandle, MainWindowTitle, Responding }
function Stop { Get-Process stremio-shell-ng, stremio-runtime, msedgewebview2 -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 2 }
function Need($ok, $what) { if ($ok) { "PASS  $what" } else { Stop; throw "FAIL  $what" } }
"== normal start"
Start-Process $exe
Start-Sleep 14; Info; Shot 'a1-home'
Need ((Get-Process stremio-shell-ng -ErrorAction SilentlyContinue).MainWindowHandle -gt 0) "app window is open"
Need ((curl.exe -s -o NUL -m 10 -w "%{http_code}" -H "Origin: https://mattbothell.github.io" http://127.0.0.1:11470/settings) -eq "200") "streaming server answers"
Key '{ESC}'; Shot 'a2-back-closes-popup'
Key '{RIGHT}'; Key '{RIGHT}'; Key '{DOWN}'; Shot 'a3-arrows'
Stop
"== settings: right from the sidebar, and the keyboard layout"
Start-Process $exe -ArgumentList "--webui-url=$base#/settings/interface"
Start-Sleep 12; Key '{ESC}'; Shot 'd1-settings'
Key '{LEFT}'; Key '{LEFT}'; Key '{LEFT}'; Shot 'd2-sidebar'
Key '{RIGHT}'; Shot 'd3-settings-menu'; Key '{RIGHT}'; Shot 'd4-settings-page'
Key '{DOWN}'; Key '{DOWN}'; Key '{ENTER}'; Shot 'd5-keyboard-layout'
Stop
"== player"
Start-Process $exe -ArgumentList "--webui-url=$base#/player/eAEBhQB6%2F3sidXJsIjoiaHR0cHM6Ly9yYXcuZ2l0aHVidXNlcmNvbnRlbnQuY29tL2lldGYtd2ctY2VsbGFyL21hdHJvc2thLXRlc3QtZmlsZXMvbWFzdGVyL3Rlc3RfZmlsZXMvdGVzdDUubWt2IiwibmFtZSI6IiIsImRlc2NyaXB0aW9uIjoiIn3lNzAY"
Start-Sleep 12; Info; Shot 'b1-player'; Start-Sleep 3; Shot 'b2-player-3s-later'
Need ((Get-FileHash out\b1-player.png).Hash -ne (Get-FileHash out\b2-player-3s-later.png).Hash) "video is moving"
Key '{ENTER}'; Shot 'b3-ok-paused'; Start-Sleep 3; Shot 'b4-still-paused'
Key '{DOWN}'; Shot 'b5-controls'
Key '{RIGHT}{RIGHT}{RIGHT}{RIGHT}{RIGHT}'; Shot 'b6-right5'
Key '{ENTER}'; Shot 'b7-ok-opens-menu'; Key '{DOWN}'; Shot 'b8-menu-down'; Key '{ESC}'; Shot 'b9-back-closes-menu'
Stop
"== search"
Start-Process $exe -ArgumentList "--webui-url=$base#/search"
Start-Sleep 12; Key '{ESC}'; Key '{UP}'; Key '{ENTER}'; Shot 'c1-keyboard'
Key '{DOWN}'; Key '{ENTER}'; Key '{RIGHT}'; Key '{ENTER}'; Shot 'c2-typed'
Stop
