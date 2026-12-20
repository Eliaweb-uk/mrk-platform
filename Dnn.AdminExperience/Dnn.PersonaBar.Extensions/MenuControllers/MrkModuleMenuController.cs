// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace Dnn.PersonaBar.Mrk.MenuControllers
{
    using System.Collections.Generic;
    using System.Linq;

    using Dnn.PersonaBar.Library.Controllers;
    using Dnn.PersonaBar.Library.Model;
    using Dnn.PersonaBar.Mrk.Components;
    using DotNetNuke.Common;
    using DotNetNuke.Entities.Modules;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Entities.Users;

    using Microsoft.Extensions.DependencyInjection;

    using INavigationManager = DotNetNuke.Abstractions.INavigationManager;

    /// <summary>MRK Platform (Eliaweb): the "Eliaweb" group and its module items (see <see cref="MrkEliawebMenu"/>).</summary>
    public class MrkModuleMenuController : IMenuItemController
    {
        /// <inheritdoc />
        public void UpdateParameters(MenuItem menuItem)
        {
            var entry = MrkEliawebMenu.Find(menuItem?.Identifier);
            var portalSettings = PortalSettings.Current;
            if (entry == null || portalSettings == null)
            {
                return;
            }

            menuItem.ResourceKey = entry.LocalName();
            if (entry.Identifier == MrkEliawebMenu.GroupIdentifier)
            {
                return;
            }

            if (entry.ModuleName == null)
            {
                // Theme settings: a panel inside every page of the MRK Skin, opened by #ew-theme-settings.
                var navigation = Globals.GetCurrentServiceProvider().GetRequiredService<INavigationManager>();
                menuItem.Link = MrkEliawebMenu.SiteRelative(navigation.NavigateURL(portalSettings.HomeTabId)) + "#ew-theme-settings";
                return;
            }

            var pages = MrkEliawebMenu.FindPages(entry, portalSettings.PortalId);
            menuItem.Link = pages.Count == 1 ? pages[0].Url : string.Empty;
        }

        /// <inheritdoc />
        public bool Visible(MenuItem menuItem)
        {
            var entry = MrkEliawebMenu.Find(menuItem?.Identifier);
            var portalSettings = PortalSettings.Current;
            if (entry == null || portalSettings == null)
            {
                return false;
            }

            var user = UserController.Instance.GetCurrentUserInfo();
            if (user == null || !(user.IsSuperUser || user.IsInRole(portalSettings.AdministratorRoleName)))
            {
                return false;
            }

            if (entry.Identifier == MrkEliawebMenu.GroupIdentifier)
            {
                return true;
            }

            if (entry.ModuleName == null)
            {
                return MrkEliawebMenu.SiteUsesMrkSkin(portalSettings);
            }

            return DesktopModuleController.GetDesktopModuleByModuleName(entry.ModuleName, portalSettings.PortalId) != null;
        }

        /// <inheritdoc />
        public IDictionary<string, object> GetSettings(MenuItem menuItem)
        {
            var settings = new Dictionary<string, object>();
            var entry = MrkEliawebMenu.Find(menuItem?.Identifier);
            var portalSettings = PortalSettings.Current;
            if (entry == null || portalSettings == null || entry.ModuleName == null)
            {
                return settings;
            }

            var pages = MrkEliawebMenu.FindPages(entry, portalSettings.PortalId);
            settings.Add("mrkTitle", entry.LocalName());
            settings.Add("mrkModule", entry.ModuleName);
            settings.Add("mrkPages", pages.Select(p => new Dictionary<string, object> { { "name", p.Name }, { "path", p.Path }, { "url", p.Url }, { "hidden", p.Hidden }, { "admin", p.Admin } }).ToList());
            return settings;
        }
    }
}
