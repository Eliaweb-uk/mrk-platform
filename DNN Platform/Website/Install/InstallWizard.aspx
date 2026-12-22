<%@ Page Language="C#" AutoEventWireup="false" Inherits="DotNetNuke.Services.Install.InstallWizard" CodeBehind="InstallWizard.aspx.cs" %>
<%@ Register TagPrefix="dnn" TagName="Label" Src="~/controls/LabelControl.ascx" %>

<%@ Register TagPrefix="dnn" Namespace="DotNetNuke.Web.UI.WebControls.Internal" Assembly="DotNetNuke.Web" %>
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">
<html xmlns="http://www.w3.org/1999/xhtml" lang="<%= System.Globalization.CultureInfo.CurrentUICulture.Name %>" dir="<%= System.Globalization.CultureInfo.CurrentUICulture.TextInfo.IsRightToLeft ? "rtl" : "ltr" %>">
<head runat="server">
    <title></title>
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    <script>/* MRK: dark by default, the header button stores the choice. */(function(){try{var t=localStorage.getItem('mrk-wizard-theme');if(t==='light'||t==='dark'){document.documentElement.setAttribute('data-theme',t);}}catch(e){}window.mrkToggleTheme=function(b){var d=document.documentElement,n=d.getAttribute('data-theme')==='light'?'dark':'light';d.setAttribute('data-theme',n);b.setAttribute('aria-pressed',n==='dark'?'true':'false');try{localStorage.setItem('mrk-wizard-theme',n);}catch(e){}};document.addEventListener('DOMContentLoaded',function(){var b=document.querySelector('.mrk-theme-toggle');if(b){b.setAttribute('aria-pressed',document.documentElement.getAttribute('data-theme')==='light'?'false':'true');}});})();</script>
    <meta name="theme-color" content="#8121DD" />
    <link rel="icon" type="image/x-icon" href="../favicon.ico" />
    <link rel="icon" type="image/png" sizes="32x32" href="../favicon-32x32.png" />
    <link rel="apple-touch-icon" sizes="180x180" href="../apple-touch-icon.png" />
    <asp:PlaceHolder runat="server" ID="ClientDependencyHeadCss"></asp:PlaceHolder>
    <asp:PlaceHolder runat="server" ID="ClientDependencyHeadJs"></asp:PlaceHolder>
    <link rel="stylesheet" type="text/css" href="../Portals/_default/skins/_default/WebControlSkin/default/combobox.default.css?refresh" />
    <script type="text/javascript" src="../Resources/Shared/scripts/jquery/jquery.min.js"></script>
	<script type="text/javascript" src="../Resources/Shared/scripts/jquery/jquery-migrate.min.js"></script>
    <script type="text/javascript" src="../Resources/Shared/Scripts/jquery/jquery-ui.min.js"></script>
    <script type="text/javascript" src="../Resources/Shared/Scripts/jquery/jquery.hoverIntent.min.js"></script>
    <script type="text/javascript" src="../Resources/Shared/scripts/dnn.PasswordStrength.js"></script>
    <script type="text/javascript" src="../DesktopModules/Admin/Security/Scripts/dnn.PasswordComparer.js"></script>
    <script type="text/javascript" src="../Resources/Shared/scripts/dnn.jquery.extensions.js"></script>
    <script type="text/javascript" src="../Resources/Shared/scripts/dnn.jquery.tooltip.js"></script>
    <asp:placeholder id="SCRIPTS" runat="server"></asp:placeholder>
</head>
<body>
    <asp:placeholder runat="server" id="ClientResourceIncludes" />
    <form id="form1" runat="server">
        <asp:ScriptManager ID="scManager" runat="server" EnablePageMethods="true"></asp:ScriptManager>
        <script type="text/javascript" src="../Resources/Shared/scripts/dnn.jquery.js"></script>
        <asp:placeholder id="BodySCRIPTS" runat="server">
        </asp:placeholder>


    <div class="install">
        <div class="mrk-brand">
            <img src="../images/eliaweb-mark.png" alt="Eliaweb" />
<div><strong>MRK Platform (DNN)</strong><span><%= LocalizeString("BrandTagline") %></span></div>
            <% var mrkBuild = new Version(((System.Reflection.AssemblyFileVersionAttribute)Attribute.GetCustomAttribute(typeof(DotNetNuke.Common.Globals).Assembly, typeof(System.Reflection.AssemblyFileVersionAttribute))).Version); %>
            <bdi class="mrk-release">v<%= mrkBuild.ToString(3) %> · R<%= mrkBuild.Revision %></bdi>
            <% var mrkThemeLang = System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName; var mrkThemeLabel = mrkThemeLang == "fa" ? "تم روشن یا تیره" : mrkThemeLang == "ar" ? "الوضع الفاتح أو الداكن" : "Light or dark theme"; %>
            <button type="button" class="mrk-theme-toggle" onclick="mrkToggleTheme(this)" aria-pressed="true" title="<%= mrkThemeLabel %>" aria-label="<%= mrkThemeLabel %>"></button>
    <div id="languageFlags" class="wizard-language" runat="server" clientidmode="Static">
        <label for="wizardLanguagePicker"><%= LocalizeString("WizardLanguagePrompt") %></label>
        <div class="wizard-language-control">
            <select id="wizardLanguagePicker" onchange="installWizard.changePageLocale(this.value);">
                <option value="en-US">EN-US — English (United States)</option>
                <option value="en-GB">EN-GB — English (United Kingdom)</option>
                <option value="en-AU">EN-AU — English (Australia)</option>
                <option value="fa-IR">FA — فارسی</option>
                <option value="ar-SA">AR — العربية</option>
                <option value="he-IL">HE — עברית</option>
                <option value="ur-PK">UR — اردو</option>
                <option value="ps-AF">PS — پښتو</option>
                <option value="pt-PT">PT — Português</option>
                <option value="zh-CN">ZH — 中文</option>
                <option value="ja-JP">JA — 日本語</option>
                <option value="ko-KR">KO — 한국어</option>
                <option value="cy-GB">CY — Cymraeg</option>
                <option value="nb-NO">NB — Norsk bokmål</option>
                <option value="sv-SE">SV — Svenska</option>
                <option value="fi-FI">FI — Suomi</option>
                <option value="ru-RU">RU — Русский</option>
                <option value="uk-UA">UK — Українська</option>
                <option value="da-DK">DA — Dansk</option>
                <option value="hi-IN">HI — हिन्दी</option>
                <option value="tr-TR">TR — Türkçe</option>
                <option value="az-Latn-AZ">AZ — Azərbaycanca</option>
                <option value="uz-Latn-UZ">UZ — O‘zbekcha</option>
                <option value="de-DE">DE — Deutsch</option>
                <option value="es-ES">ES — Español</option>
                <option value="fr-FR">FR — Français</option>
                <option value="it-IT">IT — Italiano</option>
                <option value="nl-NL">NL — Nederlands</option>
            </select>
        </div>
    </div>
        </div>
        <h2 class="dnnForm dnnInstall dnnClear" >
            <asp:Label id="lblDotNetNukeInstalltion" runat="server" ResourceKey="InstallTitle" />
            <hr/>
        </h2>
        <asp:Label ID="lblError" runat="server" CssClass="dnnFormMessage dnnFormError" />
		<div id="permissionCheckMessage">
            <span class="NormalBold promptMessage permissionCheck"></span>
        </div>
        <div id="tabs" class="dnnWizardTab">
            <ul>
                <li id="accountInfo"><a href="#installAccountInfo">
                    <div class="dnnWizardStep">
                        <span class="dnnWizardStepNumber">1</span>
                        <span class="dnnWizardStepTitle"><%= LocalizeString("AccountInfo")%></span>
                        <span class="dnnWizardStepArrow"></span>
                    </div>
                    </a>
                </li>
                <li id="installInfo"><a href="#installInstallation">
                     <div class="dnnWizardStep">
                        <span class="dnnWizardStepNumber">2</span>
                        <span class="dnnWizardStepTitle"><%= LocalizeString("Installation")%></span>
                        <span class="dnnWizardStepArrow"></span>
                    </div>
                    </a>
                 </li>
                <li id="webInfo"><a href="#installViewWebsite">
                     <div class="dnnWizardStep">
                        <span><img id="finishImage" src="../images/finishflag.png" alt="" /></span>
                        <span class="dnnWizardStepTitle"><%= LocalizeString("ViewWebsite")%></span>
                    </div>
                </a>
                </li>
            </ul>
            <div class="installAccountInfo dnnClear" id="installAccountInfo">
                <asp:Label ID="lblAccountInfoIntro" runat="server" ResourceKey="AccountInfoIntro" />
				<asp:Label ID="lblIntroDetail" runat="Server" ResourceKey="IntroDetail" />
                <p style="display: block; margin: 10px 0 10px 0;">
                    <asp:Label ID="lblAccountInfoError" runat="server" CssClass="dnnFormMessage dnnFormError" />
                </p>
                <div id="adminInfo" runat="Server" visible="True" class="dnnForm">
                    <dnn:Label ID="lblAdminInfo" runat="server" CssClass="tabSubTitle" ResourceKey="AdminInfo" />
                    <asp:Label ID="lblAdminInfoError" runat="server" CssClass="NormalRed"/>
                    <div class="dnnFormItem dnnFormPassword">
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblUsername" runat="server" ControlName="txtUsername" ResourceKey="UserName" CssClass="dnnFormRequired"/>
                            <asp:TextBox ID="txtUsername" runat="server"/>
                            <asp:RequiredFieldValidator ID="valUsername" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="UserName.Required" Display="Dynamic" ControlToValidate="txtUsername" />
                        </div>
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblPassword" runat="server" ControlName="txtPassword" ResourceKey="Password" CssClass="dnnFormRequired"/>
                            <asp:Panel ID="passwordContainer" runat="server" class="password-strength-container">
                                <asp:TextBox ID="txtPassword" runat="server" TextMode="Password"/>
                            </asp:Panel>
                            <asp:RequiredFieldValidator ID="valPassword" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="Password.Required" Display="Dynamic" ControlToValidate="txtPassword" />
                        </div>
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblConfirmPassword" runat="server" ControlName="txtConfirmPassword" ResourceKey="Confirm" CssClass="dnnFormRequired" />
                            <asp:TextBox ID="txtConfirmPassword" runat="server" TextMode="Password" />
                            <asp:RequiredFieldValidator ID="valConfirmPassword" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="Confirm.Required" Display="Dynamic" ControlToValidate="txtConfirmPassword" />
                        </div>
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblEmail" runat="server" ControlName="txtEmail" ResourceKey="Email" CssClass="dnnFormRequired"/>
                            <asp:TextBox ID="txtEmail" runat="server"/>
                            <asp:RequiredFieldValidator ID="valEmail" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="Email.Required" Display="Dynamic" ControlToValidate="txtEmail" />
                            <asp:RegularExpressionValidator ID="valEmailValid" runat="server" cssclass="dnnFormMessage dnnFormError dnnRequired" display="Dynamic" resourcekey="Email.Invalid" ControlToValidate="txtEmail" />
                        </div>
                    </div>
                </div>
                <div id="websiteInfo" runat="Server" visible="True" class="dnnForm">
                    <dnn:Label ID="lblWebsiteInfo" runat="server" CssClass="tabSubTitle" ResourceKey="WebsiteInfo"/>
                    <asp:Label ID="lblWebsiteInfoError" runat="server" CssClass="dnnFormMessage dnnFormError" />
                    <div class="dnnFormItem">
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblWebsiteName" runat="server" ControlName="txtWebsiteName" ResourceKey="WebsiteName" CssClass="dnnFormRequired" />
                            <asp:TextBox ID="txtWebsiteName" runat="server"/>
                            <asp:RequiredFieldValidator ID="valWebsiteName" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="WebsiteName.Required" Display="Dynamic" ControlToValidate="txtWebsiteName"  />
                        </div>
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblWebsiteSsl" runat="server" ControlName="chkWebsiteSsl" ResourceKey="WebsiteSsl" />
                            <asp:CheckBox ID="chkWebsiteSsl" runat="server" />
                        </div>
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblTemplate" runat="server" ControlName="templateList" ResourceKey="WebsiteTemplate" />
                            <dnn:DnnComboBox id="templateList"  runat="server" CausesValidation="False" />
                        </div>
                        <div id="languagesRow" runat="server" class="dnnFormItem">
                            <dnn:Label ID="lblLanguage" runat="server" ControlName="languageList" ResourceKey="Language" />
                            <dnn:DnnComboBox ID="languageList" runat="server" DataTextField="Text" DataValueField="Code">
                            </dnn:DnnComboBox>
                            <br/>
                            <asp:Label ID="lblLegacyLangaugePack" runat="server" CssClass="NormalBold" />
                        </div>
                    </div>
                </div>
                <div id="databaseInfo" runat="Server" visible="True" class="dnnForm">
                    <dnn:Label id="lblDatabaseInfo" runat="server" CssClass="tabSubTitle" ResourceKey="DatabaseInfo" />
                    <div>
                        <asp:Label ID="lblDatabaseInfoMsg" runat="server" CssClass="databaseCheck promptMessage NormalBold" />
                    </div>
                    <div class="dnnFormItem">
                        <div class="dnnFormItem">
                            <dnn:Label ID="lblDatabaseSetup" runat="server" ControlName="rblDatabaseSetup" ResourceKey="DatabaseSetup"/>
                            <asp:RadioButtonList ID="databaseSetupType" runat="server" RepeatDirection="Horizontal" >
                                <asp:ListItem Value="standard" ResourceKey="DatabaseStandard" Selected="True" />
                                <asp:ListItem Value="advanced" ResourceKey="DatabaseAdvanced" />
                            </asp:RadioButtonList>
                        </div>
                        <div id="StandardDatabaseMsg" class="dnnFormItem">
                            <div class="dnnLabel"></div>
                            <asp:Label ID="lblStandardDatabaseMsg" runat="server" CssClass="dnnFormMessage" ResourceKey="StandardDatabaseMsg" />
                        </div>
                        <div id="advancedDatabase" class="dnnFormItem" style="display:none">
                            <div class="dnnFormItem">
                                <dnn:Label ID="lblDatabaseType" runat="server" ControlName="rblDatabaseType" ResourceKey="DatabaseType"/>
                                <asp:RadioButtonList ID="databaseType" runat="server" RepeatDirection="Horizontal">
                                    <asp:ListItem Value="express" ResourceKey="SqlTypeExpress" Selected="True" />
                                    <asp:ListItem Value="server" ResourceKey="SqlTypeServer"/>
                                </asp:RadioButtonList>
                            </div>
                            <div class="dnnFormItem">
                                <dnn:Label ID="lblDatabaseServerName" runat="server" ControlName="txtDatabaseServerName" ResourceKey="DatabaseServer" CssClass="dnnFormRequired"/>
                                <asp:TextBox ID="txtDatabaseServerName" runat="server"/>
                                <asp:RequiredFieldValidator ID="valDatabaseServerName" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="DatabaseServer.Required" Display="Dynamic" ControlToValidate="txtDatabaseServerName" />
                            </div>
                            <div class="dnnFormItem" id="databaseFilename">
                                <dnn:Label ID="lblDatabaseFilename" runat="server" ControlName="txtDatabaseFilename" ResourceKey="DatabaseFilename" CssClass="dnnFormRequired"/>
                                <asp:TextBox ID="txtDatabaseFilename" runat="server"/>
                                <asp:RequiredFieldValidator ID="valDatabaseFilename" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="DatabaseFilename.Required" Display="Dynamic" ControlToValidate="txtDatabaseFilename" />
                            </div>
                            <div class="dnnFormItem" id="databaseName" style="display: none">
                                <dnn:Label ID="lblDatabaseName" runat="server" ControlName="txtDatabaseName" ResourceKey="DatabaseName" CssClass="dnnFormRequired"/>
                                <asp:TextBox ID="txtDatabaseName" runat="server"/>
                                <asp:RequiredFieldValidator ID="valDatabaseName" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="DatabaseName.Required" Display="Dynamic" ControlToValidate="txtDatabaseName" />
                            </div>

                            <div id="dbSecurityTypeRow" class="dnnFormItem">
                                <dnn:Label ID="lblDatabaseSecurity" runat="server" ControlName="rblDatabaseSecurity" ResourceKey="DatabaseSecurity"/>
                                <asp:RadioButtonList ID="databaseSecurityType" runat="server" RepeatDirection="Horizontal">
                                    <asp:ListItem Value="integrated" ResourceKey="DbSecurityIntegrated" Selected="True" />
                                    <asp:ListItem Value="userDefined" ResourceKey="DbSecurityUserDefined" />
                                </asp:RadioButtonList>
                            </div>
                            <div id="securityUserDefined" class="dnnFormItem" style="display:none; padding-top: 5px;">
                                <div class="dnnFormItem">
                                    <dnn:Label ID="lblDatabaseUsername" runat="server" ControlName="txtDatabaseUsername" ResourceKey="DatabaseUsername" CssClass="dnnFormRequired" />
                                    <asp:TextBox ID="txtDatabaseUsername" runat="server"/>
                                    <asp:RequiredFieldValidator ID="valDatabaseUsername" CssClass="dnnFormMessage dnnFormError dnnRequired" runat="server" resourcekey="DatabaseUsername.Required" Display="Dynamic" ControlToValidate="txtDatabaseUsername" />
                                </div>
                                <div class="dnnFormItem">
                                    <dnn:Label ID="lblDatabasePassword" runat="server" ControlName="txtDatabasePassword" ResourceKey="DatabasePassword" />
                                    <asp:TextBox ID="txtDatabasePassword" runat="server" TextMode="Password"/>
                                </div>
                            </div>
                            <div class="dnnFormItem">
                                <dnn:Label ID="lblDatabaseRunAs" runat="server" ControlName="txtDatabaseRunAs" ResourceKey="DatabaseRunAs"  />
                                <asp:CheckBox ID="databaseRunAs" runat="server" ResourceKey="DatabaseOwner" />
                            </div>
                        </div>
                        <div id="databaseError" class="dnnFormItem">
                            <dnn:Label ID="lblDatabaseConnectionError" runat="server" ResourceKey="DatabaseConnectionError"/>
                            <asp:Label ID="lblDatabaseError" runat="server" CssClass="NormalRed" />
                        </div>

                    </div>
                </div>
                <hr/>
                <ul class="dnnForm dnnActions dnnClear">
                    <li>
                        <asp:LinkButton id="continueLink" runat="server" CssClass="dnnPrimaryAction dnnDisabledAction" resourcekey="cmdContinue" />
                    </li>
                </ul>
            </div>
            <div class="installInstallation dnnClear" id="installInstallation">
                <asp:Label ID="lblInstallationIntroInfo" runat="server" CssClass="installIntro" ResourceKey="InstallationIntroInfo" />
                <div id="installInstallationPanel" runat="Server" visible="True" class="dnnForm ui-tabs-panel">
                    <div class="dnnFormItem">
                        <div id="installation-progress">
                            <div class="mrk-progress-meta">
                                <span id="timer"> </span>
                                <span id="percentage" role="status" aria-live="polite"> </span>
                            </div>
                            <div class="dnnProgressbar">
                                <progress id="progressbar" value="0" max="100" aria-labelledby="percentage"></progress>
                            </div>
                            <div id="installation-buttons">
                                <a id="retry" href="javascript:void(0)" class="dnnPrimaryAction"><%= LocalizeString("Retry") %></a>
                                <a id="seeLogs" href="javascript:void(0)" class="dnnSecondaryAction"><%= LocalizeString("SeeLogs") %></a>
								<asp:LinkButton ID="visitSite" runat="server" resourcekey="VisitWebsite" CssClass="dnnPrimaryAction visitSiteLink" />
                            </div>
							<hr />
                            <div id="installation-log-container" class="dnnScroll">
                                <div id="installation-log" ></div>
                            </div>
                        </div>
                        <div id="installation-steps">
                            <p class="step-notstarted" id="FileAndFolderPermissionCheck"><span class="states-icons"></span><%= LocalizeString("FileAndFolderPermissionCheck")%></p>
                            <p class="step-notstarted" id="DatabaseInstallation"><span class="states-icons"></span><%= LocalizeString("DatabaseInstallation") %></p>
                            <p class="step-notstarted" id="ExtensionsInstallation"><span class="states-icons"></span><%= LocalizeString("ExtensionsInstallation") %></p>
                            <p class="step-notstarted" id="WebsiteCreation"><span class="states-icons"></span><%= LocalizeString("WebsiteCreation") %></p>
                            <p class="step-notstarted" id="SuperUserCreation"><span class="states-icons"></span><%= LocalizeString("SuperUserCreation") %></p>
                        </div>
                    </div>
                </div>
            </div>

            <div class="installViewWebsite" id="installViewWebsite">
                <div id="installViewWebsite" runat="Server" visible="True" class="dnnForm">
                </div>
            </div>
       </div>
    </div>

    <br/><br/><br/>

        <input id="ScrollTop" runat="server" name="ScrollTop" type="hidden" />
        <input type="hidden" id="__dnnVariable" runat="server" />
        <input id="PageLocale" runat="server" name="PageLanguage" type="hidden" value="" />
        <asp:Label ID="txtErrorMessage" runat="server" />
    </form>

    <!-- InstallWizard() -->
    <script type="text/javascript">
        var installWizard = new InstallWizard();
        function InstallWizard() {
            this.installInfo = { };
            //****************************************************************************************
            // PAGE FUNCTIONS
            //****************************************************************************************
            this.changePageLocale = function (locale) {
                $("#PageLocale")[0].value = locale;
                installWizard.applyLocale(locale);
                document.getElementById('form1').submit();
            };
            this.applyLocale = function (locale) {
                var rtl = /^(fa|ar|he|ur|ps)(-|$)/i.test(locale);
                document.documentElement.lang = locale;
                document.documentElement.dir = rtl ? 'rtl' : 'ltr';
                document.body.classList.toggle('rtl', rtl);
                $('#wizardLanguagePicker').val(locale);
            };
            //Shows or clears the mismatch message. Continue itself is handled by refreshContinue.
            this.confirmPasswords = function () {
                var same = $('#<%= txtPassword.ClientID %>').val() === $('#<%= txtConfirmPassword.ClientID %>').val();
                $('#<%= lblAdminInfoError.ClientID %>').text(same ? '' : '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("PasswordMismatch"))%>');
                if (!same) {
                    $("#continueLink").addClass('dnnDisabledAction');
                }
                return same;
            };
            this.validatePassword = function () {
                if ($('#<%= txtPassword.ClientID %>').val() !== '' && ($('#<%= txtConfirmPassword.ClientID %>').val() === '' || installWizard.confirmPasswords())) {
                    installWizard.checkPassword();
                }
                installWizard.refreshContinue();
            };
            //Asks the server once per password whether it meets the site's rules.
            this.passwordCheck = { value: null, valid: false, pending: null };
            this.checkPassword = function () {
                var check = installWizard.passwordCheck;
                var password = $('#<%= txtPassword.ClientID %>').val();
                if (check.value === password) {
                    $('#<%= lblAdminInfoError.ClientID %>').text(check.valid ? '' : '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("InputErrorInvalidPassword"))%>');
                    return;
                }
                if (check.pending === password) {
                    return;
                }
                check.pending = password;
                PageMethods.ValidatePassword(password, function (result) {
                    if (check.pending === password) {
                        check.pending = null;
                    }
                    if ($('#<%= txtPassword.ClientID %>').val() !== password) {
                        return;
                    }
                    check.value = password;
                    check.valid = !!result;
                    if ($('#<%= txtConfirmPassword.ClientID %>').val() === '' || $('#<%= txtConfirmPassword.ClientID %>').val() === password) {
                        $('#<%= lblAdminInfoError.ClientID %>').text(check.valid ? '' : '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("InputErrorInvalidPassword"))%>');
                    }
                    installWizard.refreshContinue();
                }, function () {
                    if (check.pending === password) {
                        check.pending = null;
                    }
                });
            };
            //True when every visible required box has a value. Never shows a message, only hides the ones that no longer apply.
            this.requiredFilled = function () {
                var filled = true;
                $(".dnnRequired").each(function () {
                    var id = $(this).attr("id");
                    var $input = $("#" + id.replace("val", "txt"));
                    var $check = $("#" + id.replace("val", "chk"));
                    if ($input.length) {
                        if ($input.val().length > 0) {
                            $(this).hide();
                        } else if ($input.is(':visible')) {
                            filled = false;
                        }
                    } else if ($check.length && !$check.is(':checked')) {
                        filled = false;
                    }
                });
                return filled;
            };
            //Continue is on when the form is complete, whatever order it was filled in.
            this.submitting = false;
            this.refreshContinue = function () {
                if (installWizard.submitting) {
                    return;
                }
                var password = $('#<%= txtPassword.ClientID %>').val();
                var complete = installWizard.requiredFilled() && password !== '' && password === $('#<%= txtConfirmPassword.ClientID %>').val();
                var check = installWizard.passwordCheck;
                $("#continueLink").toggleClass('dnnDisabledAction', !(complete && check.value === password && check.valid));
                if (complete && check.value !== password) {
                    installWizard.checkPassword();
                }
            };
            this.submitDone = function () {
                installWizard.submitting = false;
                installWizard.refreshContinue();
            };
            this.validateInput = function () {
                var validated = true;
                $.each($(".dnnRequired"), function () {
                    var id = $(this).attr("id");
                    var $input = $("#" + id.replace("val", "txt"));
                    if ($input.length) {
                        if ($input.is(':visible') && $input.val().length < 1) {
                            $(this).show();
                            validated = false;
                        }
                    } else {
                        var $check = $("#" + id.replace("val", "chk"));
                        if ($check.length && !$check.is(':checked')) {
                            if ($check.data('show-error')) {
                                $(this).show();
                            }
                            validated = false;
                        } else {
                            $(this).hide();
                        }
                    }
                });
                return validated;
            };
            this.disableValidators = function () {
                if ((typeof (Page_Validators) != 'undefined') && (Page_Validators != null)) {
                    for (var i = 0; i < Page_Validators.length; i++) {
                        ValidatorEnable(Page_Validators[i], false);
                    }
                }
            };
            this.InitializeInstallScreen = function () {
                //Page Locale
                installWizard.applyLocale($("#PageLocale")[0].value || 'en-US');
                //Reset Validation
                $('.dnnRequired').hide();
                //Database Init
                this.toggleDatabaseType(true);
                this.toggleDatabaseSecurity(true);
                this.checkingDatabase();
                this.checkingPermission();
                $('#<%= lblDatabaseInfoMsg.ClientID %>').text('');
                $("#databaseError").hide();
                $('#StandardDatabaseMsg').hide();
                $('#valQualifier').hide();
                PageMethods.VerifyDatabaseConnectionOnLoad(function (result) {
                    clearInterval(installWizard.loadingIntervalId);
                    $('#<%= lblDatabaseInfoMsg.ClientID %>').text('');
                    if (result) {
                        $('#<%= lblDatabaseInfoMsg.ClientID %>').removeClass("promptMessage");
                        $('#advancedDatabase').slideUp('fast');
                        $('#advancedDatabase').hide();
                        $('#StandardDatabaseMsg').hide();
                        installWizard.ValidDatabaseConnection = true;
                    } else {
                        $('#<%= lblDatabaseInfoMsg.ClientID %>').removeClass("promptMessage");
                        $('#StandardDatabaseMsg').show();
                        $('#advancedDatabase').slideDown();
                        $('#advancedDatabase').show();
                        $('#databaseSetupType').find("input[value='advanced']").attr("checked", "checked");
                        $('#databaseSetupType').find("input[value='standard']").attr("disabled", "true");
                        $('#databaseSetupType input:radio:checked').trigger('click');
                    }
                    installWizard.refreshContinue();
                });
                PageMethods.ValidatePermissions(function (result) {
                    clearInterval(installWizard.checkPermissionIntervalId);
                    $(".permissionCheck").html('');
                    if (!result.Item1) {
                        $(".permissionCheck").html(result.Item2).removeClass("promptMessage").dialog({
                            classes: {
                                "ui-dialog": "dnnFormPopup"
                            },
                            modal: true,
                            width: 950,
                            height: 550,
                            position: "center",
                            autoOpen: true,
                            resizable: false,
                            closeOnEscape: false,
                            draggable: false
                        });
                    } else {
                        $(".permissionCheck").parent().hide();
                    }
                });
            };
            this.toggleAdvancedDatabase = function(animation) {
                var databaseType = $('#<%= databaseSetupType.ClientID %> input:checked').val(); /*standard, advanced*/
                if (databaseType == "advanced") {
                    animation ? $('#advancedDatabase').slideDown() : $('#advancedDatabase').show();
                } else {
                    animation ? $('#advancedDatabase').slideUp('fast') : $('#advancedDatabase').hide();
                }
            };
            this.toggleDatabaseType = function() {
                var databaseType = $('#<%= databaseType.ClientID %> input:checked').val(); /*express, server*/
                if (databaseType == "express") {
                    $('#databaseFilename').show();
                    $('#databaseName').hide();
                    $("#dbSecurityTypeRow").hide();
                    $("#databaseRunAs").attr("checked", true).attr("disabled", true);
                } else {
                    $('#databaseName').show();
                    $('#databaseFilename').hide();
                    $("#dbSecurityTypeRow").show();
                    $("#databaseRunAs").attr("disabled", false);
                }
            };
            this.toggleDatabaseSecurity = function(animation) {
                var databaseSecurityType = $('#<%= databaseSecurityType.ClientID %> input:checked').val(); /*integrated, userDefined*/
                if (databaseSecurityType == "userDefined") {
                    animation ? $('#securityUserDefined').slideDown() : $('#securityUserDefined').show();
                } else {
                    animation ? $('#securityUserDefined').slideUp('fast') : $('#securityUserDefined').hide();
                }
            };
            this.loadingIntervalId = null;
            this.checkingDatabase = function () {
                clearInterval(installWizard.loadingIntervalId);
                $('#<%= lblDatabaseInfoMsg.ClientID %>').removeClass("promptMessageError");
                $('#<%= lblDatabaseInfoMsg.ClientID %>').addClass("promptMessage");
                var i = 0;
                $(".databaseCheck").html('<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("TestingDatabase"))%>');
                var origtext = $(".databaseCheck").html();
                var text = origtext;
                installWizard.loadingIntervalId = setInterval(function () {
                    $(".databaseCheck").html(text + Array((++i % 6) + 1).join("."));
                    if (i === 6) text = origtext;
                }, 500);
            };
            this.checkingPermission = function () {
                clearInterval(installWizard.checkPermissionIntervalId);
                $('.permissionCheck').removeClass("promptMessageError").addClass("promptMessage").parent().show();
                var i = 0;
                $(".permissionCheck").html('<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("FileAndFolderPermissionCheckTitle.Text"))%>');
                var origtext = $(".permissionCheck").html();
                var text = origtext;
                installWizard.checkPermissionIntervalId = setInterval(function () {
                    $(".permissionCheck").html(text + Array((++i % 6) + 1).join("."));
                    if (i === 6) text = origtext;
                }, 500);
            };
            this.showInstallationTab = function () {
                $("#tabs").tabs('enable', 1);
                $("#tabs").tabs('option', 'active', 1);
                $("#tabs").tabs('disable', 0);
                installWizard.disableValidators();
                $("#languageFlags").hide();
            };
            this.showAccountInfoTab = function() {
                $("#tabs").tabs('enable', 0);
                $("#tabs").tabs('option', 'active', 0);
                $("#tabs").tabs('disable', 1);
                $("#languageFlags").show();
            };
            this.finishInstall = function () {
                installWizard.stopProgressBar();
                $('#seeLogs, #visitSite').removeClass('dnnDisabledAction');
                $('#installation-steps > p').attr('class', 'step-done');
                $('#tabs ul li a[href="#installInstallation"]').parent().removeClass('ui-tabs-active ui-state-active');
                $('#tabs ul li a[href="#installInstallation"]').parent().addClass('ui-state-disabled');
                $('#tabs ul li a[href="#installViewWebsite"]').parent().addClass('ui-tabs-active ui-state-active');
                $('.dnnWizardStepArrow', $('#tabs ul li a[href="#installAccountInfo"]')).css('background-position', '0 -401px');
                $('.dnnWizardStepArrow', $('#tabs ul li a[href="#installInstallation"]')).css('background-position', '0 -401px');
                $('.dnnWizardStepArrow', $('#tabs ul li a[href="#installInstallation"]')).css('background-position', '0 -201px');
                $('#tabs ul').css('background-position', '0 -100px');
                installWizard.visitHome();
            };
            this.visitHome = async function () {
                if (installWizard.openingHome) return;
                installWizard.openingHome = true;
                document.body.classList.add('mrk-opening-home');
                const home = new URL('<%= ResolveUrl("~/") %>', window.location.origin);
                try {
                    for (let attempt = 0; attempt < 8; attempt++) {
                        try {
                            const response = await fetch(home, { credentials: 'same-origin', cache: 'reload' });
                            if (response.ok && new URL(response.url).href === home.href) {
                                window.location.replace(home.href);
                                return;
                            }
                        } catch (error) { /* IIS may still be restarting. */ }
                        await new Promise(resolve => setTimeout(resolve, 1500));
                    }
                    $('#seeLogs').trigger('click');
                } finally {
                    document.body.classList.remove('mrk-opening-home');
                    installWizard.openingHome = false;
                }
            };
            this.progressBarIntervalId = {};
            this.timerIntervalId = {};
            this.IsQueryingInstallProgress = false;
            this.startProgressBar = function () {
                $("#timer").html('0:00 ' + '<%= System.Web.HttpUtility.JavaScriptStringEncode(LocalizeString("TimerMinutes")) %>');
                var totalSeconds = 0;
                var minutes = 0;

                installWizard.progressBarIntervalId = setInterval(function () {
                    $.getInstallProgress();
                }, 500);

                installWizard.timerIntervalId = setInterval(function () {
                    totalSeconds = totalSeconds + 1;
                    minutes = minutes + Math.floor(totalSeconds / 60);
                    totalSeconds = totalSeconds % 60;
                    var seconds = Math.floor(totalSeconds);
                    // Pad the minutes and seconds with leading zeros, if required
                    seconds = (seconds < 10 ? "0" : "") + seconds;

                    $("#timer").html(minutes + ":" + seconds + ' <%= System.Web.HttpUtility.JavaScriptStringEncode(LocalizeString("TimerMinutes")) %>');
                }, 1000);
            };
            this.stopProgressBar = function () {
                clearInterval(installWizard.timerIntervalId);
                clearInterval(installWizard.progressBarIntervalId);
            };
            this.install = function () {
                $.startProgressbar();
                //Call PageMethod which triggers long running operation
                PageMethods.RunInstall($("#PageLocale")[0].value, function () {

                }, function (err) {
                    if (err._statusCode === 500 && !err._stackTrace) { //the error thrown by azure proxy, then need ignore.
                        return;
                    }

                    $.stopProgressbarOnError();
                });
                $('#seeLogs, #visitSite, #retry').addClass('dnnDisabledAction');
                document.querySelector("#progressbar").value = 0;
                $("#percentage").text('0% ');
                $("#timer").html('0:00 ' + '<%= System.Web.HttpUtility.JavaScriptStringEncode(LocalizeString("TimerMinutes")) %>');
            };

            // Banner Rotator
            this.online = navigator.onLine;
            this.bannerIndex = 1;
            this.bannerMaxIndex = 0;
            this.bannerError = function (image) {
                this.bannerMaxIndex = this.bannerIndex - 1;
                if (this.bannerIndex == 2) {
                    this.bannerIndex = -1;
                } else {
                    this.bannerIndex = 1;
                }
                if (!/\/images\/eliaweb-mark.png$/.test(image.src))
                    image.src = "../images/eliaweb-mark.png";
                $("#bannerLink").attr("href", "");
                $("#bannerLink").attr("target", "");
                $("#bannerLink").click(function(){ return false;});
            };
        }
    </script>

    <!-- Page Level -->
    <script type="text/javascript">

        function LegacyLangaugePack(version) {
            $('#<%= lblLegacyLangaugePack.ClientID %>')[0].innerText = '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("LegacyLangaugePack"))%>' + version;
        }
        function ClearLegacyLangaugePack() {
            $('#<%= lblLegacyLangaugePack.ClientID %>')[0].innerText = '';
        }

        /*globals jQuery, window, Sys */
        (function ($, Sys) {
            $(function () {
                $("#tabs").on("tabscreate", function (event, ui) {
                    var index = 0, selectedIndex = 0;
                    $('.ui-tabs-nav li', $(this)).each(function () {
                        if ($(this).hasClass('ui-tabs-active'))
                            selectedIndex = index;
                        index++;
                    });
                    $('.dnnWizardStepArrow', $(this)).eq(selectedIndex).css('background-position', '0 -299px');
                    if (selectedIndex)
                        $('.dnnWizardStepArrow', $(this)).eq(selectedIndex - 1).css('background-position', '0 -201px');
                });

                $("#tabs").on("tabsactivate", function (event, ui) {
                    var index = ui.newTab.index();
                    $('.dnnWizardStepArrow', $(this)).css('background-position', '0 -401px');
                    $('.dnnWizardStepArrow', $(this)).eq(index).css('background-position', '0 -299px');
                    if (index) {
                        $('.dnnWizardStepArrow', $(this)).eq(index - 1).css('background-position', '0 -201px');
                    }
                });
                $("#tabs").tabs();
                $("#tabs").tabs({ disabled: [1, 2] });
                $('.dnnFormMessage.dnnFormError').each(function () {
                    if ($(this).html().length)
                        $(this).css('display', 'block');
                });
            });

            $(document).ready(function () {
                //Reset Validation
                $('.dnnRequired').hide();

                if(window.location.href.indexOf("&executeinstall")>-1) {
                    installWizard.showInstallationTab();
                    installWizard.install();
                }
                else {
                    //Go to installation page when installation is already in progress
                    PageMethods.IsInstallerRunning(function(result) {
                        if (result == true) {
                            installWizard.showInstallationTab();
                            $.startProgressbar();
                        } else {
                            installWizard.InitializeInstallScreen();
                        }
                    });
                }
            });

            //****************************************************************************************
            // EVENT HANDLER FUNCTIONS
            //****************************************************************************************
            //Database Functions
            $('#<%= databaseSetupType.ClientID %>').change(function () {
                installWizard.toggleAdvancedDatabase(true);
            });
            $('#<%= databaseType.ClientID %>').change(function () {
                installWizard.toggleDatabaseType(true);
            });
            $('#<%= databaseSecurityType.ClientID %>').change(function () {
                installWizard.toggleDatabaseSecurity(true);
            });
            //Password Check
            $('#<%= txtPassword.ClientID %>').focusout(function () {
                installWizard.validatePassword();
            });
            $('#<%= txtConfirmPassword.ClientID %>').focusout(function () {
                installWizard.validatePassword();
            });

            //Every other box counts too. The second look is for rows that are still sliding away.
            $('#installAccountInfo').on('input change', 'input, select', function () {
                if ($('#<%= txtPassword.ClientID %>').val() === $('#<%= txtConfirmPassword.ClientID %>').val() && $('#<%= lblAdminInfoError.ClientID %>').text() === '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("PasswordMismatch"))%>') {
                    $('#<%= lblAdminInfoError.ClientID %>').text('');
                }
                installWizard.refreshContinue();
                setTimeout(installWizard.refreshContinue, 350);
            });

            //Next Step
            $('#<%= continueLink.ClientID %>').click(function () {
                if (!$("#continueLink").hasClass('dnnDisabledAction')) {
                    $("#continueLink").addClass('dnnDisabledAction');
                    if (installWizard.confirmPasswords()) {
                        installWizard.submitting = true;
                        installWizard.installInfo = {
                            username: $('#<%= txtUsername.ClientID %>')[0].value,
                            password: $('#<%= txtPassword.ClientID %>')[0].value,
                            confirmPassword: $('#<%= txtConfirmPassword.ClientID %>')[0].value,
                            email: $('#<%= txtEmail.ClientID %>')[0].value,
                            websiteName: $('#<%= txtWebsiteName.ClientID %>')[0].value,
                            websiteSsl: $('#<%= chkWebsiteSsl.ClientID %>')[0].checked.toString(),
                            template: $('#<%= templateList.ClientID %>').val(),
                            language: $('#<%= languageList.ClientID %>').val(),
                            databaseSetup: $('#<%= databaseSetupType.ClientID %> input:checked').val(),
                            threadCulture: $("#PageLocale")[0].value,
                            databaseServerName: "",
                            databaseFilename: "",
                            databaseType: "",
                            databaseName: "",
                            databaseObjectQualifier: "",
                            databaseSecurity: "",
                            databaseUsername: "",
                            databasePassword: "",
                            databaseRunAsOwner: null,
                        };
                        $('#<%= lblAccountInfoError.ClientID %>').css('display', 'none');
                        var databaseType = $('#<%= databaseSetupType.ClientID %> input:checked').val();
                        if (databaseType == "advanced") {
                            installWizard.installInfo.databaseServerName = $('#<%= txtDatabaseServerName.ClientID %>')[0].value;
                            installWizard.installInfo.databaseFilename = $('#<%= txtDatabaseFilename.ClientID %>')[0].value;
                            installWizard.installInfo.databaseType = $('#<%= databaseType.ClientID %> input:checked').val();
                            installWizard.installInfo.databaseName = $('#<%= txtDatabaseName.ClientID %>')[0].value;
                            installWizard.installInfo.databaseSecurity = $('#<%= databaseSecurityType.ClientID %> input:checked').val();
                            installWizard.installInfo.databaseUsername = $('#<%= txtDatabaseUsername.ClientID %>')[0].value;
                            installWizard.installInfo.databasePassword = $('#<%= txtDatabasePassword.ClientID %>')[0].value;
                            installWizard.installInfo.databaseRunAsOwner = $('#<%= databaseRunAs.ClientID %>')[0].value;
                        }

                        PageMethods.ValidateInput(installWizard.installInfo, function(result) {
                            if (result.Item1) {
                                $('#<%= lblAccountInfoError.ClientID %>').text('');
                                $('#<%= lblDatabaseConnectionError.ClientID %>').html("");
                                $("#databaseError").hide();

                                installWizard.checkingDatabase();
                                PageMethods.VerifyDatabaseConnection(installWizard.installInfo, function(valid) {
                                    clearInterval(installWizard.loadingIntervalId);
                                    $('#<%= lblDatabaseInfoMsg.ClientID %>').text('');
                                    if (valid.Item1) {
                                        $('#<%= lblDatabaseInfoMsg.ClientID %>').removeClass("promptMessage");
                                        //Restart app to refresh config from web.config
                                        var installUrl = new URL(window.location);
                                        installUrl.searchParams.set("culture", $("#PageLocale")[0].value);
                                        installUrl.searchParams.set("initiateinstall", '1');
                                        window.location.replace(installUrl);
                                    } else {
                                        $("#databaseError").show();
                                        $('#<%= lblDatabaseInfoMsg.ClientID %>').removeClass("promptMessage");
                                        $('#<%= lblDatabaseInfoMsg.ClientID %>').addClass("promptMessageError");
                                        $('#<%= lblDatabaseInfoMsg.ClientID %>').text('<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("DatabaseError"))%>');
                                        $('#<%= lblDatabaseError.ClientID %>').html(valid.Item2);
                                        installWizard.submitDone();
                                    }
                                }, function () {
                                    clearInterval(installWizard.loadingIntervalId);
                                    $('#<%= lblDatabaseInfoMsg.ClientID %>').text('');
                                    installWizard.submitDone();
                                });
                            } else {
                                installWizard.validateInput();
                                $('#<%= lblAccountInfoError.ClientID %>').text(result.Item2);
                                $('#<%= lblAccountInfoError.ClientID %>').css('display', 'block');
                                installWizard.submitDone();
                            }
                        }, installWizard.submitDone);
                    }
                } else {
                    installWizard.validateInput();
                }
                return false;
            });

        } (jQuery, window.Sys));
    </script>

    <!-- Progressbar -->
    <script type="text/javascript">
        $.getInstallProgress = function () {
            if (installWizard.IsQueryingInstallProgress) return;
            installWizard.IsQueryingInstallProgress = true;
            $.get(
                "<%= StatusFilename %>?" + Math.random(),
                function (responseText) {
                    try {
                        var statuslines = responseText.split('\n');
                        $.updateProgressbar(statuslines[statuslines.length - 2]);
                    } catch (err) {
                    } // ignore the error
                }).fail(function () {
                installWizard.Status = "";
            }).always(function () {
                installWizard.IsQueryingInstallProgress = false;
            });
        };

        $.updateProgressbar = function (status) {
            var result = jQuery.parseJSON(status);
            if (result !== null) {
                const progressBar = document.querySelector("#progressbar");
                if (result.progress < progressBar.value) return;
                progressBar.value = result.progress;
                $("#percentage").text(result.progress + '% ' + result.details);
                var installationError = result.details.toUpperCase().indexOf('ERROR') > -1;
                if (installationError) {
                    // go through all the result and mark error state
                    for (var i = 0; i < 6; i++) {
                        var done = result["check" + i] === "Done";
                        if (!done) { break; }
                    }
                }
                $.applyCssStyle(result.check0, $('#FileAndFolderPermissionCheck'));
                $.applyCssStyle(result.check1, $('#DatabaseInstallation'));
                $.applyCssStyle(result.check2, $('#ExtensionsInstallation'));
                $.applyCssStyle(result.check3, $('#WebsiteCreation'));
                $.applyCssStyle(result.check4, $('#SuperUserCreation'));
                //If operation is complete
                if (result.complete === true) {
                    installWizard.finishInstall();
                    $('#<%= lblInstallationIntroInfo.ClientID %>').text('<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("InstallationComplete"))%>');
                }
                //If not
                else {
                    if (installationError) { // if error in installation
                        $.stopProgressbarOnError();
                        //Allow user to visit site as long as check 4 worked.
                        if (result["check4"] === "Done") {
                            $('#visitSite').removeClass('dnnDisabledAction');
                        }
                    }
                }
            }
        };

        $.applyCssStyle = function (state, ele) {
            if (!state) state = '';
            switch (state.toLowerCase()) {
            case 'done':
                ele.attr('class', 'step-done');
                break;
            case 'running':
                ele.attr('class', 'step-running');
                break;
            case 'error':
                ele.attr('class', 'step-error');
                break;
            default:
                ele.attr('class', 'step-notstarted');
                break;
            }
        };

        $.startProgressbar = function () {
            $('#seeLogs, #visitSite, #retry').addClass('dnnDisabledAction');
            const progressBar = document.querySelector("#progressbar");                 
            progressBar.value = 0;
            $("#percentage").text('0%');
            installWizard.startProgressBar();
            progressBar.classList.remove('stoppedProgress');
            progressBar.classList.add('inProgress');
        };

        //Stop update progress bar on errors
        $.stopProgressbarOnError = function () {
            $('#seeLogs, #retry').removeClass('dnnDisabledAction');
            if ($.updateProgressbarTimeId) {
                clearTimeout($.updateProgressbarTimeId);
                $.updateProgressbarTimeId = null;
            }
            $('#installation-steps > p.step-running').attr('class', 'step-error');
            installWizard.stopProgressBar();
            const progressBar = document.querySelector("#progressbar");
            progressBar.classList.remove('inProgress');
            progressBar.classList.add('stoppedProgress');
        };

        $(document).ready(function () {
            //Progressbar and button initialization
            document.querySelector("#progressbar").value = 0;
            $('#visitSite, #seeLogs, #retry').addClass('dnnDisabledAction');

            $("#retry").click(function (e) {
                e.preventDefault();
                if (!$(this).hasClass('dnnDisabledAction')) {
                    $('#retry').addClass('dnnDisabledAction');
                    $('#installation-log-container').hide();
                    $.startProgressbar();
                    //Call PageMethod which triggers long running operation
                    PageMethods.RunInstall($("#PageLocale")[0].value, function () {
                    }, function (err) {
                        $.stopProgressbarOnError();
                    });
                }
            });

            var installationLogStartLine = 0;
            var getInstallationLog = function () {
                PageMethods.GetInstallationLog(installationLogStartLine, $("#PageLocale")[0].value, function (result) {
                    if (result) {
                        if (installationLogStartLine === 0)
                            $('#installation-log').html(result);
                        else
                            $('#installation-log').append(result);

                        installationLogStartLine += 500;
                        setTimeout(getInstallationLog, 1000);
                    } else {
                        if (installationLogStartLine === 0)
                            $('#installation-log').html('<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("NoInstallationLog"))%>');
                    }
                }, function (err) {
                });
            };

            $('#seeLogs').click(function (e) {
                e.preventDefault();
                if (!$(this).hasClass('dnnDisabledAction')) {
                    $(this).addClass('dnnDisabledAction');
                    $('#installation-log-container').show();
                    var loading = '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("LoadingInstallationLog"))%>';
                    $('#installation-log').html(loading);
                    getInstallationLog();
                }
            });

            $('#visitSite').click(function (e) {
                e.preventDefault();
                if ($(this).hasClass('dnnDisabledAction')) {
                    return;
                } else {
                    if(installWizard.bannerTimer) {
                        clearInterval(installWizard.bannerTimer);
                    }

                    // Installer files may already be removed at this point, so never post back
                    // to InstallWizard.aspx. Navigate directly to the application root instead.
                    installWizard.visitHome();
                }
            });
        });
    </script>

</body>
</html>
