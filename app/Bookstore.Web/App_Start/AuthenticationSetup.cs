using System.Security.Claims;
using System.Threading.Tasks;
using BobsBookstoreClassic.Data;
using Bookstore.Domain.Customers;
using Bookstore.Web.Helpers;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authentication.OpenIdConnect;
using Microsoft.AspNetCore.Builder;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.IdentityModel.Protocols.OpenIdConnect;
using Microsoft.IdentityModel.Tokens;

namespace Bookstore.Web
{
    public static class AuthenticationConfig
    {
        public static void ConfigureAuthentication(WebApplicationBuilder builder)
        {
            if (BookstoreConfiguration.GetSetting("Services/Authentication") == "aws")
            {
                ConfigureCognitoAuthentication(builder);
            }
            // Local authentication is handled via LocalAuthenticationMiddleware in the pipeline
        }

        private static void ConfigureCognitoAuthentication(WebApplicationBuilder builder)
        {
            builder.Services.AddAuthentication(options =>
            {
                options.DefaultScheme = CookieAuthenticationDefaults.AuthenticationScheme;
                options.DefaultChallengeScheme = OpenIdConnectDefaults.AuthenticationScheme;
            })
            .AddCookie()
            .AddOpenIdConnect(options =>
            {
                options.ClientId = BookstoreConfiguration.GetSetting("Authentication/Cognito/LocalClientId");
                options.MetadataAddress = BookstoreConfiguration.GetSetting("Authentication/Cognito/MetadataAddress");
                options.ResponseType = OpenIdConnectResponseType.Code;
                options.Scope.Clear();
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
                    OnRedirectToIdentityProvider = ctx =>
                    {
                        var redirectUri = $"{ctx.Request.Scheme}://{ctx.Request.Host}/signin-oidc";
                        ctx.ProtocolMessage.RedirectUri = redirectUri;
                        return Task.CompletedTask;
                    },
                    OnAuthorizationCodeReceived = ctx =>
                    {
                        var redirectUri = $"{ctx.Request.Scheme}://{ctx.Request.Host}/signin-oidc";
                        ctx.TokenEndpointRequest.RedirectUri = redirectUri;
                        return Task.CompletedTask;
                    },
                    OnTokenValidated = async ctx =>
                    {
                        var service = ctx.HttpContext.RequestServices.GetRequiredService<ICustomerService>();
                        var identity = (ClaimsIdentity)ctx.Principal!.Identity!;

                        var dto = new CreateOrUpdateCustomerDto(
                            identity.GetSub() ?? string.Empty,
                            identity.Name ?? string.Empty,
                            identity.FindFirst(y => y.Type.Contains("givenname"))?.Value ?? string.Empty,
                            identity.FindFirst(y => y.Type.Contains("surname"))?.Value ?? string.Empty);

                        await service.CreateOrUpdateCustomerAsync(dto);
                    }
                };
            });
        }
    }
}
