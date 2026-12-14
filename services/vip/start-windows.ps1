param(
    [ValidatePattern('^[A-Za-z0-9._-]+$')]
    [string]$DistroName = 'Ubuntu-26.04',
    [ValidatePattern('^[a-z_][a-z0-9_-]*$')]
    [string]$LinuxUser = 'alx'
)

# Run hidden from Task Scheduler at Windows login. Keep a foreground Linux
# process alive: systemd services alone do not keep a WSL distribution running.
# systemd owns the worker's restart policy; this loop recovers a stopped WSL VM.
# Credentials stay in the Linux service environment, never in task arguments.
while ($true) {
    # Hidden PowerShell alone does not prevent a native child from opening
    # Windows Terminal. Create WSL without a console at the process boundary.
    $startInfo = New-Object System.Diagnostics.ProcessStartInfo
    $startInfo.FileName = "$env:SystemRoot\System32\wsl.exe"
    $startInfo.Arguments = '--distribution ' + $DistroName + ' --user ' + $LinuxUser + ' --exec /bin/bash -c "systemctl --user start questtogether-vip.service && exec sleep infinity"'
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $worker = [System.Diagnostics.Process]::Start($startInfo)
    try {
        $worker.WaitForExit()
    } finally {
        $worker.Dispose()
    }
    Start-Sleep -Seconds 15
}
