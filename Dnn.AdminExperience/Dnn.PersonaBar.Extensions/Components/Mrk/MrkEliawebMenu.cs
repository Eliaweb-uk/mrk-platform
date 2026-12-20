// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace Dnn.PersonaBar.Mrk.Components
{
    using System;
    using System.Collections.Generic;
    using System.Globalization;
    using System.Linq;

    using Dnn.PersonaBar.Library.Model;
    using Dnn.PersonaBar.Library.Permissions;
    using Dnn.PersonaBar.Library.Repository;
    using DotNetNuke.Abstractions;
    using DotNetNuke.Abstractions.Application;
    using DotNetNuke.Common;
    using DotNetNuke.Common.Utilities;
    using DotNetNuke.Entities.Modules;
    using DotNetNuke.Entities.Portals;
    using DotNetNuke.Entities.Tabs;
    using DotNetNuke.Framework;

    using Microsoft.Extensions.DependencyInjection;

    /// <summary>
    /// MRK Platform (Eliaweb): one tidy "Eliaweb" group in the Persona Bar with a direct item per Eliaweb module (Hub, Agent,
    /// Store dashboard, Theme settings). The rows are made once per site by the platform, so they appear after any install or
    /// upgrade of the platform or of a module; each item shows only while its module is installed and finds by itself the
    /// page(s) its module sits on (one page: opens it; several: a chooser; none: a hint).
    /// </summary>
    public static class MrkEliawebMenu
    {
        /// <summary>The identifier of the group.</summary>
        public const string GroupIdentifier = "Mrk.Eliaweb";

        /// <summary>The Persona Bar module folder and path of the chooser panel.</summary>
        public const string PanelPath = "MrkPages";

        private const string ControllerType = "Dnn.PersonaBar.Mrk.MenuControllers.MrkModuleMenuController, Dnn.PersonaBar.Extensions";

        private static readonly object Gate = new object();
        private static readonly HashSet<int> ReadyPortals = new HashSet<int>();

        /// <summary>Gets the Eliaweb modules shown in the group, in menu order.</summary>
        public static IReadOnlyList<MrkMenuEntry> Entries { get; } = new List<MrkMenuEntry>
        {
            new MrkMenuEntry("Mrk.Hub", "MRKeliawebAiHub", null, 10, "Hub", "هاب", "Hub"),
            new MrkMenuEntry("Mrk.Agent", "MRKeliawebAutomationDNN", null, 20, "Agent", "ایجنت", "الوكيل"),
            new MrkMenuEntry("Mrk.Store", "DnnMrK.Modules.SPA.Shoping", "DnnMrk Shoping", 30, "Store dashboard", "داشبورد فروشگاه", "لوحة المتجر", "#/admin"),
            new MrkMenuEntry("Mrk.Skin", null, null, 40, "Theme settings", "تنظیمات قالب", "إعدادات القالب"),
        };

        /// <summary>Gets the group's own names (English, Persian, Arabic).</summary>
        public static MrkMenuEntry Group { get; } = new MrkMenuEntry(GroupIdentifier, null, null, 17, "Eliaweb", "ایلیاوب", "إيلياوب");

        /// <summary>Finds an entry by its menu identifier.</summary>
        /// <param name="identifier">The menu identifier.</param>
        /// <returns>The entry, or <see langword="null"/>.</returns>
        public static MrkMenuEntry Find(string identifier)
        {
            if (string.Equals(identifier, GroupIdentifier, StringComparison.OrdinalIgnoreCase))
            {
                return Group;
            }

            return Entries.FirstOrDefault(e => string.Equals(e.Identifier, identifier, StringComparison.OrdinalIgnoreCase));
        }

        /// <summary>Makes the group and its items (once per site and application start); safe to call on every admin page.</summary>
        /// <param name="portalId">The current site.</param>
        public static void EnsureMenus(int portalId)
        {
            if (portalId < 0 || ReadyPortals.Contains(portalId))
            {
                return;
            }

            lock (Gate)
            {
                if (ReadyPortals.Contains(portalId))
                {
                    return;
                }

                var repository = PersonaBarRepository.Instance;
                var group = repository.GetMenuItem(GroupIdentifier);
                if (group == null)
                {
                    group = NewItem(Group, Null.NullInteger);
                    group.Path = string.Empty;
                    group.IconFile = "Images/mrk-eliaweb.svg";
                    repository.SaveMenuItem(group);
                    group = repository.GetMenuItem(GroupIdentifier);
                }

                var items = new List<MenuItem> { group };
                foreach (var entry in Entries)
                {
                    var item = repository.GetMenuItem(entry.Identifier);
                    if (item == null && group != null)
                    {
                        repository.SaveMenuItem(NewItem(entry, group.MenuId));
                        item = repository.GetMenuItem(entry.Identifier);
                    }

                    items.Add(item);
                }

                var hostSettings = Globals.GetCurrentServiceProvider().GetRequiredService<IHostSettings>();
                var portalController = Globals.GetCurrentServiceProvider().GetRequiredService<IPortalController>();
                var portal = PortalController.Instance.GetPortal(portalId);
                if (portal != null)
                {
                    foreach (var item in items.Where(i => i != null && i.MenuId > 0))
                    {
                        // Administrators may open every item; superusers always can. Existing grants are kept.
                        MenuPermissionController.SaveMenuDefaultPermissions(hostSettings, portalController, portalId, item, portal.AdministratorRoleName);
                    }
                }

                ReadyPortals.Add(portalId);
            }
        }

        /// <summary>Finds the pages of the current site that hold the entry's module (cached for one minute).</summary>
        /// <param name="entry">The module entry.</param>
        /// <param name="portalId">The site.</param>
        /// <returns>The pages, main pages first.</returns>
        public static List<MrkModulePage> FindPages(MrkMenuEntry entry, int portalId)
        {
            if (entry == null || string.IsNullOrEmpty(entry.ModuleName))
            {
                return new List<MrkModulePage>();
            }

            string culture = CultureInfo.CurrentCulture.Name;
            string cacheKey = "MrkPbPages_" + portalId.ToString(CultureInfo.InvariantCulture) + "_" + entry.Identifier + "_" + culture;
            if (DataCache.GetCache(cacheKey) is List<MrkModulePage> cached)
            {
                return cached;
            }

            var navigation = Globals.GetCurrentServiceProvider().GetRequiredService<INavigationManager>();
            var found = new List<KeyValuePair<TabInfo, MrkModulePage>>();
            foreach (var tab in TabController.Instance.GetTabsByPortal(portalId).AsList().Where(t => !t.IsDeleted))
            {
                var modules = ModuleController.Instance.GetTabModules(tab.TabID).Values
                    .Where(m => !m.IsDeleted && m.DesktopModule != null && string.Equals(m.DesktopModule.ModuleName, entry.ModuleName, StringComparison.OrdinalIgnoreCase))
                    .ToList();
                if (modules.Count == 0)
                {
                    continue;
                }

                bool main = string.IsNullOrEmpty(entry.Definition)
                    || modules.Any(m => m.ModuleDefinition != null && string.Equals(m.ModuleDefinition.FriendlyName, entry.Definition, StringComparison.OrdinalIgnoreCase));
                if (!main)
                {
                    continue;
                }

                found.Add(new KeyValuePair<TabInfo, MrkModulePage>(tab, new MrkModulePage
                {
                    Name = string.IsNullOrEmpty(tab.LocalizedTabName) ? tab.TabName : tab.LocalizedTabName,
                    Path = tab.TabPath.Replace("//", "/"),
                    Url = SiteRelative(navigation.NavigateURL(tab.TabID)) + entry.Hash,
                    Hidden = !tab.IsVisible,
                    Admin = tab.IsSuperTab || tab.TabPath.StartsWith("//Admin", StringComparison.OrdinalIgnoreCase),
                }));
            }

            // Language copies of one page (Hub, Hub (de-DE), Hub (fa-IR)) count as one page: the copy in the admin's
            // current language, else the default-language page, so a single page still opens directly.
            var pages = found
                .GroupBy(f => f.Key.DefaultLanguageGuid != Guid.Empty ? f.Key.DefaultLanguageGuid : f.Key.UniqueId)
                .Select(g => g.FirstOrDefault(f => string.Equals(f.Key.CultureCode, culture, StringComparison.OrdinalIgnoreCase)).Value
                    ?? g.FirstOrDefault(f => f.Key.UniqueId == g.Key).Value
                    ?? g.First().Value)
                .ToList();

            // Visible site pages first, then hidden or admin pages; by name inside each group.
            pages = pages.OrderBy(p => p.Hidden || p.Admin).ThenBy(p => p.Name, StringComparer.CurrentCultureIgnoreCase).ToList();
            DataCache.SetCache(cacheKey, pages, TimeSpan.FromMinutes(1));
            return pages;
        }

        /// <summary>Tells whether the MRK Skin (MRKeliawebModern) is the site's theme.</summary>
        /// <param name="portalSettings">The site.</param>
        /// <returns><see langword="true"/> when the site uses the MRK Skin.</returns>
        public static bool SiteUsesMrkSkin(PortalSettings portalSettings)
        {
            if (portalSettings == null)
            {
                return false;
            }

            if ((portalSettings.DefaultPortalSkin ?? string.Empty).IndexOf("MRKeliawebModern", StringComparison.OrdinalIgnoreCase) >= 0)
            {
                return true;
            }

            var home = portalSettings.HomeTabId > 0 ? TabController.Instance.GetTab(portalSettings.HomeTabId, portalSettings.PortalId) : null;
            return home != null && (home.SkinSrc ?? string.Empty).IndexOf("MRKeliawebModern", StringComparison.OrdinalIgnoreCase) >= 0;
        }

        /// <summary>Turns a page address into the site-relative form the Persona Bar opens in the same window.</summary>
        /// <param name="url">The page address.</param>
        /// <returns>The address without scheme, host and application path.</returns>
        public static string SiteRelative(string url)
        {
            if (string.IsNullOrEmpty(url))
            {
                return string.Empty;
            }

            if (Uri.TryCreate(url, UriKind.Absolute, out var absolute))
            {
                url = absolute.PathAndQuery + absolute.Fragment;
            }

            // The Persona Bar prefixes menu links with sf_siteRoot (the site alias path, e.g. "/en-us/" on a language
            // alias), so the link must be relative to that same root, not only to the application path.
            string root = ServicesFramework.GetServiceFrameworkRoot();
            if (!string.IsNullOrEmpty(root) && url.StartsWith(root, StringComparison.OrdinalIgnoreCase))
            {
                return url.Substring(root.Length);
            }

            string appPath = Globals.ApplicationPath ?? string.Empty;
            if (appPath.Length > 0 && url.StartsWith(appPath + "/", StringComparison.OrdinalIgnoreCase))
            {
                url = url.Substring(appPath.Length);
            }

            return url.TrimStart('/');
        }

        private static MenuItem NewItem(MrkMenuEntry entry, int parentId)
        {
            return new MenuItem
            {
                Identifier = entry.Identifier,
                ModuleName = entry.Identifier,
                FolderName = GroupIdentifier,
                Controller = ControllerType,
                ResourceKey = entry.English,
                Path = PanelPath,
                Link = string.Empty,
                CssClass = "mrk-eliaweb",
                IconFile = string.Empty,
                ParentId = parentId,
                Order = entry.Order,
                AllowHost = true,
                Enabled = true,
            };
        }
    }
}
