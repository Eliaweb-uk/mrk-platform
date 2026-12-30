// Licensed to the .NET Foundation under one or more agreements.
// The .NET Foundation licenses this file to you under the MIT license.
// See the LICENSE file in the project root for more information

namespace DotNetNuke.Services.Analytics
{
    using System;
    using System.Text.RegularExpressions;

    /// <summary>
    /// MRK Platform (Eliaweb, PageSpeed + PECR): speed-safe loader for the Google Analytics 4 and Google Tag Manager connectors.
    /// </summary>
    /// <remarks>
    /// Replaces the stock head snippet (which loaded about 150 KB of Google script on every page view, before consent) with a small
    /// inline script: Consent Mode v2 defaults all denied (unless the MRK Skin's consent script already set them), and gtag.js or
    /// gtm.js is added only after the visitor's first interaction (pointerdown, keydown, touchstart, scroll) or the Skin's
    /// ew:consent event, never on a timer. With the MRK Skin cookie notice (window.EwConsent / cookie ew-ck), GA4 needs Analytics
    /// consent, Google Ads and Floodlight tags (AW-, DC-) need Marketing consent, and GTM or a combined Google tag (GT-) needs either. A site without that notice loads the tag on first interaction with
    /// consent still denied (cookieless). window._mrkG / _mrkGtm guard against a second copy (Hub tag manager).
    /// </remarks>
    public static class MrkDeferredTags
    {
        private const string Template = "(function(w,d,k,id){w.dataLayer=w.dataLayer||[];w.gtag=w.gtag||function(){w.dataLayer.push(arguments);};if(!w.EwConsent&&!d.getElementById('ew-cm')&&!w._mrkCmDefault){w._mrkCmDefault=1;w.gtag('consent','default',{ad_storage:'denied',ad_user_data:'denied',ad_personalization:'denied',analytics_storage:'denied',personalization_storage:'denied',wait_for_update:500});w.gtag('set','ads_data_redaction',true);}if(k==='ga4'){w.gtag('js',new Date());w.gtag('config',id);}var flag=k==='ga4'?'_mrkG':'_mrkGtm',src=k==='ga4'?'https://www.googletagmanager.com/gtag/js?id='+id:'https://www.googletagmanager.com/gtm.js?id='+id,ev=['pointerdown','keydown','touchstart','scroll'],seen=0;function cmp(){return !!(w.EwConsent||d.getElementById('ew-cm')||/(?:^|;\\s*)ew-ck=/.test(d.cookie));}function need(a,m){return k==='gtm'||/^GT-/.test(id)?a||m:/^(AW|DC)-/.test(id)?m:a;}function ok(){var c=w.EwConsent;if(c&&(typeof c.analytics==='boolean'||typeof c.marketing==='boolean'))return need(!!c.analytics,!!c.marketing);var m=d.cookie.match(/(?:^|;\\s*)ew-ck=([^;]*)/);if(m){var s=decodeURIComponent(m[1]).split('.')[0]||'';if(s==='a')return true;if(s.charAt(0)==='c')return need(s.charAt(1)==='1',s.charAt(2)==='1');return false;}return !cmp();}function load(){if(w[flag+'_'+id]||w[flag+'Id']===id)return;if(d.querySelector('script[src*=\"'+(k==='ga4'?'gtag/js?id=':'gtm.js?id=')+id+'\"]'))return;w[flag+'_'+id]=1;w[flag]=1;if(k==='gtm')w.dataLayer.push({'gtm.start':new Date().getTime(),event:'gtm.js'});var s=d.createElement('script');s.async=true;s.src=src;(d.head||d.documentElement).appendChild(s);}function go(){if(seen&&ok())load();}function first(){if(seen)return;seen=1;for(var i=0;i<ev.length;i++)w.removeEventListener(ev[i],first,true);go();}for(var i=0;i<ev.length;i++)w.addEventListener(ev[i],first,{passive:true,capture:true});w.addEventListener('ew:consent',function(){seen=1;go();});})(window,document,'[KIND]','[ID]');";

        private static readonly Regex StockGa4 = new Regex(@"^<scriptasyncsrc=""https://www\.googletagmanager\.com/gtag/js\?id=([A-Za-z0-9_-]+)""></script><script>window\.dataLayer=window\.dataLayer\|\|\[\];functiongtag\(\)\{dataLayer\.push\(arguments\);\}gtag\('js',newDate\(\)\);gtag\('config','([A-Za-z0-9_-]+)'\);</script>$", RegexOptions.Compiled);

        private static readonly Regex StockGtm = new Regex(@"^<script>\(function\(w,d,s,l,i\)\{w\[l\]=w\[l\]\|\|\[\];w\[l\]\.push\(\{'gtm\.start':newDate\(\)\.getTime\(\),event:'gtm\.js'\}\);.*'https://www\.googletagmanager\.com/gtm\.js\?id='\+i\+dl;.*\}\)\(window,document,'script','dataLayer','([A-Za-z0-9_-]+)'\);</script>$", RegexOptions.Compiled);

        private static readonly Regex SafeId = new Regex("^[A-Za-z0-9_-]{2,40}$", RegexOptions.Compiled);

        /// <summary>Turns the stock DNN GA4 or GTM head snippet into the speed-safe loader; anything else is returned unchanged.</summary>
        /// <param name="script">The script the analytics engine rendered.</param>
        /// <returns>The loader, or the script as it was (custom templates, the GTM noscript iframe, other engines).</returns>
        public static string Rewrite(string script)
        {
            if (string.IsNullOrEmpty(script) || script.IndexOf("<noscript", StringComparison.OrdinalIgnoreCase) >= 0)
            {
                return script;
            }

            string flat = Regex.Replace(Regex.Replace(script, "<!--.*?-->", string.Empty, RegexOptions.Singleline), "\\s+", string.Empty);
            var ga4 = StockGa4.Match(flat);
            if (ga4.Success && ga4.Groups[1].Value == ga4.Groups[2].Value)
            {
                return Script("ga4", ga4.Groups[1].Value);
            }

            var gtm = StockGtm.Match(flat);
            if (gtm.Success)
            {
                return Script("gtm", gtm.Groups[1].Value);
            }

            return script;
        }

        /// <summary>Builds the inline script for one tag.</summary>
        /// <param name="kind">"ga4" or "gtm".</param>
        /// <param name="id">The measurement or container id.</param>
        /// <returns>The script element, or an empty string when the id is not a plain tag id.</returns>
        public static string Script(string kind, string id)
        {
            id = (id ?? string.Empty).Trim();
            if (!SafeId.IsMatch(id))
            {
                return string.Empty;
            }

            return "<script data-mrk-tag=\"" + kind + "\">" + Template.Replace("[KIND]", kind).Replace("[ID]", id) + "</script>";
        }
    }
}
