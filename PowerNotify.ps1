# Power/Charger Notifier
# Shows notifications when charger is plugged/unplugged

Add-Type -AssemblyName System.Windows.Forms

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

# Track state
$script:LastOnBattery = Get-PowerStatus

Write-Host "Power monitor started. Checking every 0.5 seconds..."
Write-Host "Current status: $(if ($script:LastOnBattery) { 'Battery' } else { 'AC Power' })"

# Main loop - check power status continuously
try {
    while ($true) {
        Start-Sleep -Milliseconds 50
        
        $currentOnBattery = Get-PowerStatus
        
        # Check if status changed
        if ($currentOnBattery -ne $script:LastOnBattery) {
            if ($currentOnBattery) {
                # Switched to battery
                Write-Host "UNPLUGGED - Running on battery"
                New-BurntToastNotification -Text "Power Unplugged","Running on battery" -Silent
            } else {
                # Switched to AC power
                Write-Host "PLUGGED IN - Charger connected"
                New-BurntToastNotification -Text "Power Plugged In","Charger connected" -Silent
            }
            
            $script:LastOnBattery = $currentOnBattery
        }
    }
} catch {
    Write-Error "Error: $_"
}
