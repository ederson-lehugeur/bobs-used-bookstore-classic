# Build e Execucao - Bob's Used Books Classic

## Pre-requisitos

- [.NET 10 SDK](https://dotnet.microsoft.com/en-us/download/dotnet/10.0)
- [Docker](https://docs.docker.com/get-docker/) (para banco de dados ou stack completo)

Funciona em Windows, Linux e macOS.

## Build

```bash
dotnet restore
dotnet build
```

## Execucao Local (dotnet run + Docker para o banco)

### 1. Subir o banco de dados

```bash
docker compose up db db-init -d
```

Aguarde o container `bookstore-db` ficar healthy e o `bookstore-db-init` encerrar (executa o seed e sai).

### 2. Executar a aplicacao

```bash
# Definir connection string para o SQL Server do Docker
export ConnectionStrings__BookstoreDatabaseConnection="Server=localhost,1433;Database=BookStoreClassic;User Id=sa;Password=Bookstore@2024!;TrustServerCertificate=True;"

dotnet run --project app/Bookstore.Web
```

Acesse em `http://localhost:5000` (a porta exata sera exibida no terminal).

### 3. Parar o banco

```bash
docker compose down       # mantem dados
docker compose down -v    # remove dados (limpa o banco)
```

## Execucao Local com LocalDB (somente Windows)

Nao precisa de Docker. A connection string padrao em `appsettings.json` ja aponta para LocalDB:

```bash
dotnet run --project app/Bookstore.Web
```

O banco `BookStoreClassic` sera criado e populado automaticamente na primeira execucao.

## Execucao com Docker (stack completo)

Sobe SQL Server + aplicacao web em containers Linux:

```bash
docker compose --profile full up --build -d
```

Acesse em `http://localhost:8080`.

Para parar:

```bash
docker compose --profile full down
```

## Docker Build (somente imagem)

```bash
docker build -t bookstore-web .
```

## Credenciais do banco (Docker)

| Campo | Valor |
|---|---|
| Host | `localhost` (fora do container) / `db` (entre containers) |
| Porta | `1433` |
| Usuario | `sa` |
| Senha | `Bookstore@2024!` |
| Database | `BookStoreClassic` |

## Configuracao

Todos os servicos estao configurados como `local` por padrao em `app/Bookstore.Web/appsettings.json`. Nenhuma configuracao adicional e necessaria para rodar localmente.

Override via variaveis de ambiente:

```bash
export "Services/Authentication"=aws    # Cognito
export "Services/Database"=aws          # RDS
export "Services/FileService"=aws       # S3
export "Services/LoggingService"=aws    # CloudWatch
```

Para mais detalhes sobre a arquitetura, riscos da migracao e testes manuais recomendados, consulte o [LOCAL_EXECUTION_GUIDE.md](LOCAL_EXECUTION_GUIDE.md).
