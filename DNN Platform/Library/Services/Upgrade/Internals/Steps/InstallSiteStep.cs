// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information
namespace DotNetNuke.Services.Upgrade.InternalController.Steps
{
    using System;
    using System.Globalization;
    using System.IO;
    using System.Linq;
    using System.Web;

    using DotNetNuke.Abstractions.Portals;
    using DotNetNuke.Common;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Data;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Entities.Users;
    using DotNetNuke.Security.Membership;
    using DotNetNuke.Services.FileSystem;
    using DotNetNuke.Services.Localization;
    using DotNetNuke.Services.Upgrade.Internals;
    using DotNetNuke.Services.Upgrade.Internals.InstallConfiguration;
    using DotNetNuke.Services.Upgrade.Internals.Steps;

    /// <summary>InstallSiteStep - Step that installs Website.</summary>
    public class InstallSiteStep : BaseInstallationStep
    {
        /// <summary>Main method to execute the step.</summary>
        public override void Execute()
        {
            this.Percentage = 0;
            this.Status = StepStatus.Running;

            // Set Status to None
            Globals.SetStatus(Globals.UpgradeStatus.None);

            var installConfig = InstallController.Instance.GetInstallConfig();
            var totalSteps = installConfig.Portals.Count;
            if (totalSteps == 0)
            {
                this.Percentage = 100;
                this.Status = StepStatus.Done;
                return;
            }

            var counter = 0;
            foreach (var portal in installConfig.Portals)
            {
                string description = Localization.GetString("CreatingSite", this.LocalInstallResourceFile);
                this.Details = string.Format(CultureInfo.CurrentCulture, description, portal.PortalName);
                var portalId = this.CreateSite(portal, installConfig);
                if (portalId < 0)
                {
                    this.Errors.Add(string.Format(CultureInfo.CurrentCulture, Localization.GetString("StepFailed", this.LocalInstallResourceFile), this.Details));
                    this.Status = StepStatus.Retry;
                    return;
                }

                counter++;
                this.Percentage = (counter * 100) / totalSteps;
            }

            Globals.ResetAppStartElapseTime();

            this.Percentage = 100;
            this.Status = StepStatus.Done;
        }

        private int CreateSite(PortalConfig portal, InstallConfig installConfig)
        {
            var domain = string.Empty;
            if (HttpContext.Current != null)
            {
                domain = Globals.GetDomainName(HttpContext.Current.Request, true).ToLowerInvariant().Replace("/install/launchautoinstall", string.Empty).Replace("/install", string.Empty).Replace("/runinstall", string.Empty);
            }

            var serverPath = Globals.ApplicationMapPath + @"\";

            // Get the Portal Alias
            var portalAlias = domain;
            if (portal.PortAliases.Count > 0)
            {
                portalAlias = portal.PortAliases[0];
            }

            // Verify that portal alias is not present
            IPortalAliasInfo existingAlias = PortalAliasController.Instance.GetPortalAlias(portalAlias.ToLowerInvariant());
            if (existingAlias != null)
            {
                string description = Localization.GetString("SkipCreatingSite", this.LocalInstallResourceFile);
                this.Details = string.Format(CultureInfo.CurrentCulture, description, portalAlias);
                return existingAlias.PortalId;
            }

            // Create default email
            var email = portal.AdminEmail;
            if (string.IsNullOrEmpty(email))
            {
                email = "admin@" + domain.Replace("www.", string.Empty);

                // Remove any domain subfolder information ( if it exists )
                if (email.IndexOf("/", StringComparison.Ordinal) != -1)
                {
                    email = email.Substring(0, email.IndexOf("/", StringComparison.Ordinal));
                }
            }

            // install LP if installing in a different language
            string culture = installConfig.InstallCulture;
            if (!culture.Equals("en-us", StringComparison.OrdinalIgnoreCase))
            {
                string installFolder = HttpContext.Current.Server.MapPath("~/Install/language");
                string lpFilePath = $@"{installFolder}\installlanguage.resources";

                if (File.Exists(lpFilePath))
                {
                    if (!Upgrade.InstallPackage(lpFilePath, "Language", false))
                    {
                        culture = Localization.SystemLocale;
                    }
                }
                else
                {
                    culture = Localization.SystemLocale;
                }
            }

            var template = Upgrade.FindBestTemplate(portal.TemplateFileName, culture);
            UserInfo userInfo;

            if (!string.IsNullOrEmpty(portal.AdminUserName))
            {
                userInfo = Upgrade.CreateUserInfo(portal.AdminFirstName, portal.AdminLastName, portal.AdminUserName, portal.AdminPassword, email);
            }
            else
            {
                userInfo = Upgrade.CreateUserInfo(installConfig.SuperUser.FirstName, installConfig.SuperUser.LastName, installConfig.SuperUser.UserName, installConfig.SuperUser.Password, installConfig.SuperUser.Email);
            }

            var childPath = string.Empty;
            if (portal.IsChild)
            {
                childPath = portalAlias.Substring(portalAlias.LastIndexOf("/", StringComparison.Ordinal) + 1);
            }

            // Create Folder Mappings config
            if (!string.IsNullOrEmpty(installConfig.FolderMappingsSettings))
            {
                FolderMappingsConfigController.Instance.SaveConfig(installConfig.FolderMappingsSettings);
            }

            // add item to identity install from install wizard.
            if (HttpContext.Current != null)
            {
                HttpContext.Current.Items["InstallFromWizard"] = true;
            }

            // Create Portal
            var portalId = PortalController.Instance.CreatePortal(
                portal.PortalName,
                userInfo,
                portal.Description,
                portal.Keywords,
                template,
                portal.HomeDirectory,
                portalAlias,
                serverPath,
                serverPath + childPath,
                portal.IsChild);

            if (portalId < 0)
            {
                return -1;
            }

            foreach (var alias in portal.PortAliases)
            {
                PortalController.Instance.AddPortalAlias(portalId, alias);
            }

            // A portal created from the bundled templates starts with en-US, even when the
            // installer UI is using another culture. Make the selected installer culture an
            // active portal language and the portal default before removing en-US. Removing
            // en-US first leaves the portal without a valid language/default-language record
            // and causes FriendlyUrlSettings to fail on the first request after installation.
            if (!culture.Equals("en-us", StringComparison.OrdinalIgnoreCase))
            {
                var selectedLocale = LocaleController.Instance.GetLocale(culture);
                if (selectedLocale != null)
                {
                    Localization.AddLanguageToPortal(portalId, selectedLocale.LanguageId, false);
                    PortalController.UpdatePortalDefaultLanguage(DataProvider.Instance(), portalId, selectedLocale.Code);
                    DataCache.ClearPortalCache(portalId, false);

                    var enUsLocale = LocaleController.Instance.GetLocale("en-US");
                    if (enUsLocale != null && enUsLocale.LanguageId != selectedLocale.LanguageId)
                    {
                        Localization.RemoveLanguageFromPortal(portalId, enUsLocale.LanguageId, true);
                    }

                    // The selected language is now the default. Its pages use the bare domain, so remove any
                    // culture alias (for example "domain/en-gb") created while en-US was still the default.
                    foreach (var languageAlias in PortalAliasController.Instance.GetPortalAliasesByPortalId(portalId).ToList())
                    {
                        if (string.Equals(languageAlias.CultureCode, selectedLocale.Code, StringComparison.OrdinalIgnoreCase))
                        {
                            PortalAliasController.Instance.DeletePortalAlias(languageAlias);
                        }
                    }

                    DataCache.ClearPortalCache(portalId, false);
                    userInfo.Profile.PreferredLocale = selectedLocale.Code;
                    UserController.UpdateUser(portalId, userInfo);
                }
            }

            // Keep the primary domain and page URLs canonical. These settings are portal-level
            // so a site owner can explicitly enable multilingual URL segments later if needed.
            PortalController.UpdatePortalSetting(PortalController.Instance, portalId, "EnableBrowserLanguage", bool.FalseString, false);
            PortalController.UpdatePortalSetting(PortalController.Instance, portalId, "EnableUrlLanguage", bool.FalseString, true);

            // Log user in to site
            var loginStatus = UserLoginStatus.LOGIN_FAILURE;
            UserController.UserLogin(portalId, userInfo.Username, installConfig.SuperUser.Password, string.Empty, string.Empty, string.Empty, ref loginStatus, false);

            InstallController.Instance.RemoveFromInstallConfig("//dotnetnuke/superuser/password");
            return portalId;
        }

        ////private void CreateFolderMappingConfig(string folderMappinsSettings)
        ////{
        ////   string folderMappingsConfigPath = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "DotNetNuke.folderMappings.config");
        ////   if (!File.Exists(folderMappingsConfigPath))
        ////   {
        ////       File.AppendAllText(folderMappingsConfigPath, "<folderMappingsSettings>" + folderMappinsSettings + "</folderMappingsSettings>");
        ////   }
        ////}
    }
}
