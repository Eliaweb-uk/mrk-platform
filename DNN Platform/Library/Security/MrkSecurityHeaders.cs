// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.Security
{
    using System;
    using System.Web;

    using DotNetNuke.Abstractions.Application;
    using DotNetNuke.Common;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Entities.Portals;

    using Microsoft.Extensions.DependencyInjection;

    /// <summary>
    /// MRK Platform (Eliaweb, GDPR Art. 32, compliance item G10): adds HTTP Strict Transport Security and Permissions-Policy to page responses.
    /// CSP is handled by DNN's own Content Security Policy feature (MRK default: Report-Only).
    /// </summary>
    /// <remarks>
    /// Site (portal) settings, all optional:
    /// MrkHsts = True/False (default True; only sent over HTTPS or SSL offload),
    /// MrkHstsMaxAge = seconds (default 31536000), MrkHstsIncludeSubDomains = True/False (default True),
    /// MrkHstsPreload = True/False (default False),
    /// MrkPermissionsPolicy = header value, or OFF to send none (default <see cref="DefaultPermissionsPolicy"/>).
    /// web.config appSetting DisableMrkSecurityHeaders = true turns both off for the whole install.
    /// Cookies: over HTTPS every server-set cookie gets the Secure flag and SameSite=Lax when it has no SameSite
    /// of its own (<see cref="SecureCookies"/>); tied to MrkHsts, so plain-HTTP test sites are never affected.
    /// </remarks>
    public static class MrkSecurityHeaders
    {
        /// <summary>The default Permissions-Policy: own site may use camera, microphone, location and payment (Stripe); the rest is blocked.</summary>
        public const string DefaultPermissionsPolicy = "camera=(self), microphone=(self), geolocation=(self), payment=(self \"https://js.stripe.com\"), usb=(), browsing-topics=()";

        /// <summary>One year, the usual HSTS value.</summary>
        public const int DefaultHstsMaxAge = 31536000;

        private const string SecureCookiesItemKey = "MrkSecureCookies";

        /// <summary>Adds the headers to a page response.</summary>
        /// <param name="context">The current request.</param>
        /// <param name="portalId">The site (portal) id.</param>
        public static void Apply(HttpContextBase context, int portalId)
        {
            if (context == null || context.Response == null || context.Request == null)
            {
                return;
            }

            bool disabled;
            if (bool.TryParse(Config.GetSetting("DisableMrkSecurityHeaders"), out disabled) && disabled)
            {
                return;
            }

            var portalController = Globals.GetCurrentServiceProvider().GetRequiredService<IPortalController>();
            var response = context.Response;

            string hsts = BuildHsts(portalController, portalId, UrlUtils.IsSecureConnectionOrSslOffload(Globals.GetCurrentServiceProvider().GetRequiredService<IHostSettingsService>(), context.Request));
            if (!string.IsNullOrEmpty(hsts))
            {
                response.Headers.Remove("Strict-Transport-Security");
                response.AppendHeader("Strict-Transport-Security", hsts);
            }

            string permissions = PortalController.GetPortalSetting(portalController, "MrkPermissionsPolicy", portalId, DefaultPermissionsPolicy);
            if (!string.IsNullOrWhiteSpace(permissions) && !string.Equals(permissions.Trim(), "OFF", StringComparison.OrdinalIgnoreCase))
            {
                response.Headers.Remove("Permissions-Policy");
                response.AppendHeader("Permissions-Policy", permissions.Trim());
            }
        }

        /// <summary>Decides once per request, while the request's services are still alive, whether cookies must be made Secure.</summary>
        /// <param name="context">The current request.</param>
        /// <remarks>True only over HTTPS or DNN SSL offload, when MrkHsts is not False and DisableMrkSecurityHeaders is not true.</remarks>
        public static void PrepareSecureCookies(HttpContextBase context)
        {
            if (context == null || context.Request == null || context.Items == null)
            {
                return;
            }

            context.Items[SecureCookiesItemKey] = ShouldSecureCookies(context);
        }

        /// <summary>
        /// Marks every cookie of this response Secure (and SameSite=Lax when none was chosen) when the request came
        /// over HTTPS or SSL offload and the site keeps HSTS on. Called at the end of each request.
        /// </summary>
        /// <param name="context">The current request.</param>
        public static void SecureCookies(HttpContextBase context)
        {
            if (context == null || context.Response == null || context.Items == null || context.Response.HeadersWritten)
            {
                return;
            }

            // Decided earlier by PrepareSecureCookies: at EndRequest the request's service scope is already disposed.
            if (!(context.Items[SecureCookiesItemKey] is bool secure) || !secure)
            {
                return;
            }

            var cookies = context.Response.Cookies;
            if (cookies == null || cookies.Count == 0)
            {
                return;
            }

            for (int i = 0; i < cookies.Count; i++)
            {
                HttpCookie cookie = cookies[i];
                if (cookie == null)
                {
                    continue;
                }

                cookie.Secure = true;

                // -1 = not set by the code that wrote the cookie (.NET 4.7.2+ "unspecified").
                if ((int)cookie.SameSite == -1)
                {
                    cookie.SameSite = SameSiteMode.Lax;
                }
            }
        }

        /// <summary>Builds the Strict-Transport-Security value, or null when it must not be sent.</summary>
        /// <param name="portalController">The portal controller.</param>
        /// <param name="portalId">The site (portal) id.</param>
        /// <param name="secure">Whether the request came over HTTPS (or SSL offload).</param>
        /// <returns>The header value or null.</returns>
        public static string BuildHsts(IPortalController portalController, int portalId, bool secure)
        {
            // Browsers ignore HSTS sent over plain HTTP (RFC 6797 8.1), and a local HTTP test site must never get it.
            if (!secure || !PortalController.GetPortalSettingAsBoolean(portalController, "MrkHsts", portalId, true))
            {
                return null;
            }

            int maxAge;
            string text = PortalController.GetPortalSetting(portalController, "MrkHstsMaxAge", portalId, string.Empty);
            if (!int.TryParse(text, System.Globalization.NumberStyles.Integer, System.Globalization.CultureInfo.InvariantCulture, out maxAge) || maxAge < 0)
            {
                maxAge = DefaultHstsMaxAge;
            }

            string value = "max-age=" + maxAge.ToString(System.Globalization.CultureInfo.InvariantCulture);
            if (PortalController.GetPortalSettingAsBoolean(portalController, "MrkHstsIncludeSubDomains", portalId, true))
            {
                value += "; includeSubDomains";
            }

            if (PortalController.GetPortalSettingAsBoolean(portalController, "MrkHstsPreload", portalId, false))
            {
                value += "; preload";
            }

            return value;
        }

        private static bool ShouldSecureCookies(HttpContextBase context)
        {
            bool disabled;
            if (bool.TryParse(Config.GetSetting("DisableMrkSecurityHeaders"), out disabled) && disabled)
            {
                return false;
            }

            var services = Globals.GetCurrentServiceProvider();
            if (!UrlUtils.IsSecureConnectionOrSslOffload(services.GetRequiredService<IHostSettingsService>(), context.Request))
            {
                return false;
            }

            var portalSettings = PortalSettings.Current;
            return portalSettings == null || portalSettings.PortalId < 0 ||
                PortalController.GetPortalSettingAsBoolean(services.GetRequiredService<IPortalController>(), "MrkHsts", portalSettings.PortalId, true);
        }
    }
}
