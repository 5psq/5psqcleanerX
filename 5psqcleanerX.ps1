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
    Write-Host "`r  [$bar] $percent% - $label" -NoNewline -ForegroundColor Cyan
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

    Write-Host ""

    # ── Arquivos e pastas ──────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Procurando arquivos..."
    $itens = Get-ChildItem -Path $caminho -Recurse -Force -ErrorAction SilentlyContinue |
             Where-Object { $_.Name -like "*$termo*" }

    foreach ($item in $itens) {
        try {
            Remove-Item -Path $item.FullName -Recurse -Force -ErrorAction Stop
            $deletados++
        } catch {
            $erros++
        }
    }

    # ── Prefetch ───────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Prefetch..."
    Get-ChildItem "C:\Windows\Prefetch" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try { Remove-Item $_.FullName -Force; $deletados++ } catch { $erros++ }
        }

    # ── Temp ───────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Temp..."
    @("$env:TEMP", "$env:SystemRoot\Temp") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try { Remove-Item $_.FullName -Recurse -Force; $deletados++ } catch { $erros++ }
            }
    }

    # ── AppData ────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando AppData..."
    @("$env:APPDATA", "$env:LOCALAPPDATA", "$env:LOCALAPPDATA\..\LocalLow") | ForEach-Object {
        Get-ChildItem $_ -Recurse -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
                try { Remove-Item $_.FullName -Recurse -Force; $deletados++ } catch { $erros++ }
            }
    }

    # ── Recent ─────────────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Recent..."
    Get-ChildItem "$env:APPDATA\Microsoft\Windows\Recent" -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try { Remove-Item $_.FullName -Force; $deletados++ } catch { $erros++ }
        }

    # ── Windows Logs ───────────────────────────────────────────────
    $etapaAtual++
    Show-Progress $etapaAtual $totalEtapas "Limpando Windows Logs..."
    Get-ChildItem "C:\Windows\Logs" -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -like "*$termo*" } | ForEach-Object {
            try { Remove-Item $_.FullName -Force; $deletados++ } catch { $erros++ }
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
                    try { Remove-Item -Path $_.PSPath -Recurse -Force; $deletados++ } catch { $erros++ }
                }
        } catch {}
    }

    # ── Relatório final ───────────────────────────────────────────
    Write-Host "`n`n  ========================================" -ForegroundColor DarkCyan
    Write-Host "   [5psq] Concluido!" -ForegroundColor Cyan
    Write-Host "   Deletados : $deletados" -ForegroundColor Green
    Write-Host "   Erros     : $erros" -ForegroundColor Red
    Write-Host "  ========================================`n" -ForegroundColor DarkCyan
}

5psq

