# WiFi Monitor with Speed Display
# Shows notifications when WiFi connects/disconnects and displays real-time speed

Add-Type -AssemblyName System.Windows.Forms

# Ensure BurntToast available
try {
    Import-Module BurntToast -ErrorAction Stop
} catch {
    Write-Error "BurntToast module missing. Install: Install-Module -Name BurntToast -Scope CurrentUser"
    exit 1
}

# Play sound instantly (WAV files only)
function Play-Sound {
    param([string]$soundFile)
    try {
        if (Test-Path $soundFile) {
            $player = New-Object System.Media.SoundPlayer
            $player.SoundLocation = $soundFile
            $player.Play()
        }
    } catch {
        [System.Media.SystemSounds]::Beep.Play()
    }
}

# Get current WiFi SSID
function Get-CurrentWifi {
    try {
        $out = netsh wlan show interfaces 2>$null
        if (-not $out) { return $null }
        foreach ($line in $out -split "`n") {
            $trim = $line.Trim()
            if ($trim -match '^SSID\s*:\s*(.+)$') {
                $ssid = $Matches[1].Trim()
                if ($ssid -and $ssid -ne "0") { return $ssid }
            }
        }
    } catch {}
    return $null
}

# Get WiFi adapter
function Get-WifiAdapter {
    try {
        $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" -and $_.InterfaceDescription -match "Wi-Fi|Wireless|802.11" }
        return $adapters | Select-Object -First 1
    } catch {
        return $null
    }
}

# Track state
$script:LastWifi = Get-CurrentWifi
$script:LastBytes = 0
$script:LastTime = [DateTime]::Now

# Sound file path
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$soundFile = Join-Path $scriptDir "wifiSound.wav"

$adapter = Get-WifiAdapter
if ($adapter) {
    Write-Host "WiFi Monitor Started - Adapter: $($adapter.Name)"
} else {
    Write-Host "WiFi Monitor Started"
}

Write-Host "Current WiFi: $(if ($script:LastWifi) { $script:LastWifi } else { 'None' })"
if (Test-Path $soundFile) {
    Write-Host "Custom sound: $soundFile"
} else {
    Write-Host "Custom sound not found, using beep"
}
Write-Host "Checking every 0.01 seconds for instant notifications..."
Write-Host "----------------------------------------"

# Main loop
try {
    while ($true) {
        Start-Sleep -Milliseconds 10
        
        # Check WiFi status
        $currentWifi = Get-CurrentWifi
        
        # Detect WiFi change
        if ($currentWifi -ne $script:LastWifi) {
            if ($currentWifi) {
                # Connected - PLAY SOUND INSTANTLY
                Play-Sound $soundFile
                New-BurntToastNotification -Text "WiFi Connected",$currentWifi -AppLogo "C:\Windows\System32\NetworkExplorer.dll" -Silent
                Write-Host "`n[$(Get-Date -Format 'HH:mm:ss')] CONNECTED to: $currentWifi" -ForegroundColor Green
            } else {
                # Disconnected - PLAY SOUND INSTANTLY
                Play-Sound $soundFile
                New-BurntToastNotification -Text "WiFi Disconnected","No wireless network" -AppLogo "C:\Windows\System32\NetworkExplorer.dll" -Silent
                Write-Host "`n[$(Get-Date -Format 'HH:mm:ss')] DISCONNECTED" -ForegroundColor Red
            }
            
            $script:LastWifi = $currentWifi
            $script:LastBytes = 0
            Write-Host "----------------------------------------"
        }
        
        # Show speed if connected
        if ($currentWifi -and $adapter) {
            try {
                $stats = Get-NetAdapterStatistics -Name $adapter.Name -ErrorAction SilentlyContinue
                if ($stats) {
                    $currentBytes = $stats.ReceivedBytes + $stats.SentBytes
                    $currentTime = [DateTime]::Now
                    
                    if ($script:LastBytes -gt 0) {
                        $timeDiff = ($currentTime - $script:LastTime).TotalSeconds
                        if ($timeDiff -gt 0) {
                            $bytesDiff = $currentBytes - $script:LastBytes
                            $speedBps = $bytesDiff / $timeDiff
                            $speedKbps = [math]::Round($speedBps / 1024, 2)
                            $speedMbps = [math]::Round($speedKbps / 1024, 2)
                            
                            if ($speedMbps -ge 1) {
                                Write-Host "`r[$currentWifi] Speed: $speedMbps Mbps   " -NoNewline
                            } elseif ($speedKbps -ge 1) {
                                Write-Host "`r[$currentWifi] Speed: $speedKbps Kbps   " -NoNewline
                            } else {
                                Write-Host "`r[$currentWifi] Speed: $([math]::Round($speedBps, 0)) Bps   " -NoNewline
                            }
                        }
                    }
                    
                    $script:LastBytes = $currentBytes
                    $script:LastTime = $currentTime
                }
            } catch {}
        }
    }
} catch {
    Write-Error "Error: $_"
}
