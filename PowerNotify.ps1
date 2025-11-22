# Power/Charger Notifier
# Shows notifications when charger is plugged/unplugged

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName PresentationCore

# Ensure BurntToast available
try {
    Import-Module BurntToast -ErrorAction Stop
} catch {
    Write-Error "BurntToast module missing. Install: Install-Module -Name BurntToast -Scope CurrentUser"
    exit 1
}

# Get current power status
function Get-PowerStatus {
    $ps = [System.Windows.Forms.SystemInformation]::PowerStatus
    return $ps.PowerLineStatus -eq [System.Windows.Forms.PowerLineStatus]::Offline
}

# Play sound instantly (WAV files only)
function Play-Sound {
    param([string]$soundFile)
    try {
        if (Test-Path $soundFile) {
            $player = New-Object System.Media.SoundPlayer
            $player.SoundLocation = $soundFile
            $player.Play()  # Instant non-blocking play
        }
    } catch {
        # Fallback to default system sound
        [System.Media.SystemSounds]::Beep.Play()
    }
}

# Track state
$script:LastOnBattery = Get-PowerStatus

# Sound file path (in same directory as script)
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$soundFile = Join-Path $scriptDir "sound.wav"

Write-Host "Power monitor started. Checking every 0.05 seconds..."
Write-Host "Current status: $(if ($script:LastOnBattery) { 'Battery' } else { 'AC Power' })"
if (Test-Path $soundFile) {
    Write-Host "Custom sound: $soundFile"
} else {
    Write-Host "Custom sound not found, using default Windows sound"
}

# Main loop - check power status continuously
try {
    while ($true) {
        Start-Sleep -Milliseconds 50
        
        $currentOnBattery = Get-PowerStatus
        
        # Check if status changed
        if ($currentOnBattery -ne $script:LastOnBattery) {
            if ($currentOnBattery) {
                # Switched to battery - PLAY SOUND INSTANTLY
                Play-Sound $soundFile
                Write-Host "UNPLUGGED - Running on battery"
                New-BurntToastNotification -Text "Power Unplugged","Running on battery" -Silent
            } else {
                # Switched to AC power - PLAY SOUND INSTANTLY
                Play-Sound $soundFile
                Write-Host "PLUGGED IN - Charger connected"
                New-BurntToastNotification -Text "Power Plugged In","Charger connected" -Silent
            }
            
            $script:LastOnBattery = $currentOnBattery
        }
    }
} catch {
    Write-Error "Error: $_"
}
