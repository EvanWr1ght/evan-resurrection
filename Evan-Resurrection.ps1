# ============================================
# EVAN Celeron Resurrection v1.1
# Windows 10 | Celeron 1007U | 4GB RAM | HDD
# ============================================

$ErrorActionPreference = "Continue"

# Administrator check
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)

if (-not $principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)) {
    Write-Host "Run as Administrator!" -ForegroundColor Red
    exit
}

$backupDir = "$env:USERPROFILE\Desktop\Evan_Backup"
New-Item -ItemType Directory -Path $backupDir -Force | Out-Null

Clear-Host

Write-Host "====================================" -ForegroundColor Cyan
Write-Host "   EVAN CELERON RESURRECTION v1.1   " -ForegroundColor Cyan
Write-Host "====================================" -ForegroundColor Cyan

# 1. System information
Write-Host "`n[1] SYSTEM INFORMATION" -ForegroundColor Yellow

Get-CimInstance Win32_Processor |
    Select-Object Name, NumberOfCores, MaxClockSpeed |
    Format-List

Get-CimInstance Win32_OperatingSystem |
    Select-Object Caption,
        @{N="RAM_GB";E={[math]::Round($_.TotalVisibleMemorySize / 1MB, 2)}},
        OSArchitecture |
    Format-List

# 2. Backup registry settings (Safe: preserves original backup)
Write-Host "`n[2] BACKUP" -ForegroundColor Yellow

$regBackups = @{
    "Personalize.reg"   = "HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
    "WindowMetrics.reg" = "HKCU\Control Panel\Desktop\WindowMetrics"
    "VisualEffects.reg" = "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
}

foreach ($file in $regBackups.Keys) {
    $targetFile = Join-Path $backupDir $file
    if (-not (Test-Path $targetFile)) {
        reg export $regBackups[$file] $targetFile /y 2>$null | Out-Null
        Write-Host "Created backup: $file" -ForegroundColor Green
    } else {
        Write-Host "Original backup already exists (skipped): $file" -ForegroundColor Gray
    }
}

# 3. Visual effects
Write-Host "`n[3] VISUAL OPTIMIZATION" -ForegroundColor Yellow

$visualPath   = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
$personalPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
$desktopPath  = "HKCU:\Control Panel\Desktop\WindowMetrics"

New-Item $visualPath -Force | Out-Null
New-Item $personalPath -Force | Out-Null

Set-ItemProperty $visualPath -Name VisualFXSetting -Type DWord -Value 2
Set-ItemProperty $personalPath -Name EnableTransparency -Type DWord -Value 0
Set-ItemProperty $desktopPath -Name MinAnimate -Value "0"

Write-Host "Visual effects reduced." -ForegroundColor Green

# 4. Startup inspection
Write-Host "`n[4] STARTUP APPLICATIONS" -ForegroundColor Yellow

Get-CimInstance Win32_StartupCommand |
    Select-Object Name, Location, Command |
    Format-Table -AutoSize

# 5. Background processes inspection
Write-Host "`n[5] TOP RAM PROCESSES" -ForegroundColor Yellow

Get-Process |
    Sort-Object WorkingSet64 -Descending |
    Select-Object -First 15 ProcessName, Id,
        @{N="RAM_MB";E={[math]::Round($_.WorkingSet64 / 1MB, 1)}} |
    Format-Table -AutoSize

# 6. Temporary files cleanup
Write-Host "`n[6] TEMP CLEANUP" -ForegroundColor Yellow

$tempPaths = @($env:TEMP, "$env:WINDIR\Temp")

foreach ($path in $tempPaths) {
    if (Test-Path $path) {
        Get-ChildItem $path -Force -ErrorAction SilentlyContinue |
            Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "Temporary cleanup completed." -ForegroundColor Green

# 7. Disk health
Write-Host "`n[7] DISK HEALTH" -ForegroundColor Yellow

$disks = Get-PhysicalDisk -ErrorAction SilentlyContinue
$disks |
    Select-Object FriendlyName, MediaType, HealthStatus |
    Format-Table -AutoSize

# 8. Safe HDD Optimization
Write-Host "`n[8] HDD OPTIMIZATION" -ForegroundColor Yellow

$hasHDD = $disks | Where-Object { $_.MediaType -eq "HDD" }

if ($hasHDD) {
    Write-Host "HDD detected. Optimizing background disk services..." -ForegroundColor Cyan

    $servicesToOptimize = @("SysMain", "WSearch")
    $serviceBackupFile = Join-Path $backupDir "Services_Backup.txt"

    if (-not (Test-Path $serviceBackupFile)) {
        Get-Service $servicesToOptimize -ErrorAction SilentlyContinue |
            Select-Object Name, Status, StartType |
            Out-File $serviceBackupFile
        Write-Host "Original service states saved: Services_Backup.txt" -ForegroundColor Green
    } else {
        Write-Host "Original service backup already exists (skipped)." -ForegroundColor Gray
    }

    foreach ($svcName in $servicesToOptimize) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        if ($svc) {
            Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
            Set-Service -Name $svcName -StartupType Disabled -ErrorAction SilentlyContinue
            Write-Host "Service '$svcName' stopped and disabled." -ForegroundColor Green
        }
    }
} else {
    Write-Host "No HDD detected (SSD/NVMe or unknown). Skipping HDD tweaks." -ForegroundColor Gray
}

# 9. Pagefile status
Write-Host "`n[9] PAGEFILE CONFIGURATION" -ForegroundColor Yellow

Get-CimInstance Win32_ComputerSystem |
    Select-Object AutomaticManagedPagefile |
    Format-List

Write-Host "Automatic pagefile configuration preserved."

# 10. Security status
Write-Host "`n[10] SECURITY SERVICES" -ForegroundColor Yellow

Get-Service WinDefend, wuauserv, BITS -ErrorAction SilentlyContinue |
    Select-Object Name, Status, StartType |
    Format-Table -AutoSize

# 11. Final report
Write-Host "`n[11] MEMORY REPORT" -ForegroundColor Yellow

$os = Get-CimInstance Win32_OperatingSystem

$total = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
$free  = [math]::Round($os.FreePhysicalMemory / 1MB, 2)

Write-Host "Total RAM: $total GB"
Write-Host "Used RAM:  $([math]::Round($total - $free, 2)) GB"
Write-Host "Free RAM:  $free GB"

Write-Host "`n====================================" -ForegroundColor Green
Write-Host "       OPTIMIZATION COMPLETED       " -ForegroundColor Green
Write-Host "====================================" -ForegroundColor Green

Write-Host "Backup directory: $backupDir"
Write-Host "Restart Windows to apply changes."

Read-Host "Press Enter to exit"
