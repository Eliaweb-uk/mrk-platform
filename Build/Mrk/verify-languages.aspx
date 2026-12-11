<%@ Page Language="C#" %>
<%@ Import Namespace="System.Globalization" %>
<%@ Import Namespace="System.Linq" %>
<%@ Import Namespace="DotNetNuke.Entities.Portals" %>
<%@ Import Namespace="DotNetNuke.Services.Localization" %>
<script runat="server">
// R3 QA probe (local requests only): adds a second language the way Site Settings > Languages does and
// reports the portal aliases. The default language must keep the bare domain; only the extra language
// gets a culture alias such as "host/fa-ir".
protected void Page_Load(object sender, EventArgs e)
{
    if (!Request.IsLocal) { Response.StatusCode = 404; return; }
    var portal = PortalController.Instance.GetPortal(0);
    var code = Request.QueryString["add"] ?? "fa-IR";
    var locale = LocaleController.Instance.GetLocale(code);
    if (locale == null)
    {
        var ci = new CultureInfo(code);
        Localization.SaveLanguage(new Locale { Code = ci.Name, Text = ci.NativeName, Fallback = "en-US" });
        locale = LocaleController.Instance.GetLocale(code);
    }
    Localization.AddLanguageToPortal(0, locale.LanguageId, true);
    var aliases = PortalAliasController.Instance.GetPortalAliasesByPortalId(0)
        .Select(a => new { alias = a.HTTPAlias, culture = a.CultureCode ?? "", primary = a.IsPrimary }).ToList();
    var settings = new PortalSettings(0);
    Response.ContentType = "application/json";
    Response.Write(new System.Web.Script.Serialization.JavaScriptSerializer().Serialize(new {
        defaultLanguage = portal.DefaultLanguage,
        languages = LocaleController.Instance.GetLocales(0).Keys.ToArray(),
        enableUrlLanguage = settings.EnableUrlLanguage,
        aliases = aliases,
        defaultHasCultureAlias = aliases.Any(a => string.Equals(a.culture, portal.DefaultLanguage, StringComparison.OrdinalIgnoreCase)),
        extraAlias = aliases.Where(a => string.Equals(a.culture, code, StringComparison.OrdinalIgnoreCase)).Select(a => a.alias).FirstOrDefault()
    }));
}
</script>
