param([string] $Root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$resourceDirectory = Join-Path $Root 'DNN Platform/Website/Install/App_LocalResources'
$languageDirectory = Join-Path $Root 'DNN Platform/Website/Install/Language'
$version = '10.4.1'

$translations = [ordered]@{
    'en-US' = @('Which language would you like to start with?', 'Built on DNN and developed by Eliaweb', 'Install MRK Platform (DNN)', 'Upgrade MRK Platform (DNN)', 'MRK Platform (DNN) installation completed successfully.', 'Visit website', 'Visit Eliaweb')
    'en-GB' = @('Which language would you like to start with?', 'Built on DNN and developed by Eliaweb', 'Install MRK Platform (DNN)', 'Upgrade MRK Platform (DNN)', 'MRK Platform (DNN) installation completed successfully.', 'Visit website', 'Visit Eliaweb')
    'en-AU' = @('Which language would you like to start with?', 'Built on DNN and developed by Eliaweb', 'Install MRK Platform (DNN)', 'Upgrade MRK Platform (DNN)', 'MRK Platform (DNN) installation completed successfully.', 'Visit website', 'Visit Eliaweb')
    'fa-IR' = @('می‌خواهید با کدام زبان شروع کنید؟', 'نصب نسخه توسعه‌یافته دی‌ان‌ان توسط ایلیاوب', 'نصب MRK Platform (DNN)', 'ارتقای MRK Platform (DNN)', 'نصب MRK Platform (DNN) با موفقیت انجام شد.', 'بازدید سایت', 'مشاهده وب‌سایت ایلیاوب')
    'ar-SA' = @('بأي لغة تريد أن تبدأ؟', 'إصدار DNN المطوّر بواسطة Eliaweb', 'تثبيت MRK Platform (DNN)', 'ترقية MRK Platform (DNN)', 'اكتمل تثبيت MRK Platform (DNN) بنجاح.', 'زيارة الموقع', 'زيارة Eliaweb')
    'he-IL' = @('באיזו שפה ברצונך להתחיל?', 'מהדורת DNN המורחבת של Eliaweb', 'התקנת MRK Platform (DNN)', 'שדרוג MRK Platform (DNN)', 'התקנת MRK Platform (DNN) הושלמה בהצלחה.', 'ביקור באתר', 'ביקור ב-Eliaweb')
    'ur-PK' = @('آپ کس زبان سے شروع کرنا چاہتے ہیں؟', 'Eliaweb کی تیار کردہ توسیعی DNN ایڈیشن', 'MRK Platform (DNN) نصب کریں', 'MRK Platform (DNN) اپ گریڈ کریں', 'MRK Platform (DNN) کامیابی سے نصب ہو گیا۔', 'ویب سائٹ دیکھیں', 'Eliaweb دیکھیں')
    'ps-AF' = @('غواړئ په کومه ژبه پیل وکړئ؟', 'د Eliaweb لخوا پراخه شوې DNN نسخه', 'MRK Platform (DNN) نصب کړئ', 'MRK Platform (DNN) لوړ کړئ', 'د MRK Platform (DNN) نصب په بریالیتوب بشپړ شو.', 'وېبپاڼه وګورئ', 'Eliaweb وګورئ')
    'pt-PT' = @('Com que idioma pretende começar?', 'Edição DNN melhorada pela Eliaweb', 'Instalar o MRK Platform (DNN)', 'Atualizar o MRK Platform (DNN)', 'A instalação do MRK Platform (DNN) foi concluída com êxito.', 'Visitar o site', 'Visitar a Eliaweb')
    'zh-CN' = @('您想使用哪种语言开始？', '由 Eliaweb 增强的 DNN 版本', '安装 MRK Platform (DNN)', '升级 MRK Platform (DNN)', 'MRK Platform (DNN) 安装成功。', '访问网站', '访问 Eliaweb')
    'ja-JP' = @('どの言語で開始しますか？', 'Eliaweb による拡張 DNN エディション', 'MRK Platform (DNN) をインストール', 'MRK Platform (DNN) をアップグレード', 'MRK Platform (DNN) のインストールが完了しました。', 'サイトを表示', 'Eliaweb を表示')
    'ko-KR' = @('어떤 언어로 시작하시겠습니까?', 'Eliaweb에서 확장한 DNN 에디션', 'MRK Platform (DNN) 설치', 'MRK Platform (DNN) 업그레이드', 'MRK Platform (DNN) 설치가 완료되었습니다.', '웹사이트 방문', 'Eliaweb 방문')
    'cy-GB' = @('Pa iaith hoffech chi ddechrau â hi?', 'Argraffiad DNN estynedig gan Eliaweb', 'Gosod MRK Platform (DNN)', 'Uwchraddio MRK Platform (DNN)', 'Cwblhawyd gosod MRK Platform (DNN) yn llwyddiannus.', 'Ymweld â''r wefan', 'Ymweld ag Eliaweb')
    'nb-NO' = @('Hvilket språk vil du starte med?', 'Utvidet DNN-utgave fra Eliaweb', 'Installer MRK Platform (DNN)', 'Oppgrader MRK Platform (DNN)', 'MRK Platform (DNN) ble installert.', 'Besøk nettstedet', 'Besøk Eliaweb')
    'sv-SE' = @('Vilket språk vill du börja med?', 'Utökad DNN-utgåva från Eliaweb', 'Installera MRK Platform (DNN)', 'Uppgradera MRK Platform (DNN)', 'MRK Platform (DNN) har installerats.', 'Besök webbplatsen', 'Besök Eliaweb')
    'fi-FI' = @('Millä kielellä haluat aloittaa?', 'Eliawebin laajennettu DNN-versio', 'Asenna MRK Platform (DNN)', 'Päivitä MRK Platform (DNN)', 'MRK Platform (DNN) asennettiin onnistuneesti.', 'Siirry sivustolle', 'Siirry Eliawebiin')
    'ru-RU' = @('С какого языка вы хотите начать?', 'Расширенная версия DNN от Eliaweb', 'Установить MRK Platform (DNN)', 'Обновить MRK Platform (DNN)', 'Установка MRK Platform (DNN) успешно завершена.', 'Перейти на сайт', 'Посетить Eliaweb')
    'uk-UA' = @('Якою мовою ви хочете почати?', 'Розширена версія DNN від Eliaweb', 'Встановити MRK Platform (DNN)', 'Оновити MRK Platform (DNN)', 'Встановлення MRK Platform (DNN) успішно завершено.', 'Перейти на сайт', 'Відвідати Eliaweb')
    'da-DK' = @('Hvilket sprog vil du starte med?', 'Udvidet DNN-udgave fra Eliaweb', 'Installér MRK Platform (DNN)', 'Opgradér MRK Platform (DNN)', 'MRK Platform (DNN) blev installeret.', 'Besøg webstedet', 'Besøg Eliaweb')
    'hi-IN' = @('आप किस भाषा से शुरू करना चाहते हैं?', 'Eliaweb द्वारा विस्तारित DNN संस्करण', 'MRK Platform (DNN) स्थापित करें', 'MRK Platform (DNN) अपग्रेड करें', 'MRK Platform (DNN) सफलतापूर्वक स्थापित हुआ।', 'वेबसाइट देखें', 'Eliaweb देखें')
    'tr-TR' = @('Hangi dille başlamak istersiniz?', 'Eliaweb tarafından geliştirilmiş DNN sürümü', 'MRK Platform (DNN) Kurulumu', 'MRK Platform (DNN) Yükseltmesi', 'MRK Platform (DNN) kurulumu başarıyla tamamlandı.', 'Web sitesini ziyaret et', 'Eliaweb''i ziyaret et')
    'az-Latn-AZ' = @('Hansı dillə başlamaq istəyirsiniz?', 'Eliaweb tərəfindən genişləndirilmiş DNN versiyası', 'MRK Platform (DNN) quraşdırın', 'MRK Platform (DNN) yeniləyin', 'MRK Platform (DNN) uğurla quraşdırıldı.', 'Sayta keçin', 'Eliaweb-ə keçin')
    'uz-Latn-UZ' = @('Qaysi tilda boshlamoqchisiz?', 'Eliaweb tomonidan kengaytirilgan DNN nashri', 'MRK Platform (DNN)ni o''rnating', 'MRK Platform (DNN)ni yangilang', 'MRK Platform (DNN) muvaffaqiyatli o''rnatildi.', 'Veb-saytga o''ting', 'Eliaweb saytiga o''ting')
    'de-DE' = @('Mit welcher Sprache möchten Sie beginnen?', 'Erweiterte DNN-Edition von Eliaweb', 'MRK Platform (DNN) installieren', 'MRK Platform (DNN) aktualisieren', 'MRK Platform (DNN) wurde erfolgreich installiert.', 'Website besuchen', 'Eliaweb besuchen')
    'es-ES' = @('¿Con qué idioma desea comenzar?', 'Edición DNN ampliada por Eliaweb', 'Instalar MRK Platform (DNN)', 'Actualizar MRK Platform (DNN)', 'MRK Platform (DNN) se ha instalado correctamente.', 'Visitar el sitio web', 'Visitar Eliaweb')
    'fr-FR' = @('Dans quelle langue souhaitez-vous commencer ?', 'Édition DNN étendue par Eliaweb', 'Installer MRK Platform (DNN)', 'Mettre à niveau MRK Platform (DNN)', 'MRK Platform (DNN) a été installé avec succès.', 'Visiter le site', 'Visiter Eliaweb')
    'it-IT' = @('Con quale lingua vuoi iniziare?', 'Edizione DNN estesa da Eliaweb', 'Installa MRK Platform (DNN)', 'Aggiorna MRK Platform (DNN)', 'MRK Platform (DNN) è stato installato correttamente.', 'Visita il sito', 'Visita Eliaweb')
    'nl-NL' = @('Met welke taal wilt u beginnen?', 'Uitgebreide DNN-editie door Eliaweb', 'MRK Platform (DNN) installeren', 'MRK Platform (DNN) upgraden', 'MRK Platform (DNN) is geïnstalleerd.', 'Website bezoeken', 'Eliaweb bezoeken')
}

$brandTagline = 'Built on DNN and developed by Eliaweb'

function Set-ResourceValues([string] $Path, [hashtable] $Values, [string] $Template) {
    if (Test-Path -LiteralPath $Path) {
        $document = [xml]::new()
        $document.Load($Path)
    }
    else {
        $document = [xml]::new()
        $document.Load($Template)
        foreach ($node in @($document.SelectNodes('/root/data'))) { [void]$node.ParentNode.RemoveChild($node) }
    }

    $seen = [Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
    foreach ($node in @($document.SelectNodes('/root/data'))) {
        if (!$seen.Add($node.GetAttribute('name'))) {
            [void]$node.ParentNode.RemoveChild($node)
        }
    }

    foreach ($key in $Values.Keys) {
        $node = $document.SelectSingleNode("/root/data[@name='$key']")
        if (!$node) {
            $node = $document.CreateElement('data')
            [void]$node.SetAttribute('name', $key)
            [void]$node.SetAttribute('space', 'http://www.w3.org/XML/1998/namespace', 'preserve')
            [void]$node.AppendChild($document.CreateElement('value'))
            [void]$document.DocumentElement.AppendChild($node)
        }
        $node.SelectSingleNode('value').InnerText = $Values[$key]
    }

    $settings = [System.Xml.XmlWriterSettings]::new()
    $settings.Encoding = [Text.UTF8Encoding]::new($false)
    $settings.Indent = $true
    $writer = [System.Xml.XmlWriter]::Create($Path, $settings)
    try { $document.Save($writer) } finally { $writer.Dispose() }
}

$installBase = Join-Path $resourceDirectory 'Installwizard.aspx.resx'
$upgradeBase = Join-Path $resourceDirectory 'UpgradeWizard.aspx.resx'
foreach ($culture in $translations.Keys) {
    $text = $translations[$culture]
    $installPath = if ($culture -eq 'en-US') { $installBase } else { Join-Path $resourceDirectory "Installwizard.aspx.$culture.resx" }
    $upgradePath = if ($culture -eq 'en-US') { $upgradeBase } else { Join-Path $resourceDirectory "UpgradeWizard.aspx.$culture.resx" }
    $video = "<a class=`"videoLink`" href=`"https://eliaweb.co.uk`" target=`"_blank`" rel=`"noopener`">$($text[6])</a>"
    Set-ResourceValues $installPath @{
        'WizardLanguagePrompt.Text' = $text[0]
        'BrandTagline.Text' = $brandTagline
        'InstallTitle.Text' = $text[2]
        'PageTitle.Text' = $text[2]
        'InstallationComplete.Text' = $text[4]
        'InstallationDone.Text' = $text[4]
        'VisitWebsite.Text' = $text[5]
        'IntroDetail.Text' = $video
    } $installBase
    Set-ResourceValues $upgradePath @{
        'WizardLanguagePrompt.Text' = $text[0]
        'BrandTagline.Text' = $brandTagline
        'Title.Text' = $text[3]
        'Upgrade.Text' = $text[3]
        'UpgradeDone.Text' = $text[4]
        'VisitWebsite.Text' = $text[5]
        'IntroDetail.Text' = $video
    } $upgradeBase
}

$packCultures = @('en-GB','en-AU','fa-IR','ar-SA','he-IL','ur-PK','ps-AF','pt-PT','zh-CN','ja-JP','ko-KR','cy-GB','nb-NO','sv-SE','fi-FI','ru-RU','uk-UA','da-DK','hi-IN','tr-TR','az-Latn-AZ','uz-Latn-UZ')
$persianPack = Join-Path $Root '_persian-build-work/DNN Platform/Website/Install/Language/Platform.Core.fa-IR.resources'
foreach ($culture in $packCultures) {
    $output = Join-Path $languageDirectory "Platform.Core.$culture.resources"
    if ($culture -eq 'fa-IR' -and (Test-Path -LiteralPath $persianPack)) {
        Copy-Item -LiteralPath $persianPack -Destination $output -Force
        continue
    }

    $displayName = [Globalization.CultureInfo]::GetCultureInfo($culture).NativeName
    $manifestName = "Platform.Core.$culture.dnn"
    $manifest = @"
<?xml version="1.0" encoding="utf-8"?>
<dotnetnuke type="Package" version="5.0"><packages><package name="Platform.Core.$culture" type="CoreLanguagePack" version="$version"><friendlyName>$displayName — MRK Platform</friendlyName><description>MRK Platform bootstrap language pack with English fallback.</description><owner><name>Eliaweb</name><organization>Eliaweb</organization><url>https://eliaweb.co.uk</url></owner><components><component type="CoreLanguage"><languageFiles><code>$culture</code><displayName>$displayName</displayName><fallback>en-US</fallback><languageFile><path>Install\App_LocalResources</path><name>Installwizard.aspx.$culture.resx</name></languageFile><languageFile><path>Install\App_LocalResources</path><name>UpgradeWizard.aspx.$culture.resx</name></languageFile></languageFiles></component></components></package></packages></dotnetnuke>
"@
    if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output }
    $archive = [IO.Compression.ZipFile]::Open($output, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $entry = $archive.CreateEntry($manifestName)
        $writer = [IO.StreamWriter]::new($entry.Open(), [Text.UTF8Encoding]::new($false))
        try { $writer.Write($manifest) } finally { $writer.Dispose() }
        foreach ($name in @("Installwizard.aspx.$culture.resx", "UpgradeWizard.aspx.$culture.resx")) {
            [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $resourceDirectory $name), "Install/App_LocalResources/$name", [IO.Compression.CompressionLevel]::Optimal)
        }
    }
    finally { $archive.Dispose() }
}

Write-Output "Updated $($translations.Count) installer locales and created $($packCultures.Count) bundled language packs."
