<%@ Page Language="C#" AutoEventWireup="false" Inherits="DotNetNuke.Services.Install.UpgradeWizard" CodeBehind="UpgradeWizard.aspx.cs" %>

<%@ Register TagPrefix="dnn" TagName="Label" Src="~/controls/LabelControl.ascx" %>
<%@ Register TagPrefix="dnn" Namespace="DotNetNuke.Web.UI.WebControls.Internal" Assembly="DotNetNuke.Web" %>
<%@ Import Namespace="DotNetNuke.Services.Localization" %>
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
  <script type="text/javascript" src="../Resources/Shared/scripts/jquery/jquery.min.js?ver=<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>"></script>
  <script type="text/javascript" src="../Resources/Shared/scripts/jquery/jquery-migrate.min.js?ver=<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>"></script>
  <script type="text/javascript" src="../Resources/Shared/Scripts/jquery/jquery-ui.min.js?ver=<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>"></script>
  <script type="text/javascript" src="../Resources/Shared/Scripts/jquery/jquery.hoverIntent.min.js?ver=<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>"></script>
  <asp:PlaceHolder ID="SCRIPTS" runat="server"></asp:PlaceHolder>
</head>
<body>
  <asp:PlaceHolder runat="server" ID="ClientResourceIncludes" />
  <form id="form1" runat="server">
    <asp:ScriptManager ID="scManager" runat="server" EnablePageMethods="true"></asp:ScriptManager>
    <asp:PlaceHolder ID="BodySCRIPTS" runat="server">
      <script type="text/javascript" src="../js/dnn.js?ver=<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>"></script>
    </asp:PlaceHolder>


    <div class="install">
      <div class="mrk-brand">
        <img src="../images/eliaweb-mark.png" alt="Eliaweb" />
<div><strong>MRK Platform (DNN)</strong><span><%= LocalizeString("BrandTagline") %></span></div>
            <% var mrkBuild = new Version(((System.Reflection.AssemblyFileVersionAttribute)Attribute.GetCustomAttribute(typeof(DotNetNuke.Common.Globals).Assembly, typeof(System.Reflection.AssemblyFileVersionAttribute))).Version); %>
            <bdi class="mrk-release">v<%= mrkBuild.ToString(3) %> · R<%= mrkBuild.Revision %></bdi>
            <% var mrkThemeLang = System.Globalization.CultureInfo.CurrentUICulture.TwoLetterISOLanguageName; var mrkThemeLabel = mrkThemeLang == "fa" ? "تم روشن یا تیره" : mrkThemeLang == "ar" ? "الوضع الفاتح أو الداكن" : "Light or dark theme"; %>
            <button type="button" class="mrk-theme-toggle" onclick="mrkToggleTheme(this)" aria-pressed="true" title="<%= mrkThemeLabel %>" aria-label="<%= mrkThemeLabel %>"></button>
    <div id="languageFlags" class="wizard-language">
      <label for="wizardLanguagePicker"><%= LocalizeString("WizardLanguagePrompt") %></label>
      <div class="wizard-language-control">
        <select id="wizardLanguagePicker" onchange="upgradeWizard.changePageLocale(this.value);">
          <option value="en-US">EN-US — English (United States)</option><option value="en-GB">EN-GB — English (United Kingdom)</option><option value="en-AU">EN-AU — English (Australia)</option>
          <option value="fa-IR">FA — فارسی</option><option value="ar-SA">AR — العربية</option><option value="he-IL">HE — עברית</option><option value="ur-PK">UR — اردو</option><option value="ps-AF">PS — پښتو</option>
          <option value="pt-PT">PT — Português</option><option value="zh-CN">ZH — 中文</option><option value="ja-JP">JA — 日本語</option><option value="ko-KR">KO — 한국어</option>
          <option value="cy-GB">CY — Cymraeg</option><option value="nb-NO">NB — Norsk bokmål</option><option value="sv-SE">SV — Svenska</option><option value="fi-FI">FI — Suomi</option>
          <option value="ru-RU">RU — Русский</option><option value="uk-UA">UK — Українська</option><option value="da-DK">DA — Dansk</option><option value="hi-IN">HI — हिन्दी</option>
          <option value="tr-TR">TR — Türkçe</option><option value="az-Latn-AZ">AZ — Azərbaycanca</option><option value="uz-Latn-UZ">UZ — O‘zbekcha</option>
          <option value="de-DE">DE — Deutsch</option><option value="es-ES">ES — Español</option><option value="fr-FR">FR — Français</option><option value="it-IT">IT — Italiano</option><option value="nl-NL">NL — Nederlands</option>
        </select>
      </div>
    </div>
      </div>
      <h2 class="dnnForm dnnInstall dnnClear">
        <asp:Label ID="lblDotNetNukeUpgrade" runat="server" ResourceKey="Title" />
        <h5>
          <asp:Label ID="currentVersionLabel" runat="server" /></h5>
        <h5>
          <asp:Label ID="versionLabel" runat="server" /></h5>
        <h5>
          <asp:Label ID="versionsMatch" runat="server" /></h5>
      </h2>
      <br />
      <div class="dnnForm dnnInstall dnnClear" id="dnnInstall" runat="server">
        <hr />
        <asp:Label ID="lblIntroDetail" runat="Server" ResourceKey="BestPractices" />
      </div>

      <div id="tabs" class="dnnWizardTab">
        <ul>
          <li><a href="#upgradeAccountInfo">
            <div class="dnnWizardStep">
              <span class="dnnWizardStepNumber">1</span>
              <span class="dnnWizardStepTitle"><%= LocalizeString("AccountInfo")%></span>
              <span class="dnnWizardStepArrow"></span>
            </div>
          </a>
          </li>
          <li><a href="#upgradeSecurity">
            <div class="dnnWizardStep">
              <span class="dnnWizardStepNumber">2</span>
              <span class="dnnWizardStepTitle"><%= LocalizeString("Security")%></span>
              <span class="dnnWizardStepArrow"></span>
            </div>
          </a>
          </li>
          <li><a href="#upgradeInstallation">
            <div class="dnnWizardStep">
              <span class="dnnWizardStepNumber">3</span>
              <span class="dnnWizardStepTitle"><%= LocalizeString("Upgrade")%></span>
              <span class="dnnWizardStepArrow"></span>
            </div>
          </a>
          </li>
          <li><a href="#upgradeInstallation">
            <div class="dnnWizardStep">
              <span>
                <img id="finishImage" src="../images/finishflag.png" alt="" /></span>
              <span class="dnnWizardStepTitle"><%= LocalizeString("ViewWebsite")%></span>
            </div>
          </a>
          </li>
        </ul>
        <div class="upgradeAccountInfo dnnClear" id="upgradeAccountInfo">
          <asp:Label ID="lblAccountInfoError" runat="server" CssClass="NormalRed" />
          <div class="dnnFormItem">
            <asp:Label ID="lblUsername" runat="server" ControlName="txtUsername" ResourceKey="Username" CssClass="dnnFormRequired dnnLabel" />
            <asp:TextBox ID="txtUsername" runat="server" />
          </div>
          <div class="dnnFormItem">
            <asp:Label ID="lblPassword" runat="server" ControlName="txtPassword" ResourceKey="Password" CssClass="dnnFormRequired dnnLabel" />
            <asp:TextBox ID="txtPassword" runat="server" TextMode="Password" />
          </div>
          <hr />
          <ul class="dnnForm dnnActions dnnClear">
            <li>
              <asp:LinkButton ID="continueLink" runat="server" CssClass="dnnPrimaryAction dnnDisabledAction" resourcekey="NextStep" />
            </li>
          </ul>
        </div>
        <div class="upgradeSecurity dnnClear" id="upgradeSecurity">
          <asp:Label ID="lblSecurityError" runat="server" CssClass="NormalRed" />
          <div id="upgradeSecurityView">
            <span class="upgradeSecurityMessage"><%= LocalizeString("CheckingSecurity")%></span>
            <svg class="wizspinner" viewbox="0 0 50 50">
              <circle class="path" cx="25" cy="25" r="20" fill="none" stroke-width="5"></circle>
            </svg>
          </div>
          <hr />
          <ul class="dnnForm dnnActions dnnClear">
            <li>
              <asp:LinkButton ID="UpgradeNowButton" runat="server" CssClass="dnnPrimaryAction dnnDisabledAction" resourcekey="Next" />
            </li>
          </ul>
        </div>
        <div class="upgradeInstallation dnnClear" id="upgradeInstallation">
          <asp:Label ID="lblUpgradeIntroInfo" runat="server" CssClass="installIntro" ResourceKey="UpgradeIntroInfo" />
          <div id="upgrade" runat="Server" visible="True" class="dnnForm">
            <div class="dnnFormItem">
              <div id="installation-progress">
                <div class="mrk-progress-meta">
                  <span id="timer"></span>
                  <span id="percentage" role="status" aria-live="polite"> </span>
                </div>
                <div class="dnnProgressbar">
                  <progress id="progressbar" value="0" max="100" aria-labelledby="percentage"></progress>
                </div>
                <div id="installation-buttons">
                  <a id="retry" href="javascript:void(0)" class="dnnPrimaryAction"><%= LocalizeString("Retry") %></a>
                  <a id="seeLogs" href="javascript:void(0)" class="dnnSecondaryAction"><%= LocalizeString("SeeLogs") %></a>
                </div>
                <div id="installation-log-container" class="dnnScroll">
                  <div id="installation-log">
                  </div>
                </div>
              </div>
              <div id="installation-steps">
                <p class="step-notstarted" id="DatabaseUpgrade"><span class="states-icons"></span><%= LocalizeString("DatabaseUpgrade")%></p>
                <p class="step-notstarted" id="ExtensionsUpgrade"><span class="states-icons"></span><%= LocalizeString("ExtensionsUpgrade")%></p>
              </div>
              <hr />
              <asp:HyperLink ID="visitSite" runat="server" NavigateUrl="#" resourcekey="VisitWebsite" CssClass="dnnPrimaryAction visitSiteLink" />
            </div>
          </div>
        </div>
      </div>
    </div>

    <input id="PageLocale" runat="server" name="PageLanguage" type="hidden" value="" />
    <asp:Label ID="txtErrorMessage" runat="server" />
  </form>

  <script type="text/javascript">
    var upgradeWizard = new UpgradeWizard();
    function UpgradeWizard() {
      this.accountInfo = {};
      this.changePageLocale = function (locale) {
        $("#PageLocale")[0].value = locale;
        upgradeWizard.applyLocale(locale);
        document.getElementById('form1').submit();
      };
      this.applyLocale = function (locale) {
        var rtl = /^(fa|ar|he|ur|ps)(-|$)/i.test(locale);
        document.documentElement.lang = locale;
        document.documentElement.dir = rtl ? 'rtl' : 'ltr';
        document.body.classList.toggle('rtl', rtl);
        $('#wizardLanguagePicker').val(locale);
      };
      this.showInstallationTab = function () {
        $("#tabs").tabs('disable', 1);
        $("#tabs").tabs('enable', 2);
        $("#tabs").tabs('option', 'active', 2);
      };
      this.showSecurityTab = function () {
        $("#tabs").tabs('disable', 0);
        $("#languageFlags").hide();
        $('#<%= dnnInstall.ClientID %>').css('display', 'none');
        $("#tabs").tabs('enable', 1);
        $("#tabs").tabs('option', 'active', 1);

        PageMethods.GetSecurityTab(upgradeWizard.accountInfo, function (result) {
          if (result.Item1) {
            $('#<%= lblSecurityError.ClientID %>').text('');
                  $('#upgradeSecurityView').html(result.Item3.View);
                  $('input[name="<%= TelerikUninstallOptionClientID %>"').click(function () {
                    enable("#<%= UpgradeNowButton.ClientID %>");
                      });
                  if (result.Item3.CanProceed) {
                    enable("#<%= UpgradeNowButton.ClientID %>");
                  }
                } else {
                  $('#<%= lblSecurityError.ClientID %>').text(result.Item2);
                  $('#<%= lblSecurityError.ClientID %>').css('display', 'block');
                  setTimeout(function () { $('#<%= lblSecurityError.ClientID %>').css('display', 'none') }, 3000);
                }
              });
      };
      this.finishInstall = function () {
        upgradeWizard.stopProgressBar();
        $("#tabs").tabs('enable', 3);
        $("#tabs").tabs('option', 'active', 3);
        $("#tabs").tabs('disable', 2);
        $('#tabs ul').css('background-position', '0 -100px');
        enable('#seeLogs, #visitSite');
        $('#visitSite').attr("href", location.pathname + "?complete");
        $('#installation-steps > p').attr('class', 'step-done');
      };
      this.progressBarIntervalId = {};
      this.timerIntervalId = {};
      this.startProgressBar = function () {
        $("#timer").html('0:00 ' + '<%= System.Web.HttpUtility.JavaScriptStringEncode(LocalizeString("TimerMinutes")) %>');
            var totalSeconds = 0;
            var minutes = 0;

            upgradeWizard.progressBarIntervalId = setInterval(function () {
              $.getUpgradeProgress();
            }, 500);

            upgradeWizard.timerIntervalId = setInterval(function () {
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
        clearInterval(upgradeWizard.timerIntervalId);
        clearInterval(upgradeWizard.progressBarIntervalId);
      };
      this.upgrade = function () {
        var token = $('#<%= TelerikAntiForgeryTokenClientID %>').val();
            upgradeWizard.accountInfo["<%= TelerikAntiForgeryTokenClientID %>"] = token;

            $.startProgressbar();
            //Call PageMethod which triggers long running operation
            PageMethods.RunUpgrade(upgradeWizard.accountInfo, function () {
            }, function (err) {
              $.stopProgressbarOnError();
            });
            disable('#seeLogs, #visitSite, #retry');
            document.querySelector("#progressbar").value = 0;
            $("#percentage").text('0% ');
            $("#timer").html('0:00 ' + '<%= System.Web.HttpUtility.JavaScriptStringEncode(LocalizeString("TimerMinutes")) %>');
      };
    }

    function enable(selector) {
      $(selector).removeClass('dnnDisabledAction');
    };

    function disable(selector) {
      $(selector).addClass('dnnDisabledAction');
    };

    /*globals jQuery, window, Sys */
    (function ($, Sys) {
      $(function () {
        //update css
        $("link[class=needVer]").each(function (index, item) {
          $(item).attr("href", $(item).attr("href") + "?<%=DotNetNuke.Common.Globals.FormatVersion(ApplicationVersion)%>");
        });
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
        $("#tabs").tabs({ disabled: [1, 2, 3] });
        $('.dnnFormMessage.dnnFormError').each(function () {
            if ($(this).html().length)
            $(this).css('display', 'block');
        });
    });

      //****************************************************************************************
      // EVENT HANDLER FUNCTIONS
      //****************************************************************************************

      enable("#<%= continueLink.ClientID %>");

      //Next Step
      $('#<%= continueLink.ClientID %>').click(function () {

        if (!$(this).hasClass('dnnDisabledAction')) {
          upgradeWizard.accountInfo = {
            username: $('#<%= txtUsername.ClientID %>')[0].value,
            password: $('#<%= txtPassword.ClientID %>')[0].value
          };

              disable("#<%= continueLink.ClientID %>");
              disable('#seeLogs, #visitSite, #retry');

              PageMethods.ValidateInput(upgradeWizard.accountInfo, function (result) {
                if (result.Item1) {
                  $('#<%= lblAccountInfoError.ClientID %>').text('');
                      upgradeWizard.showSecurityTab();
                    } else {
                      $('#<%= lblAccountInfoError.ClientID %>').text(result.Item2);
                      $('#<%= lblAccountInfoError.ClientID %>').css('display', 'block');
                      setTimeout(function () { $('#<%= lblAccountInfoError.ClientID %>').css('display', 'none') }, 3000);
                      enable("#<%= continueLink.ClientID %>");
                    }
                  });
            }

            return false;
          });
      $('#<%= UpgradeNowButton.ClientID %>').click(function () {

        if (!$(this).hasClass('dnnDisabledAction')) {
          var option = $('input[name="<%= TelerikUninstallOptionClientID %>"').val();
              upgradeWizard.accountInfo["<%= TelerikUninstallOptionClientID %>"] = option;
              upgradeWizard.showInstallationTab();
              upgradeWizard.upgrade();
            }

            return false;
          });
    }(jQuery, window.Sys));
  </script>

  <!-- Progressbar -->
  <script type="text/javascript">
    $.getUpgradeProgress = function () {
      $.get(
                "<%= StatusFilename %>?" + "<%= StatusFilename %>?" + Math.random(),
        function (responseText) {
          try {
            var statuslines = responseText.split('\n');
            $.updateProgressbar(statuslines[statuslines.length - 2]);
          } catch (err) { } // ignore
        }).fail(function () {
          upgradeWizard.Status = "";
        });
    };

    $.updateProgressbar = function (status) {
      var result = jQuery.parseJSON(status);
      if (result !== null) {
        const progressBar = document.querySelector("#progressbar");   
        if (result.progress < progressBar.value) return;
        //Updating progress
        progressBar.value = result.progress;
        $("#percentage").text(result.progress + '% ' + result.details);
        var upgradeError = result.details.toUpperCase().indexOf('<%= Localization.GetSafeJSString(LocalizeString("Error"))%>') > -1;
        if (upgradeError) {
          // go through all the result and mark error state
          var i = 0;
          for (i = 0; i < 2; i++) {
            var done = result["check" + i] === 'Done';
            if (done) {
              if (i < 1) {
                result["check" + (i + 1)] = "Error";
              }
              break;
            }
          }
          if (i == 1) {
            result.check0 = "Error";
          }
        }
        $.applyCssStyle(result.check0, $('#DatabaseUpgrade'));
        $.applyCssStyle(result.check1, $('#ExtensionsUpgrade'));

        //If operation is complete
        if (result.progress >= 100 || result.details == '<%= Localization.GetSafeJSString(LocalizeString("UpgradeDone"))%>') {
          upgradeWizard.finishInstall();
          //Enable button
          enable('#seeLogs, #visitSite');
          $('#visitSite').attr("href", location.pathname + "?complete");
          $('#installation-steps > p').attr('class', 'step-done');
        }
        //If not
        else {
          if (upgradeError) { // if error in upgrade
            $.stopProgressbarOnError();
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

    //Start progress bar
    $.startProgressbar = function () {
      //Disabling button
      disable('#seeLogs, #visitSite, #retry');
      const progressBar = document.querySelector("#progressbar");
      progressBar.value = 0;
      $("#percentage").text('0%');
      upgradeWizard.startProgressBar();
      progressBar.classList.remove('stoppedProgress');
      progressBar.classList.add('inProgress');
    };

    //Stop update progress bar on errors
    $.stopProgressbarOnError = function () {
      enable("#seeLogs, #retry");
      if ($.updateProgressbarTimeId) {
        clearTimeout($.updateProgressbarTimeId);
        $.updateProgressbarTimeId = null;
      }
      $('#installation-steps > p.step-running').attr('class', 'step-error');
      upgradeWizard.stopProgressBar();
      const progressBar = document.querySelector("#progressbar");
      progressBar.classList.remove('inProgress');
      progressBar.classList.add('stoppedProgress');
    };

    $(document).ready(function () {
      //Page Locale
      upgradeWizard.applyLocale($("#PageLocale")[0].value || 'en-US');

      //Progressbar and button initialization
      document.querySelector("#progressbar").value = 0;
      disable('#visitSite, #seeLogs, #retry');

      $("#retry").click(function (e) {
        e.preventDefault();
        if (!$(this).hasClass('dnnDisabledAction')) {
          disable('#retry');
          $('#installation-log-container').hide();
          $.startProgressbar();
          //Call PageMethod which triggers long running operation
          PageMethods.RunUpgrade(upgradeWizard.accountInfo, function () {
          }, function (err) {
            $.stopProgressbarOnError();
          });
        }
      });

      var installationLogStartLine = 0;
      var getInstallationLog = function () {
        PageMethods.GetInstallationLog(installationLogStartLine, function (result) {
          if (result) {
            if (installationLogStartLine === 0)
              $('#installation-log').html(result);
            else
              $('#installation-log').append(result);

            installationLogStartLine += 500;
            setTimeout(getInstallationLog, 100);
          } else {
            if (installationLogStartLine === 0)
              $('#installation-log').html('<%= Localization.GetSafeJSString(LocalizeString("NoInstallationLog"))%>');
          }
        }, function (err) {
        });
      };

      $('#seeLogs').click(function (e) {
        e.preventDefault();
        if (!$(this).hasClass('dnnDisabledAction')) {
          document.body.classList.add('mrk-opening-home');
          disable(this);
          $('#installation-log-container').show();
          var loading = '<%= DotNetNuke.Services.Localization.Localization.GetSafeJSString(LocalizeString("LoadingInstallationLog"))%>';
          $('#installation-log').html(loading);
          getInstallationLog();
        }
      });

      $('#visitSite').click(function (e) {
        if ($(this).hasClass('dnnDisabledAction')) {
          e.preventDefault();
        } else {
          disable(this);
        }
      });
    });
  </script>

</body>
</html>
