#!/usr/bin/env bash
# =============================================================================
# Bob's Used Books Classic - Script de inicializacao (Linux/macOS)
#
# Este script:
#   1. Verifica/instala Docker e Docker Compose
#   2. Sobe todos os containers (banco + aplicacao web)
#   3. Abre o navegador em http://localhost:8080
#
# Uso: chmod +x start.sh && ./start.sh
# =============================================================================

set -e

APP_URL="http://localhost:8080"
COMPOSE_FILE="docker-compose.yml"

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

info()  { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()  { echo -e "${YELLOW}[AVISO]${NC} $1"; }
error() { echo -e "${RED}[ERRO]${NC} $1"; }

# -------------------------------------------------------------------------
# Detectar gerenciador de pacotes
# -------------------------------------------------------------------------
detect_package_manager() {
    if command -v apt-get &>/dev/null; then
        echo "apt"
    elif command -v dnf &>/dev/null; then
        echo "dnf"
    elif command -v yum &>/dev/null; then
        echo "yum"
    elif command -v pacman &>/dev/null; then
        echo "pacman"
    elif command -v brew &>/dev/null; then
        echo "brew"
    else
        echo "unknown"
    fi
}

# -------------------------------------------------------------------------
# Instalar Docker
# -------------------------------------------------------------------------
install_docker() {
    local pkg_manager
    pkg_manager=$(detect_package_manager)

    info "Instalando Docker..."

    case "$pkg_manager" in
        apt)
            sudo apt-get update
            sudo apt-get install -y ca-certificates curl gnupg
            sudo install -m 0755 -d /etc/apt/keyrings
            curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg 2>/dev/null || true
            sudo chmod a+r /etc/apt/keyrings/docker.gpg
            echo \
              "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
              $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
              sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
            sudo apt-get update
            sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        dnf)
            sudo dnf -y install dnf-plugins-core
            sudo dnf config-manager --add-repo https://download.docker.com/linux/fedora/docker-ce.repo
            sudo dnf install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        yum)
            sudo yum install -y yum-utils
            sudo yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
            sudo yum install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
            ;;
        pacman)
            sudo pacman -Sy --noconfirm docker docker-compose docker-buildx
            ;;
        brew)
            brew install --cask docker
            info "Docker Desktop instalado. Abra o Docker Desktop antes de continuar."
            info "Pressione ENTER quando o Docker Desktop estiver rodando..."
            read -r
            ;;
        *)
            error "Gerenciador de pacotes nao detectado."
            error "Instale o Docker manualmente: https://docs.docker.com/engine/install/"
            exit 1
            ;;
    esac

    # Iniciar e habilitar o servico Docker (Linux)
    if [[ "$pkg_manager" != "brew" ]]; then
        sudo systemctl start docker 2>/dev/null || true
        sudo systemctl enable docker 2>/dev/null || true

        # Adicionar usuario ao grupo docker para nao precisar de sudo
        if ! groups "$USER" | grep -q docker; then
            sudo usermod -aG docker "$USER"
            warn "Voce foi adicionado ao grupo 'docker'."
            warn "Pode ser necessario fazer logout/login para que funcione sem sudo."
        fi
    fi

    info "Docker instalado com sucesso!"
}

# -------------------------------------------------------------------------
# Verificar Docker
# -------------------------------------------------------------------------
check_docker() {
    if ! command -v docker &>/dev/null; then
        warn "Docker nao encontrado."
        read -rp "Deseja instalar o Docker automaticamente? (s/n): " resposta
        if [[ "$resposta" =~ ^[sS]$ ]]; then
            install_docker
        else
            error "Docker e necessario para rodar o projeto."
            error "Instale manualmente: https://docs.docker.com/engine/install/"
            exit 1
        fi
    else
        info "Docker encontrado: $(docker --version)"
    fi

    # Verificar se o daemon esta rodando
    if ! docker info &>/dev/null; then
        warn "O Docker daemon nao esta rodando. Tentando iniciar..."
        sudo systemctl start docker 2>/dev/null || true
        sleep 3
        if ! docker info &>/dev/null; then
            error "Nao foi possivel iniciar o Docker daemon."
            error "Tente: sudo systemctl start docker"
            exit 1
        fi
    fi
    info "Docker daemon esta rodando."
}

# -------------------------------------------------------------------------
# Verificar Docker Compose
# -------------------------------------------------------------------------
check_docker_compose() {
    if docker compose version &>/dev/null; then
        info "Docker Compose (plugin) encontrado: $(docker compose version --short)"
    elif command -v docker-compose &>/dev/null; then
        info "Docker Compose (standalone) encontrado: $(docker-compose --version)"
        warn "Recomendado atualizar para o plugin: docker compose"
    else
        error "Docker Compose nao encontrado."
        error "Instale via: https://docs.docker.com/compose/install/"
        exit 1
    fi
}

# -------------------------------------------------------------------------
# Abrir navegador
# -------------------------------------------------------------------------
open_browser() {
    local url="$1"
    if command -v xdg-open &>/dev/null; then
        xdg-open "$url" &>/dev/null &
    elif command -v open &>/dev/null; then
        open "$url"
    elif command -v wslview &>/dev/null; then
        wslview "$url"
    else
        warn "Nao foi possivel abrir o navegador automaticamente."
        info "Acesse manualmente: $url"
    fi
}

# -------------------------------------------------------------------------
# Aguardar aplicacao ficar pronta
# -------------------------------------------------------------------------
wait_for_app() {
    info "Aguardando a aplicacao ficar pronta..."
    local max_attempts=60
    local attempt=0

    while [ $attempt -lt $max_attempts ]; do
        if curl -s -o /dev/null -w "%{http_code}" "$APP_URL" 2>/dev/null | grep -q "200\|302"; then
            return 0
        fi
        attempt=$((attempt + 1))
        sleep 3
        printf "."
    done
    echo ""
    return 1
}

# =========================================================================
# MAIN
# =========================================================================
main() {
    echo ""
    echo "=========================================="
    echo "  Bob's Used Books Classic - Inicializacao"
    echo "=========================================="
    echo ""

    # Verificar se estamos no diretorio correto
    if [ ! -f "$COMPOSE_FILE" ]; then
        error "Arquivo $COMPOSE_FILE nao encontrado."
        error "Execute este script na raiz do projeto."
        exit 1
    fi

    # 1. Verificar Docker e Docker Compose
    check_docker
    check_docker_compose
    echo ""

    # 2. Subir containers
    info "Subindo containers (banco de dados + aplicacao web)..."
    info "Isso pode levar alguns minutos na primeira vez (download de imagens + build)."
    echo ""

    docker compose --profile full up --build -d

    echo ""
    info "Containers iniciados!"
    echo ""

    # 3. Aguardar e abrir navegador
    if wait_for_app; then
        echo ""
        info "Aplicacao pronta!"
        info "Abrindo navegador em $APP_URL ..."
        open_browser "$APP_URL"
    else
        echo ""
        warn "A aplicacao ainda esta iniciando."
        warn "Aguarde mais alguns segundos e acesse: $APP_URL"
        info "Para ver os logs: docker compose logs -f web"
    fi

    echo ""
    echo "=========================================="
    info "Para parar:  docker compose down"
    info "Para logs:   docker compose logs -f"
    echo "=========================================="
    echo ""
}

main
