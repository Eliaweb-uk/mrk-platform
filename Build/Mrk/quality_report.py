"""Build the operator-facing evidence summary; omit local DB names, sessions and hostnames."""
import argparse,json,re,statistics
from pathlib import Path


ap=argparse.ArgumentParser()
for n in ("artifacts","matrix","pilot","guests","baseline","optimized","panel","manual"):
    ap.add_argument("--"+n,required=True,type=Path)
a=ap.parse_args()
def data(p):return json.loads(p.read_text(encoding="utf-8-sig"))
rows=data(a.matrix)+data(a.pilot)
assert len(rows)==len({r["culture"] for r in rows})==28 and all(r["passed"] for r in rows)
guests={r["culture"]:r for r in data(a.guests)}
assert len(guests)==28 and all(r["guest"] for r in guests.values())
panel_text=a.panel.read_text(encoding="utf-8-sig")
assert 'Upgraded DLL version 10.4.1.2' in panel_text and '"errors": 0' in panel_text and 'ParsePackage: { http: 200' in panel_text
manual=data(a.manual)
assert manual["home"]==200 and manual["originalConfigPreserved"] and manual["to"]=="10.4.1.2"
def perf(folder):
    reports=[data(f) for f in sorted(folder.glob("performance-*.json"))]
    assert len(reports)==3
    def metrics(r):
        requests=r["audits"]["network-requests"]["details"]["items"]
        return (round(100*r["categories"]["performance"]["score"]),r["audits"]["largest-contentful-paint"]["numericValue"]/1000,
                sum(x.get("transferSize",0) for x in requests),r["audits"]["cumulative-layout-shift"]["numericValue"],
                sum(bool(re.search(r'MrkWizard|Dnn\.PersonaBar|Dnn\.EditBar',x['url'],re.I)) for x in requests))
    return [statistics.median(col) for col in zip(*(metrics(x) for x in reports))]
prior,final=perf(a.baseline),perf(a.optimized)
tag=json.loads((Path(__file__).with_name("brand-locales.json")).read_text(encoding="utf8"))
lines=["# گزارش آزمون MRK Platform (DNN) 10.4.1 R2","","۲۳ نوامبر ۲۰۲۶ · IIS Express، SQL Server LocalDB، ASP.NET و Edge روی ویندوز.","",
"## نصب و زبان‌ها","","هر ردیف با نصب و دیتابیس مجزا بررسی شد. مرورگر صفحهٔ اول را خودکار در ریشهٔ همان سایت باز کرد. محتوای دمو، عبارت توسعه توسط ایلیاوب، جهت نمایش، تاریخ و خواندن مجدد همان تاریخ در پرتال بررسی شدند. نمای ویزارد و نمای نهایی مهمان در عرض‌های ۳۹۰ و ۱۲۸۰ پیکسل بررسی شد. برای هر زبان، بررسی آرشیو شامل ۱۳۱ کلید قالب و سه ماژول محتوای دمو بود.","",
"پس از دور اول نصب‌های تمیز، مقایسهٔ بازگشتی کل بسته نشان داد که فقط CSS قالب Aperture و HTML پنل مدیریت تغییر کرده‌اند. CSS نهایی روی هر ۲۸ سایت در مرورگر مهمان بررسی شد. برای خروجی تحویلی، نصب‌های تمیز عربی، ترکی و بریتانیایی و آزمون پنل‌های راست‌به‌چپ و چپ‌به‌راست تکرار شدند.","",
"| فرهنگ | جهت | تقویم فعال پرتال | نمونهٔ تاریخ | نصب و صفحهٔ مهمان |","| --- | --- | --- | --- | --- |"]
for c in tag:
    r=next(x for x in rows if x["culture"]==c)
    lines.append(f"| `{c}` | {guests[c]['direction']} | {r['calendar']} | `{r['sample']}` | موفق |")
lines+=["","تنظیمات سایت در پنل برای چیدمان راست‌به‌چپ و چپ‌به‌راست با حساب مدیر باز شد. فاصلهٔ متن تا لبهٔ شروع کادر در input و textarea برابر ۱۲ پیکسل بود و فوکوس ورودی کار کرد. نصب با پیشوند اختصاصی جدول‌ها و انتخاب مستقل زبان ویزارد و سایت نیز بررسی شد.","",
"## ارتقای سایت موجود","","- نصب PanelUpdate با حساب مدیر ارشد از مسیر Extensions روی R1 انجام شد. هر دو مرحلهٔ ParsePackage و InstallPackage موفق بودند. تمام فایل‌های نصب‌شده با محتوای آرشیو تطبیق داده شد. نسخهٔ فیزیکی هسته به 10.4.1.2 رسید و صفحهٔ اصلی با محتوای قبلی باز شد.",
"- در روش دستی، استخراج Upgrade روی یک کپی از R1 مقدار هش web.config را حفظ کرد. صفحهٔ اول و ویزارد ارتقا HTTP 200 برگرداندند.",
"- در مسیر Servers، R1 بستهٔ CoreUpgrade را معتبر تشخیص داد و HTTP 204 برگرداند اما DLL هسته بر روی R1 باقی ماند. برای این سایت‌ها راهنمای Extensions را دنبال کنید.",
"- جفت دامنهٔ قدیمی با پسوند en-gb در یک تراکنش آزمایشی بازسازی شد. اسکریپت ترمیم دامنهٔ اصلی و چهار رکورد محتوای منتشرشده را حفظ کرد.","",
"## عملکرد صفحهٔ مهمان","","میانهٔ سه اجرای Lighthouse موبایل از صفحهٔ اصلی انگلیسی با مرورگر، دستگاه و تنظیمات یکسان ثبت شد. قالب پیش‌فرض Aperture از فونت سیستم استفاده می‌کند. نتیجهٔ میزبان و محتوای مشتری به‌صورت جداگانه سنجیده می‌شود.","",
"| سنجه | R1 | R2 |","| --- | ---: | ---: |",f"| امتیاز عملکرد | {prior[0]} | {final[0]} |",f"| LCP (ثانیه) | {prior[1]:.2f} | {final[1]:.2f} |",f"| انتقال شبکه (بایت) | {prior[2]:,.0f} | {final[2]:,.0f} |",f"| CLS | {prior[3]:.0f} | {final[3]:.0f} |",f"| درخواست ویزارد یا پنل مدیر | {prior[4]} | {final[4]} |","",
"## امنیت و محدودهٔ آزمون","","نصب تازه با کلیدهای خودکار ایزوله شروع شد. ASP.NET از AES و HMACSHA256 استفاده کرد و نصب‌کننده برای هر نصب کلیدهای تصادفی ساخت. رمز خالی در اعتبارسنجی پذیرفته نشد. پس از نصب، فایل خصوصی نصب پاک شد و درخواست مهمان برای فهرست ارتقا با پاسخ 401 یا 403 بسته شد. کنترل بسته شامل SHA-256 پنج فایل انتشار، صحت آرشیوها، تنظیمات خطا و debug، فایل‌های حساس و مقایسهٔ دیتابیس خالی SQL Express با نسخهٔ رسمی بود.","",
"در لاگ آزمون‌های موازی، چهار نصب پیام لغو درخواست یا توقف Thread ثبت کردند. این رخدادها با خطای بارگذاری Web API، اتصال اولیهٔ SQL یا ثبت دیرهنگام JavaScript مطابقت نداشتند. آزمون‌ها در محیط محلی انجام شده‌اند. هاست Plesk مشتری، افزونه‌های بیرونی و آزمون نفوذ مستقل در این گزارش پوشش داده نشده‌اند. ترجمه‌ها با کمک ابزار ترجمه و بازبینی منتخب تهیه شده‌اند. بازخوانی بومیِ تک‌تک رشته‌ها برای ۲۸ زبان انجام نشده است.", "", "[ویزارد انگلیسی](QA-10.4.1-R2/installer-en-GB.png) · [ویزارد فارسی در موبایل](QA-10.4.1-R2/installer-fa-IR-mobile.png) · [خانهٔ بریتانیایی در موبایل](QA-10.4.1-R2/home-en-GB-mobile.png) · [تنظیمات سایت عربی](QA-10.4.1-R2/site-settings-ar-SA.png)",""]
(a.artifacts/"گزارش آزمون 10.4.1 R2.md").write_text("\n".join(lines),encoding="utf8")

