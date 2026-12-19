# ============================================================
#  Internet & System Diagnostics v3.0 (Full)
#  Author: Vladislav Tankushin | Email: taurelio@internet.ru
#  Card: 4279 3806 9634 0092
# ============================================================
#Requires -Version 5.1
$ErrorActionPreference = "Continue"
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
try { $OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

$Script:ReportLines   = New-Object System.Collections.Generic.List[string]
$Script:ProblemsFound = New-Object System.Collections.Generic.List[string]
$Script:FixesApplied  = New-Object System.Collections.Generic.List[string]
$Script:ManualSteps   = New-Object System.Collections.Generic.List[string]
$Script:InfoNotes     = New-Object System.Collections.Generic.List[string]

function Add-ReportLine($t){ $Script:ReportLines.Add($t); Write-Host $t -ForegroundColor Gray }
function Add-Problem($t){ $Script:ProblemsFound.Add($t); Write-Host "[ПРОБЛЕМА] $t" -ForegroundColor Yellow }
function Add-Fix($t){ $Script:FixesApplied.Add($t); Write-Host "[ИСПРАВЛЕНО] $t" -ForegroundColor Green }
function Add-ManualStep($t){ $Script:ManualSteps.Add($t); Write-Host "[ВРУЧНУЮ] $t" -ForegroundColor Cyan }
function Add-InfoNote($t){ $Script:InfoNotes.Add($t); Write-Host "[ИНФО] $t" -ForegroundColor DarkCyan }

function Test-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    return $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Request-Admin {
    if (-not (Test-Admin)) {
        Write-Host "`nДля диагностики и исправлений нужны права администратора." -ForegroundColor Yellow
        if ((Read-Host "Перезапустить от администратора? (Y/N)") -match '^[YyДд]') {
            $p = $MyInvocation.MyCommand.Path
            if ($p) { Start-Process powershell.exe -Verb RunAs -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$p`""; exit }
            else { Write-Host "Запустите PowerShell от имени администратора вручную." -ForegroundColor Red; Read-Host "Enter"; exit }
        }
    }
}

function Show-Header {
    Clear-Host
    Write-Host "╔════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║        ДИАГНОСТИКА ИНТЕРНЕТА И СИСТЕМЫ WINDOWS 11          ║" -ForegroundColor Cyan
    Write-Host "║        Проверка • Исправление • Отчёт v3.0                 ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

function Show-Menu {
    Show-Header
    Write-Host "  ┌──────────────────────────────────────────────────────────┐" -ForegroundColor DarkGray
    Write-Host "  │  [1]  Полное сканирование и автоисправление              │" -ForegroundColor White
    Write-Host "  │  [2]  Быстрая проверка интернета (ping / DNS / шлюз)     │" -ForegroundColor White
    Write-Host "  │  [3]  Сброс сетевых настроек Windows                     │" -ForegroundColor White
    Write-Host "  │  [4]  Проверить только систему (службы, автозагрузка)    │" -ForegroundColor White
    Write-Host "  │  [5]  Открыть папку с отчётами                           │" -ForegroundColor White
    Write-Host "  │  [6]  Установить рекомендованные DNS (1.1.1.1/8.8.8.8)   │" -ForegroundColor White
    Write-Host "  │  [7]  Включить DHCP на активных адаптерах                │" -ForegroundColor White
    Write-Host "  │  [8]  Реквизиты и контакты                               │" -ForegroundColor White
    Write-Host "  │  [0]  Выход                                              │" -ForegroundColor White
    Write-Host "  └──────────────────────────────────────────────────────────┘" -ForegroundColor DarkGray
    Write-Host ""
}

function Get-ScriptDirectory {
    if ($PSScriptRoot) { return $PSScriptRoot }
    if ($MyInvocation.MyCommand.Path) { return Split-Path -Parent $MyInvocation.MyCommand.Path }
    return (Get-Location).Path
}
function Get-ReportsDirectory {
    $base = Get-ScriptDirectory
    $dir = Join-Path $base "Reports"
    if (-not (Test-Path $dir)) { try { New-Item -ItemType Directory -Path $dir -Force | Out-Null } catch { return $base } }
    return $dir
}

function Save-Report {
    $dir = Get-ReportsDirectory
    $path = Join-Path $dir ("internet_report_" + (Get-Date -Format "yyyy-MM-dd_HH-mm-ss") + ".txt")
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $out = New-Object System.Collections.Generic.List[string]
    $out.Add("============================================================")
    $out.Add("ОТЧЁТ ДИАГНОСТИКИ ИНТЕРНЕТА И СИСТЕМЫ (v3.0)")
    $out.Add("Дата: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $out.Add("Компьютер: $env:COMPUTERNAME | Пользователь: $env:USERNAME")
    $out.Add("ОС: $($os.Caption) | Версия: $($os.Version)")
    $out.Add("============================================================")
    $out.AddRange($Script:ReportLines)
    $out.Add("`r`n============================================================")
    $out.Add("СВОДКА ПРОБЛЕМ")
    $out.Add("============================================================")
    if ($Script:ProblemsFound.Count -eq 0) { $out.Add("Явных проблем не обнаружено.") }
    else { $i=1; foreach ($p in $Script:ProblemsFound) { $out.Add("$i. $p"); $i++ } }
    $out.Add("`r`n============================================================")
    $out.Add("ЧТО ИСПРАВЛЕНО АВТОМАТИЧЕСКИ")
    $out.Add("============================================================")
    if ($Script:FixesApplied.Count -eq 0) { $out.Add("Автоматических исправлений не применялось.") }
    else { $i=1; foreach ($f in $Script:FixesApplied) { $out.Add("$i. $f"); $i++ } }
    $out.Add("`r`n============================================================")
    $out.Add("ЧТО НУЖНО СДЕЛАТЬ ВЛАДЕЛЬЦУ ПК (ПОШАГОВО)")
    $out.Add("============================================================")
    if ($Script:ManualSteps.Count -eq 0) { $out.Add("Ручных действий не требуется.") }
    else { $i=1; foreach ($m in $Script:ManualSteps) { $out.Add("$i. $m"); $i++ } }
    if ($Script:InfoNotes.Count -gt 0) {
        $out.Add("`r`n============================================================")
        $out.Add("ДОПОЛНИТЕЛЬНАЯ ИНФОРМАЦИЯ")
        $out.Add("============================================================")
        $i=1; foreach ($n in $Script:InfoNotes) { $out.Add("$i. $n"); $i++ }
    }
    $out.Add("`r`n============================================================")
    $out.Add("КОНЕЦ ОТЧЁТА")
    $out.Add("============================================================")
    try { $out | Out-File -FilePath $path -Encoding UTF8; Write-Host "`nОтчёт сохранён: $path" -ForegroundColor Green; return $path }
    catch { Write-Host "Ошибка сохранения: $($_.Exception.Message)" -ForegroundColor Red; return $null }
}

function Invoke-Ping {
    param([string]$Target,[int]$Count=3)
    $r = [PSCustomObject]@{ Target=$Target; Success=$false; AvgMs=$null; Error=$null }
    try {
        if ($PSVersionTable.PSVersion.Major -ge 6) { $pings = Test-Connection -TargetName $Target -Count $Count -ErrorAction Stop }
        else { $pings = Test-Connection -ComputerName $Target -Count $Count -ErrorAction Stop }
        if ($pings) {
            $times = @(); foreach ($p in $pings) { if ($null -ne $p.ResponseTime) { $times += $p.ResponseTime } }
            $r.Success = $true
            $r.AvgMs = if ($times.Count) { [math]::Round((($times | Measure-Object -Average).Average),2) } else { 0 }
        }
    } catch {
        try {
            $out = & ping.exe -n $Count -w 2000 $Target 2>$null
            if ($LASTEXITCODE -eq 0) {
                $r.Success = $true; $times = @()
                foreach ($l in $out) { if ($l -match "(?:time|время)[=<]\s*(\d+)\s*(?:ms|мс)") { $times += [int]$Matches[1] } }
                $r.AvgMs = if ($times.Count) { [math]::Round((($times | Measure-Object -Average).Average),2) } else { 0 }
            } else { $r.Error = "ping.exe код $LASTEXITCODE" }
        } catch { $r.Error = $_.Exception.Message }
    }
    return $r
}

function Get-ActiveAdapters {
    return Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq "Up" -and $_.Name -notmatch "Radmin|VPN|TAP|Wintun|Loopback" }
}

function Test-Gateway {
    Add-ReportLine "`r`n--- ПРОВЕРКА ШЛЮЗА (РОУТЕРА) ---"
    $gw = (Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue | Select-Object -First 1).NextHop
    if (-not $gw) { Add-Problem "Не удалось определить шлюз (роутер)."; return $null }
    Add-ReportLine "Шлюз: $gw"
    $p = Invoke-Ping -Target $gw -Count 4
    if ($p.Success) {
        Add-ReportLine "Шлюз доступен. Задержка: $($p.AvgMs) мс"
        if ($p.AvgMs -gt 50) { Add-Problem "Высокая задержка до роутера ($($p.AvgMs) мс)." }
    } else {
        Add-Problem "Шлюз не отвечает на ping."
        Add-ManualStep "Проверьте кабель/Wi-Fi и питание роутера. Перезагрузите роутер (30 сек без питания)."
    }
    return $gw
}

function Test-ExternalPing {
    Add-ReportLine "`r`n--- ПРОВЕРКА ВНЕШНЕГО ИНТЕРНЕТА (PING) ---"
    $ok = $false
    foreach ($t in @("8.8.8.8","1.1.1.1","ya.ru")) {
        $p = Invoke-Ping -Target $t -Count 3
        if ($p.Success) {
            Add-ReportLine "Ping $t : OK, $($p.AvgMs) мс"; $ok = $true
            if ($p.AvgMs -gt 150) { Add-Problem "Высокая задержка до $t ($($p.AvgMs) мс)." }
        } else { Add-ReportLine "Ping $t : нет ответа ($($p.Error))" }
    }
    if (-not $ok) {
        Add-Problem "Внешний интернет недоступен."
        Add-ManualStep "Проверьте интернет на телефоне. Если тоже нет — к провайдеру. Если есть — проблема в ПК/роутере."
    } else { Add-InfoNote "Внешний ping работает — связность с интернетом есть." }
}

function Test-DNS {
    Add-ReportLine "`r`n--- ПРОВЕРКА DNS ---"
    $adapters = Get-ActiveAdapters
    if (-not $adapters) { Add-ReportLine "Нет активных адаптеров."; return }
    $all = @(); $allDhcp = $true
    foreach ($a in $adapters) {
        $dns = Get-DnsClientServerAddress -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
        if ($dns -and $dns.ServerAddresses.Count -gt 0) {
            Add-ReportLine "Адаптер $($a.Name): DNS = $($dns.ServerAddresses -join ', ')"
            $all += $dns.ServerAddresses; $allDhcp = $false
        } else { Add-ReportLine "Адаптер $($a.Name): DNS автоматически (DHCP)." }
    }
    $all = $all | Select-Object -Unique
    $hasCF = $all -contains "1.1.1.1"; $hasGG = $all -contains "8.8.8.8"
    if ($allDhcp) {
        Add-Problem "DNS настроен автоматически (DHCP)."
        Add-ManualStep "Выберите пункт [6] в меню, чтобы прописать 1.1.1.1 и 8.8.8.8."
    } elseif ($hasCF -and $hasGG) {
        Add-ReportLine "DNS оптимален: 1.1.1.1 и 8.8.8.8."
    } else {
        Add-Problem "DNS не оптимален. Текущие: $($all -join ', ')."
        Add-ManualStep "Выберите пункт [6] в меню для установки 1.1.1.1 и 8.8.8.8."
    }
    if (Resolve-DnsName -Name "ya.ru" -ErrorAction SilentlyContinue) { Add-ReportLine "Разрешение ya.ru: успешно." }
    else {
        Add-Problem "DNS не разрешает ya.ru."
        ipconfig /flushdns | Out-Null; Add-Fix "Сброшен DNS-кэш."
    }
}

function Set-RecommendedDNS {
    Add-ReportLine "`r`n--- УСТАНОВКА DNS (1.1.1.1 / 8.8.8.8) ---"
    $adapters = Get-ActiveAdapters
    if (-not $adapters) { Add-ReportLine "Нет активных адаптеров."; return }
    foreach ($a in $adapters) {
        try {
            Set-DnsClientServerAddress -InterfaceIndex $a.ifIndex -ServerAddresses @("1.1.1.1","8.8.8.8") -ErrorAction Stop
            Add-Fix "DNS установлен на $($a.Name): 1.1.1.1, 8.8.8.8"
        } catch { Add-ReportLine "Не удалось установить DNS на $($a.Name): $($_.Exception.Message)" }
    }
    ipconfig /flushdns | Out-Null; Add-Fix "DNS-кэш очищен."
}

function Test-DHCP {
    Add-ReportLine "`r`n--- ПРОВЕРКА DHCP ---"
    $adapters = Get-ActiveAdapters
    if (-not $adapters) { Add-ReportLine "Нет активных адаптеров."; return }
    $anyStatic = $false
    foreach ($a in $adapters) {
        $ipIf = Get-NetIPInterface -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
        if ($ipIf) {
            Add-ReportLine "Адаптер $($a.Name): DHCP = $($ipIf.Dhcp)"
            if ($ipIf.Dhcp -ne "Enabled") { $anyStatic = $true; Add-Problem "Адаптер $($a.Name): DHCP выключен (статический IP)." }
        }
    }
    if ($anyStatic) { Add-ManualStep "Выберите пункт [7] в меню, чтобы включить DHCP." }
    $svc = Get-Service -Name Dhcp -ErrorAction SilentlyContinue
    if ($svc -and $svc.Status -eq "Running") { Add-ReportLine "Служба DHCP-клиент: Running." }
    elseif ($svc) {
        Add-Problem "Служба DHCP-клиент не запущена."
        try { Start-Service Dhcp -ErrorAction Stop; Add-Fix "Служба DHCP-клиент запущена." }
        catch { Add-ManualStep "services.msc → DHCP-клиент → Запустить, тип 'Автоматически'." }
    }
}

function Enable-DHCP {
    Add-ReportLine "`r`n--- ВКЛЮЧЕНИЕ DHCP ---"
    $adapters = Get-ActiveAdapters
    if (-not $adapters) { Add-ReportLine "Нет активных адаптеров."; return }
    foreach ($a in $adapters) {
        try {
            $ipIf = Get-NetIPInterface -InterfaceIndex $a.ifIndex -AddressFamily IPv4 -ErrorAction SilentlyContinue
            if ($ipIf -and $ipIf.Dhcp -ne "Enabled") {
                Set-NetIPInterface -InterfaceIndex $a.ifIndex -Dhcp Enabled -AddressFamily IPv4 -ErrorAction Stop
                Add-Fix "DHCP включён на $($a.Name)."
            } else { Add-ReportLine "Адаптер $($a.Name): DHCP уже включён." }
        } catch { Add-ReportLine "Ошибка DHCP на $($a.Name): $($_.Exception.Message)" }
    }
    Add-ManualStep "После включения DHCP выполните 'ipconfig /renew' или перезагрузите ПК."
}

function Test-NetworkAdapter {
    Add-ReportLine "`r`n--- ПРОВЕРКА СЕТЕВОГО АДАПТЕРА ---"
    $adapters = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq "Up" }
    if (-not $adapters) {
        Add-Problem "Нет активных сетевых адаптеров."
        Add-ManualStep "Проверьте Wi-Fi/кабель. Параметры > Сеть и интернет."
        return
    }
    foreach ($a in $adapters) {
        Add-ReportLine "Адаптер: $($a.Name) | $($a.InterfaceDescription) | Скорость: $($a.LinkSpeed)"
        if ($a.Name -match "Radmin|VPN|TAP|Wintun|Loopback") {
            Add-InfoNote "Адаптер $($a.Name) — виртуальный/VPN, 100 Mbps нормально."
            continue
        }
            if ($a.LinkSpeed -match "100 Mbps|10 Mbps") {
            Add-Problem "Скорость линка $($a.Name) ограничена ($($a.LinkSpeed))."
            $fixed = $false

            # 1) Проверяем текущее значение Speed & Duplex
            $curVal = $null
            $matchedKey = $null
            try {
                $regPath = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e972-e325-11ce-bfc1-08002be10318}"
                foreach ($sk in (Get-ChildItem $regPath -ErrorAction SilentlyContinue)) {
                    $props = Get-ItemProperty $sk.PSPath -ErrorAction SilentlyContinue
                    if ($props.DriverDesc -and $props.DriverDesc -match [regex]::Escape($a.InterfaceDescription)) {
                        $curVal = $props."*SpeedDuplex"
                        $matchedKey = $sk.PSPath
                        Add-ReportLine "  Speed & Duplex в реестре: $curVal"
                    }
                }
            } catch { Add-ReportLine "  Не удалось прочитать Speed & Duplex: $($_.Exception.Message)" }

            # 2) Если значение не 0 — ставим Auto Negotiation и перезапускаем адаптер
            if ($matchedKey -and $curVal -ne "0") {
                try {
                    Set-ItemProperty -Path $matchedKey -Name "*SpeedDuplex" -Value "0" -ErrorAction Stop
                    Add-Fix "Speed & Duplex для $($a.Name) переключён на Auto Negotiation (0). Требуется перезапуск адаптера."
                    try {
                        Restart-NetAdapter -Name $a.Name -ErrorAction Stop
                        Start-Sleep -Seconds 3
                        Add-Fix "Адаптер $($a.Name) перезапущен."
                    } catch {
                        Add-ReportLine "  Не удалось перезапустить адаптер $($a.Name): $($_.Exception.Message)"
                    }
                    $fixed = $true
                } catch {
                    Add-ReportLine "  Не удалось изменить Speed & Duplex: $($_.Exception.Message)"
                }
            } elseif ($curVal -eq "0") {
                Add-InfoNote "Speed & Duplex уже установлен в Auto Negotiation (0) — настройка драйвера оптимальна."
            }

            # 3) Повторная проверка линка
            Start-Sleep -Seconds 2
            $recheck = Get-NetAdapter -Name $a.Name -ErrorAction SilentlyContinue
            if ($recheck) {
                Add-ReportLine "  Линк после перезапуска: $($recheck.LinkSpeed)"
                if ($recheck.LinkSpeed -match "1 Gbps|2.5 Gbps|10 Gbps") {
                    Add-Fix "Адаптер $($a.Name) перешёл на скорость $($recheck.LinkSpeed)."
                    $fixed = $true
                } elseif ($recheck.LinkSpeed -match "100 Mbps|10 Mbps") {
                    Add-ReportLine "  Скорость линка осталась $($recheck.LinkSpeed) — ограничение на кабеле или порту роутера."
                }
            }

            # 4) Ручные рекомендации
            if (-not $fixed) {
                Add-ManualStep "Проверьте кабель (Cat5e/Cat6) и порт роутера. Диспетчер устройств → $($a.InterfaceDescription) → Свойства → Дополнительно → Speed & Duplex → Auto Negotiation."
            }
            if ($recheck -and $recheck.LinkSpeed -match "100 Mbps") {
                Add-ManualStep "Если после перезапуска адаптера скорость всё ещё 100 Mbps — вероятно, кабель или порт роутера ограничены 100 Мбит. Проверьте, что роутер гигабитный и кабель Cat5e/Cat6."
                Add-ManualStep "Как проверить кабель: посмотрите маркировку на оболочке. Cat5e и выше поддерживают 1 Гбит/с. Если написано Cat5 (без e) — замените кабель. Также попробуйте другой порт роутера (обычно LAN1–LAN4, все гигабитные на современных роутерах)."
            }
                }
    }
}

function Test-WiFiSignal {
    Add-ReportLine "`r`n--- ПРОВЕРКА WI-FI ---"
    $wifi = netsh wlan show interfaces 2>$null
    if ($wifi -match "State\s*:\s*connected|Состояние\s*:\s*подключен") {
        $sig = ($wifi | Select-String "Signal|Сигнал" | Select-Object -First 1).Line
        $rad = ($wifi | Select-String "Radio type|Тип радио" | Select-Object -First 1).Line
        Add-ReportLine "Wi-Fi подключён."
        if ($sig) { Add-ReportLine $sig.Trim() }
        if ($rad) { Add-ReportLine $rad.Trim() }
        if ($sig -match "(\d+)%" -and [int]$Matches[1] -lt 50) {
            Add-Problem "Слабый сигнал Wi-Fi ($($Matches[1])%)."
            Add-ManualStep "Подойдите ближе к роутеру или подключитесь кабелем."
        }
        if ($rad -match "802\.11n|802\.11g") {
            Add-Problem "Wi-Fi в старом режиме ($($rad.Trim()))."
            Add-ManualStep "В настройках роутера (192.168.1.1) выберите 802.11ac/ax."
        }
    } else { Add-ReportLine "Wi-Fi не подключён или проводное соединение." }
}

function Test-SystemServices {
    Add-ReportLine "`r`n--- ПРОВЕРКА СЛУЖБ СЕТИ ---"
    $hasWifi = (Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceDescription -match "Wireless|Wi-Fi|WLAN|802\.11" }).Count -gt 0
    $hasWwan = (Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.InterfaceDescription -match "WWAN|Mobile|LTE|4G|5G" }).Count -gt 0
    foreach ($svc in @("WlanSvc","WwanSvc","Dhcp","Dnscache","Netman")) {
        $s = Get-Service -Name $svc -ErrorAction SilentlyContinue
        if (-not $s) { continue }
        Add-ReportLine "Служба $($s.DisplayName): $($s.Status) ($($s.StartType))"
        if ($svc -eq "WlanSvc" -and -not $hasWifi) { Add-InfoNote "WLAN не нужна: Wi-Fi-адаптера нет."; continue }
        if ($svc -eq "WwanSvc" -and -not $hasWwan) { Add-InfoNote "WWAN не нужна: модема нет."; continue }
        if ($s.Status -ne "Running" -and $s.StartType -ne "Disabled") {
            Add-Problem "Служба $($s.DisplayName) не запущена."
            try { Start-Service $svc -ErrorAction Stop; Add-Fix "Служба $($s.DisplayName) запущена." }
            catch { Add-ManualStep "services.msc → $($s.DisplayName) → Запустить." }
        }
    }
}

function Test-PowerPlan {
    Add-ReportLine "`r`n--- ПРОВЕРКА СХЕМЫ ПИТАНИЯ ---"
    $plan = powercfg /getactivescheme 2>$null
    Add-ReportLine "Схема: $plan"
    if ($plan -match "Balanced|Сбалансированная") {
        Add-Problem "Используется сбалансированная схема питания."
        try { powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null; Add-Fix "Включена 'Высокая производительность'." }
        catch { Add-ManualStep "Панель управления → Электропитание → Высокая производительность." }
    }
}

function Get-StartupEntries {
    $entries = @()
    $regPaths = @(
        @{ Path="HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"; Scope="HKCU"; Approved="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" },
        @{ Path="HKLM:\Software\Microsoft\Windows\CurrentVersion\Run"; Scope="HKLM"; Approved="HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run" },
        @{ Path="HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"; Scope="HKLM32"; Approved="HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run32" }
    )
    foreach ($rp in $regPaths) {
        if (-not (Test-Path $rp.Path)) { continue }
        $props = Get-ItemProperty $rp.Path -ErrorAction SilentlyContinue
        if (-not $props) { continue }
        foreach ($p in $props.PSObject.Properties) {
            if ($p.Name -in @("PSPath","PSParentPath","PSChildName","PSDrive","PSProvider")) { continue }
            $enabled = $true
            if (Test-Path $rp.Approved) {
                $app = Get-ItemProperty $rp.Approved -ErrorAction SilentlyContinue
                if ($app -and $app.PSObject.Properties.Name -contains $p.Name) {
                    $b = $app.$($p.Name)
                    if ($b -is [byte[]] -and $b.Length -gt 0 -and (($b[0] -band 1) -eq 1)) { $enabled = $false }
                }
            }
            $entries += [PSCustomObject]@{ Name=$p.Name; Command=$p.Value; Enabled=$enabled; Source=$rp.Scope }
        }
    }
    foreach ($sf in @(
        @{Path=[Environment]::GetFolderPath("Startup");Approved="HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"},
        @{Path=[Environment]::GetFolderPath("CommonStartup");Approved="HKLM:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\StartupFolder"}
    )) {
        if (-not (Test-Path $sf.Path)) { continue }
        $app = if (Test-Path $sf.Approved) { Get-ItemProperty $sf.Approved -ErrorAction SilentlyContinue } else { $null }
        Get-ChildItem $sf.Path -File -ErrorAction SilentlyContinue | ForEach-Object {
            $enabled = $true
            if ($app -and $app.PSObject.Properties.Name -contains $_.Name) {
                $b = $app.$($_.Name)
                if ($b -is [byte[]] -and $b.Length -gt 0 -and (($b[0] -band 1) -eq 1)) { $enabled = $false }
            }
            $entries += [PSCustomObject]@{ Name=$_.Name; Command=$_.FullName; Enabled=$enabled; Source="StartupFolder" }
        }
    }
    return $entries
}

function Test-StartupApps {
    Add-ReportLine "`r`n--- ПРОВЕРКА АВТОЗАГРУЗКИ ---"
    $all = Get-StartupEntries
    if (-not $all -or $all.Count -eq 0) { Add-ReportLine "Автозагрузка пуста."; return }
    $en = $all | Where-Object { $_.Enabled }
    $dis = $all | Where-Object { -not $_.Enabled }
    Add-ReportLine "Всего: $($all.Count). Включено: $($en.Count). Отключено: $($dis.Count)."
    Add-ReportLine "Включённые:"
    foreach ($e in $en) { Add-ReportLine "  [+] $($e.Name) | $($e.Source)" }
    if ($dis.Count) {
        Add-ReportLine "Отключённые (не грузятся):"
        foreach ($e in $dis) { Add-ReportLine "  [-] $($e.Name) | $($e.Source)" }
    }
    if ($en.Count -gt 10) {
        Add-Problem "Много ВКЛЮЧЁННЫХ элементов автозагрузки ($($en.Count))."
        Add-ManualStep "Ctrl+Shift+Esc → Автозагрузка → отключите ненужные."
    } else { Add-InfoNote "Включённых элементов немного ($($en.Count)) — нормально." }
}

function Test-DiskSpace {
    Add-ReportLine "`r`n--- МЕСТО НА ДИСКЕ ---"
    $d = Get-PSDrive -Name C -ErrorAction SilentlyContinue
    if ($d) {
        $freeGB = [math]::Round($d.Free/1GB,2); $totalGB = [math]::Round(($d.Free+$d.Used)/1GB,2)
        $pct = [math]::Round(($d.Free/($d.Free+$d.Used))*100,1)
        Add-ReportLine "Диск C: свободно $freeGB ГБ из $totalGB ГБ ($pct%)"
        if ($pct -lt 10) { Add-Problem "Мало места на C: ($pct%)."; Add-ManualStep "Параметры → Система → Память → удалите лишнее." }
    }
}

function Repair-Network {
    Add-ReportLine "`r`n--- СБРОС СЕТЕВЫХ НАСТРОЕК ---"
    foreach ($c in @("netsh winsock reset","netsh int ip reset","ipconfig /release","ipconfig /renew","ipconfig /flushdns","ipconfig /registerdns")) {
        try { $o = Invoke-Expression $c 2>&1; Add-ReportLine "Команда: $c"; Add-ReportLine "  $($o -join ' ')" }
        catch { Add-ReportLine "Ошибка $c : $($_.Exception.Message)" }
    }
    Add-Fix "Сброс сетевых настроек выполнен."
    Add-ManualStep "Перезагрузите компьютер после сброса сети."
}

function Invoke-FullScan {
    Add-ReportLine "============================================================"
    Add-ReportLine "ПОЛНОЕ СКАНИРОВАНИЕ: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Add-ReportLine "============================================================"
    $gw = Test-Gateway
    Test-ExternalPing
    Test-DNS
    Test-DHCP
    Test-NetworkAdapter
    Test-WiFiSignal
    Test-SystemServices
    Test-PowerPlan
    Test-StartupApps
    Test-DiskSpace

    if ($Script:ProblemsFound.Count -gt 0) {
        Add-ReportLine "`r`n--- ПРИМЕНЕНИЕ АВТОИСПРАВЛЕНИЙ ---"
        # Сброс сети предлагаем только при реальных сетевых сбоях, а не при 100 Mbps линка
        $netProb = $Script:ProblemsFound | Where-Object { $_ -match "шлюз не отвечает|Внешний интернет недоступен|DNS не разрешает" }
        if ($netProb) {
            Write-Host "`nОбнаружены серьёзные сетевые проблемы. Выполнить сброс сети? (Y/N)" -ForegroundColor Yellow
            if ((Read-Host) -match '^[YyДд]') { Repair-Network }
        }
        if ($Script:ProblemsFound | Where-Object { $_ -match "DNS" }) { Set-RecommendedDNS }
        if ($Script:ProblemsFound | Where-Object { $_ -match "питания" }) {
            try { powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null; Add-Fix "Схема питания: Высокая производительность." } catch {}
        }
    }

    Add-ReportLine "`r`nСКАНИРОВАНИЕ ЗАВЕРШЕНО: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    $reportPath = Save-Report
    if ($reportPath) {
        Write-Host "`nХотите открыть отчёт сейчас? (Y/N)" -ForegroundColor Cyan
        if ((Read-Host) -match '^[YyДд]') { notepad.exe $reportPath }
    }
    Write-Host ""
    Read-Host "Нажмите Enter для возврата в меню"
}

function Invoke-QuickInternetCheck {
    Add-ReportLine "============================================================"
    Add-ReportLine "БЫСТРАЯ ПРОВЕРКА ИНТЕРНЕТА: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Add-ReportLine "============================================================"
    Test-Gateway
    Test-ExternalPing
    Test-DNS
    $reportPath = Save-Report
    if ($reportPath) { Read-Host "Нажмите Enter для возврата в меню" }
}

function Invoke-NetworkReset {
    Show-Header
    Write-Host "ВНИМАНИЕ: Сброс сети может временно прервать подключение." -ForegroundColor Yellow
    Write-Host "После сброса потребуется перезагрузка." -ForegroundColor Yellow
    if ((Read-Host "Продолжить? (Y/N)") -match '^[YyДд]') {
        Add-ReportLine "============================================================"
        Add-ReportLine "РУЧНОЙ СБРОС СЕТИ: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
        Add-ReportLine "============================================================"
        Repair-Network
        Save-Report | Out-Null
        Write-Host "`nСброс выполнен. Перезагрузите ПК." -ForegroundColor Green
    } else { Write-Host "Отменено." -ForegroundColor Gray }
    Read-Host "Нажмите Enter для возврата в меню"
}

function Invoke-SystemOnlyCheck {
    Add-ReportLine "============================================================"
    Add-ReportLine "ПРОВЕРКА СИСТЕМЫ: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    Add-ReportLine "============================================================"
    Test-SystemServices
    Test-PowerPlan
    Test-StartupApps
    Test-DiskSpace
    Save-Report | Out-Null
    Read-Host "Нажмите Enter для возврата в меню"
}

function Show-Credits {
    Show-Header
    Write-Host "  РЕКВИЗИТЫ И КОНТАКТЫ" -ForegroundColor Cyan
    Write-Host "  ============================================================" -ForegroundColor DarkGray
    Write-Host "  Автор: Vladislav Tankushin" -ForegroundColor White
    Write-Host "  Карта: 4279 3806 9634 0092" -ForegroundColor White
    Write-Host "  Email: taurelio@internet.ru" -ForegroundColor White
    Write-Host "  ============================================================" -ForegroundColor DarkGray
    Write-Host "  По доработке скрипта отправьте TXT-отчёт на почту." -ForegroundColor Gray
    Write-Host ""
    Read-Host "Нажмите Enter для возврата в меню"
}

function Open-ReportsFolder {
    $dir = Get-ReportsDirectory
    Start-Process explorer.exe -ArgumentList $dir
    Write-Host "Открыта папка: $dir" -ForegroundColor Green
    Start-Sleep -Seconds 1
}

# ---------- Основной цикл ----------
Request-Admin

while ($true) {
    Show-Menu
    $choice = Read-Host "Выберите пункт"
    switch ($choice) {
        "1" { Invoke-FullScan }
        "2" { Invoke-QuickInternetCheck }
        "3" { Invoke-NetworkReset }
        "4" { Invoke-SystemOnlyCheck }
        "5" { Open-ReportsFolder }
        "6" {
            Add-ReportLine "============================================================"
            Add-ReportLine "РУЧНАЯ УСТАНОВКА DNS: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
            Add-ReportLine "============================================================"
            Set-RecommendedDNS
            Save-Report | Out-Null
            Read-Host "Нажмите Enter для возврата в меню"
        }
        "7" {
            Add-ReportLine "============================================================"
            Add-ReportLine "РУЧНОЕ ВКЛЮЧЕНИЕ DHCP: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
            Add-ReportLine "============================================================"
            Enable-DHCP
            Save-Report | Out-Null
            Read-Host "Нажмите Enter для возврата в меню"
        }
        "8" { Show-Credits }
        "0" { Write-Host "Выход." -ForegroundColor Gray; exit }
        default { Write-Host "Неверный выбор. Введите 0-8." -ForegroundColor Red; Start-Sleep -Seconds 1 }
    }
}