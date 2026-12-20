// Copyright (c) Eliaweb.co.uk and Mrkiani.com. Licensed under the MIT licence.
namespace Mrk.Security.Membership
{
    using System;
    using System.Collections.Concurrent;
    using System.Collections.Generic;
    using System.Diagnostics;
    using System.Globalization;
    using System.IO;
    using System.Net;
    using System.Reflection;
    using System.Security.Cryptography;
    using System.Text;

    /// <summary>
    /// Checks a new password against the Have I Been Pwned "Pwned Passwords" range API using k-anonymity:
    /// only the first 5 hex characters of the password's SHA-1 leave the server, with the Add-Padding header,
    /// and the match is done locally. Fail-open: when the API cannot be reached the password is allowed and a
    /// warning is written to the trace log (NIST SP 800-63B 3.1.1.2, NCSC password guidance).
    /// </summary>
    /// <remarks>
    /// Switches (both must be on, default on): web.config provider attribute breachedPasswordCheck="false",
    /// or DNN host setting MrkBreachedPasswordCheck = False.
    /// </remarks>
    public static class BreachedPasswordChecker
    {
        /// <summary>The DNN host setting that turns the check off when set to False.</summary>
        public const string HostSettingName = "MrkBreachedPasswordCheck";

        /// <summary>The English message shown when a password is found in a breach.</summary>
        public const string DefaultMessage = "This password has appeared in a data breach, please choose another.";

        private const string RangeUrl = "https://api.pwnedpasswords.com/range/";
        private const int MaxCachedPrefixes = 2000;
        private static readonly TimeSpan CacheLifetime = TimeSpan.FromMinutes(15);
        private static readonly TimeSpan HostSettingLifetime = TimeSpan.FromSeconds(60);
        private static readonly ConcurrentDictionary<string, CacheEntry> Cache = new ConcurrentDictionary<string, CacheEntry>(StringComparer.Ordinal);
        private static readonly object HostSettingLock = new object();
        private static bool hostSettingValue = true;
        private static DateTime hostSettingExpires = DateTime.MinValue;

        /// <summary>Gets or sets a value indicating whether the provider config allows the check (breachedPasswordCheck attribute).</summary>
        public static bool ConfigEnabled { get; set; } = true;

        /// <summary>Gets or sets the API timeout in milliseconds.</summary>
        public static int TimeoutMilliseconds { get; set; } = 3000;

        /// <summary>Gets the last error text when the API could not be reached, or null.</summary>
        public static string LastError { get; private set; }

        /// <summary>Gets a value indicating whether the check is switched on (config attribute and host setting).</summary>
        public static bool IsActive => ConfigEnabled && ReadHostSetting();

        /// <summary>Returns true when the check is on and the password is in a known breach. Fail-open on errors.</summary>
        /// <param name="password">The candidate password.</param>
        /// <returns>True when the password was found in a breach.</returns>
        public static bool IsBreached(string password) => IsActive && Check(password) == true;

        /// <summary>Looks the password up, ignoring the on/off switches.</summary>
        /// <param name="password">The candidate password.</param>
        /// <returns>True = found in a breach, false = not found, null = the API could not be reached.</returns>
        public static bool? Check(string password)
        {
            if (string.IsNullOrEmpty(password))
            {
                return false;
            }

            string hex;
            using (var sha1 = SHA1.Create())
            {
                hex = ToHex(sha1.ComputeHash(Encoding.UTF8.GetBytes(password)));
            }

            string prefix = hex.Substring(0, 5);
            string suffix = hex.Substring(5);

            CacheEntry entry;
            if (!Cache.TryGetValue(prefix, out entry) || entry.Expires < DateTime.UtcNow)
            {
                HashSet<string> suffixes = Download(prefix);
                if (suffixes == null)
                {
                    return null;
                }

                entry = new CacheEntry(suffixes, DateTime.UtcNow.Add(CacheLifetime));
                if (Cache.Count >= MaxCachedPrefixes)
                {
                    Cache.Clear();
                }

                Cache[prefix] = entry;
            }

            return entry.Suffixes.Contains(suffix);
        }

        private static HashSet<string> Download(string prefix)
        {
            try
            {
                if ((ServicePointManager.SecurityProtocol & SecurityProtocolType.Tls12) == 0 &&
                    ServicePointManager.SecurityProtocol != SecurityProtocolType.SystemDefault)
                {
                    ServicePointManager.SecurityProtocol |= SecurityProtocolType.Tls12;
                }

                var request = (HttpWebRequest)WebRequest.Create(RangeUrl + prefix);
                request.Method = "GET";
                request.Timeout = TimeoutMilliseconds;
                request.ReadWriteTimeout = TimeoutMilliseconds;
                request.UserAgent = "MRK-Platform-PasswordCheck";
                request.Headers["Add-Padding"] = "true";
                request.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate;

                var result = new HashSet<string>(StringComparer.Ordinal);
                using (var response = (HttpWebResponse)request.GetResponse())
                using (var reader = new StreamReader(response.GetResponseStream(), Encoding.ASCII))
                {
                    string line;
                    while ((line = reader.ReadLine()) != null)
                    {
                        int colon = line.IndexOf(':');
                        if (colon != 35)
                        {
                            continue;
                        }

                        // Padding rows carry a count of 0 and are not real breaches.
                        int count;
                        if (!int.TryParse(line.Substring(colon + 1).Trim(), NumberStyles.Integer, CultureInfo.InvariantCulture, out count) || count <= 0)
                        {
                            continue;
                        }

                        result.Add(line.Substring(0, colon).ToUpperInvariant());
                    }
                }

                LastError = null;
                return result;
            }
            catch (Exception ex)
            {
                LastError = ex.GetType().Name + ": " + ex.Message;
                Trace.TraceWarning("MRK breached-password check skipped (fail-open): " + LastError);
                return null;
            }
        }

        private static bool ReadHostSetting()
        {
            if (DateTime.UtcNow < hostSettingExpires)
            {
                return hostSettingValue;
            }

            lock (HostSettingLock)
            {
                bool value = true;
                try
                {
                    // DNN's HostController, found by reflection so this assembly has no DNN reference.
                    Type type = Type.GetType("DotNetNuke.Entities.Controllers.HostController, DotNetNuke", false);
                    // HostController declares its own static Instance and also inherits one from ComponentBase,
                    // so ask for the declared one first to avoid an ambiguous match.
                    PropertyInfo instanceProperty = type?.GetProperty("Instance", BindingFlags.Public | BindingFlags.Static | BindingFlags.DeclaredOnly)
                        ?? type?.BaseType?.GetProperty("Instance", BindingFlags.Public | BindingFlags.Static);
                    object instance = instanceProperty?.GetValue(null, null);
                    MethodInfo getString = instance?.GetType().GetMethod("GetString", new[] { typeof(string), typeof(string) });
                    if (getString != null)
                    {
                        var text = getString.Invoke(instance, new object[] { HostSettingName, "True" }) as string;
                        bool parsed;
                        if (!string.IsNullOrWhiteSpace(text) && bool.TryParse(text.Trim(), out parsed))
                        {
                            value = parsed;
                        }
                        else if (string.Equals(text?.Trim(), "N", StringComparison.OrdinalIgnoreCase) || text?.Trim() == "0")
                        {
                            value = false;
                        }
                    }
                }
                catch (Exception ex)
                {
                    Trace.TraceWarning("MRK breached-password check: host setting not readable, using default (on). " + ex.Message);
                }

                hostSettingValue = value;
                hostSettingExpires = DateTime.UtcNow.Add(HostSettingLifetime);
                return value;
            }
        }

        private static string ToHex(byte[] bytes)
        {
            var sb = new StringBuilder(bytes.Length * 2);
            foreach (byte b in bytes)
            {
                sb.Append(b.ToString("X2", CultureInfo.InvariantCulture));
            }

            return sb.ToString();
        }

        private sealed class CacheEntry
        {
            public CacheEntry(HashSet<string> suffixes, DateTime expires)
            {
                this.Suffixes = suffixes;
                this.Expires = expires;
            }

            public HashSet<string> Suffixes { get; }

            public DateTime Expires { get; }
        }
    }
}
