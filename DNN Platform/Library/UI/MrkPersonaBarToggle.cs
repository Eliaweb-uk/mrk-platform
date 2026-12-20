// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.UI
{
    using System;
    using System.Globalization;
    using System.Text.RegularExpressions;
    using System.Web;
    using System.Web.UI;
    using System.Web.UI.HtmlControls;

    using DotNetNuke.Abstractions.Application;
    using DotNetNuke.Common;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Entities.Users;
    using DotNetNuke.Framework;
    using DotNetNuke.Security.Permissions;
    using DotNetNuke.Services.Personalization;

    using Microsoft.Extensions.DependencyInjection;

    /// <summary>
    /// MRK Platform (Eliaweb): a show/hide button for DNN's Persona Bar on every site, whatever its theme (ported from the
    /// MRKeliawebModern Skin 2.37.6 button, which steps aside when <c>window.MRKPlatformPbt</c> is true).
    /// </summary>
    /// <remarks>
    /// Three states: shown (default), hidden for this sign-in (forgotten at log out and at the next sign-in, cookie ew-pbl) and
    /// hidden always (the user's DNN profile, <see cref="ProfileContainer"/>:<see cref="ProfileKey"/>; the Skin's earlier
    /// MRKeliawebModern:pbHidden is read as the starting value). Visitors get nothing, not even CSS. Script:
    /// DesktopModules/admin/Dnn.PersonaBar/scripts/mrk-pbt.js. Off: site setting MrkPersonaBarToggle = False, or web.config
    /// appSetting DisableMrkPersonaBarToggle = true. For site admins it also makes sure the Persona Bar "Eliaweb" group exists
    /// (Dnn.PersonaBar.Mrk.Components.MrkEliawebMenu, which does nothing after its first run per site).
    /// </remarks>
    public static class MrkPersonaBarToggle
    {
        /// <summary>The profile naming container for "hidden always".</summary>
        public const string ProfileContainer = "MRKPlatform";

        /// <summary>The profile key for "hidden always" ("1" hidden always, "0" shown).</summary>
        public const string ProfileKey = "pbHidden";

        /// <summary>The Skin's earlier profile naming container, read when the platform has no value yet.</summary>
        public const string LegacyContainer = "MRKeliawebModern";

        private const string MarkCookie = "ew-pbl";
        private const string StyleId = "MrkPbtCss";
        private const string Css =
            "html.mrk-pb-off:not(.mrk-pb-peek) body{margin-inline:0!important;--ew-pb:0px!important}"
            + "html.mrk-pbt-on #personaBar-iframe{transition:translate .18s cubic-bezier(.2,.8,.2,1),visibility 0s}"
            + "html.mrk-pb-off:not(.mrk-pb-peek) #personaBar-iframe{visibility:hidden!important;pointer-events:none!important;translate:-100% 0;transition:translate .18s cubic-bezier(.2,.8,.2,1),visibility 0s linear .18s}"
            + "html.mrk-pb-off:not(.mrk-pb-peek)[data-mrk-pb-side=right] #personaBar-iframe{translate:100% 0}"
            + "html.mrk-pb-off:not(.mrk-pb-peek) .personabar-placeholder{display:none!important}"
            + ".mrk-pbt{all:unset;box-sizing:border-box;position:fixed;z-index:10000000;inset-block-start:var(--mrk-pbt-y,50vh);inline-size:44px;block-size:44px;display:flex;align-items:center;justify-content:center;cursor:pointer;-webkit-tap-highlight-color:transparent;touch-action:manipulation;-webkit-user-select:none;user-select:none;-webkit-touch-callout:none;transition:inset-inline-start .18s cubic-bezier(.2,.8,.2,1),inset-inline-end .18s cubic-bezier(.2,.8,.2,1),opacity .15s}"
            + ".mrk-pbt[data-edge=start]{inset-inline-start:var(--mrk-pbt-bx,18px)}"
            + ".mrk-pbt[data-edge=end]{inset-inline-end:var(--mrk-pbt-bx,18px)}"
            + ".mrk-pbt[data-side=left]{--mrk-pbt-safe:env(safe-area-inset-left,0px)}"
            + ".mrk-pbt[data-side=right]{--mrk-pbt-safe:env(safe-area-inset-right,0px)}"
            + ".mrk-pbt[hidden],.mrk-pbt-menu[hidden]{display:none}"
            + ".mrk-pbt.is-away{opacity:0;pointer-events:none}"
            + ".mrk-pbt i{box-sizing:border-box;position:relative;display:flex;align-items:center;justify-content:center;inline-size:26px;block-size:26px;border-radius:999px;background:var(--ew-surface,#fff);color:var(--ew-text,#1d2327);border:1px solid color-mix(in srgb,var(--ew-text,#1d2327) 24%,transparent);box-shadow:0 0 0 1px rgba(255,255,255,.22),0 2px 6px rgba(0,0,0,.28);transition:inline-size .18s,block-size .18s,background-color .15s}"
            + ".mrk-pbt svg{inline-size:14px;block-size:14px;fill:none;stroke:currentColor;stroke-width:2.4;stroke-linecap:round;stroke-linejoin:round;transition:rotate .18s}"
            + ".mrk-pbt[data-side=right] svg{scale:-1 1}"
            + ".mrk-pbt:hover i{background:color-mix(in srgb,var(--ew-brand,#2563eb) 14%,var(--ew-surface,#fff))}"
            + ".mrk-pbt:focus-visible i{outline:3px solid var(--ew-focus,var(--ew-brand,#2563eb));outline-offset:2px}"
            + ".mrk-pbt.is-off{z-index:89}"
            + ".mrk-pbt.is-off svg{rotate:180deg}"
            + ".mrk-pbt.is-off i{inline-size:20px;block-size:40px}"
            + ".mrk-pbt.is-off[data-edge=start]{inset-inline-start:var(--mrk-pbt-safe,0px);justify-content:flex-start}"
            + ".mrk-pbt.is-off[data-edge=end]{inset-inline-end:var(--mrk-pbt-safe,0px);justify-content:flex-end}"
            + ".mrk-pbt.is-off[data-edge=start] i{border-start-start-radius:0;border-end-start-radius:0;border-inline-start:0}"
            + ".mrk-pbt.is-off[data-edge=end] i{border-start-end-radius:0;border-end-end-radius:0;border-inline-end:0}"
            + ".mrk-pbt[data-state=always] i::after{content:'';position:absolute;inset-block-start:3px;inset-inline-end:3px;inline-size:6px;block-size:6px;border-radius:50%;background:var(--ew-accent,var(--ew-brand,#2563eb));box-shadow:0 0 0 1.5px var(--ew-surface,#fff)}"
            + ".mrk-pbt-menu{position:fixed;z-index:10000001;inset-block-start:var(--mrk-pbt-my,50vh);inline-size:max-content;min-inline-size:200px;max-inline-size:min(300px,calc(100vw - 24px));padding:6px;border-radius:14px;background:var(--ew-surface,#fff);color:var(--ew-text,#1d2327);border:1px solid color-mix(in srgb,var(--ew-text,#1d2327) 18%,transparent);box-shadow:0 12px 32px rgba(0,0,0,.28);font:14px/1.35 var(--ew-font,system-ui,sans-serif);text-align:start}"
            + ".mrk-pbt-menu[data-edge=start]{inset-inline-start:var(--mrk-pbt-mx,64px)}"
            + ".mrk-pbt-menu[data-edge=end]{inset-inline-end:var(--mrk-pbt-mx,64px)}"
            + ".mrk-pbt-menu b{display:block;padding:6px 10px 4px;font-size:12px;font-weight:600;opacity:.8}"
            + ".mrk-pbt-menu button{all:unset;box-sizing:border-box;display:flex;align-items:center;gap:10px;inline-size:100%;min-block-size:44px;padding:8px 10px;border-radius:10px;cursor:pointer;overflow-wrap:anywhere}"
            + ".mrk-pbt-menu button::before{content:'';flex:none;inline-size:16px;block-size:16px;border-radius:50%;border:2px solid currentColor;opacity:.55;box-sizing:border-box}"
            + ".mrk-pbt-menu button[aria-checked=true]::before{opacity:1;background:radial-gradient(currentColor 0 3px,transparent 3.5px)}"
            + ".mrk-pbt-menu button:hover,.mrk-pbt-menu button:focus-visible{background:color-mix(in srgb,var(--ew-brand,#2563eb) 12%,transparent)}"
            + ".mrk-pbt-menu button:focus-visible{outline:2px solid var(--ew-focus,var(--ew-brand,#2563eb));outline-offset:-2px}"
            + ".mrk-pbt-menu small{display:block;font-size:12px;opacity:.8}"
            + "@media (prefers-reduced-motion:reduce){html.mrk-pbt-on #personaBar-iframe,.mrk-pbt,.mrk-pbt i,.mrk-pbt svg{transition:none!important}}"
            + "@media print{.mrk-pbt,.mrk-pbt-menu{display:none!important}}";

        private static readonly Regex StampPattern = new Regex("^[a-f0-9]{16}$", RegexOptions.Compiled);
        private static readonly Type[] PortalIdArgument = { typeof(int) };
        private static System.Reflection.MethodInfo ensureMenu;

        /// <summary>Adds the CSS, the settings and the script to the page head when the current user sees the Persona Bar.</summary>
        /// <param name="page">The DNN page.</param>
        /// <param name="portalSettings">The current site.</param>
        public static void Register(Page page, PortalSettings portalSettings)
        {
            if (page == null || page.Header == null || portalSettings == null || page.Header.FindControl(StyleId) != null)
            {
                return;
            }

            var context = HttpContext.Current;
            if (context == null)
            {
                return;
            }

            var request = context.Request;
            var user = UserController.Instance.GetCurrentUserInfo();
            if (!request.IsAuthenticated || user == null || user.UserID < 0)
            {
                // Signed out: the sign-in mark goes (a response header only; nothing is added to the page).
                if (request.Cookies[MarkCookie] != null)
                {
                    context.Response.Cookies.Add(new HttpCookie(MarkCookie, string.Empty) { Path = "/", Expires = DateTime.UtcNow.AddDays(-2) });
                }

                return;
            }

            if (request.QueryString["dnnprintmode"] != null || request.QueryString["popUp"] == "true" || !SeesPersonaBar(user, portalSettings))
            {
                return;
            }

            if (user.IsSuperUser || user.IsInRole(portalSettings.AdministratorRoleName))
            {
                EnsureEliawebMenu(portalSettings.PortalId);
            }

            if (IsOff(portalSettings.PortalId))
            {
                return;
            }

            string uid = user.UserID.ToString(CultureInfo.InvariantCulture);
            string stamp = null;
            var mark = request.Cookies[MarkCookie];
            if (mark != null && mark.Value != null && mark.Value.StartsWith(uid + ".", StringComparison.Ordinal))
            {
                string s = mark.Value.Substring(uid.Length + 1);
                if (StampPattern.IsMatch(s))
                {
                    stamp = s;
                }
            }

            if (stamp == null)
            {
                // A new sign-in (or another user): a new mark, so "hidden for this sign-in" from an earlier sign-in no longer applies.
                stamp = Guid.NewGuid().ToString("N").Substring(0, 16);
                context.Response.Cookies.Add(new HttpCookie(MarkCookie, uid + "." + stamp) { Path = "/", Secure = request.IsSecureConnection, SameSite = SameSiteMode.Lax });
            }

            bool always = IsHiddenAlways(user.UserID, portalSettings.PortalId);
            ServicesFramework.Instance.RequestAjaxAntiForgerySupport();

            var style = new HtmlGenericControl("style") { ID = StyleId, InnerHtml = Css };
            string api = Globals.ApplicationPath + "/API/InternalServices/MrkPersonaBar/Mode";
            string lang = LanguageOf(portalSettings);
            string cfg = "{u:" + uid + ",p:" + portalSettings.PortalId.ToString(CultureInfo.InvariantCulture) + ",s:'" + stamp + "',m:'" + (always ? "always" : string.Empty)
                + "',api:'" + JsText(api) + "',lang:'" + lang + "'}";
            string version = Globals.GetCurrentServiceProvider().GetRequiredService<IHostSettings>().CrmVersion.ToString(CultureInfo.InvariantCulture);

            // Early in <head>, before any theme script: the flag tells the MRK Skin to leave the button to the platform.
            int at = Math.Min(IndexAfterMeta(page.Header), page.Header.Controls.Count);
            page.Header.Controls.AddAt(at, style);
            page.Header.Controls.AddAt(
                at + 1,
                new LiteralControl("<script>window.MRKPlatformPbt=true;(function(h,c){var m=c.m,k='ew-pbt:'+c.p+':'+c.u;try{var v=JSON.parse(localStorage.getItem(k)||'null');if(!m&&v&&v.m==='always')m='always';else if(!m&&v&&v.m==='session'&&v.s===c.s)m='session';else if(v&&v.m==='session'&&v.s!==c.s)localStorage.removeItem(k)}catch(e){}c.m0=m||'';window.MRKPbt=c;h.classList.add('mrk-pbt-on');if(m)h.classList.add('mrk-pb-off')})(document.documentElement," + cfg + ")</script>"));
            page.Header.Controls.AddAt(
                at + 2,
                new LiteralControl("<script src=\"" + HttpUtility.HtmlAttributeEncode(Globals.ApplicationPath + "/DesktopModules/admin/Dnn.PersonaBar/scripts/mrk-pbt.js?cdv=" + version) + "\" defer></script>"));
        }

        /// <summary>Reads "hidden always" for a user (the platform value, else the Skin's earlier value).</summary>
        /// <param name="userId">The user id.</param>
        /// <param name="portalId">The site id.</param>
        /// <returns><see langword="true"/> when the user chose "hidden always".</returns>
        public static bool IsHiddenAlways(int userId, int portalId)
        {
            try
            {
                var info = new PersonalizationController(null, null).LoadProfile(userId, portalId);
                string own = Convert.ToString(Personalization.GetProfile(info, ProfileContainer, ProfileKey), CultureInfo.InvariantCulture);
                if (own == "1" || own == "0")
                {
                    return own == "1";
                }

                return Convert.ToString(Personalization.GetProfile(info, LegacyContainer, ProfileKey), CultureInfo.InvariantCulture) == "1";
            }
            catch (Exception)
            {
                return false;
            }
        }

        /// <summary>Saves "hidden always" (or shown) for a user, in the platform key and in the Skin's earlier key.</summary>
        /// <param name="userId">The user id.</param>
        /// <param name="portalId">The site id.</param>
        /// <param name="always"><see langword="true"/> for hidden always, <see langword="false"/> for shown.</param>
        public static void SetHiddenAlways(int userId, int portalId, bool always)
        {
            var controller = new PersonalizationController(null, null);
            var info = controller.LoadProfile(userId, portalId);
            string value = always ? "1" : "0";
            Personalization.SetProfile(info, ProfileContainer, ProfileKey, value);
            Personalization.SetProfile(info, LegacyContainer, ProfileKey, always ? "1" : string.Empty);
            controller.SaveProfile(info);
        }

        private static void EnsureEliawebMenu(int portalId)
        {
            // The Persona Bar "Eliaweb" group lives in Dnn.PersonaBar.Extensions (this library cannot reference it).
            try
            {
                if (ensureMenu == null)
                {
                    var type = Type.GetType("Dnn.PersonaBar.Mrk.Components.MrkEliawebMenu, Dnn.PersonaBar.Extensions", false);
                    ensureMenu = type?.GetMethod("EnsureMenus", PortalIdArgument);
                    if (ensureMenu == null)
                    {
                        return;
                    }
                }

                ensureMenu.Invoke(null, new object[] { portalId });
            }
            catch (Exception ex)
            {
                DotNetNuke.Services.Exceptions.Exceptions.LogException(ex);
            }
        }

        private static bool IsOff(int portalId)
        {
            bool disabled;
            if (bool.TryParse(Config.GetSetting("DisableMrkPersonaBarToggle"), out disabled) && disabled)
            {
                return true;
            }

            bool on;
            return bool.TryParse(PortalController.GetPortalSetting("MrkPersonaBarToggle", portalId, "True"), out on) && !on;
        }

        private static bool SeesPersonaBar(UserInfo user, PortalSettings portalSettings)
        {
            if (user.IsSuperUser || user.IsInRole(portalSettings.AdministratorRoleName))
            {
                return true;
            }

            try
            {
                return TabPermissionController.CanAddContentToPage() || TabPermissionController.CanAdminPage() || TabPermissionController.CanManagePage();
            }
            catch (Exception)
            {
                return false;
            }
        }

        private static string LanguageOf(PortalSettings portalSettings)
        {
            string culture = CultureInfo.CurrentUICulture.Name;
            if (string.IsNullOrEmpty(culture))
            {
                culture = portalSettings.CultureCode ?? string.Empty;
            }

            if (culture.StartsWith("fa", StringComparison.OrdinalIgnoreCase) || culture.StartsWith("ps", StringComparison.OrdinalIgnoreCase))
            {
                return "fa";
            }

            return culture.StartsWith("ar", StringComparison.OrdinalIgnoreCase) ? "ar" : "en";
        }

        private static int IndexAfterMeta(HtmlHead header)
        {
            // After DNN's meta tags (charset and viewport stay first), before the style sheets and theme scripts.
            int index = 0;
            for (int i = 0; i < header.Controls.Count; i++)
            {
                var control = header.Controls[i];
                if (control is HtmlMeta || control.ID == "metaPanel")
                {
                    index = i + 1;
                }
            }

            return index;
        }

        private static string JsText(string s)
        {
            return (s ?? string.Empty).Replace("\\", "\\\\").Replace("'", "\\'").Replace("<", "\\x3c").Replace("\r", string.Empty).Replace("\n", string.Empty);
        }
    }
}
