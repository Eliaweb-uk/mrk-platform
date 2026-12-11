<%@ Page Language="C#" %>
<%@ Import Namespace="System.Globalization" %>
<%@ Import Namespace="DotNetNuke.Entities.Portals" %>
<script runat="server">
protected void Page_Load(object sender, EventArgs e)
{
    if (!Request.IsLocal) { Response.StatusCode=404; return; }
    var site=PortalController.Instance.GetPortal(0);
    var code=site.DefaultLanguage;
    DotNetNuke.Services.Localization.Localization.SetThreadCultures(new CultureInfo(code),(DotNetNuke.Abstractions.Portals.IPortalSettings)null);
    var culture=CultureInfo.CurrentCulture;
    var sample=new DateTime(2026,11,23);
    string formatted=sample.ToString("d",culture);
    DateTime parsed;
    bool valid=DateTime.TryParse(formatted,culture,DateTimeStyles.None,out parsed) && parsed==sample;
    Response.ContentType="application/json";
    Response.Write(new System.Web.Script.Serialization.JavaScriptSerializer().Serialize(new {
        culture=culture.Name, date=formatted, calendar=culture.DateTimeFormat.Calendar.GetType().Name,
        roundtrip=valid, month=sample.ToString("MMMM",culture), year=sample.ToString("yyyy",culture)
    }));
}
</script>
