// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information
namespace DotNetNuke.Services.Install
{
    using System.Globalization;
    using System.Web.UI;
    using System.Web.UI.HtmlControls;

    internal static class WizardPresentation
    {
        internal static void Apply(HtmlGenericControl body, Control styles)
        {
            var culture = CultureInfo.CurrentUICulture;
            bool rightToLeft = culture.TextInfo.IsRightToLeft;
            if (rightToLeft)
            {
                body.Attributes["class"] = "rtl";
            }

            if (culture.TwoLetterISOLanguageName == "fa")
            {
                AddStyle(styles, "~/Resources/Shared/fonts/FontVazirmatn.css");
            }

            AddStyle(styles, "~/Resources/Shared/stylesheets/dnndefault/10.0.0/" + (rightToLeft ? "default.rtl.css" : "default.css"));
            AddStyle(styles, "~/Install/Install.css");
            AddStyle(styles, "~/Resources/Shared/stylesheets/dnn.PasswordStrength.css");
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
