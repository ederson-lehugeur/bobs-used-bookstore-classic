using System;
using System.Collections.Generic;
using Microsoft.Extensions.Configuration;

namespace BobsBookstoreClassic.Data
{
    public sealed class BookstoreConfiguration
    {
        private static BookstoreConfiguration _instance;

        private readonly Dictionary<string, string> _appSettings = new Dictionary<string, string>();
        private readonly Dictionary<string, string> _connectionStrings = new Dictionary<string, string>();

        public BookstoreConfiguration(IConfiguration configuration)
        {
            foreach (var kvp in configuration.GetSection("AppSettings").GetChildren())
            {
                _appSettings[kvp.Key] = kvp.Value;

                var envValue = Environment.GetEnvironmentVariable(kvp.Key);
                if (envValue != null)
                {
                    _appSettings[kvp.Key] = envValue;
                }
            }

            foreach (var cs in configuration.GetSection("ConnectionStrings").GetChildren())
            {
                _connectionStrings[cs.Key] = cs.Value;
            }

            _instance = this;
        }

        public static void AddSetting(string key, string value)
        {
            _instance._appSettings[key] = value;
        }

        public static string GetSetting(string key)
        {
            return _instance._appSettings[key];
        }

        public static T GetSetting<T>(string key)
        {
            var value = _instance._appSettings[key];
            return (T)Convert.ChangeType(value, typeof(T));
        }

        public static void AddConnectionString(string key, string value)
        {
            _instance._connectionStrings[key] = value;
        }

        public static string GetConnectionString(string key)
        {
            return _instance._connectionStrings[key];
        }
    }
}
