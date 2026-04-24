# Comparativo da Migracao - Antes vs Depois

## Linguagem e Framework

| Aspecto | Antes | Depois |
|---|---|---|
| Runtime | .NET Framework 4.8 | .NET 10 LTS |
| Framework Web | ASP.NET MVC 5 (System.Web.Mvc) | ASP.NET Core MVC (Microsoft.AspNetCore.Mvc) |
| Servidor Web | IIS / IIS Express | Kestrel |
| Pipeline de Middleware | OWIN/Katana (IAppBuilder) | ASP.NET Core (WebApplicationBuilder) |
| Entry Point | Global.asax + Startup.cs | Program.cs (top-level statements) |
| Formato de Projeto | .csproj legado (ToolsVersion="15.0") | SDK-style (`<Project Sdk="Microsoft.NET.Sdk">`) |
| Configuracao | Web.config / ConfigurationManager | appsettings.json / IConfiguration |
| Plataforma | Somente Windows | Cross-platform (Windows, Linux, macOS) |
| Container | Windows Server Core + IIS | Linux + Kestrel |

## Arquitetura

A arquitetura de 4 camadas foi mantida integralmente. Nenhuma mudanca estrutural.

```
Bookstore.Web -> Bookstore.Data -> Bookstore.Domain
                                   Bookstore.Common
Bookstore.Cdk -> Bookstore.Common
```

| Projeto | Antes | Depois | Alteracao |
|---|---|---|---|
| Bookstore.Common | netstandard2.0 | netstandard2.0 | Nenhuma |
| Bookstore.Domain | net4.8, csproj legado | net10.0, SDK-style | Apenas csproj |
| Bookstore.Data | net4.8, csproj legado, ConfigurationManager | net10.0, SDK-style, IConfiguration | csproj + BookstoreConfiguration + DbConfiguration |
| Bookstore.Web | net4.8, csproj legado, System.Web.Mvc, OWIN | net10.0, SDK-style, ASP.NET Core MVC, Kestrel | Substituicao completa da infraestrutura web |
| Bookstore.Cdk | net6.0, Windows Containers | net10.0, Linux Containers | TFM + RuntimePlatform |

### Pipeline de Inicializacao

Antes (OWIN + Global.asax):
```
IIS -> Global.asax.Application_Start() -> Areas, Filters, Routes, Bundles
    -> OWIN Startup.Configuration(IAppBuilder) -> Logging, Config, DI, Auth
```

Depois (ASP.NET Core Program.cs):
```
Kestrel -> Program.cs -> WebApplicationBuilder
    -> Logging (NLog.Web.AspNetCore)
    -> Configuration (appsettings.json + env vars + SSM)
    -> DI (Autofac via UseServiceProviderFactory)
    -> Authentication (Cookie + OpenIdConnect ou Local middleware)
    -> MVC (AddControllersWithViews + AuthorizeFilter global)
    -> StaticFiles (wwwroot/)
    -> Routing (MapControllerRoute + MapAreaControllerRoute)
    -> Run()
```

## Dependencias Principais

### Mantidas (compativeis)

| Dependencia | Versao | Observacao |
|---|---|---|
| Entity Framework | 6.5.1 | Mantido. Suporta net6.0+. Adicionado BookstoreDbConfiguration para provider registration |
| Autofac | 8.2.1 | Core mantido (netstandard2.0). Pacotes de integracao mudaram |
| NLog | 5.4.0 | Mantido. Adicionado NLog.Web.AspNetCore 5.3.15 para integracao |
| AWS.Logger.NLog | 3.3.4 | Mantido |
| Newtonsoft.Json | 13.0.3 | Mantido |
| AWSSDK.S3 | 3.7.x | Mantido |
| AWSSDK.Rekognition | 3.7.x | Mantido |
| AWSSDK.SimpleSystemsManagement | 3.7.x | Mantido. Metodos sync substituidos por async |
| Magick.NET-Q8-AnyCPU | 14.6.0 | Mantido (netstandard2.0) |
| jQuery / jQuery.Validation | 3.7.1 / 1.21.0 | Mantido (client-side) |

### Substituidas (incompativeis com .NET 10)

| Antes | Depois | Motivo |
|---|---|---|
| System.Web.Mvc 5.3.0 | Microsoft.AspNetCore.Mvc | System.Web nao existe no .NET moderno |
| Microsoft.Owin 4.2.2 (OWIN/Katana) | Middleware nativo ASP.NET Core | OWIN substituido pelo pipeline nativo |
| Autofac.Mvc5 6.1.0 | Autofac.Extensions.DependencyInjection 10.0.0 | Integracao MVC5 incompativel |
| Autofac.Owin 7.1.0 | (removido) | Dependencia OWIN eliminada |
| Microsoft.Owin.Security.OpenIdConnect 4.2.2 | Microsoft.AspNetCore.Authentication.OpenIdConnect 10.0.3 | OIDC migrado para stack nativo |
| System.Web.Optimization 1.1.3 | (removido) | Bundling legado nao utilizado no _Layout |
| System.Configuration.ConfigurationManager | IConfiguration / appsettings.json | ConfigurationManager nao disponivel |
| Global.asax / HttpApplication | Program.cs / WebApplicationBuilder | Modelo de hosting substituido |

### Adicionadas

| Dependencia | Versao | Motivo |
|---|---|---|
| Autofac.Extensions.DependencyInjection | 10.0.0 | Integracao Autofac com ASP.NET Core DI |
| NLog.Web.AspNetCore | 5.3.15 | Integracao NLog com ILogger do ASP.NET Core |
| Microsoft.AspNetCore.Authentication.OpenIdConnect | 10.0.3 | Autenticacao Cognito via OIDC |
| EntityFramework.SqlServer | (via EF 6.5.1) | Provider SQL Server para EF6 em .NET moderno |

## Dockerfile

| Aspecto | Antes | Depois |
|---|---|---|
| Imagem base (build) | `mcr.microsoft.com/dotnet/framework/sdk:4.8` | `mcr.microsoft.com/dotnet/sdk:10.0` |
| Imagem base (runtime) | `mcr.microsoft.com/dotnet/framework/aspnet:4.8-windowsservercore-ltsc2019` | `mcr.microsoft.com/dotnet/aspnet:10.0` |
| SO do container | Windows Server Core | Linux |
| Build | `nuget restore` + `msbuild` | `dotnet restore` + `dotnet publish` |
| Servidor | IIS (via ServiceMonitor) | Kestrel |
| Entrypoint | `LogMonitor.exe` + `ServiceMonitor.exe w3svc` | `dotnet Bookstore.Web.dll` |
| LogMonitor | Sim (Windows-specific) | Removido |

## CDK / Deploy

| Aspecto | Antes | Depois |
|---|---|---|
| Target Framework | net6.0 | net10.0 |
| RuntimePlatform | WINDOWS_SERVER_2019_CORE (X86_64) | LINUX (X86_64) |
| Container asset path | `".\\"`  | `"./"` |

## Arquivos Removidos

| Arquivo | Motivo |
|---|---|
| Global.asax / Global.asax.cs | Substituido por Program.cs |
| Startup.cs | Substituido por Program.cs |
| Web.config / Web.Debug.config / Web.Release.config | Substituido por appsettings.json |
| Views/Web.config | Desnecessario no ASP.NET Core |
| Properties/AssemblyInfo.cs (Domain, Data) | Gerado automaticamente pelo SDK |
| App_Start/BundleConfig.cs | Bundling legado nao utilizado |
| App_Start/RouteConfig.cs | Roteamento migrado para Program.cs |
| App_Start/FilterConfig.cs | Filtros migrados para Program.cs |
| Areas/Admin/AdminAreaRegistration.cs | Area registrada via MapAreaControllerRoute |
| Helpers/IOwinRequestExtensions.cs | Dependencia OWIN removida |
| App.config (Data) | Configuracao migrada para appsettings.json |

## Arquivos Criados

| Arquivo | Conteudo |
|---|---|
| app/Bookstore.Web/Program.cs | Entry point ASP.NET Core |
| app/Bookstore.Web/appsettings.json | Settings migradas do Web.config |
| app/Bookstore.Web/wwwroot/ | Assets estaticos (movidos de Content/ e Scripts/) |
| app/Bookstore.Data/BookstoreDbConfiguration.cs | Provider EF6 para .NET moderno |

## Melhorias Implementadas

- Aplicacao agora roda em Windows, Linux e macOS - sem dependencia de Windows, IIS ou Visual Studio
- Containers Linux em vez de Windows Server Core - imagens menores, startup mais rapido, maior compatibilidade com orquestradores (ECS, Kubernetes)
- Kestrel como servidor web - elimina dependencia de IIS, melhor performance em cenarios de alta concorrencia
- Pipeline de middleware nativo do ASP.NET Core - mais simples, mais performatico, sem camada OWIN intermediaria
- Program.cs com top-level statements - entry point unico e conciso substituindo Global.asax + Startup.cs + FilterConfig + RouteConfig + BundleConfig
- appsettings.json + IConfiguration - sistema de configuracao moderno com suporte nativo a hierarquia, env vars, secrets e hot reload
- Formato SDK-style nos csproj - arquivos de projeto drasticamente menores, globbing automatico, sem Compile Include explicitos
- AssemblyInfo.cs gerado automaticamente pelo SDK - menos arquivos para manter
- Implicit usings habilitado no projeto Web - menos boilerplate nos arquivos .cs
- Autofac integrado nativamente via UseServiceProviderFactory - sem DependencyResolver manual nem middleware OWIN
- Autenticacao OpenIdConnect nativa do ASP.NET Core - stack mais robusto, melhor suporte a PKCE e fluxos modernos
- Middleware de exception handling - substitui Application_Error com melhor integracao ao pipeline e logging estruturado
- NLog integrado via ILogger do ASP.NET Core - logging unificado entre framework e aplicacao
- AWS SDK usando metodos async - chamadas ao SSM Parameter Store agora sao async, evitando bloqueio de threads
- Docker Compose funciona em qualquer SO - stack completo (banco + app) roda em Linux, macOS e Windows sem alteracao
- Dockerfile multi-stage simplificado - build com dotnet CLI em vez de nuget restore + msbuild, sem LogMonitor/ServiceMonitor
- DbInitializer trocado de DropCreateDatabaseIfModelChanges para DropCreateDatabaseAlways - elimina erro de compatibilidade com bancos criados fora do Code First, mais robusto para containers

## O Que Nao Mudou

- Logica de negocio (Domain services, DTOs, entidades)
- Modelo de dados (ApplicationDbContext, Fluent API, seed data)
- Repositorios (mesma implementacao EF6)
- Views Razor (mesma estrutura, mesmos helpers)
- Assets estaticos (jQuery, CSS, imagens)
- Integracoes AWS (S3, Rekognition, SSM, CloudWatch)
- Autofac como container DI (core mantido)
- NLog como framework de logging (core mantido)
- Estrutura de pastas da solution
