// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.Security
{
    using System;
    using System.Collections.Concurrent;
    using System.Collections.Generic;
    using System.Globalization;
    using System.IO;
    using System.Text;
    using System.Web;

    using DotNetNuke.Abstractions.Logging;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Services.Log.EventLog;

    using Newtonsoft.Json.Linq;

    /// <summary>
    /// MRK Platform (Eliaweb, compliance item G10): same-origin endpoint for Content Security Policy violation reports,
    /// so a site can watch a clean Report-Only week before it switches CSP to enforce.
    /// </summary>
    /// <remarks>
    /// Browsers post to <see cref="Path"/> (named "mrk-csp" in the Reporting-Endpoints header, "report-to mrk-csp" in the policy).
    /// Each distinct violation (directive + blocked host + page path) is written once per hour to the DNN Admin Log as an
    /// "Admin Alert" titled "MRK CSP report", with a repeat count. No personal data is kept: query strings and fragments are
    /// removed, blocked addresses are cut to scheme and host, and no IP address, user, cookie or user agent is stored.
    /// Limits: 16 KB per report, 30 reports a minute per address, 300 a minute in all, 500 distinct violations tracked.
    /// web.config appSetting DisableMrkCspReports = true turns the endpoint off (it then answers 404).
    /// </remarks>
    public static class MrkCspReports
    {
        /// <summary>The endpoint path, relative to the application root.</summary>
        public const string Path = "/API/MrkCspReport";

        /// <summary>The name of the endpoint in the Reporting-Endpoints header.</summary>
        public const string EndpointName = "mrk-csp";

        private const int MaxBodyBytes = 16 * 1024;
        private const int MaxPerAddressPerMinute = 30;
        private const int MaxPerMinute = 300;
        private const int MaxTracked = 500;

        private static readonly char[] KeywordStops = { ':', ' ', '?', '#', '/' };
        private static readonly ConcurrentDictionary<string, int> AddressCounts = new ConcurrentDictionary<string, int>(StringComparer.Ordinal);
        private static readonly ConcurrentDictionary<string, Seen> Violations = new ConcurrentDictionary<string, Seen>(StringComparer.Ordinal);
        private static readonly object MinuteLock = new object();
        private static long currentMinute;
        private static int totalThisMinute;

        /// <summary>Handles the request when it is a CSP report; otherwise does nothing.</summary>
        /// <param name="app">The current application.</param>
        /// <returns><see langword="true"/> when the request was answered here.</returns>
        public static bool TryHandle(HttpApplication app)
        {
            if (app == null || app.Request == null)
            {
                return false;
            }

            var request = app.Request;
            string appPath = request.ApplicationPath == null ? string.Empty : request.ApplicationPath.TrimEnd('/');
            if (!string.Equals(request.Url.AbsolutePath, appPath + Path, StringComparison.OrdinalIgnoreCase))
            {
                return false;
            }

            var response = app.Response;
            response.Cache.SetCacheability(HttpCacheability.NoCache);
            bool disabled;
            if (bool.TryParse(Config.GetSetting("DisableMrkCspReports"), out disabled) && disabled)
            {
                response.StatusCode = 404;
            }
            else if (!string.Equals(request.HttpMethod, "POST", StringComparison.OrdinalIgnoreCase))
            {
                response.StatusCode = 405;
                response.AppendHeader("Allow", "POST");
            }
            else if (request.ContentLength > MaxBodyBytes)
            {
                response.StatusCode = 413;
            }
            else if (!Allow(request.UserHostAddress ?? string.Empty))
            {
                response.StatusCode = 429;
            }
            else
            {
                try
                {
                    string body;
                    using (var reader = new StreamReader(request.InputStream, Encoding.UTF8))
                    {
                        var buffer = new char[MaxBodyBytes];
                        int read = reader.ReadBlock(buffer, 0, buffer.Length);
                        body = new string(buffer, 0, read);
                    }

                    foreach (var report in Parse(body))
                    {
                        Record(report, request.Url.Host);
                    }
                }
                catch (Exception ex)
                {
                    System.Diagnostics.Trace.TraceWarning("MRK CSP report ignored: " + ex.Message);
                }

                response.StatusCode = 204;
            }

            app.CompleteRequest();
            return true;
        }

        /// <summary>Reduces an address to what is safe to keep: no query, no fragment, no user info.</summary>
        /// <param name="value">The address from the report.</param>
        /// <param name="hostOnly">Keep only scheme and host.</param>
        /// <returns>The cleaned value.</returns>
        public static string Clean(string value, bool hostOnly)
        {
            if (string.IsNullOrWhiteSpace(value))
            {
                return string.Empty;
            }

            value = value.Trim();
            Uri uri;
            if (!Uri.TryCreate(value, UriKind.Absolute, out uri) || (uri.Scheme != Uri.UriSchemeHttp && uri.Scheme != Uri.UriSchemeHttps && uri.Scheme != "wss" && uri.Scheme != "ws"))
            {
                // Keywords such as inline, eval, data, blob, self: keep the first word only.
                int cut = value.IndexOfAny(KeywordStops);
                string word = cut > 0 ? value.Substring(0, cut) : value;
                return word.Length > 40 ? word.Substring(0, 40) : word;
            }

            string origin = uri.Scheme + "://" + uri.Host + (uri.IsDefaultPort ? string.Empty : ":" + uri.Port.ToString(CultureInfo.InvariantCulture));
            if (hostOnly)
            {
                return origin;
            }

            string path = uri.AbsolutePath;
            return origin + (path.Length > 200 ? path.Substring(0, 200) : path);
        }

        private static bool Allow(string address)
        {
            long minute = DateTime.UtcNow.Ticks / TimeSpan.TicksPerMinute;
            lock (MinuteLock)
            {
                if (minute != currentMinute)
                {
                    currentMinute = minute;
                    totalThisMinute = 0;
                    AddressCounts.Clear();
                }

                if (totalThisMinute >= MaxPerMinute)
                {
                    return false;
                }

                totalThisMinute++;
            }

            return AddressCounts.AddOrUpdate(address, 1, (k, n) => n + 1) <= MaxPerAddressPerMinute;
        }

        private static List<Report> Parse(string body)
        {
            var list = new List<Report>();
            if (string.IsNullOrWhiteSpace(body))
            {
                return list;
            }

            var token = JToken.Parse(body);
            if (token is JArray array)
            {
                // application/reports+json (Reporting API, report-to).
                foreach (var item in array)
                {
                    if (item is JObject entry && string.Equals((string)entry["type"], "csp-violation", StringComparison.OrdinalIgnoreCase) && entry["body"] is JObject b)
                    {
                        list.Add(new Report((string)b["effectiveDirective"] ?? (string)b["violatedDirective"], (string)b["blockedURL"], (string)b["documentURL"] ?? (string)entry["url"], (string)b["sourceFile"], (string)b["disposition"]));
                    }

                    if (list.Count >= 20)
                    {
                        break;
                    }
                }
            }
            else if (token is JObject obj && obj["csp-report"] is JObject r)
            {
                // application/csp-report (report-uri).
                list.Add(new Report((string)r["effective-directive"] ?? (string)r["violated-directive"], (string)r["blocked-uri"], (string)r["document-uri"], (string)r["source-file"], (string)r["disposition"]));
            }

            return list;
        }

        private static void Record(Report report, string site)
        {
            string directive = Clean(report.Directive, false);
            string blocked = Clean(report.Blocked, true);
            string page = Clean(report.Document, false);
            if (directive.Length == 0)
            {
                return;
            }

            string key = directive + "|" + blocked + "|" + page;
            var now = DateTime.UtcNow;
            if (!Violations.ContainsKey(key) && Violations.Count >= MaxTracked)
            {
                foreach (var old in Violations)
                {
                    if (now - old.Value.LoggedUtc > TimeSpan.FromHours(1))
                    {
                        Seen removed;
                        Violations.TryRemove(old.Key, out removed);
                    }
                }

                if (Violations.Count >= MaxTracked)
                {
                    return;
                }
            }

            var seen = Violations.GetOrAdd(key, k => new Seen());
            int repeats;
            lock (seen)
            {
                seen.Count++;
                if (seen.LoggedUtc != DateTime.MinValue && now - seen.LoggedUtc < TimeSpan.FromHours(1))
                {
                    return;
                }

                repeats = seen.Count;
                seen.Count = 0;
                seen.LoggedUtc = now;
            }

            var log = new LogInfo { LogTypeKey = nameof(EventLogType.ADMIN_ALERT) };
            log.AddProperty("Title", "MRK CSP report");
            log.AddProperty("Site", site ?? string.Empty);
            log.AddProperty("Directive", directive);
            log.AddProperty("Blocked", blocked);
            log.AddProperty("Page", page);
            log.AddProperty("Source", Clean(report.Source, false));
            log.AddProperty("Mode", Clean(report.Disposition, true));
            log.AddProperty("Reports in this hour", repeats.ToString(CultureInfo.InvariantCulture));
            LogController.Instance.AddLog(log);
        }

        private sealed class Seen
        {
            public int Count { get; set; }

            public DateTime LoggedUtc { get; set; } = DateTime.MinValue;
        }

        private sealed class Report
        {
            public Report(string directive, string blocked, string document, string source, string disposition)
            {
                this.Directive = directive;
                this.Blocked = blocked;
                this.Document = document;
                this.Source = source;
                this.Disposition = disposition;
            }

            public string Directive { get; }

            public string Blocked { get; }

            public string Document { get; }

            public string Source { get; }

            public string Disposition { get; }
        }
    }
}
