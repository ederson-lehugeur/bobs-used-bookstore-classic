# Guia Completo de Execucao Local - Bob's Used Books Classic

## Analise do Projeto

### Linguagem e Framework
- C# com .NET 10 LTS (migrado de .NET Framework 4.8)
- ASP.NET Core MVC (Microsoft.AspNetCore.Mvc)
- Kestrel como servidor web (substitui IIS Express)
- Entity Framework 6.5.1 (mantido, compativel com .NET 10 via target net6.0+)

### Finalidade
Bob's Used Books Classic - uma livraria online de livros usados. Permite busca, carrinho de compras, checkout, ofertas de revenda, e painel administrativo. E um backport do [Bob's Used Bookstore Sample](https://github.com/aws-samples/bobs-used-bookstore-sample) migrado para .NET 10.

### Arquitetura (4 camadas)
- `Bookstore.Domain` (net10.0) - Entidades, interfaces de repositorio, servicos de dominio
- `Bookstore.Data` (net10.0) - Implementacoes de repositorio, DbContext (EF6), servicos de arquivo/imagem
- `Bookstore.Web` (net10.0) - Controllers MVC, Views Razor, ViewModels, Program.cs
- `Bookstore.Common` (netstandard2.0) - Constantes compartilhadas
- `Bookstore.Cdk` (net10.0) - Infraestrutura AWS CDK

### Dependencias Principais
- Autofac 8.2.1 + Autofac.Extensions.DependencyInjection 10.0.0 (DI container)
- Entity Framework 6.5.1 (ORM)
- NLog 5.4.0 + NLog.Web.AspNetCore 5.3.15 (logging)
- AWS SDK (S3, Rekognition, SSM, CloudWatch) - opcional, modo local disponivel
- Magick.NET (redimensionamento de imagens)
- jQuery 3.7.1 + jQuery Validation

---

## Pre-requisitos

### Obrigatorio
- **.NET 10 SDK** - [download](https://dotnet.microsoft.com/en-us/download/dotnet/10.0)
- **SQL Server LocalDB** (Windows) ou **SQL Server** via Docker (qualquer SO)

A aplicacao roda em **Windows, Linux e macOS**. Nao ha dependencia de Visual Studio, IIS Express ou Windows.

### Ferramentas de desenvolvimento (opcional)
- Visual Studio 2022+, JetBrains Rider, ou VS Code com extensao C# Dev Kit
- Docker (para subir SQL Server em Linux/macOS)
- AWS CLI (para deploy AWS)
- AWS CDK CLI (`npm install -g aws-cdk`)

---

## Passo a Passo de Execucao

### 1. Clone do repositorio
```bash
git clone <url-do-repositorio>
cd BobsBookstoreClassic
```

### 2. Restaurar pacotes e compilar
```bash
dotnet restore
dotnet build
```

### 3. Configurar banco de dados

**Opcao A - LocalDB (Windows):**

Nenhuma configuracao necessaria. A connection string padrao em `appsettings.json` ja aponta para LocalDB:
```
Server=(localdb)\MSSQLLocalDB;Initial Catalog=BookStoreClassic;MultipleActiveResultSets=true;Integrated Security=SSPI;
```

**Opcao B - SQL Server via Docker (Windows, Linux, macOS):**
```bash
docker compose up db db-init
```

Apos o banco subir, defina a connection string via variavel de ambiente:
```bash
export BookstoreDatabaseConnection="Server=localhost,1433;Database=BookStoreClassic;User Id=sa;Password=Bookstore@2024!;"
```

### 4. Executar a aplicacao
```bash
dotnet run --project app/Bookstore.Web
```

O Kestrel sera iniciado e a URL sera exibida no terminal (tipicamente `http://localhost:5000` ou `https://localhost:5001`).

O banco de dados sera criado e populado com dados seed automaticamente a cada startup (via `BookstoreDbInitializer`).

Nenhuma configuracao adicional e necessaria para o modo local. Todos os servicos estao configurados como `"local"` no `appsettings.json`.

---

## Execucao com Docker Compose

### Modo 1 - Somente banco de dados (Windows, Linux, macOS)
Sobe apenas o SQL Server com dados iniciais. Rode a aplicacao via `dotnet run`.

```bash
docker compose up db db-init
```

### Modo 2 - Stack completo (Windows, Linux, macOS)
Sobe SQL Server + aplicacao web em containers Linux.

```bash
docker compose --profile full up --build
```

Acesse em: `http://localhost:8080`

### Credenciais do banco
- Host: `localhost` (fora do container) ou `db` (entre containers)
- Porta: `1433`
- Usuario: `sa`
- Senha: `Bookstore@2024!`
- Database: `BookStoreClassic`

### Comandos uteis
```bash
# Subir somente o banco
docker compose up db db-init

# Subir tudo
docker compose --profile full up --build

# Parar tudo
docker compose down

# Parar e remover volumes (limpa dados do banco)
docker compose down -v

# Ver logs do banco
docker compose logs db
```

### Variaveis de ambiente
O `BookstoreConfiguration` suporta override de qualquer setting via variavel de ambiente. Para usar servicos AWS no container, altere os valores no `docker-compose.yml` ou passe via linha de comando.

### Dockerfile (Linux)
O `Dockerfile` na raiz usa containers Linux com .NET 10:
```dockerfile
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
ENTRYPOINT ["dotnet", "Bookstore.Web.dll"]
```

---

## Configuracoes Necessarias

### Variaveis de ambiente / AppSettings (appsettings.json)

| Chave | Valor Padrao | Descricao |
|---|---|---|
| `Services/Authentication` | `local` | `local` ou `aws` (Cognito) |
| `Services/Database` | `local` | `local` (LocalDB) ou `aws` (RDS SQL Server) |
| `Services/FileService` | `local` | `local` (filesystem) ou `aws` (S3) |
| `Services/ImageValidationService` | `local` | `local` (aceita tudo) ou `aws` (Rekognition) |
| `Services/LoggingService` | `local` | `local` (debugger) ou `aws` (CloudWatch) |

No modo `local`, nenhuma configuracao adicional e necessaria. Tudo e controlado pelo `appsettings.json` ou variaveis de ambiente.

### Integracoes externas (somente modo AWS)
- Amazon Cognito (autenticacao)
- Amazon S3 + CloudFront (armazenamento de imagens)
- Amazon Rekognition (validacao de imagens)
- Amazon RDS SQL Server (banco de dados)
- AWS Systems Manager Parameter Store (configuracao)
- Amazon CloudWatch Logs (logging)

---

## Banco de Dados

### Engine
SQL Server - LocalDB no modo local, RDS SQL Server Express no modo AWS.

### Connection string (modo local - LocalDB)
```
Server=(localdb)\MSSQLLocalDB;Initial Catalog=BookStoreClassic;MultipleActiveResultSets=true;Integrated Security=SSPI;
```

### Connection string (modo local - Docker)
```
Server=localhost,1433;Database=BookStoreClassic;User Id=sa;Password=Bookstore@2024!;
```

### Inicializacao automatica
O `BookstoreDbInitializer` herda de `DropCreateDatabaseAlways<ApplicationDbContext>`:
- A cada startup, recria o banco `BookStoreClassic` e popula com dados seed
- Popula com dados seed: 24 itens de dados de referencia (tipos de livro, condicoes, generos, editoras) e 8 livros
- Se o modelo mudar, o banco e recriado automaticamente
- Ideal para desenvolvimento - dados sao resetados a cada restart

Nao ha migrations manuais - o EF6 Code First gerencia o schema.

### Subir LocalDB manualmente (Windows)
```powershell
# Verificar se LocalDB esta instalado
sqllocaldb info

# Criar instancia (se necessario)
sqllocaldb create MSSQLLocalDB

# Iniciar
sqllocaldb start MSSQLLocalDB
```

---

## Acesso a Aplicacao

### URLs locais
- Homepage: `http://localhost:5000/` (porta padrao do Kestrel, pode variar)
- Admin: `http://localhost:5000/Admin/Dashboard`

### Endpoints importantes
- `/` - Pagina inicial com listagem de livros
- `/Search` - Busca de livros
- `/ShoppingCart` - Carrinho de compras
- `/Checkout` - Finalizar compra
- `/Resale` - Ofertas de revenda
- `/Orders` - Historico de pedidos
- `/Address` - Gerenciamento de enderecos
- `/Admin/Dashboard` - Painel administrativo
- `/Admin/Inventory` - Gerenciamento de inventario
- `/Admin/Orders` - Gerenciamento de pedidos
- `/Admin/Offers` - Gerenciamento de ofertas

### Autenticacao
- Modo local: middleware `LocalAuthenticationMiddleware` cria um usuario automaticamente (sem login necessario)
- Modo AWS (Cognito): usuario `Admin` / senha `P@ssword1` no primeiro acesso

---

## Testes

O projeto **nao possui projetos de teste** na solution. Nao ha frameworks de teste configurados nem testes unitarios/integracao incluidos.

---

## Problemas Comuns

| Problema | Solucao |
|---|---|
| "Could not load file or assembly" | Execute `dotnet restore` na raiz da solution |
| Banco nao criado (LocalDB) | Verifique se LocalDB esta instalado: `sqllocaldb info` |
| Erro de permissao no LocalDB | Execute `sqllocaldb delete MSSQLLocalDB` e `sqllocaldb create MSSQLLocalDB` |
| Porta em uso | Use `dotnet run --project app/Bookstore.Web --urls http://localhost:5050` para alterar a porta |
| Imagens nao aparecem | O diretorio `wwwroot/Content/Images/coverimages/` precisa existir e ter as imagens seed |
| Erro ao usar servicos AWS | Verifique se as credenciais AWS estao configuradas (`aws configure`) e se o stack CDK Core foi deployado |
| Docker build falha | Certifique-se de que o Docker esta usando Linux Containers |
| EF6 provider error | Verifique que `BookstoreDbConfiguration` esta configurada e o atributo `[DbConfigurationType]` esta no `ApplicationDbContext` |

---

## Riscos e Quebras de Comportamento Conhecidas

Esta secao documenta diferencas de comportamento entre ASP.NET MVC 5 (.NET Framework 4.8) e ASP.NET Core MVC (.NET 10) que podem afetar a aplicacao apos a migracao.

### Risco 1 - Model Binding (DateTime/decimal)

O ASP.NET Core MVC tem diferencas sutis no model binding comparado ao MVC 5:
- `DateTime` binding pode diferir dependendo da cultura configurada no servidor
- `decimal` binding com virgula vs ponto pode se comportar diferente dependendo do locale

**Mitigacao:** Testar formularios de criacao/edicao de livros e ofertas. Verificar que valores decimais (precos) e datas sao persistidos corretamente.

### Risco 2 - Routing

- O ASP.NET Core usa case-insensitive routing por padrao, igual ao MVC 5
- Areas: o atributo `[Area("Admin")]` substitui `[RouteArea("Admin")]` sem mudanca funcional
- A ordem de registro de rotas no `Program.cs` pode afetar a resolucao de rotas ambiguas

**Mitigacao:** Verificar todas as rotas admin e publicas. Testar navegacao completa pelo site.

### Risco 3 - Cookies

- `HttpCookie` do `System.Web` nao existe no ASP.NET Core
- `context.Response.Cookies.Append()` tem API diferente de `Cookies.Add(new HttpCookie(...))`
- A politica `SameSite` e mais restritiva por padrao no ASP.NET Core (padrao `Lax` em vez de `None`)
- Isso pode afetar cookies de autenticacao e do carrinho de compras em cenarios cross-origin

**Mitigacao:** Testar fluxo de login local, login Cognito e carrinho de compras. Verificar que o cookie `ShoppingCartId` e criado e persistido corretamente.

### Risco 4 - HttpContext.Current

- `HttpContext.Current` nao existe no ASP.NET Core
- Era usado em `LocalAuthenticationMiddleware.SaveCustomerDetailsAsync()` e `HttpContextExtensions`
- Na migracao, foi substituido por `HttpContext` injetado via middleware/controller

**Mitigacao:** Verificar que o middleware de autenticacao local funciona corretamente e que o `ShoppingCartId` e resolvido via `HttpContext` do request.

### Risco 5 - EF6 Provider Registration

- No .NET Framework, o provider SQL Server do EF6 era registrado via secao `<entityFramework>` do `Web.config`
- No .NET 10, o provider precisa ser registrado via classe `BookstoreDbConfiguration : DbConfiguration`
- O atributo `[DbConfigurationType(typeof(BookstoreDbConfiguration))]` deve estar presente no `ApplicationDbContext`

**Mitigacao:** Verificar que a aplicacao conecta ao banco e executa queries corretamente na primeira execucao.

### Risco 6 - Static Files Path

- `LocalFileService` usava `HttpRuntime.AppDomainAppPath` + `"Content"` para salvar imagens
- No ASP.NET Core, o path foi alterado para `IWebHostEnvironment.WebRootPath` (pasta `wwwroot/`)
- As URLs de imagens no seed data (`/Content/Images/coverimages/...`) foram mantidas, pois os assets foram movidos para `wwwroot/Content/`

**Mitigacao:** Testar upload de imagem local. Verificar que imagens existentes sao exibidas corretamente.

### Risco 7 - OpenID Connect Flow

- O middleware OIDC do ASP.NET Core tem fluxo ligeiramente diferente do OWIN/Katana
- `RedeemCode = true` no OWIN nao tem equivalente direto - o ASP.NET Core gerencia o code exchange automaticamente
- O evento `SecurityTokenValidated` foi mapeado para `OnTokenValidated` com contexto diferente
- `x.OwinContext.GetAutofacLifetimeScope()` foi substituido por `ctx.HttpContext.RequestServices.GetRequiredService<T>()`

**Mitigacao:** Testar fluxo completo de login Cognito (modo `Services/Authentication=aws`). Verificar que claims, roles e redirect funcionam corretamente.

---

## Testes Manuais Recomendados

Apos a migracao, os seguintes testes manuais sao recomendados para validar cada area funcional:

| Area | Teste |
|---|---|
| Navegacao | Acessar Home, Privacy, Search sem login |
| Login Local | Clicar em Login, verificar cookie, acessar area admin |
| Busca | Buscar livros por nome, genero, ordenar por preco |
| Carrinho | Adicionar item, verificar cookie ShoppingCartId, remover item |
| Checkout | Completar compra com endereco |
| Ofertas | Criar oferta de revenda como usuario logado |
| Admin - Dashboard | Acessar /Admin/Dashboard como Administrators |
| Admin - Inventario | Criar livro com upload de imagem |
| Admin - Pedidos | Listar e visualizar detalhes de pedidos |
| Admin - Dados Ref. | Criar/editar dados de referencia |
| Paginacao | Navegar entre paginas em listagens |
| Imagens | Upload de imagem local e via S3 |

---

## Observacoes Tecnicas

### Decisoes arquiteturais
- A arquitetura de 4 camadas foi mantida integralmente na migracao
- Entity Framework 6.5.1 foi mantido (suporta net6.0+), sem migracao para EF Core
- Autofac core foi mantido, apenas pacotes de integracao mudaram (Mvc5/Owin -> Extensions.DependencyInjection)
- Nenhuma logica de negocio foi alterada - apenas infraestrutura e wiring
- O `BookstoreConfiguration` agora recebe `IConfiguration` via construtor em vez de ler `ConfigurationManager`
- O `BookstoreDbInitializer` (`DropCreateDatabaseAlways`) recria o banco a cada startup - ideal para desenvolvimento, nao usar em producao

### Compatibilidade cross-platform
- A aplicacao roda em Windows, Linux e macOS via .NET 10
- O Dockerfile usa imagens Linux (`mcr.microsoft.com/dotnet/aspnet:10.0`)
- LocalDB so esta disponivel em Windows - em Linux/macOS, use SQL Server via Docker
- O deploy via CDK usa containers Linux no ECS/Fargate
