// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information
namespace DotNetNuke.Services.Upgrade.Internals.Steps
{
    using System;
    using System.Collections.Generic;
    using System.Globalization;
    using System.Linq;
    using System.Web;

    using DotNetNuke.Abstractions.Portals;
    using DotNetNuke.Common;
    using DotNetNuke.Data;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Services.Upgrade.Internals;
    using DotNetNuke.Services.Upgrade.Internals.InstallConfiguration;

    using Localization = DotNetNuke.Services.Localization.Localization;

    /// <summary>InstallSslStep - Step that checks and sets SSL where needed.</summary>
    public class InstallSslStep : BaseInstallationStep
    {
        /// <summary>Main method to execute the step.</summary>
        public override void Execute()
        {
            this.Percentage = 0;
            this.Status = StepStatus.Running;

            var installConfig = InstallController.Instance.GetInstallConfig();

            var counter = 0;
            var totalSteps = installConfig.Portals.Count;
            if (totalSteps == 0)
            {
                this.Percentage = 100;
                this.Status = StepStatus.Done;
                return;
            }

            var percentForEachStep = 100 / totalSteps;

            var portals = PortalController.Instance.GetPortals().Cast<IPortalInfo>().ToList();

            foreach (var portalConfig in installConfig.Portals)
            {
                var portalId = ResolvePortalId(portalConfig, portals);
                var description = Localization.GetString("InstallingSslStep", this.LocalInstallResourceFile);
                this.Details = string.Format(CultureInfo.CurrentCulture, description, portalConfig.PortalName);
                if (portalId >= 0)
                {
                    PortalController.UpdatePortalSetting(portalId, "SSLSetup", portalConfig.IsSsl ? "1" : "0", false);
                    DataProvider.Instance().SetAllPortalTabsSecure(portalId, portalConfig.IsSsl);
                }
                else
                {
                    this.Errors.Add(string.Format(CultureInfo.CurrentCulture, Localization.GetString("InstallingSslStepSiteNotFound", this.LocalInstallResourceFile), portalConfig.PortalName));
                }

                counter++;
                this.Percentage = counter * percentForEachStep;
            }

            this.Percentage = 100;
            this.Status = this.Errors.Count > 0 ? StepStatus.Retry : StepStatus.Done;
        }

        private static int ResolvePortalId(PortalConfig portalConfig, List<IPortalInfo> portals)
        {
            var portal = portals.FirstOrDefault(
                p => string.Equals(
                    p.PortalName?.Trim(),
                    portalConfig.PortalName?.Trim(),
                    StringComparison.OrdinalIgnoreCase));
            if (portal != null)
            {
                return portal.PortalId;
            }

            foreach (var configuredAlias in portalConfig.PortAliases ?? Enumerable.Empty<string>())
            {
                var portalId = ResolvePortalIdByAlias(configuredAlias);
                if (portalId >= 0)
                {
                    return portalId;
                }
            }

            if (HttpContext.Current != null)
            {
                var requestAlias = Globals.GetDomainName(HttpContext.Current.Request, true)
                    .ToLowerInvariant()
                    .Replace("/install/launchautoinstall", string.Empty)
                    .Replace("/install", string.Empty)
                    .Replace("/runinstall", string.Empty);
                var portalId = ResolvePortalIdByAlias(requestAlias);
                if (portalId >= 0)
                {
                    return portalId;
                }
            }

            // The interactive installer creates one site. If its localized name no longer
            // matches the value in the install configuration, the sole portal is unambiguous.
            return portals.Count == 1 ? portals[0].PortalId : -1;
        }

        private static int ResolvePortalIdByAlias(string alias)
        {
            if (string.IsNullOrWhiteSpace(alias))
            {
                return -1;
            }

            IPortalAliasInfo portalAlias = PortalAliasController.Instance.GetPortalAlias(alias.ToLowerInvariant().Trim('/'));
            return portalAlias?.PortalId ?? -1;
        }
    }
}
