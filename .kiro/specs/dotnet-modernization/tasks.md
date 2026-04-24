# Plano de Implementacao: Modernizacao .NET

## Overview

Migracao incremental da aplicacao BobsBookstoreClassic de ASP.NET MVC 5 / .NET Framework 4.8 para .NET 10 LTS. Cada tarefa segue a ordem de dependencia entre projetos (Common -> Domain -> Data -> Web -> CDK -> Dockerfile) e e verificavel isoladamente com `dotnet build`.

## Tasks

- [x] 1. Verificar Projeto Common e preparar solution
  - [x] 1.1 Verificar que Bookstore.Common (netstandard2.0) compila sem alteracoes em `dotnet build`
    - Confirmar que o csproj ja esta em formato SDK-style com `TargetFramework` = `netstandard2.0`
    - Nenhuma alteracao necessaria - apenas validacao
    - _Requisitos: 1.2, 2.8, 16.1_

- [x] 2. Migrar Projeto Domain (Bookstore.Domain)
  - [x] 2.1 Converter Bookstore.Domain.csproj de formato legado para SDK-style
    - Substituir o csproj legado (ToolsVersion="15.0") por formato SDK (`<Project Sdk="Microsoft.NET.Sdk">`)
    - Definir `<TargetFramework>net10.0</TargetFramework>`
    - Remover todos os `<Compile Include="...">` (globbing automatico do SDK)
    - Remover `<Reference Include="System">`, `System.Core`, etc. (implicitos no SDK)
    - Remover PropertyGroups de configuracao Debug/Release desnecessarias
    - _Requisitos: 2.1, 2.4, 2.5, 3.1_
  - [x] 2.2 Remover Properties/AssemblyInfo.cs do Projeto Domain
    - Deletar `app/Bookstore.Domain/Properties/AssemblyInfo.cs` (atributos gerados automaticamente pelo SDK)
    - _Requisitos: 2.6_
  - [x] 2.3 Validar compilacao isolada do Projeto Domain
    - Executar `dotnet build app/Bookstore.Domain/Bookstore.Domain.csproj` e confirmar sucesso
    - Verificar que System.ComponentModel.DataAnnotations continua funcionando
    - _Requisitos: 3.2, 3.3, 3.4, 16.2_

- [x] 3. Checkpoint - Validar Domain
  - Garantir que `dotnet build` do Domain passa sem erros. Perguntar ao usuario se ha duvidas.

- [x] 4. Migrar Projeto Data (Bookstore.Data)
  - [x] 4.1 Converter Bookstore.Data.csproj de formato legado para SDK-style
    - Substituir o csproj legado por formato SDK (`<Project Sdk="Microsoft.NET.Sdk">`)
    - Definir `<TargetFramework>net10.0</TargetFramework>`
    - Migrar dependencias para `<PackageReference>`: EntityFramework 6.5.1, AWSSDK.S3, AWSSDK.Rekognition, Magick.NET-Q8-AnyCPU
    - Adicionar `<PackageReference>` para `EntityFramework.SqlServer` (provider EF6 para .NET moderno)
    - Manter `<ProjectReference>` para Bookstore.Domain
    - Remover `<Compile Include="...">` e `<Reference Include="System.*">`
    - Remover `App.config` (configuracao migrada para appsettings.json no Web)
    - _Requisitos: 2.2, 2.4, 2.5, 4.4, 4.6_
  - [x] 4.2 Remover Properties/AssemblyInfo.cs do Projeto Data
    - Deletar `app/Bookstore.Data/Properties/AssemblyInfo.cs`
    - _Requisitos: 2.7_
  - [x] 4.3 Adaptar BookstoreConfiguration para IConfiguration do ASP.NET Core
    - Substituir `System.Configuration.ConfigurationManager` por receber `IConfiguration` via construtor
    - Manter a mesma interface publica estatica (`GetSetting`, `AddSetting`, `GetConnectionString`, `AddConnectionString`)
    - Manter override via variaveis de ambiente
    - A classe deixa de ser singleton lazy - sera registrada como singleton no container DI
    - _Requisitos: 4.5, 10.2, 10.3_
  - [x] 4.4 Criar BookstoreDbConfiguration para provider EF6 em .NET moderno
    - Criar classe `BookstoreDbConfiguration : DbConfiguration` que registra `SqlProviderServices.Instance`
    - Adicionar atributo `[DbConfigurationType(typeof(BookstoreDbConfiguration))]` no `ApplicationDbContext`
    - Isso substitui a configuracao de provider que antes vinha do Web.config `<entityFramework>`
    - _Requisitos: 4.1_
  - [x] 4.5 Validar compilacao isolada do Projeto Data
    - Executar `dotnet build app/Bookstore.Data/Bookstore.Data.csproj` e confirmar sucesso
    - _Requisitos: 4.6, 16.2_

- [x] 5. Checkpoint - Validar Data
  - Garantir que `dotnet build` do Data passa sem erros. Perguntar ao usuario se ha duvidas.

- [x] 6. Migrar Projeto Web - csproj e estrutura base
  - [x] 6.1 Converter Bookstore.Web.csproj de formato legado para SDK-style
    - Substituir o csproj legado por formato SDK (`<Project Sdk="Microsoft.NET.Sdk.Web">`)
    - Definir `<TargetFramework>net10.0</TargetFramework>`
    - Migrar dependencias para `<PackageReference>`: Autofac, Autofac.Extensions.DependencyInjection, NLog, NLog.Web.AspNetCore, AWS.Logger.NLog, Newtonsoft.Json, AWSSDK.SimpleSystemsManagement, Microsoft.AspNetCore.Authentication.OpenIdConnect
    - Remover pacotes incompativeis: Autofac.Mvc5, Autofac.Owin, Microsoft.Owin.*, System.Web.Optimization, Microsoft.AspNet.Mvc, Microsoft.AspNet.WebPages, Microsoft.AspNet.Razor, WebGrease, Antlr, Microsoft.CodeDom.Providers.DotNetCompilerPlatform
    - Manter `<ProjectReference>` para Bookstore.Data e Bookstore.Domain
    - Remover `packages.config`
    - _Requisitos: 2.3, 2.4, 2.5, 7.1, 9.2_
  - [x] 6.2 Criar appsettings.json com settings migradas do Web.config
    - Criar `app/Bookstore.Web/appsettings.json` com secoes `ConnectionStrings` e `AppSettings`
    - Migrar todas as chaves de `<appSettings>` e `<connectionStrings>` do Web.config
    - Manter a mesma estrutura de chaves flat com "/" (ex: `Services/Authentication`)
    - _Requisitos: 10.1, 10.3_
  - [x] 6.3 Mover assets estaticos para wwwroot/
    - Mover `Content/` para `wwwroot/Content/`
    - Mover `Scripts/` para `wwwroot/Scripts/`
    - Mover `favicon.ico` para `wwwroot/`
    - _Requisitos: 11.3_

- [x] 7. Migrar Projeto Web - Entry Point e Pipeline
  - [x] 7.1 Criar Program.cs (substitui Global.asax + Startup.cs)
    - Criar `app/Bookstore.Web/Program.cs` com `WebApplication.CreateBuilder`
    - Configurar pipeline na ordem: Logging (NLog), Configuration, DI (Autofac), Authentication, MVC com filtros globais, StaticFiles, Routing, ExceptionHandler
    - Configurar Kestrel como servidor web padrao
    - Registrar rota default `{controller=Home}/{action=Index}/{id?}`
    - Registrar rota de area Admin `Admin/{controller=Dashboard}/{action=Index}/{id?}`
    - _Requisitos: 5.1, 5.2, 5.3, 5.4, 6.3, 6.4, 6.5_
  - [x] 7.2 Remover arquivos legados do entry point
    - Deletar `Global.asax`, `Global.asax.cs`, `Startup.cs`
    - Deletar `Web.config`, `Web.Debug.config`, `Web.Release.config`
    - Deletar `Properties/AssemblyInfo.cs`
    - Deletar `Views/Web.config`
    - _Requisitos: 5.3, 10.5_

- [x] 8. Migrar Projeto Web - Injecao de Dependencia
  - [x] 8.1 Adaptar DependencyInjectionSetup para Autofac + ASP.NET Core
    - Substituir `builder.RegisterControllers(typeof(MvcApplication).Assembly)` por `services.AddControllersWithViews()`
    - Usar `builder.Host.UseServiceProviderFactory(new AutofacServiceProviderFactory())`
    - Usar `builder.Host.ConfigureContainer<ContainerBuilder>(...)` para registros Autofac
    - Substituir `InstancePerRequest()` por `InstancePerLifetimeScope()` para ApplicationDbContext
    - Remover `DependencyResolver.SetResolver(...)` e `app.UseAutofacMiddleware(...)`
    - Substituir `HttpRuntime.AppDomainAppPath` por `IWebHostEnvironment.ContentRootPath`
    - Substituir `HttpRuntime.AppDomainAppVirtualPath` por `IWebHostEnvironment.WebRootPath`
    - Registrar `BookstoreConfiguration` como singleton no container recebendo `IConfiguration`
    - _Requisitos: 7.2, 7.3, 7.4, 7.5, 7.6_

- [x] 9. Migrar Projeto Web - Autenticacao
  - [x] 9.1 Converter LocalAuthenticationMiddleware de OwinMiddleware para middleware ASP.NET Core
    - Substituir heranca de `OwinMiddleware` por padrao `RequestDelegate` + `InvokeAsync(HttpContext)`
    - Substituir `IOwinContext` por `HttpContext`
    - Substituir `HttpContext.Current.Request.Cookies` por `context.Request.Cookies`
    - Substituir `HttpContext.Current.Response.Cookies.Add(new HttpCookie(...))` por `context.Response.Cookies.Append(..., ..., CookieOptions)`
    - Substituir `context.Request.User = principal` por `context.User = principal`
    - Injetar `ICustomerService` via parametro de `InvokeAsync` (DI do ASP.NET Core)
    - _Requisitos: 8.1, 8.2_
  - [x] 9.2 Adaptar AuthenticationSetup para ASP.NET Core OpenIdConnect
    - Substituir `Microsoft.Owin.Security.OpenIdConnect` por `Microsoft.AspNetCore.Authentication.OpenIdConnect`
    - Configurar `AddAuthentication().AddCookie().AddOpenIdConnect()` com mesmos parametros (ClientId, MetadataAddress, ResponseType=Code, Scope)
    - Mapear eventos: `Notifications.RedirectToIdentityProvider` -> `Events.OnRedirectToIdentityProvider`, `AuthorizationCodeReceived` -> `OnAuthorizationCodeReceived`, `SecurityTokenValidated` -> `OnTokenValidated`
    - Substituir `x.OwinContext.GetAutofacLifetimeScope()` por `ctx.HttpContext.RequestServices.GetRequiredService<T>()`
    - Manter logica condicional local vs Cognito baseada em `Services/Authentication`
    - _Requisitos: 8.3, 8.4, 8.5_

- [x] 10. Migrar Projeto Web - Logging e Configuracao
  - [x] 10.1 Adaptar LoggingSetup para NLog.Web.AspNetCore
    - Adicionar integracao via `builder.Host.UseNLog()`
    - Manter logica condicional AWSTarget vs DebuggerTarget
    - Manter NLog 5.4.0 e AWS.Logger.NLog 3.3.4
    - _Requisitos: 9.1, 9.2, 9.3_
  - [x] 10.2 Adaptar ConfigurationSetup para IServiceProvider
    - Adaptar `ConfigureConfiguration` para receber `IServiceProvider` em vez de usar `BookstoreConfiguration` estatico diretamente
    - Manter logica de carregamento de parametros do SSM Parameter Store
    - _Requisitos: 10.4, 12.2_
  - [x] 10.3 Substituir Application_Error por middleware de exception handling
    - Adicionar `app.UseExceptionHandler("/Home/Error")` no pipeline
    - Adicionar middleware de logging de excecoes (substitui `Application_Error` do Global.asax)
    - _Requisitos: 9.4_

- [x] 11. Checkpoint - Validar compilacao do Web
  - Garantir que `dotnet build app/Bookstore.Web/Bookstore.Web.csproj` passa sem erros. Perguntar ao usuario se ha duvidas.

- [x] 12. Migrar Projeto Web - Controllers e Helpers
  - [x] 12.1 Migrar todos os Controllers de System.Web.Mvc para Microsoft.AspNetCore.Mvc
    - Substituir `using System.Web.Mvc` por `using Microsoft.AspNetCore.Mvc` em todos os controllers (Home, Search, ShoppingCart, Checkout, Orders, Address, Resale, Wishlist, Authentication)
    - Substituir `[Authorize]` e `[AllowAnonymous]` para namespace `Microsoft.AspNetCore.Authorization`
    - Adaptar `AuthenticationController`: substituir `HttpContext.Request.Cookies` e `HttpContext.Response.Cookies.Add(new HttpCookie(...))` por APIs ASP.NET Core
    - Substituir `Request.Url.Scheme`, `Request.Url.Host`, `Request.Url.Port` por `Request.Scheme`, `Request.Host`
    - _Requisitos: 6.1, 6.2, 6.6_
  - [x] 12.2 Migrar Controllers da Area Admin
    - Substituir `using System.Web.Mvc` por `using Microsoft.AspNetCore.Mvc` nos controllers Admin (Dashboard, Error, Inventory, Offers, Orders, ReferenceData)
    - Substituir `[RouteArea("Admin")]` por `[Area("Admin")]` no `AdminAreaControllerBase`
    - _Requisitos: 6.4_
  - [x] 12.3 Migrar Helpers do Web
    - `ControllerExtensions.cs`: substituir `System.Web.Mvc.Controller` por `Microsoft.AspNetCore.Mvc.Controller`
    - `HttpContextExtensions.cs`: substituir `HttpContextBase` por `HttpContext`, `HttpCookie` por `CookieOptions` + `Cookies.Append()`
    - `MvcHelpers.cs`: substituir `System.Web.Mvc.SelectListItem` e `HtmlHelper` por `Microsoft.AspNetCore.Mvc.Rendering.SelectListItem` e `IHtmlHelper`
    - `ImageTypesAttribute.cs` e `MaxFileSizeAttribute.cs`: verificar compatibilidade com ASP.NET Core validation
    - Deletar `IOwinRequestExtensions.cs` (dependencia OWIN removida)
    - `ClaimsPrincipalExtensions.cs`: sem alteracao (usa System.Security.Claims)
    - _Requisitos: 6.1, 7.6_
  - [x] 12.4 Remover arquivos legados do Web
    - Deletar `App_Start/BundleConfig.cs` (bundling legado nao utilizado no _Layout)
    - Deletar `App_Start/RouteConfig.cs` (roteamento migrado para Program.cs)
    - Deletar `App_Start/FilterConfig.cs` (filtros migrados para Program.cs)
    - Deletar `Areas/Admin/AdminAreaRegistration.cs` (area registrada via MapAreaControllerRoute)
    - _Requisitos: 5.3, 6.3, 6.4, 6.5_

- [x] 13. Migrar Projeto Web - Views e Assets
  - [x] 13.1 Atualizar Views Razor para ASP.NET Core
    - Atualizar `_Layout.cshtml`: ajustar paths de CSS e JS para refletir nova estrutura `wwwroot/` (ex: `/Content/css/site.css` -> verificar se path relativo funciona com `UseStaticFiles`)
    - Atualizar `_ValidationScriptsPartial.cshtml`: ajustar paths de scripts para `wwwroot/Scripts/`
    - Manter `_ViewImports.cshtml` (ja tem `@addTagHelper *, Microsoft.AspNetCore.Mvc.TagHelpers`)
    - Manter `_ViewStart.cshtml` sem alteracoes
    - Verificar todas as Views em Areas/Admin/Views/ para referencias a paths de assets
    - _Requisitos: 11.1, 11.2, 11.4, 11.5_

- [x] 14. Checkpoint - Validar solution completa
  - Garantir que `dotnet build` da solution completa passa sem erros. Perguntar ao usuario se ha duvidas.

- [x] 15. Atualizar Projeto CDK
  - [x] 15.1 Atualizar Bookstore.Cdk.csproj para net10.0
    - Alterar `<TargetFramework>net6.0</TargetFramework>` para `<TargetFramework>net10.0</TargetFramework>`
    - _Requisitos: 14.1_
  - [x] 15.2 Atualizar EcsStack.cs para Linux
    - Substituir `RuntimePlatform` de `WINDOWS_SERVER_2019_CORE` para `LINUX` (X86_64)
    - Substituir `ContainerImage.FromAsset(".\\")`  por `ContainerImage.FromAsset("./")`
    - _Requisitos: 14.2, 14.3_
  - [x] 15.3 Validar compilacao do Projeto CDK
    - Executar `dotnet build app/Bookstore.Cdk/Bookstore.Cdk.csproj` e confirmar sucesso
    - _Requisitos: 16.2_

- [x] 16. Atualizar Dockerfile para Linux + .NET 10
  - [x] 16.1 Reescrever Dockerfile para .NET 10 Linux
    - Substituir imagem base `mcr.microsoft.com/dotnet/framework/sdk:4.8` por `mcr.microsoft.com/dotnet/sdk:10.0`
    - Substituir imagem runtime `mcr.microsoft.com/dotnet/framework/aspnet:4.8-windowsservercore-ltsc2019` por `mcr.microsoft.com/dotnet/aspnet:10.0`
    - Substituir `nuget restore` + `msbuild` por `dotnet restore` + `dotnet publish`
    - Remover LogMonitor e ServiceMonitor (especificos de IIS/Windows)
    - Usar `ENTRYPOINT ["dotnet", "Bookstore.Web.dll"]`
    - _Requisitos: 13.1, 13.2, 13.3_

- [x] 17. Atualizar documentacao
  - [x] 17.1 Atualizar LOCAL_EXECUTION_GUIDE.md
    - Substituir instrucoes de Visual Studio/IIS Express por `dotnet build` e `dotnet run`
    - Documentar que a aplicacao agora roda em Windows, Linux e macOS
    - Remover dependencia de Windows para desenvolvimento local
    - _Requisitos: 13.4, 13.5_
  - [x] 17.2 Documentar riscos e quebras de comportamento conhecidas
    - Adicionar secao de riscos no LOCAL_EXECUTION_GUIDE.md ou README.md
    - Documentar diferencas de model binding, routing, cookies, HttpContext.Current, EF6 provider, static files paths, OpenID Connect flow
    - Listar testes manuais recomendados por area funcional
    - _Requisitos: 15.1, 15.2, 15.3, 15.4, 15.5_

- [x] 18. Checkpoint final - Validar tudo
  - Garantir que `dotnet build` da solution completa passa sem erros. Perguntar ao usuario se ha duvidas.

## Notas

- Cada tarefa e verificavel isoladamente com `dotnet build` onde aplicavel
- A ordem de migracao respeita as dependencias entre projetos: Common -> Domain -> Data -> Web -> CDK
- Entity Framework 6.5.1 e mantido (suporta net6.0+), sem migracao para EF Core
- Autofac core e mantido, apenas pacotes de integracao mudam (Mvc5/Owin -> Extensions.DependencyInjection)
- Nenhuma logica de negocio e alterada - apenas infraestrutura e wiring
- Checkpoints permitem validacao incremental a cada etapa critica
