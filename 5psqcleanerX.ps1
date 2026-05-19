function Show-Banner {
    $banner = @"

  ███████╗██████╗ ███████╗ ██████╗ 
  ██╔════╝██╔══██╗██╔════╝██╔═══██╗
  ███████╗██████╔╝███████╗██║   ██║
  ╚════██║██╔═══╝ ╚════██║██║▄▄ ██║
  ███████║██║     ███████║╚██████╔╝
  ╚══════╝╚═╝     ╚══════╝ ╚══▀▀═╝ 
"@
    Write-Host $banner -ForegroundColor Cyan
    Write-Host "  ========================================" -ForegroundColor DarkCyan
    Write-Host "   File & Log Cleaner  |  by 5psq        " -ForegroundColor White
    Write-Host "  ========================================`n" -ForegroundColor DarkCyan
}

function Show-Progress {
    param(
        [int]$etapa,
        [int]$total,
        [string]$label
    )
    $percent = [math]::Round(($etapa / $total) * 100)
    $filled = [math]::Round(($etapa / $total) * 40)
    $empty = 40 - $filled
    $bar = "█" * $filled + "░" * $empty
    Write-Host "`n  [$bar] $percent% - $label" -ForegroundColor Cyan
    Write-Host "  ----------------------------------------`n" -ForegroundColor DarkCyan
}

function 5psq {
    param(
        [string]$caminho = "C:\"
    )

    Clear-Host
    Show-Banner

    Write-Host "  Enter the name/term to search for (e.g., powershell): " -NoNewline -ForegroundColor White
    $termo = Read-Host

    if ([string]::IsNullOrWhiteSpace($termo)) {
        Write-Host "  [!] Nenhum termo digitado." -ForegroundColor Yellow
        return
    }

    $deletados = 0
    $erros = 0
    $totalEtapas = 8
    $etapaAtual = 0

    # ── Arquivos e pastas ──────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Procurando arquivos em $caminho..."
    $itens = Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -like "*$termo*" }

    foreach ($item in $itens) {
        try {
            Remove-Item -Path $item.FullName -Recurse -Force -ErrorAction Stop
            Write-Host "    [OK] $($item.FullName)" -ForegroundColor Green
            $deletados++
        } catch {
            Write-Host "    [ERRO] $($item.FullName)" -ForegroundColor Red
            $erros++
        }
    }

    # ── Prefetch ───────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Prefetch..."
    Get-ChildItem "C:\Windows\Prefetch" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [OK] $($_.FullName)" -ForegroundColor Green
                $deletados++
            } catch {
                Write-Host "    [ERRO] $($_.FullName)" -ForegroundColor Red
                $erros++
            }
        }

    # ── Temp ───────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Temp..."
    @("$env:TEMP", "$env:SystemRoot\Temp") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try {
                    Remove-Item $_.FullName -Recurse -Force
                    Write-Host "    [OK] $($_.FullName)" -ForegroundColor Green
                    $deletados++
                } catch {
                    Write-Host "    [ERRO] $($_.FullName)" -ForegroundColor Red
                    $erros++
                }
            }
    }

    # ── AppData ────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando AppData..."
    @("$env:APPDATA", "$env:LOCALAPPDATA", "$env:LOCALAPPDATA\..\LocalLow") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try {
                    Remove-Item $_.FullName -Recurse -Force
                    Write-Host "    [OK] $($_.FullName)" -ForegroundColor Green
                    $deletados++
                } catch {
                    Write-Host "    [ERRO] $($_.FullName)" -ForegroundColor Red
                    $erros++
                }
            }
    }

    # ── Recent ─────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Recent..."
    Get-ChildItem "$env:APPDATA\Microsoft\Windows\Recent" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [OK] $($_.FullName)" -ForegroundColor Green
                $deletados++
            } catch {
                Write-Host "    [ERRO] $($_.FullName)" -ForegroundColor Red
                $erros++
            }
        }

    # ── Windows Logs ───────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Windows Logs..."
    Get-ChildItem "C:\Windows\Logs" -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try {
                Remove-Item $_.FullName -Force
                Write-Host "    [OK] $($_.FullName)" -ForegroundColor Green
                $deletados++
            } catch {
                Write-Host "    [ERRO] $($_.FullName)" -ForegroundColor Red
                $erros++
            }
        }

    # ── Event Viewer ───────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Event Viewer (pode demorar)..."
    $logs = Get-WinEvent -ListLog * -ErrorAction SilentlyContinue
    foreach ($log in $logs) {
        try {
            $eventos = Get-WinEvent -LogName $log.LogName -ErrorAction SilentlyContinue |
                       Where-Object { $_.Message -like "*$termo*" -or $_.ProviderName -like "*$termo*" }
            if ($eventos) {
                [System.Diagnostics.Eventing.Reader.EventLogSession]::GlobalSession.ClearLog($log.LogName)
                Write-Host "    [LOG OK] $($log.LogName)" -ForegroundColor Green
                $deletados++
            }
        } catch {
            $erros++
        }
    }

    # ── PowerShell History + Regedit ───────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando PowerShell History e Regedit..."

    $psHistory = "$env:APPDATA\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt"
    if (Test-Path $psHistory) {
        $linhas = Get-Content $psHistory | Where-Object { $_ -notlike "*$termo*" }
        $linhas | Set-Content $psHistory
        Write-Host "    [OK] PowerShell History limpo." -ForegroundColor Green
        $deletados++
    }

    $hives = @(
        "HKCU:\Software",
        "HKLM:\Software",
        "HKCU:\System",
        "HKLM:\System",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    )

    foreach ($hive in $hives) {
        try {
            Get-ChildItem -Path $hive -Recurse -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -like "*$termo*" -or $_.PSChildName -like "*$termo*" } |
                ForEach-Object {
                    try {
                        Remove-Item -Path $_.PSPath -Recurse -Force
                        Write-Host "    [REG OK] $($_.Name)" -ForegroundColor Green
                        $deletados++
                    } catch {
                        Write-Host "    [REG ERRO] $($_.Name)" -ForegroundColor Red
                        $erros++
                    }
                }
        } catch {}
    }

    # ── Relatório final ───────────────────────────────────────────
    Write-Host "`n  ========================================" -ForegroundColor DarkCyan
    Write-Host "   [5psq] Concluido!" -ForegroundColor Cyan
    Write-Host "   Deletados : $deletados" -ForegroundColor Green
    Write-Host "   Erros     : $erros" -ForegroundColor Red
    Write-Host "  ========================================`n" -ForegroundColor DarkCyan
}

5psq
