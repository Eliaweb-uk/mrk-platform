/* MRK Platform (Eliaweb): chooser for the Persona Bar "Eliaweb" group. Shows the pages that hold an Eliaweb module when there
 * are several (one page opens directly, without this panel), or a hint when the module is on no page yet.
 * Data: menu settings mrkTitle, mrkModule, mrkPages (Dnn.PersonaBar.Mrk.MenuControllers.MrkModuleMenuController). */
'use strict';
define(['jquery', 'main/config'], function ($, cf) {
    var config = cf.init();
    var TXT = {
        many: ['This module is on more than one page. Pick one:', 'این ماژول روی چند صفحه است. یکی را انتخاب کنید:', 'هذه الوحدة موجودة في أكثر من صفحة. اختر واحدة:'],
        none: ['This module is not on any page of this site yet.', 'این ماژول هنوز روی هیچ صفحه‌ای از این سایت نیست.', 'هذه الوحدة غير موجودة في أي صفحة من هذا الموقع بعد.'],
        how: ['To add it: open a page, switch to Edit, choose Add module and pick it from the list. This item then opens that page directly.',
            'برای افزودن: یک صفحه را باز کنید، حالت ویرایش را بزنید، «افزودن ماژول» را انتخاب و این ماژول را از فهرست اضافه کنید. بعد از آن، همین گزینه مستقیم آن صفحه را باز می‌کند.',
            'للإضافة: افتح صفحة، وانتقل إلى وضع التحرير، واختر إضافة وحدة ثم اخترها من القائمة. بعد ذلك يفتح هذا العنصر تلك الصفحة مباشرة.'],
        hidden: ['hidden from the menu', 'پنهان از منو', 'مخفية من القائمة'],
        admin: ['admin page', 'صفحه مدیریت', 'صفحة إدارة']
    };
    var lang = (function () {
        var c = (config.culture || document.documentElement.lang || 'en').toLowerCase();
        return c.indexOf('fa') === 0 || c.indexOf('ps') === 0 ? 1 : c.indexOf('ar') === 0 ? 2 : 0;
    }());
    function t(k) { return TXT[k][lang]; }
    var util = null;

    function go(url) {
        var href = (config.siteRoot || '/') + url;
        util.closePersonaBar(function () { window.top.location.href = href; });
    }

    function render(wrapper, params) {
        var s = (params && params.settings) || {};
        var pages = s.mrkPages || [];
        var $root = wrapper.find('.mrk-pages');
        $root.attr('lang', ['en', 'fa', 'ar'][lang]).attr('dir', lang ? 'rtl' : 'ltr');
        $root.find('.mrk-pages-title').text(s.mrkTitle || '');
        var $list = $root.find('.mrk-pages-list').empty();
        if (pages.length) {
            $root.find('.mrk-pages-lead').text(t('many')).show();
            $root.find('.mrk-pages-hint').hide();
            $.each(pages, function (i, p) {
                var $a = $('<a href="#" class="mrk-pages-link"></a>');
                $a.append($('<b></b>').text(p.name));
                $a.append($('<small dir="ltr"></small>').text(p.path || ''));
                var tags = [];
                if (p.hidden) tags.push(t('hidden'));
                if (p.admin) tags.push(t('admin'));
                if (tags.length) $a.append($('<em></em>').text(tags.join(' · ')));
                $a.on('click', function (e) { e.preventDefault(); go(p.url); });
                $list.append($('<li></li>').append($a));
            });
            $list.show();
        } else {
            $root.find('.mrk-pages-lead').text(t('none')).show();
            $root.find('.mrk-pages-hint').text(t('how')).show();
            $list.hide();
        }
    }

    return {
        init: function (wrapper, u, params, callback) {
            util = u;
            this.wrapper = wrapper;
            render(wrapper, params);
            if (typeof callback === 'function') callback();
        },
        load: function (params, callback) {
            render(this.wrapper, params);
            if (typeof callback === 'function') callback();
        }
    };
});
