# Build Leech natively on Windows x64 with Blood, then smoke-test a scan, a Direct3D frame and the window.
# Needs Blood (blood.exe on PATH, or -Blood), Clang and lld-link, and the Visual Studio C++ tools.
# The test folders hold a junction loop, so keep them outside the package, which Blood loads.
param([string]$Blood = 'blood', [string]$Work = '../leech-win-test')
$ErrorActionPreference = 'Stop'
$bloodExe = (Get-Command $Blood).Source
$bloodHome = Split-Path -Parent (Split-Path -Parent $bloodExe)
& $bloodExe pkg fetch
if ($LASTEXITCODE -ne 0) { throw 'blood pkg fetch failed' }
$dist = (New-Item -ItemType Directory -Force dist).FullName
$exe = Join-Path $dist Leech.exe
& $bloodExe build leech.main --release -o $exe
if ($LASTEXITCODE -ne 0) { throw 'blood build failed' }
# Blood links a console program. Mark it as a desktop app so Explorer opens no console window.
# Redirected standard output still works for --time and --render.
$bytes = [IO.File]::ReadAllBytes($exe)
$pe = [BitConverter]::ToInt32($bytes, 0x3C)
if ([BitConverter]::ToUInt32($bytes, $pe) -ne 0x4550 -or [BitConverter]::ToUInt16($bytes, $pe + 24) -ne 0x20B) { throw 'Unexpected PE header' }
$bytes[$pe + 24 + 68] = 2
$bytes[$pe + 24 + 69] = 0
[IO.File]::WriteAllBytes($exe, $bytes)
Copy-Item LICENSE, README.md $dist
Copy-Item "$bloodHome/THIRD-PARTY-NOTICES.md", "$bloodHome/UNICODE-LICENSE.txt" $dist
Copy-Item "$bloodHome/LICENSE" "$dist/Blood-LICENSE.txt"
$work = (New-Item -ItemType Directory -Force $Work).FullName

# Test a project path outside the protected AppData Temp. Include spaces, Unicode and a loop.
$sample = Join-Path $work "LibraryClients test é $([guid]::NewGuid())"
$modules = (New-Item -Type Directory -Path "$sample/node_modules" -Force).FullName
[IO.File]::WriteAllText("$sample/package.json", '{}')
[IO.File]::WriteAllBytes("$modules/bundle.js", [byte[]]::new(2000000))
$null = New-Item -Type Directory -Force -Path "$sample/valid/target", "$sample/ordinary/target", "$sample/ordinary/Cargo.toml"
[IO.File]::WriteAllText("$sample/valid/Cargo.toml", '[package]')
# NTFS allocates space for tiny files in steps of 8 bytes, so sizes in steps of 8 give exact totals.
[IO.File]::WriteAllText("$sample/valid/target/unit.o", '8 bytes.')
[IO.File]::WriteAllText("$sample/ordinary/target/unit.o", 'no')
New-Item -Type Junction -Path "$sample/loop" -Target $sample | Out-Null
function Invoke-LeechTest([string]$Arguments, [string]$OutputPath) {
    $process = Start-Process $exe -ArgumentList "`"$sample`" $Arguments" -PassThru -RedirectStandardOutput $OutputPath
    if (!$process.WaitForExit(60000)) { $process.Kill(); throw "Timeout for $Arguments" }
    if ($process.ExitCode -ne 0) { throw "Leech failed for $Arguments with exit code $($process.ExitCode)" }
}
Invoke-LeechTest '--time' "$work/scan.txt"
$result = Get-Content "$work/scan.txt" -Raw
Write-Host $result
if ($result -notmatch '^5 files,' -or $result -notmatch '2 items' -or $result -notmatch 'node_modules' -or $result -notmatch '(?m)^\s*8 B\t1\tRust builds\s*$') {
    throw 'Unexpected scan total or cleanup category'
}
$checkout = (New-Item -Type Directory -Path "$sample/feature").FullName
[IO.File]::WriteAllText("$checkout/.git", 'gitdir: C:\example\.git\worktrees\feature')
Invoke-LeechTest '--time' "$work/worktree.txt"
if ((Get-Content "$work/worktree.txt" -Raw) -notmatch '1 linked worktrees') { throw 'Worktree not recognized' }
# Cargo aliases belong to the containing directory, not to the volume or the scan root.
& {
    $sample = Join-Path $work ("leech-cargo-case-" + [guid]::NewGuid())
    foreach ($row in @(@('canonical','Cargo.toml','target',8), @('manifest','CARGO.TOML','target',16),
                       @('output','Cargo.toml','TARGET',32), @('both','CaRgO.ToMl','TaRgEt',64),
                       @('directory','CARGO.TOML','target',128), @('not-manifest','Cargo.toml','TARGET',256))) {
        $project = Join-Path $sample $row[0]
        $target = (New-Item -ItemType Directory -Path "$project/$($row[2])" -Force).FullName
        if ($row[3] -ge 128) { $null = New-Item -ItemType Directory -Path "$project/$($row[1])" }
        else { [IO.File]::WriteAllText("$project/$($row[1])", '[package]') }
        [IO.File]::WriteAllBytes("$target/object", [byte[]]::new($row[3]))
    }
    if (![IO.File]::Exists("$sample/manifest/Cargo.toml") -or ![IO.Directory]::Exists("$sample/output/target")) { throw 'This smoke needs an ordinary case-insensitive directory' }
    Invoke-LeechTest '--time' "$work/cargo-case.txt"
    if ((Get-Content "$work/cargo-case.txt" -Raw) -notmatch '(?m)^\s*120 B\t4\tRust builds\s*$') { throw 'Cargo name case or manifest type changed the scan totals' }
}

# Use the software Direct3D adapter on runners without a physical GPU.
$env:BLOOD_UI_FORCE_WARP = '1'
[IO.File]::WriteAllBytes("$sample/video.bin", [byte[]]::new(3000000))
Invoke-LeechTest '--render 2 2.03 10 120' "$work/frame.bgra"
if ((Get-Item "$work/frame.bgra").Length -lt 1440*900*4) { throw 'Missing offscreen frame' }

$app = Start-Process $exe -ArgumentList "`"$sample`"" -PassThru
try {
    if (!$app.WaitForInputIdle(30000)) { throw 'The window did not initialize' }
    $app.Refresh()
    if (!$app.MainWindowHandle -or !$app.Responding) { throw 'Missing or unresponsive window' }
    Write-Host "Window ready: $($app.MainWindowTitle)"
    if (!$app.CloseMainWindow() -or !$app.WaitForExit(15000) -or $app.ExitCode -ne 0) {
        throw 'The window did not close normally'
    }
} finally {
    if (!$app.HasExited) { $app.Kill() }
}
# An NTFS filename can contain a UTF-16 code unit that cannot be displayed as UTF-8.
[IO.File]::WriteAllBytes([IO.Path]::Combine($sample, "omitted-$([char]0xD800)"), [byte[]]::new(1))
Invoke-LeechTest '--time' "$work/partial.txt"
if ((Get-Content "$work/partial.txt" -Raw) -notmatch '\b1 private,') { throw 'A skipped filename must mark its folder incomplete' }

# Match the reported Rust project from the parent and from the project itself.
$parent = Join-Path $work "roots-$([guid]::NewGuid())"
$project = Join-Path $parent 'LibraryClients'
$null = New-Item -ItemType Directory -Path "$project/target", "$project/.git" -Force
[IO.File]::WriteAllText("$project/Cargo.toml", '')
[IO.File]::WriteAllBytes("$project/target/build", [byte[]]::new(65536))
foreach ($sample in @($parent, $project)) {
    Invoke-LeechTest '--time' "$work/rust.txt"
    if ((Get-Content "$work/rust.txt" -Raw) -notmatch 'Rust builds') { throw "Missing Rust build under $sample" }
}

# A bare Git repository must not qualify as a project root.
$sample = Join-Path $work "LibraryClients-bare-$([guid]::NewGuid())"
$null = New-Item -ItemType Directory -Path "$sample/refs", "$sample/objects", "$sample/target" -Force
[IO.File]::WriteAllText("$sample/HEAD", 'ref: refs/heads/main')
[IO.File]::WriteAllText("$sample/Cargo.toml", '')
[IO.File]::WriteAllText("$sample/target/file", 'x')
Invoke-LeechTest '--time' "$work/bare.txt"
if ((Get-Content "$work/bare.txt" -Raw) -notmatch '^3 files, [^\r\n]*0 B bloat in 0 items') { throw 'Expected a protected bare repository' }

# A protected ancestor must still block a direct scan, even with different casing.
foreach ($path in @('AppData/LibraryClients', 'aPpDaTa/libraryClients', 'lIBRary/client', 'Example.APP/client')) {
    $sample = Join-Path $work "guard-$([guid]::NewGuid())/$path"
    $null = New-Item -ItemType Directory -Path "$sample/node_modules" -Force
    [IO.File]::WriteAllText("$sample/package.json", '{}')
    [IO.File]::WriteAllText("$sample/node_modules/file.js", 'x')
    Invoke-LeechTest '--time' "$work/protected.txt"
    if ((Get-Content "$work/protected.txt" -Raw) -notmatch '^2 files, [^\r\n]*0 B bloat in 0 items') { throw "Expected a protected root under $sample" }
}

# A file is not a scan root. Reject it without printing an empty scan report.
$fileRoot = Join-Path $modules 'bundle.js'
$bad = Start-Process $exe -ArgumentList "`"$fileRoot`" --time" -WindowStyle Hidden -PassThru -RedirectStandardOutput "$work/file-root.out" -RedirectStandardError "$work/file-root.err"
if (!$bad.WaitForExit(30000)) { $bad.Kill(); throw 'Timed out rejecting a file root' }
if ($bad.ExitCode -ne 1 -or (Get-Item "$work/file-root.out").Length -ne 0 -or
    [IO.File]::ReadAllText("$work/file-root.err").Trim() -cne "leech: $($fileRoot.Replace('\','/')) is not a folder") { throw 'Expected a file-root argument error' }
