using BobsBookstoreClassic.Data;
using Bookstore.Common;
using NLog;
using NLog.AWS.Logger;
using NLog.Config;
using NLog.Targets;
using NLog.Web;

namespace Bookstore.Web
{
    public static class LoggingSetup
    {
        /// <summary>
        /// Configures NLog integration with ASP.NET Core via NLog.Web.AspNetCore.
        /// Call builder.Host.UseNLog() in Program.cs to wire up the integration,
        /// then call this method after BookstoreConfiguration is initialized
        /// to set up the appropriate logging target.
        /// </summary>
        public static void ConfigureLogging()
        {
            var config = new LoggingConfiguration();

            Target loggingTarget;

            if (BookstoreConfiguration.GetSetting("Services/LoggingService") == "aws")
            {
                loggingTarget = new AWSTarget { LogGroup = Constants.AppName };
            }
            else
            {
                loggingTarget = new DebuggerTarget();
            }

            config.AddTarget("aws", loggingTarget);
            config.LoggingRules.Add(new LoggingRule("*", NLog.LogLevel.Info, loggingTarget));

            LogManager.Configuration = config;
        }
    }
}
