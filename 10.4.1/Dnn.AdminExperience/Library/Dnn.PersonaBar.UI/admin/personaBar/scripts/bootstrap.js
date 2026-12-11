(function () {
    function addCssToHead(css, version) {
        var head = document.getElementsByTagName('head')[0];
        for (var i = 0; i < css.length; i++) {
            var link = document.createElement('link');
            link.setAttribute('rel', 'stylesheet');
            link.setAttribute('type', 'text/css');
            link.setAttribute('href', css[i] + version);
            head.appendChild(link);
        }
    };

    function addJsToBody (js, version) {
        var body = document.getElementsByTagName('body')[0];
        var script = document.createElement('script');
        script.setAttribute('src', 'scripts/contrib/require.js' + version);
        script.setAttribute('data-main', js + version);
        body.appendChild(script);
    };

    var personaBarSettings = window.parent['personaBarSettings'];
    var culture = personaBarSettings.culture || '';
    var isRtl = /^(fa|ar)(-|$)/i.test(culture);
    var debugMode = personaBarSettings['debugMode'] === true;
    var cdv = personaBarSettings['buildNumber'];
    var version = (cdv ? '?cdv=' + cdv : '') + (debugMode ? '&t=' + Math.random(): '');
    var styles = [];
    var cssVariables = personaBarSettings['cssVariablesPath'];
    var mainJs = 'scripts/main.js';
    var themeCss = isRtl ? 'css/theme.rtl.css' : 'css/theme.css';
    var mainCss = isRtl ? 'css/main.rtl.css' : 'css/main.css';

    if (cssVariables) {
        styles.push(cssVariables);
    }

    var hasCustomPersonaBarTheme = personaBarSettings['personaBarTheme'];
    if (hasCustomPersonaBarTheme){
        styles.push(isRtl ? '../../../../Portals/_default/PersonaBarTheme.rtl.css' : '../../../../Portals/_default/PersonaBarTheme.css');
    }
    else{
        styles.push(themeCss);
    }

    styles.push(mainCss);
    styles.push(isRtl ? 'css/graph.rtl.css' : 'css/graph.css');
    if (/^fa(-|$)/i.test(culture)) {
        styles.push('../../../../Resources/Shared/fonts/FontVazirmatn.css');
    }

    addCssToHead(styles, version);
    addJsToBody(mainJs, version);
})();
