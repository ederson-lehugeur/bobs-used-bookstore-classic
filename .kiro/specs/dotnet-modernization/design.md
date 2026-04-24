# Documento de Design - Modernizacao .NET

## Overview

Este documento descreve o design tecnico para a migracao da aplicacao BobsBookstoreClassic de ASP.NET MVC 5 / .NET Framework 4.8 para .NET 10 LTS. A abordagem e conservadora e incremental: manter a arquitetura de 4 camadas existente, manter Entity Framework 6 (compativel com .NET 10 via EF 6.5.1), e substituir apenas os componentes incompativeis com o .NET moderno.

### Principios de Design

1. **Minimo de alteracoes**: Substituir apenas o que e incompativel. Nao reescrever logica de negocio.
2. **Ordem incremental**: Common (sem alteracao) -> Domain -> Data -> Web. Cada etapa compilavel isoladamente.
3. **Manter EF6**: Entity Framework 6.5.1 suporta `net6.0+`, portanto funciona em .NET 10 sem migracao para EF Core.
4. **Manter Autofac**: O core do Autofac 8.2.1 e `netstandard2.0`, compativel. Apenas os pacotes de integracao mudam.
5. **Linux-first**: O Dockerfile migra de Windows Server Core para Linux, habilitando deploy cross-platform.

### Mapa de Compatibilidade

| Dependencia | Versao Atual | Compativel .NET 10? | Acao |
|---|---|---|---|
| Bookstore.Common (netstandard2.0) | - | Sim | Nenhuma |
| System.ComponentModel.DataAnnotations | Framework | Sim | Nenhuma |
| EntityFramework 6.5.1 | 6.5.1 | Sim (net6.0+) | Manter, ajustar provider |
| AWSSDK.S3 | 3.7.416.5 | Sim | Atualizar versao |
| AWSSDK.Rekognition | 3.7.400.129 | Sim | Atualizar versao |
| AWSSDK.SimpleSystemsManagement | 3.7.404.10 | Sim | Atualizar versao |
| AWSSDK.CloudWatchLogs | 3.7.410.17 | Sim | Atualizar versao |
| Magick.NET-Q8-AnyCPU | 14.6.0 | Sim (netstandard2.0) | Manter |
| Autofac | 8.2.1 | Sim (netstandard2.0) | Manter |
| NLog | 5.4.0 | Sim | Manter, adicionar NLog.Web.AspNetCore |
| AWS.Logger.NLog | 3.3.4 | Sim | Manter |
| Newtonsoft.Json | 13.0.3 | Sim | Manter |
| jQuery 3.7.1 / jQuery.Validation 1.21.0 | - | N/A (client-side) | Manter |
| System.Web.Mvc 5.3.0 | 5.3.0 | **Nao** | Substituir por Microsoft.AspNetCore.Mvc |
| OWIN/Katana (Microsoft.Owin 4.2.2) | 4.2.2 | **Nao** | Substituir por middleware ASP.NET Core |
| Autofac.Mvc5 | 6.1.0 | **Nao** | Substituir por Autofac.Extensions.DependencyInjection |
| Autofac.Owin | 7.1.0 | **Nao** | Remover |
| System.Web.Optimization | 1.1.3 | **Nao** | Substituir por referencias diretas (CDN ja em uso) |
| Microsoft.Owin.Security.OpenIdConnect | 4.2.2 | **Nao** | Substituir por Microsoft.AspNetCore.Authentication.OpenIdConnect |
| System.Configuration.ConfigurationManager | Framework | **Nao** | Substituir por IConfiguration/appsettings.json |
| Global.asax / HttpApplication | Framework | **Nao** | Substituir por Program.cs |

---

## Architecture

### Arquitetura Atual (4 Camadas)

A arquitetura de 4 camadas e mantida integralmente. Nenhuma mudanca estrutural.

```mermaid
graph TD
    subgraph Solution
        Common["Bookstore.Common<br/>(netstandard2.0 - sem alteracao)"]
        Domain["Bookstore.Domain<br/>(net4.8 -> net10.0)"]
        Data["Bookstore.Data<br/>(net4.8 -> net10.0)"]
        Web["Bookstore.Web<br/>(net4.8 -> net10.0)"]
        Cdk["Bookstore.Cdk<br/>(net6.0 -> net10.0)"]
    end

    Web --> Data
    Web --> Domain
    Data --> Domain
    Cdk --> Common
```

### Ordem de Migracao

```mermaid
graph LR
    A["1. Common<br/>(verificar)"] --> B["2. Domain<br/>(csproj + TFM)"]
    B --> C["3. Data<br/>(csproj + config)"]
    C --> D["4. Web<br/>(substituicoes)"]
    D --> E["5. Cdk<br/>(TFM + Linux)"]
    D --> F["6. Dockerfile<br/>(Linux)"]
```

### Pipeline de Inicializacao - Antes vs Depois

**Antes (OWIN + Global.asax):**
```
IIS -> Global.asax.Application_Start() -> Areas, Filters, Routes, Bundles
    -> OWIN Startup.Configuration(IAppBuilder) -> Logging, Config, DI, Auth
```

**Depois (ASP.NET Core Program.cs):**
```
Kestrel -> Program.cs -> WebApplicationBuilder
    -> Logging (NLog.Web.AspNetCore)
    -> Configuration (appsettings.json + env vars + SSM)
    -> DI (Autofac via UseServiceProviderFactory)
    -> Authentication (Cookie + OpenIdConnect ou Local middleware)
    -> Routing (MapControllerRoute + MapAreaControllerRoute)
    -> StaticFiles (wwwroot/)
    -> Run()
```

---

## Components and Interfaces

### 1. Projeto Domain (Bookstore.Domain)

**Alteracoes**: Apenas o arquivo .csproj.

- Converter de formato legado para SDK-style
- `TargetFramework` = `net10.0`
- Remover `Properties/AssemblyInfo.cs`
- Remover `Compile Include` explicitos (globbing automatico)
- Nenhuma alteracao em classes, DTOs, interfaces ou servicos

### 2. Projeto Data (Bookstore.Data)

**Alteracoes**: csproj + BookstoreConfiguration + provider EF6.

**2.1 csproj:**
- Converter para SDK-style com `TargetFramework` = `net10.0`
- Migrar dependencias para `PackageReference`
- Remover `Properties/AssemblyInfo.cs`
- Adicionar `Microsoft.EntityFramework.SqlServer` (provider EF6 para .NET moderno)

**2.2 BookstoreConfiguration:**
- Substituir `System.Configuration.ConfigurationManager` por receber `IConfiguration` via construtor
- Manter a mesma interface publica (`GetSetting`, `AddSetting`, `GetConnectionString`, `AddConnectionString`)
- Manter override via variaveis de ambiente
- A classe deixa de ser singleton lazy e passa a ser registrada como singleton no container DI

```csharp
// Antes
private BookstoreConfiguration()
{
    foreach (string key in ConfigurationManager.AppSettings)
        _appSettings[key] = ConfigurationManager.AppSettings[key];
    // ...
}

// Depois
public BookstoreConfiguration(IConfiguration configuration)
{
    foreach (var kvp in configuration.GetSection("AppSettings").GetChildren())
        _appSettings[kvp.Key] = kvp.Value;
    // override via env vars mantido
    foreach (var cs in configuration.GetSection("ConnectionStrings").GetChildren())
        _connectionStrings[cs.Key] = cs.Value;
}
```

**2.3 ApplicationDbContext:**
- Manter `System.Data.Entity.DbContext` (EF 6.5.1)
- Manter `DbModelBuilder`, `PluralizingTableNameConvention`, `HasRequired`, `WillCascadeOnDelete`
- Manter `BookstoreDbInitializer` (`DropCreateDatabaseIfModelChanges`)
- Adicionar configuracao do provider SQL Server para EF6 em .NET moderno via `DbConfiguration` ou `app.config` equivalente

**2.4 PaginatedList:**
- Manter `System.Data.Entity` (namespace do EF6) para `CountAsync`, `ToListAsync`
- Sem alteracoes de codigo

### 3. Projeto Web (Bookstore.Web)

**3.1 Entry Point - Program.cs (substitui Global.asax + Startup.cs):**

```csharp
var builder = WebApplication.CreateBuilder(args);

// Logging - NLog
builder.Logging.ClearProviders();
builder.Host.UseNLog();

// Configuration - appsettings.json + env vars
// (WebApplicationBuilder ja carrega appsettings.json automaticamente)

// DI - Autofac
builder.Host.UseServiceProviderFactory(new AutofacServiceProviderFactory());
builder.Host.ConfigureContainer<ContainerBuilder>(containerBuilder =>
{
    // Registros de servicos (migrados de DependencyInjectionSetup)
});

// Authentication
builder.Services.AddAuthentication(/* ... */);

// MVC
builder.Services.AddControllersWithViews(options =>
{
    options.Filters.Add(new AuthorizeFilter());
});

var app = builder.Build();

// SSM Parameter Store loading (migrado de ConfigurationSetup)
ConfigurationSetup.ConfigureConfiguration(app.Services);

app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllerRoute("default", "{controller=Home}/{action=Index}/{id?}");
app.MapAreaControllerRoute("admin", "Admin", "Admin/{controller=Dashboard}/{action=Index}/{id?}");

app.Run();
```

**3.2 Controllers:**
- Substituir `using System.Web.Mvc` por `using Microsoft.AspNetCore.Mvc`
- `ActionResult` -> `IActionResult` (opcional, `ActionResult` tambem existe no ASP.NET Core)
- `[Authorize]` e `[AllowAnonymous]` -> namespace `Microsoft.AspNetCore.Authorization`
- `AdminAreaControllerBase`: substituir `[RouteArea("Admin")]` por `[Area("Admin")]`
- `AdminAreaRegistration.cs` -> removido (roteamento de area via `MapAreaControllerRoute` no Program.cs)

**3.3 DI (DependencyInjectionSetup):**

| Antes | Depois |
|---|---|
| `builder.RegisterControllers(typeof(MvcApplication).Assembly)` | `services.AddControllersWithViews()` (registro automatico) |
| `InstancePerRequest()` | `InstancePerLifetimeScope()` |
| `DependencyResolver.SetResolver(new AutofacDependencyResolver(container))` | `UseServiceProviderFactory(new AutofacServiceProviderFactory())` |
| `app.UseAutofacMiddleware(container)` | Removido (integracao nativa) |
| `HttpRuntime.AppDomainAppPath` | `IWebHostEnvironment.ContentRootPath` |
| `HttpRuntime.AppDomainAppVirtualPath` | `IWebHostEnvironment.WebRootPath` |

**3.4 Autenticacao Local (LocalAuthenticationMiddleware):**

Converter de `OwinMiddleware` para middleware ASP.NET Core:

```csharp
// Antes: herda OwinMiddleware, usa HttpContext.Current
public class LocalAuthenticationMiddleware : OwinMiddleware
{
    public override async Task Invoke(IOwinContext context) { ... }
}

// Depois: implementa IMiddleware ou usa RequestDelegate
public class LocalAuthenticationMiddleware
{
    private readonly RequestDelegate _next;

    public LocalAuthenticationMiddleware(RequestDelegate next) { _next = next; }

    public async Task InvokeAsync(HttpContext context, ICustomerService customerService)
    {
        // Usa context.Request.Cookies e context.Response.Cookies (ASP.NET Core)
        // Cria ClaimsPrincipal com mesmas claims
    }
}
```

Mudancas chave:
- `IOwinContext` -> `HttpContext` (injetado automaticamente)
- `HttpContext.Current.Request.Cookies["key"]` -> `context.Request.Cookies["key"]`
- `HttpContext.Current.Response.Cookies.Add(new HttpCookie(...))` -> `context.Response.Cookies.Append("key", "value", options)`
- `context.Request.User = principal` -> `context.User = principal`

**3.5 Autenticacao Cognito (OpenID Connect):**

```csharp
// Antes: Microsoft.Owin.Security.OpenIdConnect
app.UseOpenIdConnectAuthentication(new OpenIdConnectAuthenticationOptions { ... });

// Depois: Microsoft.AspNetCore.Authentication.OpenIdConnect
builder.Services.AddAuthentication(options =>
{
    options.DefaultScheme = CookieAuthenticationDefaults.AuthenticationScheme;
    options.DefaultChallengeScheme = OpenIdConnectDefaults.AuthenticationScheme;
})
.AddCookie()
.AddOpenIdConnect(options =>
{
    options.ClientId = config["Authentication/Cognito/LocalClientId"];
    options.MetadataAddress = config["Authentication/Cognito/MetadataAddress"];
    options.ResponseType = OpenIdConnectResponseType.Code;
    options.Scope.Add("openid");
    options.Scope.Add("profile");
    options.SaveTokens = true;
    options.TokenValidationParameters = new TokenValidationParameters
    {
        NameClaimType = "cognito:username",
        RoleClaimType = "cognito:groups"
    };
    options.Events = new OpenIdConnectEvents
    {
        OnRedirectToIdentityProvider = ctx => { /* ... */ },
        OnAuthorizationCodeReceived = ctx => { /* ... */ },
        OnTokenValidated = async ctx => { /* ... */ }
    };
});
```

Mapeamento de eventos:
- `Notifications.RedirectToIdentityProvider` -> `Events.OnRedirectToIdentityProvider`
- `Notifications.AuthorizationCodeReceived` -> `Events.OnAuthorizationCodeReceived`
- `Notifications.SecurityTokenValidated` -> `Events.OnTokenValidated`
- `x.OwinContext.GetAutofacLifetimeScope()` -> `ctx.HttpContext.RequestServices.GetRequiredService<T>()`

**3.6 IOwinRequestExtensions -> Removido:**

```csharp
// Antes
public static string GetReturnUrl(this IOwinRequest request)
{
    return $"{request.Scheme}://{request.Host}/signin-oidc";
}

// Depois: construir URL diretamente no evento OnRedirectToIdentityProvider
var redirectUri = $"{ctx.Request.Scheme}://{ctx.Request.Host}/signin-oidc";
```

**3.7 HttpContextExtensions (Shopping Cart):**

```csharp
// Antes: usa HttpContextBase, HttpCookie, System.Web
public static string GetShoppingCartCorrelationId(this HttpContextBase context)

// Depois: usa HttpContext do ASP.NET Core
public static string GetShoppingCartCorrelationId(this HttpContext context)
{
    var cookieKey = "ShoppingCartId";
    var shoppingCartClientId = context.Request.Cookies[cookieKey];

    if (string.IsNullOrWhiteSpace(shoppingCartClientId))
    {
        shoppingCartClientId = context.User.Identity.IsAuthenticated
            ? context.User.GetSub()
            : Guid.NewGuid().ToString();
    }

    context.Response.Cookies.Append(cookieKey, shoppingCartClientId, new CookieOptions
    {
        Expires = DateTime.Now.AddYears(1),
        Path = "/"
    });

    return shoppingCartClientId;
}
```

**3.8 ControllerExtensions:**
- `System.Web.Mvc.Controller` -> `Microsoft.AspNetCore.Mvc.Controller`
- `TempData["Notification"]` funciona igual no ASP.NET Core

**3.9 Logging:**
- Manter NLog 5.4.0 e AWS.Logger.NLog 3.3.4
- Adicionar pacote `NLog.Web.AspNetCore`
- Integrar via `builder.Host.UseNLog()`
- Manter logica condicional AWSTarget vs DebuggerTarget
- Substituir `Application_Error()` por middleware de exception handling:

```csharp
app.UseExceptionHandler(errorApp =>
{
    errorApp.Run(async context =>
    {
        var exceptionFeature = context.Features.Get<IExceptionHandlerFeature>();
        var logger = context.RequestServices.GetRequiredService<ILogger<Program>>();
        logger.LogError(exceptionFeature?.Error, "Unhandled exception");
        context.Response.Redirect("/Home/Error");
    });
});
```

**3.10 Configuracao (appsettings.json):**

Criar `appsettings.json` com a mesma estrutura de chaves do Web.config:

```json
{
  "ConnectionStrings": {
    "BookstoreDatabaseConnection": "Server=(localdb)\\MSSQLLocalDB;Initial Catalog=BookStoreClassic;MultipleActiveResultSets=true;Integrated Security=SSPI;"
  },
  "AppSettings": {
    "Environment": "Development",
    "Services/Authentication": "local",
    "Services/Database": "local",
    "Services/FileService": "local",
    "Services/ImageValidationService": "local",
    "Services/LoggingService": "local",
    "Authentication/Cognito/LocalClientId": "",
    "Authentication/Cognito/AppRunnerClientId": "",
    "Authentication/Cognito/MetadataAddress": "",
    "Authentication/Cognito/CognitoDomain": "",
    "Files/BucketName": "",
    "Files/CloudFrontDomain": ""
  }
}
```

**3.11 Views Razor e Assets Estaticos:**

- `_Layout.cshtml` ja usa CDN para Bootstrap e referencias diretas a `/Content/css/` - nao usa `@Scripts.Render` nem `@Styles.Render`. Impacto minimo.
- Mover `Content/` e `Scripts/` para `wwwroot/` e ajustar paths nas Views
- `@Html.ActionLink` e `@Html.Partial` funcionam no ASP.NET Core MVC (compatibilidade mantida)
- `_ViewImports.cshtml` ja tem `@addTagHelper *, Microsoft.AspNetCore.Mvc.TagHelpers` - sem alteracao
- `_ViewStart.cshtml` - sem alteracao
- `BundleConfig.cs` -> removido (bundling legado nao e usado no _Layout atual)
- `Views/Web.config` -> removido (nao necessario no ASP.NET Core)

**3.12 Filtros Globais:**

```csharp
// Antes (FilterConfig.cs)
filters.Add(new HandleErrorAttribute());
filters.Add(new AuthorizeAttribute());

// Depois (Program.cs)
builder.Services.AddControllersWithViews(options =>
{
    options.Filters.Add(new AuthorizeFilter()); // substitui AuthorizeAttribute global
    // HandleErrorAttribute substituido por middleware de exception handling
});
```

### 4. Projeto CDK (Bookstore.Cdk)

**Alteracoes:**
- `TargetFramework` = `net10.0`
- `RuntimePlatform`: `WINDOWS_SERVER_2019_CORE` -> `LINUX` (X86_64)
- `ContainerImage.FromAsset(".\\")`  -> `ContainerImage.FromAsset("./")` (path Linux)

### 5. Dockerfile

```dockerfile
# Antes: Windows Server Core + IIS + LogMonitor
FROM mcr.microsoft.com/dotnet/framework/sdk:4.8 AS build
# ...
FROM mcr.microsoft.com/dotnet/framework/aspnet:4.8-windowsservercore-ltsc2019

# Depois: Linux + Kestrel
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY . .
RUN dotnet restore
RUN dotnet publish app/Bookstore.Web/Bookstore.Web.csproj -c Release -o /app/publish

FROM mcr.microsoft.com/dotnet/aspnet:10.0 AS runtime
WORKDIR /app
COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "Bookstore.Web.dll"]
```

- Remover LogMonitor e ServiceMonitor (especificos de IIS/Windows)
- Remover LogMonitorConfig.json da solution

### 6. Arquivos a Remover

| Arquivo | Motivo |
|---|---|
| `app/Bookstore.Web/Global.asax` | Substituido por Program.cs |
| `app/Bookstore.Web/Global.asax.cs` | Substituido por Program.cs |
| `app/Bookstore.Web/Startup.cs` | Substituido por Program.cs |
| `app/Bookstore.Web/App_Start/BundleConfig.cs` | Bundling legado nao utilizado |
| `app/Bookstore.Web/App_Start/RouteConfig.cs` | Roteamento migrado para Program.cs |
| `app/Bookstore.Web/App_Start/FilterConfig.cs` | Filtros migrados para Program.cs |
| `app/Bookstore.Web/Areas/Admin/AdminAreaRegistration.cs` | Area registrada via MapAreaControllerRoute |
| `app/Bookstore.Web/Helpers/IOwinRequestExtensions.cs` | Dependencia OWIN removida |
| `app/Bookstore.Web/Web.config` | Substituido por appsettings.json |
| `app/Bookstore.Web/Views/Web.config` | Nao necessario no ASP.NET Core |
| `app/Bookstore.Domain/Properties/AssemblyInfo.cs` | Gerado automaticamente pelo SDK |
| `app/Bookstore.Data/Properties/AssemblyInfo.cs` | Gerado automaticamente pelo SDK |
| `app/Bookstore.Data/App.config` | Configuracao migrada para appsettings.json |
| `packages.config` (se existir) | Migrado para PackageReference |

### 7. Arquivos a Criar

| Arquivo | Conteudo |
|---|---|
| `app/Bookstore.Web/Program.cs` | Entry point ASP.NET Core |
| `app/Bookstore.Web/appsettings.json` | Settings migradas do Web.config |
| `app/Bookstore.Web/wwwroot/` | Assets estaticos (movidos de Content/ e Scripts/) |

### 8. Arquivos a Modificar (Resumo)

| Arquivo | Tipo de Alteracao |
|---|---|
| Todos os `.csproj` (Domain, Data, Web) | Converter para SDK-style, TFM net10.0 |
| `Bookstore.Cdk.csproj` | TFM net6.0 -> net10.0 |
| `BookstoreConfiguration.cs` | IConfiguration em vez de ConfigurationManager |
| `ConfigurationSetup.cs` | Adaptar para receber IServiceProvider |
| `DependencyInjectionSetup.cs` | Autofac ASP.NET Core integration |
| `AuthenticationSetup.cs` | ASP.NET Core Authentication |
| `LoggingSetup.cs` | NLog.Web.AspNetCore integration |
| `LocalAuthenticationMiddleware.cs` | ASP.NET Core middleware |
| `HttpContextExtensions.cs` | HttpContext ASP.NET Core |
| `ControllerExtensions.cs` | Microsoft.AspNetCore.Mvc |
| `ClaimsPrincipalExtensions.cs` | Sem alteracao (usa System.Security.Claims) |
| Todos os Controllers | using System.Web.Mvc -> Microsoft.AspNetCore.Mvc |
| `AdminAreaControllerBase.cs` | [RouteArea] -> [Area] |
| `_Layout.cshtml` | Ajustar paths de assets para wwwroot |
| `EcsStack.cs` | RuntimePlatform Linux, path "/" |
| `Dockerfile` | Linux + dotnet CLI |
| `BobsBookstoreClassic.sln` | Atualizar GUIDs de projeto se necessario |

---

## Data Models

### Sem Alteracoes no Modelo de Dados

O modelo de dados permanece identico. Entity Framework 6.5.1 suporta .NET 10 nativamente (target `net6.0+`), portanto:

- `ApplicationDbContext` mantem `System.Data.Entity.DbContext`
- `DbModelBuilder` e toda a configuracao Fluent API permanecem iguais
- `BookstoreDbInitializer` (`DropCreateDatabaseIfModelChanges`) permanece igual
- `PaginatedList<T>` mantem `System.Data.Entity` para `CountAsync`/`ToListAsync`
- Todas as entidades (Book, Order, Customer, Address, Offer, ShoppingCart, etc.) permanecem inalteradas

### Configuracao do Provider EF6 em .NET Moderno

No .NET Framework, o provider `System.Data.SqlClient` e registrado via `Web.config` na secao `<entityFramework>`. No .NET moderno, isso precisa ser feito via codigo ou configuracao:

```csharp
// Opcao: DbConfiguration class
[DbConfigurationType(typeof(BookstoreDbConfiguration))]
public class ApplicationDbContext : DbContext { ... }

public class BookstoreDbConfiguration : DbConfiguration
{
    public BookstoreDbConfiguration()
    {
        SetProviderServices("System.Data.SqlClient",
            System.Data.Entity.SqlServer.SqlProviderServices.Instance);
    }
}
```

Alternativamente, usar `Microsoft.Data.SqlClient` com o pacote `EntityFramework.SqlServer` que ja inclui o provider.

### Estrutura de Configuracao (appsettings.json)

```json
{
  "ConnectionStrings": {
    "BookstoreDatabaseConnection": "Server=(localdb)\\MSSQLLocalDB;..."
  },
  "AppSettings": {
    "Services/Authentication": "local",
    "Services/Database": "local",
    "Services/FileService": "local",
    "Services/ImageValidationService": "local",
    "Services/LoggingService": "local"
  }
}
```

A estrutura de chaves flat com "/" e mantida para minimizar alteracoes no codigo que consome `BookstoreConfiguration.GetSetting("Services/Database")`.

---


## Error Handling

### Estrategia de Tratamento de Erros

**1. Exception Handling Global:**

O `Application_Error()` do `Global.asax.cs` e substituido por middleware de exception handling do ASP.NET Core:

```csharp
// No Program.cs
if (app.Environment.IsDevelopment())
{
    app.UseDeveloperExceptionPage();
}
else
{
    app.UseExceptionHandler("/Home/Error");
}
```

Adicionalmente, um middleware customizado para logging de excecoes (substituindo o `Application_Error`):

```csharp
app.Use(async (context, next) =>
{
    try
    {
        await next();
    }
    catch (Exception ex)
    {
        var logger = context.RequestServices.GetRequiredService<ILogger<Program>>();
        logger.LogError(ex, "Unhandled exception");
        throw; // re-throw para o UseExceptionHandler tratar
    }
});
```

**2. Erros de Autenticacao:**

- Autenticacao local: redirecionar para `/Authentication/Login` quando nao autenticado
- Cognito: o middleware OpenIdConnect do ASP.NET Core gerencia o redirect automaticamente
- Manter o comportamento atual de `[Authorize]` como filtro global + `[AllowAnonymous]` nos controllers publicos

**3. Erros de Configuracao:**

- Se SSM Parameter Store nao estiver acessivel no modo "aws", a excecao propaga e impede o startup (comportamento atual mantido)
- Validar que `appsettings.json` contem as chaves obrigatorias no startup

**4. Erros de EF6:**

- Sem alteracao. O comportamento de excecoes do EF6 (DbUpdateException, DbEntityValidationException) permanece identico.

### Riscos e Quebras de Comportamento Conhecidas

**Risco 1 - Model Binding:**
O ASP.NET Core MVC tem diferencas sutis no model binding comparado ao MVC 5. Em particular:
- `DateTime` binding pode diferir dependendo da cultura
- `decimal` binding com virgula vs ponto
- Mitigacao: testar formularios de criacao/edicao de livros e ofertas

**Risco 2 - Routing:**
- O ASP.NET Core usa case-insensitive routing por padrao, igual ao MVC 5
- Areas: o atributo `[Area("Admin")]` substitui `[RouteArea("Admin")]` sem mudanca funcional
- Mitigacao: verificar todas as rotas admin e publicas

**Risco 3 - Cookies:**
- `HttpCookie` do System.Web nao existe no ASP.NET Core
- `context.Response.Cookies.Append()` tem API diferente de `Cookies.Add(new HttpCookie(...))`
- `SameSite` policy e mais restritiva por padrao no ASP.NET Core
- Mitigacao: testar fluxo de login local e shopping cart

**Risco 4 - HttpContext.Current:**
- `HttpContext.Current` nao existe no ASP.NET Core
- Usado em `LocalAuthenticationMiddleware.SaveCustomerDetailsAsync()` e `HttpContextExtensions`
- Mitigacao: substituir por `HttpContext` injetado via middleware/controller

**Risco 5 - EF6 Provider Registration:**
- No .NET Framework, o provider SQL Server e registrado via `Web.config`
- No .NET moderno, precisa de `DbConfiguration` explicita ou configuracao programatica
- Mitigacao: criar `BookstoreDbConfiguration` class

**Risco 6 - Static Files Path:**
- `LocalFileService` usa `HttpRuntime.AppDomainAppPath` + "Content" para salvar imagens
- No ASP.NET Core, o path muda para `IWebHostEnvironment.WebRootPath` (wwwroot)
- As URLs de imagens no seed data (`/Content/Images/coverimages/...`) precisam ser atualizadas para refletir a nova estrutura `wwwroot/`
- Mitigacao: manter compatibilidade de URLs via mapeamento ou atualizar seed data

**Risco 7 - OpenID Connect Flow:**
- O middleware OIDC do ASP.NET Core tem fluxo ligeiramente diferente do OWIN
- `RedeemCode = true` no OWIN -> `options.GetClaimsFromUserInfoEndpoint` no ASP.NET Core
- O evento `SecurityTokenValidated` -> `OnTokenValidated` tem contexto diferente
- `x.OwinContext.GetAutofacLifetimeScope()` -> `ctx.HttpContext.RequestServices`
- Mitigacao: testar fluxo completo de login Cognito

### Testes Manuais Recomendados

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

## Testing Strategy

### Avaliacao de Property-Based Testing

Property-based testing (PBT) **nao se aplica** a esta feature. A migracao .NET e fundamentalmente uma operacao de infraestrutura e configuracao:

- Conversao de arquivos `.csproj` (configuracao declarativa)
- Substituicao de namespaces e pacotes (refactoring mecanico)
- Migracao de middleware e pipeline (infraestrutura de wiring)
- Atualizacao de Dockerfile (configuracao de build)
- Nenhuma logica de negocio nova e criada ou alterada

Os criterios de aceitacao testam se a migracao foi feita corretamente (compilacao, configuracao), nao propriedades universais sobre inputs variaveis. A abordagem correta e:

1. **Testes de compilacao**: `dotnet build` em cada projeto apos migracao
2. **Testes de smoke**: aplicacao inicia e responde em `/` e `/Home/Privacy`
3. **Testes de integracao manuais**: fluxos funcionais (login, busca, carrinho, admin)
4. **Testes de regressao**: comparar comportamento antes/depois em cada area funcional

### Estrategia de Testes

**Nivel 1 - Compilacao (automatizado):**
- `dotnet build` em cada projeto na ordem de migracao
- Validar que a solution completa compila sem erros

**Nivel 2 - Smoke Tests (automatizado):**
- Aplicacao inicia sem excecoes
- Endpoint `/Home/Privacy` retorna HTTP 200 (usado como health check no CDK)
- Endpoint `/` retorna HTTP 200

**Nivel 3 - Testes Funcionais (manual):**
- Cada area funcional listada na tabela de testes manuais acima
- Comparar comportamento com a versao .NET Framework 4.8

**Nivel 4 - Testes de Deploy (manual/CI):**
- Docker build com novo Dockerfile (Linux)
- Container inicia e responde
- Deploy via CDK com nova configuracao ECS (Linux)