<%@ Page Language="C#" %>
<%@ Import Namespace="System.Web.Compilation" %>
<script runat="server">
    // R4 QA probe: compiles admin/Modules/Modulesettings.ascx against the deployed DotNetNuke.Website.dll.
    // A mismatch (for example a missing ValidateModuleDates handler) surfaces here as CS1061.
    protected void Page_Load(object sender, EventArgs e)
    {
        if (!Request.IsLocal) { Response.StatusCode = 404; Response.End(); return; }
        Response.ContentType = "application/json";
        bool compiled = false; string error = "";
        try { compiled = BuildManager.GetCompiledType("~/admin/Modules/Modulesettings.ascx") != null; }
        catch (Exception ex) { error = ex.Message; }
        var page = typeof(DotNetNuke.Modules.Admin.Modules.ModuleSettingsPage);
        bool handler = page.GetMethod("ValidateModuleDates", System.Reflection.BindingFlags.Instance | System.Reflection.BindingFlags.NonPublic | System.Reflection.BindingFlags.Public) != null;
        string version = System.Diagnostics.FileVersionInfo.GetVersionInfo(page.Assembly.Location).FileVersion;
        Response.Write("{\"compiled\":" + (compiled ? "true" : "false") + ",\"handler\":" + (handler ? "true" : "false") + ",\"websiteDll\":\"" + version + "\",\"error\":\"" + HttpUtility.JavaScriptStringEncode(error) + "\"}");
    }
</script>
