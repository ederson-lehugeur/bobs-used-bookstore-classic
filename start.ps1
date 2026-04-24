# =============================================================================
# Bob's Used Books Classic - Script de inicializacao (Windows PowerShell)
#
# Este script:
#   1. Verifica/instala Docker Desktop
#   2. Sobe todos os containers (banco + aplicacao web)
#   3. Abre o navegador em http://localhost:8080
#
# Uso: clique com botao direito -> "Executar com PowerShell"
#   ou: powershell -ExecutionPolicy Bypass -File start.ps1
# =============================================================================

$ErrorActionPreference = "Stop"

$APP_URL = "http://localhost:8080"
$COMPOSE_FILE = "docker-compose.yml"

function Write-Info  { param($msg) Write-Host "[INFO]  $msg" -ForegroundColor Green }
function Write-Warn  { param($msg) Write-Host "[AVISO] $msg" -ForegroundColor Yellow }
function Write-Err   { param($msg) Write-Host "[ERRO]  $msg" -ForegroundColor Red }

# -------------------------------------------------------------------------
# Verificar se esta rodando como administrador
# -------------------------------------------------------------------------
function Test-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# -------------------------------------------------------------------------
# Instalar Docker Desktop via winget
# -------------------------------------------------------------------------
function Install-DockerDesktop {
    Write-Info "Tentando instalar Docker Desktop..."

    if (Get-Command winget -ErrorAction SilentlyContinue) {
        Write-Info "Instalando via winget..."
        winget install -e --id Docker.DockerDesktop --accept-source-agreements --accept-package-agreements

        Write-Warn ""
        Write-Warn "Docker Desktop foi instalado."
        Write-Warn "IMPORTANTE: Pode ser necessario reiniciar o computador."
        Write-Warn "Apos reiniciar, abra o Docker Desktop e aguarde ele iniciar."
        Write-Warn "Depois, execute este script novamente."
        Write-Warn ""
        Read-Host "Pressione ENTER para sair"
        exit 0
    }
    else {
        Write-Err "winget nao encontrado."
        Write-Err "Instale o Docker Desktop manualmente:"
        Write-Err "https://docs.docker.com/desktop/install/windows-install/"
        Write-Err ""
        Read-Host "Pressione ENTER para sair"
        exit 1
    }
}

# -------------------------------------------------------------------------
# Verificar Docker
# -------------------------------------------------------------------------
function Test-Docker {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Warn "Docker nao encontrado."
        $resposta = Read-Host "Deseja instalar o Docker Desktop automaticamente? (s/n)"
        if ($resposta -match "^[sS]$") {
            Install-DockerDesktop
        }
        else {
            Write-Err "Docker e necessario para rodar o projeto."
            Write-Err "Instale em: https://docs.docker.com/desktop/install/windows-install/"
            Read-Host "Pressione ENTER para sair"
            exit 1
        }
    }

    Write-Info "Docker encontrado: $(docker --version)"

    # Verificar se o daemon esta rodando
    $dockerRunning = $false
    try {
        docker info 2>$null | Out-Null
        $dockerRunning = $true
    }
    catch { }

    if (-not $dockerRunning) {
        Write-Warn "Docker Desktop nao esta rodando. Tentando iniciar..."

        $dockerPath = "C:\Program Files\Docker\Docker\Docker Desktop.exe"
        if (Test-Path $dockerPath) {
            Start-Process $dockerPath
            Write-Info "Aguardando Docker Desktop iniciar (pode levar ate 60 segundos)..."

            $maxWait = 60
            $waited = 0
            while ($waited -lt $maxWait) {
                Start-Sleep -Seconds 3
                $waited += 3
                try {
                    docker info 2>$null | Out-Null
                    $dockerRunning = $true
                    break
                }
                catch { }
                Write-Host "." -NoNewline
            }
            Write-Host ""
        }

        if (-not $dockerRunning) {
            Write-Err "Nao foi possivel iniciar o Docker Desktop."
            Write-Err "Abra o Docker Desktop manualmente e execute este script novamente."
            Read-Host "Pressione ENTER para sair"
            exit 1
        }
    }

    Write-Info "Docker daemon esta rodando."
}

# -------------------------------------------------------------------------
# Verificar Docker Compose
# -------------------------------------------------------------------------
function Test-DockerCompose {
    try {
        $version = docker compose version 2>$null
        Write-Info "Docker Compose encontrado: $version"
    }
    catch {
        Write-Err "Docker Compose nao encontrado."
        Write-Err "Atualize o Docker Desktop para a versao mais recente."
        Read-Host "Pressione ENTER para sair"
        exit 1
    }
}

# -------------------------------------------------------------------------
# Aguardar aplicacao ficar pronta
# -------------------------------------------------------------------------
function Wait-ForApp {
    Write-Info "Aguardando a aplicacao ficar pronta..."
    $maxAttempts = 60
    $attempt = 0

    while ($attempt -lt $maxAttempts) {
        try {
            $response = Invoke-WebRequest -Uri $APP_URL -UseBasicParsing -TimeoutSec 3 -ErrorAction SilentlyContinue
            if ($response.StatusCode -eq 200 -or $response.StatusCode -eq 302) {
                return $true
            }
        }
        catch { }

        $attempt++
        Start-Sleep -Seconds 3
        Write-Host "." -NoNewline
    }

    Write-Host ""
    return $false
}

# =========================================================================
# MAIN
# =========================================================================
function Main {
    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host "  Bob's Used Books Classic - Inicializacao" -ForegroundColor Cyan
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""

    # Verificar se estamos no diretorio correto
    if (-not (Test-Path $COMPOSE_FILE)) {
        Write-Err "Arquivo $COMPOSE_FILE nao encontrado."
        Write-Err "Execute este script na raiz do projeto."
        Read-Host "Pressione ENTER para sair"
        exit 1
    }

    # 1. Verificar Docker e Docker Compose
    Test-Docker
    Test-DockerCompose
    Write-Host ""

    # 2. Subir containers
    Write-Info "Subindo containers (banco de dados + aplicacao web)..."
    Write-Info "Isso pode levar alguns minutos na primeira vez (download de imagens + build)."
    Write-Host ""

    docker compose --profile full up --build -d

    Write-Host ""
    Write-Info "Containers iniciados!"
    Write-Host ""

    # 3. Aguardar e abrir navegador
    $ready = Wait-ForApp

    if ($ready) {
        Write-Host ""
        Write-Info "Aplicacao pronta!"
        Write-Info "Abrindo navegador em $APP_URL ..."
        Start-Process $APP_URL
    }
    else {
        Write-Host ""
        Write-Warn "A aplicacao ainda esta iniciando."
        Write-Warn "Aguarde mais alguns segundos e acesse: $APP_URL"
        Write-Info "Para ver os logs: docker compose logs -f web"
    }

    Write-Host ""
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Info "Para parar:  docker compose down"
    Write-Info "Para logs:   docker compose logs -f"
    Write-Host "==========================================" -ForegroundColor Cyan
    Write-Host ""

    Read-Host "Pressione ENTER para sair"
}

Main
