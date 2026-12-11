// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information
namespace DotNetNuke.Services.Install
{
    using System;
    using System.Collections.Generic;
    using System.Globalization;
    using System.Linq;
    using System.Web.UI;
    using System.Web.UI.HtmlControls;

    /// <summary>Shared presentation and locale rules for the install and upgrade wizards.</summary>
    internal static class WizardPresentation
    {
        internal const string DefaultCulture = "en-US";

        private static readonly string[] Cultures =
        {
            "en-US", "en-GB", "en-AU", "fa-IR", "ar-SA", "he-IL", "ur-PK", "ps-AF",
            "pt-PT", "zh-CN", "ja-JP", "ko-KR", "cy-GB", "nb-NO", "sv-SE", "fi-FI",
            "ru-RU", "uk-UA", "da-DK", "hi-IN", "tr-TR", "az-Latn-AZ", "uz-Latn-UZ",
            "de-DE", "es-ES", "fr-FR", "it-IT", "nl-NL",
        };

        internal static IEnumerable<string> SupportedCultures => Cultures;

        internal static string ResolveCulture(IEnumerable<string> candidates)
        {
            return candidates.FirstOrDefault(candidate =>
                !string.IsNullOrWhiteSpace(candidate)
                && Cultures.Contains(candidate, StringComparer.OrdinalIgnoreCase)) ?? DefaultCulture;
        }

        internal static void SetCulture(string code)
        {
            DotNetNuke.Services.Localization.Localization.SetThreadCultures(
                new CultureInfo(code), (DotNetNuke.Abstractions.Portals.IPortalSettings)null);
        }

        internal static void Apply(Control styles)
        {
            var culture = CultureInfo.CurrentUICulture;
            AddStyle(styles, "~/Resources/Shared/stylesheets/dnndefault/10.0.0/" + (culture.TextInfo.IsRightToLeft ? "default.rtl.css" : "default.css"));
            AddStyle(styles, "~/Install/Install.css");
            AddStyle(styles, "~/Resources/Shared/stylesheets/dnn.PasswordStrength.css");
            AddStyle(styles, "~/Install/MrkWizard.css");
        }

        private static void AddStyle(Control styles, string path)
        {
            var link = new HtmlLink { Href = path };
            link.Attributes["rel"] = "stylesheet";
            link.Attributes["type"] = "text/css";
            styles.Controls.Add(link);
        }
    }
}
