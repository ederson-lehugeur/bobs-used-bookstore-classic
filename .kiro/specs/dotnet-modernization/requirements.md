# Documento de Requisitos - Modernizacao .NET

## Introducao

Este documento especifica os requisitos para a migracao incremental da aplicacao BobsBookstoreClassic de ASP.NET MVC 5 / .NET Framework 4.8 para .NET 8+ LTS (ultima versao estavel). A migracao segue uma abordagem conservadora: sem reescrita, sem mudanca de arquitetura, sem adocao de novos paradigmas (Minimal APIs, Clean Architecture). O objetivo e manter a compatibilidade funcional e comportamental da aplicacao, minimizando riscos.

A aplicacao possui 4 camadas: Domain (.NET Framework 4.8, sem dependencias externas), Data (.NET Framework 4.8, Entity Framework 6, AWS SDK, Magick.NET), Web (ASP.NET MVC 5, OWIN/Katana, Autofac, NLog) e Common (netstandard2.0). A ordem de migracao e: Common (ja compativel) -> Domain -> Data -> Web.

## Glossario

- **Aplicacao**: O sistema BobsBookstoreClassic como um todo, incluindo os 4 projetos da solution.
- **Projeto_Domain**: O projeto Bookstore.Domain - camada de regras de negocio puras, sem dependencias externas alem de System.ComponentModel.DataAnnotations.
- **Projeto_Data**: O projeto Bookstore.Data - camada de acesso a dados com Entity Framework 6, AWS SDK (S3, Rekognition) e Magick.NET.
- **Projeto_Web**: O projeto Bookstore.Web - camada de apresentacao com ASP.NET MVC 5, OWIN/Katana, Autofac, NLog e autenticacao (local + Cognito).
- **Projeto_Common**: O projeto Bookstore.Common - biblioteca compartilhada em netstandard2.0 com constantes.
- **Projeto_Cdk**: O projeto Bookstore.Cdk - infraestrutura AWS CDK em net6.0, fora do escopo principal da migracao.
- **Target_Framework**: .NET 8 LTS ou superior estavel.
- **Formato_Projeto_SDK**: Formato de arquivo .csproj baseado em SDK (`<Project Sdk="Microsoft.NET.Sdk">`) usado pelo .NET moderno.
- **Pipeline_OWIN**: O pipeline de middleware OWIN/Katana configurado em Startup.cs via IAppBuilder.
- **Pipeline_ASP_NET_Core**: O pipeline de middleware nativo do ASP.NET Core configurado em Program.cs via WebApplicationBuilder.
- **BookstoreConfiguration**: Classe singleton em Bookstore.Data que carrega settings do Web.config/AppSettings e permite override via variaveis de ambiente.
- **Bundling_Legado**: Sistema de bundling/minificacao do ASP.NET MVC 5 via System.Web.Optimization (BundleConfig.cs).

## Requisitos

### Requisito 1: Analise de Compatibilidade dos Projetos

**User Story:** Como desenvolvedor, quero uma analise clara de compatibilidade de cada projeto com .NET 8+, para que eu saiba exatamente o que e compativel, o que precisa de ajuste leve e o que precisa de substituicao.

#### Criterios de Aceitacao

1. THE Analise SHALL classificar cada dependencia de cada projeto em uma das tres categorias: "compativel" (funciona sem alteracao), "ajuste leve" (requer mudanca de versao ou configuracao minima) ou "substituicao necessaria" (requer troca de biblioteca ou reescrita de codigo).
2. WHEN o Projeto_Common for analisado, THE Analise SHALL confirmar que netstandard2.0 e compativel com Target_Framework sem alteracoes.
3. WHEN o Projeto_Domain for analisado, THE Analise SHALL identificar que as referencias a System.ComponentModel.DataAnnotations e tipos basicos do .NET Framework sao compativeis com Target_Framework.
4. WHEN o Projeto_Data for analisado, THE Analise SHALL avaliar a compatibilidade de Entity Framework 6.5.1, AWSSDK.S3 3.7.x, AWSSDK.Rekognition 3.7.x e Magick.NET-Q8-AnyCPU 14.6.0 com Target_Framework.
5. WHEN o Projeto_Web for analisado, THE Analise SHALL identificar que System.Web.Mvc 5.3.0, OWIN/Katana 4.2.2, Autofac.Mvc5 6.1.0, Autofac.Owin 7.1.0, System.Web.Optimization 1.1.3 e Microsoft.Owin.Security.OpenIdConnect 4.2.2 requerem substituicao.
6. WHEN o Projeto_Web for analisado, THE Analise SHALL confirmar que Autofac 8.2.1 (core), NLog 5.4.0, AWS.Logger.NLog 3.3.4, Newtonsoft.Json 13.0.3, jQuery 3.7.1 e jQuery.Validation 1.21.0 sao compativeis ou requerem apenas ajuste leve.

### Requisito 2: Conversao de Projetos para Formato SDK

**User Story:** Como desenvolvedor, quero converter todos os arquivos .csproj do formato legado para o Formato_Projeto_SDK, para que os projetos sejam compativeis com o tooling moderno do .NET.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL converter o Projeto_Domain de formato .csproj legado (ToolsVersion="15.0") para Formato_Projeto_SDK com TargetFramework definido como Target_Framework.
2. THE Processo_de_Migracao SHALL converter o Projeto_Data de formato .csproj legado para Formato_Projeto_SDK com TargetFramework definido como Target_Framework.
3. THE Processo_de_Migracao SHALL converter o Projeto_Web de formato .csproj legado para Formato_Projeto_SDK com TargetFramework definido como Target_Framework e Sdk="Microsoft.NET.Sdk.Web".
4. WHEN um projeto for convertido para Formato_Projeto_SDK, THE Processo_de_Migracao SHALL remover itens de compilacao explicitos (Compile Include), pois o SDK os inclui automaticamente via globbing.
5. WHEN um projeto for convertido para Formato_Projeto_SDK, THE Processo_de_Migracao SHALL migrar dependencias de packages.config para PackageReference no .csproj.
6. WHEN o Projeto_Domain for convertido, THE Processo_de_Migracao SHALL remover o arquivo Properties/AssemblyInfo.cs, pois os atributos de assembly sao gerados automaticamente pelo SDK.
7. WHEN o Projeto_Data for convertido, THE Processo_de_Migracao SHALL remover o arquivo Properties/AssemblyInfo.cs.
8. THE Processo_de_Migracao SHALL manter o Projeto_Common inalterado em netstandard2.0, pois ja esta em Formato_Projeto_SDK e e compativel com Target_Framework e com o Projeto_Cdk (net6.0).

### Requisito 3: Migracao do Projeto Domain

**User Story:** Como desenvolvedor, quero migrar o Projeto_Domain primeiro, para que a camada de regras de negocio funcione em Target_Framework sem alteracoes de logica.

#### Criterios de Aceitacao

1. WHEN o Projeto_Domain for migrado, THE Processo_de_Migracao SHALL alterar o TargetFramework para Target_Framework sem modificar nenhuma classe de dominio, DTO, interface de repositorio ou servico de dominio.
2. WHEN o Projeto_Domain for migrado, THE Processo_de_Migracao SHALL garantir que todas as referencias a System.ComponentModel.DataAnnotations continuem funcionando, pois esse namespace existe em Target_Framework.
3. WHEN o Projeto_Domain for migrado, THE Processo_de_Migracao SHALL verificar que o projeto compila com sucesso usando `dotnet build`.
4. THE Projeto_Domain migrado SHALL manter compatibilidade binaria com o Projeto_Common (netstandard2.0).

### Requisito 4: Migracao do Projeto Data

**User Story:** Como desenvolvedor, quero migrar o Projeto_Data para Target_Framework, mantendo Entity Framework 6 se viavel ou migrando para EF Core apenas se necessario, para que o acesso a dados continue funcionando.

#### Criterios de Aceitacao

1. WHEN o Projeto_Data for migrado, THE Processo_de_Migracao SHALL avaliar se Entity Framework 6.5.1 suporta Target_Framework e, caso contrario, SHALL migrar para Microsoft.EntityFrameworkCore com o minimo de alteracoes no ApplicationDbContext e nos repositorios.
2. IF Entity Framework 6 for incompativel com Target_Framework, THEN THE Processo_de_Migracao SHALL substituir `System.Data.Entity.DbContext` por `Microsoft.EntityFrameworkCore.DbContext` e adaptar o OnModelCreating de DbModelBuilder para ModelBuilder do EF Core.
3. IF Entity Framework 6 for incompativel com Target_Framework, THEN THE Processo_de_Migracao SHALL substituir o BookstoreDbInitializer (DropCreateDatabaseIfModelChanges) por `Database.EnsureCreated()` ou equivalente do EF Core, mantendo a logica de seed.
4. WHEN o Projeto_Data for migrado, THE Processo_de_Migracao SHALL atualizar os pacotes AWSSDK.S3, AWSSDK.Rekognition e Magick.NET-Q8-AnyCPU para versoes compativeis com Target_Framework.
5. WHEN o Projeto_Data for migrado, THE Processo_de_Migracao SHALL adaptar a classe BookstoreConfiguration para usar IConfiguration do ASP.NET Core (appsettings.json) em vez de System.Configuration (ConfigurationManager/Web.config).
6. WHEN o Projeto_Data for migrado, THE Processo_de_Migracao SHALL verificar que o projeto compila com sucesso usando `dotnet build`.

### Requisito 5: Migracao do Projeto Web - Framework e Entry Point

**User Story:** Como desenvolvedor, quero migrar o entry point da aplicacao de Global.asax + OWIN Startup para o modelo Program.cs do ASP.NET Core, para que a aplicacao inicie corretamente em Target_Framework.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL substituir Global.asax.cs (MvcApplication : HttpApplication) e Startup.cs (IAppBuilder) por um unico arquivo Program.cs usando WebApplicationBuilder do ASP.NET Core.
2. WHEN o Program.cs for criado, THE Processo_de_Migracao SHALL configurar o pipeline na seguinte ordem: logging, configuracao, injecao de dependencia, autenticacao, roteamento MVC - preservando a mesma ordem logica do Startup.cs e Global.asax.cs atuais.
3. THE Processo_de_Migracao SHALL remover os arquivos Global.asax, Global.asax.cs e o atributo [assembly: OwinStartup], pois esses mecanismos nao existem no ASP.NET Core.
4. WHEN o Program.cs for criado, THE Processo_de_Migracao SHALL configurar o Kestrel como servidor web padrao, substituindo a dependencia de IIS Express.

### Requisito 6: Migracao do Projeto Web - Controllers e Roteamento

**User Story:** Como desenvolvedor, quero migrar os controllers de System.Web.Mvc para Microsoft.AspNetCore.Mvc, para que as rotas e actions continuem funcionando da mesma forma.

#### Criterios de Aceitacao

1. WHEN os controllers forem migrados, THE Processo_de_Migracao SHALL substituir `using System.Web.Mvc` por `using Microsoft.AspNetCore.Mvc` em todos os controllers.
2. WHEN os controllers forem migrados, THE Processo_de_Migracao SHALL substituir `ActionResult` por `IActionResult` onde aplicavel, mantendo compatibilidade com os retornos View(), RedirectToAction() e Json().
3. WHEN o roteamento for migrado, THE Processo_de_Migracao SHALL substituir RouteConfig.cs (RouteCollection) por configuracao de roteamento convencional do ASP.NET Core (app.MapControllerRoute) preservando o padrao "{controller=Home}/{action=Index}/{id?}".
4. WHEN as Areas forem migradas, THE Processo_de_Migracao SHALL substituir AdminAreaRegistration.cs por roteamento de area do ASP.NET Core (app.MapAreaControllerRoute ou atributo [Area("Admin")]) preservando o padrao "Admin/{controller}/{action}/{id?}".
5. WHEN os filtros globais forem migrados, THE Processo_de_Migracao SHALL substituir FilterConfig.cs (GlobalFilterCollection) por configuracao de filtros via services.AddControllersWithViews(options => options.Filters) do ASP.NET Core.
6. THE Processo_de_Migracao SHALL manter o atributo [Authorize] como filtro global e o atributo [AllowAnonymous] nos controllers que o utilizam, adaptando-os para o namespace Microsoft.AspNetCore.Authorization.

### Requisito 7: Migracao do Projeto Web - Injecao de Dependencia

**User Story:** Como desenvolvedor, quero manter o Autofac como container de DI na aplicacao migrada, para que a configuracao de dependencias exija o minimo de alteracoes.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL substituir Autofac.Mvc5 e Autofac.Owin pelos pacotes Autofac.Extensions.DependencyInjection compativel com ASP.NET Core.
2. WHEN a DI for migrada, THE Processo_de_Migracao SHALL manter o Autofac 8.2.1 (core) e adaptar o DependencyInjectionSetup para usar o modelo de integracao do Autofac com ASP.NET Core (builder.Host.UseServiceProviderFactory(new AutofacServiceProviderFactory())).
3. WHEN a DI for migrada, THE Processo_de_Migracao SHALL substituir `builder.RegisterControllers(typeof(MvcApplication).Assembly)` por registro automatico de controllers via `services.AddControllersWithViews()` do ASP.NET Core.
4. WHEN a DI for migrada, THE Processo_de_Migracao SHALL substituir `InstancePerRequest()` por `InstancePerLifetimeScope()` para o ApplicationDbContext, pois o ASP.NET Core gerencia o escopo de request automaticamente.
5. WHEN a DI for migrada, THE Processo_de_Migracao SHALL substituir `DependencyResolver.SetResolver(new AutofacDependencyResolver(container))` pela integracao nativa do Autofac com o service provider do ASP.NET Core.
6. WHEN a DI for migrada, THE Processo_de_Migracao SHALL substituir `HttpRuntime.AppDomainAppPath` e `HttpRuntime.AppDomainAppVirtualPath` por `IWebHostEnvironment.WebRootPath` ou `IWebHostEnvironment.ContentRootPath` para resolver caminhos de arquivos locais.

### Requisito 8: Migracao do Projeto Web - Autenticacao

**User Story:** Como desenvolvedor, quero migrar a autenticacao (local e Cognito/OpenID Connect) para o modelo do ASP.NET Core, para que o login continue funcionando nos dois modos.

#### Criterios de Aceitacao

1. WHEN a autenticacao local for migrada, THE Processo_de_Migracao SHALL substituir o LocalAuthenticationMiddleware (OwinMiddleware) por um middleware ASP.NET Core equivalente que crie o ClaimsPrincipal com as mesmas claims (Name, nameidentifier, given_name, family_name, Role=Administrators).
2. WHEN a autenticacao local for migrada, THE Processo_de_Migracao SHALL substituir o uso de `HttpContext.Current.Request.Cookies` e `HttpContext.Current.Response.Cookies` pelas APIs de cookie do ASP.NET Core (HttpContext.Request.Cookies / HttpContext.Response.Cookies).
3. WHEN a autenticacao Cognito for migrada, THE Processo_de_Migracao SHALL substituir Microsoft.Owin.Security.OpenIdConnect por Microsoft.AspNetCore.Authentication.OpenIdConnect, mantendo a mesma configuracao de ClientId, MetadataAddress, ResponseType=Code, Scope="openid profile" e TokenValidationParameters.
4. WHEN a autenticacao Cognito for migrada, THE Processo_de_Migracao SHALL adaptar os eventos Notifications (RedirectToIdentityProvider, AuthorizationCodeReceived, SecurityTokenValidated) para o modelo Events do ASP.NET Core OpenIdConnect.
5. WHEN a autenticacao for migrada, THE Processo_de_Migracao SHALL manter a logica condicional que escolhe entre autenticacao local e Cognito baseada na configuracao "Services/Authentication".

### Requisito 9: Migracao do Projeto Web - Logging

**User Story:** Como desenvolvedor, quero manter o NLog como framework de logging na aplicacao migrada, para que a configuracao de logging exija o minimo de alteracoes.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL manter NLog 5.4.0 e AWS.Logger.NLog 3.3.4, pois ambos sao compativeis com Target_Framework.
2. WHEN o logging for migrado, THE Processo_de_Migracao SHALL integrar o NLog com o sistema de logging do ASP.NET Core via pacote NLog.Web.AspNetCore, permitindo que ILogger<T> do ASP.NET Core roteie logs para o NLog.
3. WHEN o logging for migrado, THE Processo_de_Migracao SHALL manter a logica condicional que escolhe entre AWSTarget (CloudWatch) e DebuggerTarget baseada na configuracao "Services/LoggingService".
4. WHEN o logging for migrado, THE Processo_de_Migracao SHALL substituir o tratamento de erros global de Application_Error() (Global.asax) por middleware de exception handling do ASP.NET Core ou filtro de excecao global.

### Requisito 10: Migracao do Projeto Web - Configuracao

**User Story:** Como desenvolvedor, quero migrar o sistema de configuracao de Web.config/ConfigurationManager para appsettings.json/IConfiguration do ASP.NET Core, para que as settings da aplicacao continuem acessiveis.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL criar um arquivo appsettings.json contendo todas as settings atualmente em Web.config (appSettings e connectionStrings), preservando a mesma estrutura de chaves.
2. WHEN a configuracao for migrada, THE Processo_de_Migracao SHALL adaptar a classe BookstoreConfiguration para usar IConfiguration do ASP.NET Core em vez de System.Configuration.ConfigurationManager.
3. WHEN a configuracao for migrada, THE Processo_de_Migracao SHALL manter o suporte a override de settings via variaveis de ambiente.
4. WHEN a configuracao for migrada, THE Processo_de_Migracao SHALL manter a logica de ConfigurationSetup que carrega parametros do AWS Systems Manager Parameter Store quando os servicos estao configurados como "aws".
5. THE Processo_de_Migracao SHALL remover o arquivo Web.config, pois o ASP.NET Core usa appsettings.json e variaveis de ambiente.

### Requisito 11: Migracao do Projeto Web - Views Razor e Assets Estaticos

**User Story:** Como desenvolvedor, quero migrar as Views Razor e os assets estaticos para o modelo do ASP.NET Core, para que a interface da aplicacao continue funcionando.

#### Criterios de Aceitacao

1. WHEN as Views forem migradas, THE Processo_de_Migracao SHALL substituir referencias a `@Html.ActionLink`, `@Url.Action` e outros helpers do System.Web.Mvc pelos equivalentes do Microsoft.AspNetCore.Mvc, que possuem a mesma assinatura na maioria dos casos.
2. WHEN as Views forem migradas, THE Processo_de_Migracao SHALL substituir `@Scripts.Render("~/bundles/...")` e `@Styles.Render("~/Content/...")` do Bundling_Legado por referencias diretas aos arquivos estaticos via `<script src="...">` e `<link href="...">`, ou por uma solucao de bundling compativel com ASP.NET Core (como WebOptimizer ou bundleconfig.json).
3. WHEN os assets estaticos forem migrados, THE Processo_de_Migracao SHALL mover os arquivos de Content/ e Scripts/ para a pasta wwwroot/ e configurar `app.UseStaticFiles()` no pipeline.
4. WHEN as Views forem migradas, THE Processo_de_Migracao SHALL atualizar o _ViewImports.cshtml para referenciar os Tag Helpers do ASP.NET Core (`@addTagHelper *, Microsoft.AspNetCore.Mvc.TagHelpers`).
5. WHEN as Views forem migradas, THE Processo_de_Migracao SHALL manter a estrutura de pastas Views/ (incluindo Areas/Admin/Views/) e o _ViewStart.cshtml sem alteracoes estruturais.

### Requisito 12: Migracao do Projeto Web - Integracao AWS (SSM, S3, Rekognition, CloudWatch)

**User Story:** Como desenvolvedor, quero que as integracoes com servicos AWS continuem funcionando apos a migracao, para que o modo "aws" da aplicacao nao quebre.

#### Criterios de Aceitacao

1. WHEN as integracoes AWS forem migradas, THE Processo_de_Migracao SHALL atualizar os pacotes AWSSDK.SimpleSystemsManagement, AWSSDK.S3, AWSSDK.Rekognition e AWSSDK.CloudWatchLogs para versoes compativeis com Target_Framework.
2. WHEN as integracoes AWS forem migradas, THE Processo_de_Migracao SHALL manter a mesma logica de ConfigurationSetup que carrega parametros do SSM Parameter Store.
3. THE Processo_de_Migracao SHALL manter o padrao de servicos condicionais (local vs aws) para FileService, ImageValidationService, Authentication, Database e LoggingService.

### Requisito 13: Atualizacao do Dockerfile e Instrucoes de Execucao Local

**User Story:** Como desenvolvedor, quero que o Dockerfile e as instrucoes de execucao local sejam atualizados para .NET 8+, para que eu consiga compilar e executar a aplicacao no novo framework.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL atualizar o Dockerfile para usar imagens base do .NET 8+ (`mcr.microsoft.com/dotnet/sdk:8.0` e `mcr.microsoft.com/dotnet/aspnet:8.0`) em vez das imagens do .NET Framework 4.8.
2. WHEN o Dockerfile for atualizado, THE Processo_de_Migracao SHALL substituir os comandos `nuget restore` e `msbuild` por `dotnet restore` e `dotnet publish`.
3. WHEN o Dockerfile for atualizado, THE Processo_de_Migracao SHALL usar imagens Linux em vez de Windows Server Core, pois o ASP.NET Core e cross-platform.
4. THE Processo_de_Migracao SHALL atualizar o LOCAL_EXECUTION_GUIDE.md com instrucoes para compilar via `dotnet build` e executar via `dotnet run`, removendo a dependencia de Visual Studio/IIS Express/Windows.
5. WHEN as instrucoes forem atualizadas, THE Processo_de_Migracao SHALL documentar que a aplicacao agora roda em Windows, Linux e macOS.

### Requisito 14: Atualizacao do Projeto CDK

**User Story:** Como desenvolvedor, quero que o projeto CDK seja atualizado para referenciar o novo Dockerfile e configuracoes do .NET 8+, para que o deploy continue funcionando.

#### Criterios de Aceitacao

1. WHEN o Projeto_Cdk for atualizado, THE Processo_de_Migracao SHALL atualizar o TargetFramework de net6.0 para Target_Framework para manter consistencia na solution.
2. WHEN o Projeto_Cdk for atualizado, THE Processo_de_Migracao SHALL verificar que as referencias ao Dockerfile e configuracoes de ECS/Fargate sao compativeis com containers Linux.
3. WHEN o Projeto_Cdk for atualizado, THE Processo_de_Migracao SHALL remover a dependencia de Windows Containers no deploy, pois a aplicacao migrada roda em Linux.

### Requisito 15: Documentacao de Riscos e Quebras de Comportamento

**User Story:** Como desenvolvedor, quero uma lista documentada de riscos e potenciais quebras de comportamento, para que eu possa planejar testes de regressao adequados.

#### Criterios de Aceitacao

1. THE Documentacao SHALL listar todas as diferencas de comportamento conhecidas entre ASP.NET MVC 5 e ASP.NET Core MVC que podem afetar a aplicacao (ex: model binding, validacao, serialization, routing).
2. THE Documentacao SHALL identificar riscos relacionados a migracao do Entity Framework 6 para EF Core, incluindo diferencas no lazy loading, change tracking e inicializacao de banco.
3. THE Documentacao SHALL identificar riscos relacionados a migracao da autenticacao OWIN para ASP.NET Core, incluindo diferencas no gerenciamento de cookies e fluxo OpenID Connect.
4. THE Documentacao SHALL identificar riscos relacionados a remocao de HttpContext.Current, que e usado no LocalAuthenticationMiddleware e em outros pontos da aplicacao.
5. THE Documentacao SHALL recomendar testes manuais minimos para validar cada area funcional apos a migracao (navegacao, busca, carrinho, checkout, ofertas, admin).

### Requisito 16: Garantia de Migracao Incremental

**User Story:** Como desenvolvedor, quero que a migracao siga uma ordem incremental validavel, para que eu possa verificar cada etapa antes de prosseguir.

#### Criterios de Aceitacao

1. THE Processo_de_Migracao SHALL seguir a ordem: Projeto_Common (verificar, sem alteracao) -> Projeto_Domain -> Projeto_Data -> Projeto_Web.
2. WHEN cada projeto for migrado, THE Processo_de_Migracao SHALL garantir que o projeto compila isoladamente com `dotnet build` antes de prosseguir para o proximo.
3. THE Processo_de_Migracao SHALL manter a solution (.sln) compilavel a cada etapa, sem quebrar projetos que ainda nao foram migrados, usando multi-targeting se necessario durante a transicao.
4. IF um projeto migrado depender de um projeto ainda nao migrado, THEN THE Processo_de_Migracao SHALL usar multi-targeting temporario (ex: `<TargetFrameworks>net8.0;net48</TargetFrameworks>`) ate que todos os projetos estejam migrados.
