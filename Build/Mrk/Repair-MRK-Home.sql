-- MRK 10.4.1, SQL Server. Run once in the site's database while its app pool is stopped.
-- This script targets the original, single-language installation using the standard dbo schema.
SET QUOTED_IDENTIFIER ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET ARITHABORT ON;
SET NUMERIC_ROUNDABORT OFF;
SET XACT_ABORT ON;
BEGIN TRANSACTION;
IF (SELECT COUNT(*) FROM dbo.Portals) <> 1
    THROW 51000, 'Select the original single-site database.', 1;
DECLARE @portal int, @culture nvarchar(50), @home int;
SELECT @portal = PortalID, @culture = DefaultLanguage FROM dbo.Portals;
SELECT @home = HomeTabId FROM dbo.PortalLocalization WHERE PortalID = @portal AND CultureCode = @culture;
IF @home IS NULL OR (SELECT COUNT(*) FROM dbo.PortalLanguages WHERE PortalID = @portal) <> 1
    THROW 51001, 'Expected one enabled site language and an existing Home page.', 1;

-- Remove only the generated twin of the neutral primary alias on a fresh two-alias site.
IF (SELECT COUNT(*) FROM dbo.PortalAlias WHERE PortalID = @portal) = 2
    DELETE localized
    FROM dbo.PortalAlias localized
    JOIN dbo.PortalAlias neutral ON neutral.PortalID = localized.PortalID
    WHERE localized.PortalID = @portal AND localized.IsPrimary = 1 AND neutral.IsPrimary = 1
      AND localized.CultureCode = @culture AND ISNULL(neutral.CultureCode, '') = ''
      AND LOWER(localized.HTTPAlias) = LOWER(neutral.HTTPAlias + '/' + @culture)
      AND NOT EXISTS (SELECT 1 FROM dbo.TabUrls u WHERE u.PortalAliasID = localized.PortalAliasID);
SELECT HTTPAlias AS RemainingAlias FROM dbo.PortalAlias WHERE PortalID = @portal;

-- Replay the original installer payload only for a surviving stock Home HTML module
-- that has no HTML history at all (including drafts and unpublished versions).
;WITH imports AS (
    SELECT EventMessageID, TRY_CONVERT(xml,CONVERT(nvarchar(max),Attributes)) AS payload
    FROM dbo.EventQueue
    WHERE ProcessorCommand = 'ImportModule' AND EventName = 'Application_Start_FirstRequest'
      AND ProcessorType = 'DotNetNuke.Entities.Modules.EventMessageProcessor, DotNetNuke'
), candidates AS (
    SELECT i.EventMessageID, tm.ModuleID, COUNT(*) OVER (PARTITION BY tm.ModuleID) AS matches
    FROM imports i
    JOIN dbo.TabModules tm ON tm.ModuleID = TRY_CONVERT(int,
        i.payload.value('(/Attributes/Attribute[Name="ModuleId"]/Value/text())[1]', 'nvarchar(32)'))
    JOIN dbo.Modules m ON m.ModuleID = tm.ModuleID
    WHERE tm.TabID = @home AND m.PortalID = @portal AND m.IsDeleted = 0 AND tm.IsDeleted = 0
      AND tm.PaneName IN ('BannerPane','FluidPane','FooterPane')
      AND i.payload.value('(/Attributes/Attribute[Name="BusinessControllerClass"]/Value/text())[1]', 'nvarchar(256)')
          = 'DotNetNuke.Modules.Html.HtmlTextController, DotNetNuke.Modules.Html'
      AND NOT EXISTS (SELECT 1 FROM dbo.HtmlText h WHERE h.ModuleID = m.ModuleID)
)
UPDATE q SET IsComplete = 0
FROM dbo.EventQueue q JOIN candidates c ON c.EventMessageID = q.EventMessageID
WHERE c.matches = 1 AND q.IsComplete = 1;
SELECT @@ROWCOUNT AS EmptyModulesRequeued;
COMMIT;
