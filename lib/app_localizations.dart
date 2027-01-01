import 'package:flutter/material.dart';

part 'app_translations.dart';
part 'app_translations_de_zh.dart';

enum AppLanguage {
  english('en', 'English'),
  hungarian('hu', 'Hungarian'),
  french('fr', 'French'),
  czech('cs', 'Czech'),
  german('de', 'German'),
  chinese('zh', 'Simplified Chinese');

  const AppLanguage(this.code, this.label);
  final String code;
  final String label;
  Locale get locale => Locale(code);
}

const welcomeMessage = 'You are using CHECKLIST version {version} '
    '(build {build}).\n\nDesigned by Ákos Nemes using Codex AI.';

const _hungarian = <String, String>{
  "Review the privacy policy before using CHECKLIST.":
      "A CHECKLIST használata előtt olvasd el az adatvédelmi tájékoztatót.",
  "Matched the Finance and Calendar icon sizes and removed exception details from app logs.":
      "A Pénzügyek és a Naptár ikonja most azonos méretű. Az alkalmazás már nem naplózza a kivételek részleteit.",
  "Redesigned Blue milk and engraved its reminder clock.":
      "Megújult a Blue milk téma, az emlékeztető órája pedig vésett számokat kapott.",
  "calendar view": "naptárnézet",
  "week": "hét",
  "month": "hónap",
  "years": "évek",
  "previous week": "előző hét",
  "next week": "következő hét",
  "previous year": "előző év",
  "next year": "következő év",
  "Added calendar views and refined the Cyberpunk theme.":
      "Új naptárnézetek és finomított Cyberpunk téma.",
  "calendar": "naptár",
  "add new checklist": "új lista hozzáadása",
  "open it": "megnyitás",
  "Added a calendar for checklists and reminders.":
      "Naptárat adtam a listákhoz és az emlékeztetőkhöz.",
  "Fixed asterisks in Notes and updated the app icon.":
      "Javítottam a csillagok kezelését a jegyzetekben és frissítettem az alkalmazás ikonját.",
  "Notes now saves pending edits when you leave the app.":
      "Az alkalmazás elhagyásakor a jegyzetek függő módosításai mentésre kerülnek.",
  'Renamed Milk to Blue milk and refreshed its controls and sidebar.':
      'A Milk új neve Blue milk, és megújultak a gombjai és az oldalsávja.',
  'Updated the font credits.': 'Frissültek a betűtípusok szerzői adatai.',
  'Reminder saved. Allow notifications in iPhone Settings to receive it.':
      'Az emlékeztető mentve. Engedélyezd az értesítéseket az iPhone beállításaiban.',
  'Reminder saved, but the notification could not be scheduled.':
      'Az emlékeztető mentve, de az értesítést nem sikerült ütemezni.',
  "Redesigned Milk with matte surfaces, Manrope and lavender accents.":
      "A Milk matt felületekkel, Manrope betűtípussal és levendulaszínű kiemelésekkel újult meg.",
  "Added new fonts and pixel buttons to SV.":
      "Az SV új betűtípusokat és pixelgombokat kapott.",
  "Refined Cyberpunk’s TV noise.": "Finomodott a Cyberpunk tévézaja.",
  "Added Milk formatting glow and spaced out its popups.":
      "A Milk aktív formázógombjai világítanak, az ablakok pedig tágasabbak.",
  "Renamed Pastel to Milk and softened its surfaces.":
      "A Pastel új neve Milk, lágyabb felületekkel.",
  "Added the SV theme.": "Új SV téma.",
  "Updated the font credits and added sources.":
      "Frissültek a betűtípusok kreditjei és forrásai.",
  "font source · Google Fonts": "betűtípus forrása · Google Fonts",
  "Added a blue focus glow and animated grain to Cyberpunk.":
      "Kék fókuszfény és mozgó szemcsézettség a Cyberpunk témában.",
  "Updated the Cyberpunk reminder calendar.":
      "Frissült a Cyberpunk emlékeztetőnaptára.",
  "Settings now closes with the sidebar.":
      "Az oldalsáv bezárásakor a Beállítások is bezárul.",
  "{font} font design for {theme}":
      "{font} betűtípus tervezése a(z) {theme} témához",
  "Improved Pastel contrast and updated the 0.5.7 app icon.":
      "Javult a Pastel téma kontrasztja, és frissült a 0.5.7-es alkalmazásikon.",
  "Refined sidebar Settings and added roomier Pastel calendar and priority controls.":
      "Finomodott az oldalsáv beállításainak megjelenése, a Pastel naptára és prioritásgombjai pedig több helyet kaptak.",
  "Pastel progress has a recessed track and a raised green fill.":
      "A Pastel folyamatjelző süllyesztett vájatot és kiemelkedő zöld kitöltést kapott.",
  "Aligned task checkboxes and refined the Pastel, Pixel and Cyberpunk controls.":
      "A feladatok jelölőnégyzetei a szöveghez igazodnak, a Pastel, Pixel és Cyberpunk vezérlői finomodtak.",
  "Pastel uses soft raised and recessed surfaces with inward button motion.":
      "A Pastel lágyan kiemelkedő és süllyesztett felületeket kapott, a gombok lenyomáskor besüllyednek.",
  "The Notes camera orients sideways photos for text recognition.":
      "A Jegyzetek kamerája a szövegfelismeréshez elforgatja a fekvő helyzetben készült képeket.",
  "Pixel adds pixel-art formatting, category and photo icons.":
      "A Pixel témában a formázás, a kategória és a fénykép ikonjai pixelgrafikát kaptak.",
  "Task controls align with their rows, with refined Cyberpunk, Pixel and Pastel styling.":
      "A feladatok vezérlői a sorokhoz igazodnak, a Cyberpunk, Pixel és Pastel megjelenése finomodott.",
  "Updated the launcher icon to show version 0.5.6.":
      "Az alkalmazásikonon most a 0.5.6-os verzió látható.",
  "- note": "- jegyzet",
  "Added a task menu action to unlink notes.":
      "A feladatmenüből leválaszthatók a jegyzetek.",
  "Pixel and Cyberpunk have new control and background effects.":
      "A Pixel és a Cyberpunk új gomb- és háttéreffekteket kapott.",
  "Pastel has rounded, softly raised surfaces and new fonts.":
      "A Pastel lekerekített, finoman kiemelt felületeket és új betűtípusokat kapott.",
  "Cyberpunk has layered popups, fine grain and softly glowing edges.":
      "A Cyberpunk felugró ablakai rétegenként nyílnak meg, a felületek finoman szemcsézettek, a szélek pedig lágyan világítanak.",
  "Cyberpunk has glowing blue borders and Pastel has raised panels and Nunito text.":
      "A Cyberpunk keretei kéken világítanak, a Pastel kiemelt paneleket és Nunito betűtípust kapott.",
  "Cyberpunk adds a blue cut-corner new-note button.":
      "A Cyberpunk új jegyzet gombja kék színt és levágott sarkot kapott.",
  "Cyberpunk progress glows on the yellow fill.":
      "A Cyberpunk folyamatjelző sárga része világít.",
  "Theme backgrounds reach the system bars, and the launcher icon is updated.":
      "A témák háttere a rendszersávok mögé ér, és megújult az alkalmazásikon.",
  "Cyberpunk opens directly and adds neon progress and priority controls.":
      "A Cyberpunk azonnal elindul, és világító folyamatjelzőt és prioritásgombokat kapott.",
  "Reduced top spacing and removed the Glass theme.":
      "Csökkent a felső térköz, a Glass téma megszűnt.",
  "Moved the website globe beside the Notes formatting controls.":
      "A webhelyek földgömbje a jegyzetformázó gombok mellé került.",
  "Added the Cyberpunk theme.": "Új Cyberpunk téma.",
  "Added rolling credits in About and updated the launcher icon.":
      "A Névjegy gördülő stáblistát kapott, és megújult az alkalmazásikon.",
  "designed by {name}": "tervezte: {name}",
  "credits": "stáblista",
  "design": "tervezés",
  "development": "fejlesztés",
  "Notes extend to the status bar and use a solid writing surface.":
      "A Jegyzetek háttere az állapotsávig ér, az írófelület pedig egyszínű.",
  "Pixel has CRT noise and theme changes draw from bottom to top.":
      "A Pixel témában megjelenik a CRT-zaj, témaváltáskor az elemek alulról felfelé rajzolódnak ki.",
  "The version fades out when Settings opens.":
      "A Beállítások megnyitásakor a verziószám elhalványul.",
  "Added the Pixel and Glass themes.": "Új Pixel és Glass témák.",
  "Added separate colour customisation for each theme.":
      "A témák színei külön-külön testreszabhatók.",
  "customise": "testreszabás",
  "customise colours": "színek testreszabása",
  "reset colours": "színek visszaállítása",
  "app background": "alkalmazás háttere",
  "panels and fields": "panelek és mezők",
  "sidebar": "oldalsáv",
  "text": "szöveg",
  "buttons": "gombok",
  "borders": "keretek",
  "checklist accent": "ellenőrzőlista kiemelése",
  "notes accent": "jegyzetek kiemelése",
  "note links": "jegyzethivatkozások",
  "low priority": "alacsony prioritás",
  "medium priority": "közepes prioritás",
  "high priority": "magas prioritás",
  "hue": "árnyalat",
  "saturation": "telítettség",
  "value": "fényesség",
  "could not save theme colours": "Nem sikerült menteni a téma színeit.",
  'Gave Black Metal blood-red controls and a faster steel glint.':
      'A Black Metal vérvörös gombokat és gyorsabb fémes felvillanást kapott.',
  'Added Black Metal with distressed panels and a soft moving shine.':
      'Az új Black Metal témában koptatott panelek és finoman mozgó fények jelennek meg.',
  'Renamed Goth to Copper and removed the circular artwork.':
      'A Goth téma új neve Copper, a kör alakú díszítés eltűnt.',
  'Photo imports preserve detected bold, italic, and underlined text.':
      'A fényképek importálása megőrzi a felismert félkövér, dőlt és aláhúzott szöveget.',
  'The launcher icon lettering is centred.':
      'Az alkalmazásikon felirata középre került.',
  'German': 'Német',
  'Simplified Chinese': 'Egyszerűsített kínai',
  'website links': 'webhelyhivatkozások',
  'no website links yet': 'még nincsenek webhelyhivatkozások',
  'loading preview…': 'előnézet betöltése…',
  'preview unavailable': 'az előnézet nem érhető el',
  'Popup frames draw in before their contents fade in.':
      'Az ablakok kerete a tartalom megjelenése előtt rajzolódik ki.',
  'Linked notes show formatting and open hyperlinks.':
      'A csatolt jegyzetekben látható a formázás, a hivatkozások megnyithatók.',
  'Saved note links can be browsed with website screenshots.':
      'A jegyzetek hivatkozásai webhely-előnézetekkel böngészhetők.',
  'German and Simplified Chinese are available.':
      'A német és az egyszerűsített kínai elérhető.',
  '+ note': '+ jegyzet',
  'Add a cover image': 'Borítókép hozzáadása',
  'Backup exported successfully.': 'A biztonsági mentés elkészült.',
  'Backup imported successfully.': 'A biztonsági mentés importálva.',
  'Boi': 'Boi',
  'Cancel': 'Mégse',
  'CHECKLIST': 'CHECKLIST',
  'Checklist name': 'Lista neve',
  'Delete': 'Törlés',
  'Delete checklist?': 'Törlöd a listát?',
  'Edit task': 'Feladat szerkesztése',
  'English': 'Angol',
  'Hungarian': 'Magyar',
  'Makers: Ákos Nemes · Codex AI': 'Készítők: Ákos Nemes · Codex AI',
  'NOTES': 'NOTES',
  'Pastel': 'Pastel',
  'Pencil': 'Pencil',
  'Remove cover image': 'Borítókép eltávolítása',
  'Rename checklist': 'Lista átnevezése',
  'Set priority': 'Prioritás beállítása',
  'Task details': 'Feladat részletei',
  'Task options': 'Feladat beállításai',
  'This cover image is no longer available.':
      'Ez a borítókép már nem érhető el.',
  'Try again': 'Újra',
  'YOUR CHECKLISTS': 'LISTÁID',
  'YOUR NOTES': 'JEGYZETEID',
  'Your checklists could not be loaded.': 'A listákat nem sikerült betölteni.',
  'about': 'névjegy',
  'add a task…': 'feladat hozzáadása…',
  'add a task…  (enter to add · shift+enter for a new line)':
      'feladat hozzáadása…  (Enter: hozzáadás · Shift+Enter: új sor)',
  'add picture': 'kép hozzáadása',
  'add text from a picture': 'szöveg hozzáadása képről',
  'a–z': 'a–z',
  'backup': 'biztonsági mentés',
  'bold': 'félkövér',
  'browse': 'tallózás',
  'build': 'build',
  'camera': 'kamera',
  'cancel': 'mégse',
  'category': 'kategória',
  'category name': 'kategória neve',
  'category settings': 'kategóriabeállítások',
  'category · a–z': 'kategória · a–z',
  'change category': 'kategória módosítása',
  'change reminder': 'emlékeztető módosítása',
  'checklist name': 'lista neve',
  'checklist options': 'lista beállításai',
  'choose a checklist': 'válassz egy listát',
  'choose your cover': 'válassz borítóképet',
  'close': 'bezárás',
  'close settings': 'beállítások bezárása',
  'colour': 'szín',
  'continue': 'tovább',
  'create': 'létrehozás',
  'current': 'jelenlegi',
  'date · newest': 'dátum · legújabb',
  'date · oldest': 'dátum · legrégebbi',
  'delete': 'törlés',
  'delete note?': 'Törlöd a jegyzetet?',
  'done': 'kész',
  'drag to move • pinch or scroll to zoom':
      'húzd a mozgatáshoz • csippents vagy görgess a nagyításhoz',
  'edit': 'szerkesztés',
  'edit category': 'kategória szerkesztése',
  'empty note': 'üres jegyzet',
  'export': 'exportálás',
  'export data': 'adatok exportálása',
  'features': 'funkciók',
  'high': 'magas',
  'implemented changes': 'megvalósított változtatások',
  'import': 'importálás',
  'import / export': 'importálás / exportálás',
  'import data': 'adatok importálása',
  'italic': 'dőlt',
  'language': 'nyelv',
  'link a note': 'jegyzet csatolása',
  'link detected': 'hivatkozás észlelve',
  'low': 'alacsony',
  'make a note': 'jegyzet készítése',
  'medium': 'közepes',
  'maximize or restore': 'maximalizálás vagy visszaállítás',
  'minimize': 'minimalizálás',
  'new': 'új',
  'new category': 'új kategória',
  'new checklist': 'új lista',
  'new note': 'új jegyzet',
  'no categories yet': 'még nincs kategória',
  'no category': 'nincs kategória',
  'no notes yet': 'még nincs jegyzet',
  'note name': 'jegyzet neve',
  'note options': 'jegyzet beállításai',
  'open menu': 'menü megnyitása',
  'open settings': 'beállítások megnyitása',
  'past reminder': 'elmúlt emlékeztető',
  'priority · high first': 'prioritás · magas elöl',
  'QR link detected': 'QR-hivatkozás észlelve',
  'read less': 'kevesebb',
  'read more': 'tovább',
  'reminder': 'emlékeztető',
  'remove': 'eltávolítás',
  'remove category': 'kategória eltávolítása',
  'rename': 'átnevezés',
  'rename note': 'jegyzet átnevezése',
  'save': 'mentés',
  'settings': 'beállítások',
  'set reminder': 'emlékeztető beállítása',
  'sort checklists': 'listák rendezése',
  'sort notes': 'jegyzetek rendezése',
  'start writing…': 'kezdj írni…',
  'switch to back camera': 'váltás a hátlapi kamerára',
  'switch to front camera': 'váltás az előlapi kamerára',
  'take a photo': 'fénykép készítése',
  'take photo': 'fénykép készítése',
  'themes': 'témák',
  'this note is empty': 'ez a jegyzet üres',
  'underline': 'aláhúzott',
  'upcoming reminder': 'közelgő emlékeztető',
  'use crop': 'kivágás használata',
  'welcome to CHECKLIST': 'üdv a CHECKLIST alkalmazásban',
  'your list starts here': 'a listád itt kezdődik',
  'Added animated checklist progress and sidebar entry transitions.':
      'Animált lista-előrehaladás és oldalsávi átmenetek.',
  'Added Hungarian language support across the interface.':
      'Magyar nyelvi támogatás az egész felületen.',
  'Added portable checklist and note import/export.':
      'Hordozható lista- és jegyzetimportálás/exportálás.',
  'Improved the task checkmark touch target.':
      'Nagyobb és könnyebben érinthető feladatjelölő.',
  'Moved 140 ms task reordering onto the text area only.':
      'A 140 ms-os feladatrendezés csak a szövegterületen működik.',
  'Made the sticky-note icon open linked notes after a blue-to-purple cue.':
      'A cetliikon kékből lilára vált, majd megnyitja a csatolt jegyzetet.',
  'Added dedicated high, medium, and low priority colours to Pastel.':
      'A Pastel téma külön magas, közepes és alacsony prioritásszíneket kapott.',
  'Aligned the sidebar mode checkmark with its wordmark.':
      'Az oldalsáv módjelölő pipája a felirathoz igazodik.',
  'Moved linked-note icons below their task checkboxes.':
      'A csatolt jegyzet ikonja a feladat jelölőnégyzete alá került.',
  'Added dedicated Pencil priority colours.':
      'A Pencil téma külön prioritásszíneket kapott.',
  'Made note formatting render bold, italic, and underlined text.':
      'A jegyzetformázás félkövér, dőlt és aláhúzott szöveget jelenít meg.',
  'Added a borderless selection toolbar with editing and formatting actions.':
      'Keret nélküli kijelölési eszköztár került be szerkesztési és formázási műveletekkel.',
  'Kept bottom controls above Android system navigation bars.':
      'Az alsó vezérlők az Android rendszernavigációs sávja fölött maradnak.',
  'Aligned linked-task checkboxes with every other task checkbox.':
      'A csatolt jegyzetes feladatok jelölőnégyzetei a többihez igazodnak.',
  'Made Notes leave edit mode when tapping outside the editor.':
      'A Jegyzetek kilép a szerkesztési módból, ha a szerkesztőn kívülre koppintasz.',
  'Changed the rename-note window to pale pastel blue.':
      'A jegyzetátnevező ablak halvány pasztellkék lett.',
  'Updated the Android launcher icon with the new safe CHECKLIST logo.':
      'Az Android indítóikon az új, biztonságos CHECKLIST logót használja.',
  'Extended app backgrounds behind gesture navigation while keeping controls safe.':
      'Az alkalmazás háttere a gesztusnavigáció mögé is kinyúlik, a vezérlők pedig biztonságos helyen maradnak.',
  'Removed the white strip beneath the sidebar at the gesture navigation area.':
      'Eltűnt az oldalsáv alatti fehér csík a gesztusnavigáció területéről.',
  'Notes open links in the default browser or an installed app.':
      'A jegyzetek az alapértelmezett böngészőben vagy egy telepített alkalmazásban nyitják meg a hivatkozásokat.',
  'Website addresses recognised in photos become tappable links.':
      'A fotókon felismert webcímek megnyitható hivatkozásokká válnak.',
  'Could not open that link.': 'Nem sikerült megnyitni a hivatkozást.',
  'open linked note': 'csatolt jegyzet megnyitása',
  'French': 'Francia',
  'Czech': 'Cseh',
  'create a note from the sidebar': 'hozz létre jegyzetet az oldalsávból',
  'reminder time': 'emlékeztető időpontja',
  'No text was found in that image.': 'A képen nem található szöveg.',
  'Text added to your note.': 'A szöveg bekerült a jegyzetbe.',
  'Could not recognise that image.':
      'A képen lévő szöveget nem sikerült felismerni.',
  'Photo text is available on Android.': 'A képfelismerés Androidon érhető el.',
  'Could not save language setting:':
      'A nyelvi beállítást nem sikerült menteni:',
  'Could not save the theme setting:': 'A témát nem sikerült menteni:',
  'Could not add that image:': 'A képet nem sikerült hozzáadni:',
  'Could not take that photo:': 'A fényképet nem sikerült elkészíteni:',
  'Could not load your checklists:': 'A listákat nem sikerült betölteni:',
  'Cover updated, but the old image could not be removed.':
      'A borító frissült. A korábbi képet nem sikerült eltávolítani.',
  'No camera is available.': 'Nem érhető el kamera.',
  'No picture picker is available.': 'Nem érhető el képválasztó.',
  'Another image is already being processed.':
      'Egy másik kép feldolgozása folyamatban van.',
  'Choose a picture or take a photo.':
      'Válassz egy képet vagy készíts fényképet.',
  'The selected image could not be opened.':
      'A kiválasztott képet nem sikerült megnyitni.',
  'The selected picture could not be opened.':
      'A kiválasztott képet nem sikerült megnyitni.',
  'The selected image is no longer available.':
      'A kiválasztott kép már nem érhető el.',
  'The selected image is empty.': 'A kiválasztott kép üres.',
  'The image is empty.': 'A kép üres.',
  'The camera photo could not be opened.':
      'A fényképet nem sikerült megnyitni.',
  'The camera photo is no longer available.': 'A fénykép már nem érhető el.',
  'The image import was interrupted.': 'A kép importálása megszakadt.',
  'Choose an image smaller than 40 MB.': 'Válassz 40 MB-nál kisebb képet.',
  'The selected image format could not be read.':
      'A kiválasztott kép formátuma nem olvasható.',
  'The offline image reader could not start.':
      'Az offline képfelismerést nem sikerült elindítani.',
  'Could not turn that image into text.':
      'A képet nem sikerült szöveggé alakítani.',
  'Camera permission is needed to take a cover photo.':
      'A borítóképhez engedélyezd a kamera használatát.',
  'Camera permission is needed to take a photo.':
      'A fénykép készítéséhez engedélyezd a kamera használatát.',
  'The camera could not be opened.': 'A kamerát nem sikerült megnyitni.',
  'The crop is not ready.': 'A kivágás még nincs készen.',
  'The crop could not be saved.': 'A kivágást nem sikerült menteni.',
  'The backup file is empty.': 'A biztonsági mentés fájlja üres.',
  'This is not a supported CHECKLIST backup.':
      'Ez a CHECKLIST biztonsági mentés nem támogatott.',
  '{date}  ·  {done}/{tasks} done': '{date}  ·  {done}/{tasks} kész',
  '{date}  ·  {tasks} task  ·  {done} completed':
      '{date}  ·  {tasks} feladat  ·  {done} kész',
  '{date}  ·  {tasks} tasks  ·  {done} completed':
      '{date}  ·  {tasks} feladat  ·  {done} kész',
  '“{name}” will be removed.': 'A(z) „{name}” jegyzet törölve lesz.',
  '“{name}” and its tasks will be removed.':
      'A(z) „{name}” lista és feladatai törölve lesznek.',
  'Replace this installation with {checklists} checklist(s) and {notes} note(s)?':
      'Lecseréled a telepítés adatait {checklists} listára és {notes} jegyzetre?',
  welcomeMessage: 'A használt alkalmazás: CHECKLIST version {version} '
      '(build {build}).\n\nTervezte: Ákos Nemes a Codex AI használatával.',
  'Selected checklist and note content now fades in from top to bottom.':
      'A kiválasztott listák és jegyzetek tartalma felülről lefelé jelenik meg.',
  'Updated dropdown frames and Pastel note selection and links.':
      'Frissültek a legördülő menük keretei, valamint a Pastel téma jegyzetkijelölései és hivatkozásai.',
  'Note formatting can be combined and toggled from the right side of the category row.':
      'A jegyzetformázás kombinálható és a kategóriasor jobb oldalán kapcsolható.',
  'Settings text lights up when pressed, and French and Czech are available.':
      'A beállítások feliratai megnyomáskor felvillannak, és elérhető a francia és a cseh nyelv.',
  'Could not clean up the cover image:':
      'A borítóképet nem sikerült eltávolítani:',
  'Could not export your data:': 'Az adatokat nem sikerült exportálni:',
  'Could not import that backup:':
      'A biztonsági mentést nem sikerült importálni:',
  'Could not recognise that image:': 'A képet nem sikerült felismerni:',
  'Could not remember that note:': 'A jegyzetet nem sikerült megjegyezni:',
  'Could not remember that selection:':
      'A kijelölést nem sikerült megjegyezni:',
  'Could not save changes:': 'A módosításokat nem sikerült menteni:',
  'Could not save note categories:':
      'A jegyzetkategóriákat nem sikerült menteni:',
  'Could not save the heart animation:':
      'A szívanimációt nem sikerült menteni:',
  'Could not save the note sort order:':
      'A jegyzetrendezést nem sikerült menteni:',
  'Could not save the sort order:': 'A rendezést nem sikerült menteni:',
  'Could not save your notes:': 'A jegyzeteket nem sikerült menteni:',
};

const _calendarTranslations =
    <String, (String, String, String, String, String)>{
  'donate': ('adományozás', 'faire un don', 'přispět', 'spenden', '捐赠'),
  'Open Ko-fi in browser': (
    'Ko-fi megnyitása böngészőben',
    'Ouvrir Ko-fi dans le navigateur',
    'Otevřít Ko-fi v prohlížeči',
    'Ko-fi im Browser öffnen',
    '在浏览器中打开 Ko-fi',
  ),
  'Framed the Donate page and added the Ko-fi logo and email link.': (
    'Az Adományozás oldal keretet, Ko-fi-logót és e-mail-hivatkozást kapott.',
    'La page de dons a reçu un cadre, le logo Ko-fi et un lien e-mail.',
    'Stránka pro dary dostala rámeček, logo Ko-fi a odkaz na e-mail.',
    'Die Spendenseite hat einen Rahmen, das Ko-fi-Logo und einen E-Mail-Link erhalten.',
    '为捐赠页面添加了边框、Ko-fi 标志和电子邮件链接。',
  ),
  'Added a Donate page in Settings with a secure Ko-fi widget.': (
    'A Beállításokban új Adományozás oldal található, biztonságos Ko-fi modullal.',
    'Une page de dons avec un module Ko-fi sécurisé a été ajoutée aux paramètres.',
    'V nastavení přibyla stránka pro dary se zabezpečeným panelem Ko-fi.',
    'In den Einstellungen gibt es eine Spendenseite mit einem sicheren Ko-fi-Widget.',
    '设置中新增了捐赠页面，内嵌安全的 Ko-fi 小组件。',
  ),
  'week {number}': (
    '{number}. hét',
    'semaine {number}',
    '{number}. týden',
    'KW {number}',
    '第{number}周'
  ),
  'Started weekly calendars on Monday and added week numbers to calendars and reminders.':
      (
    'A heti naptár hétfővel kezdődik, és a naptárban, valamint az emlékeztetőknél megjelenik a hét száma.',
    'La semaine commence le lundi. Les numéros de semaine figurent dans le calendrier et les rappels.',
    'Týden začíná v pondělí a čísla týdnů se zobrazují v kalendáři i v připomínkách.',
    'Die Woche beginnt am Montag. Kalender und Erinnerungen zeigen Kalenderwochen an.',
    '周视图从星期一开始，日历和提醒日期选择器会显示周数。',
  ),
  'Softened the Cyberpunk backdrop and refined Scribble Valley hills, rows and water.':
      (
    'Visszafogottabb lett a Cyberpunk háttere, és finomodtak a Scribble Valley dombjai, sorai és vízeffektusa.',
    'Le fond de Cyberpunk a été adouci, et les collines, les lignes et l’eau de Scribble Valley ont été retravaillées.',
    'Pozadí Cyberpunku je jemnější a motiv Scribble Valley má upravené kopce, řádky a vodu.',
    'Der Cyberpunk-Hintergrund ist dezenter. Hügel, Zeilen und Wasser in Scribble Valley wurden überarbeitet.',
    '淡化了 Cyberpunk 的背景，并改进了 Scribble Valley 的山丘、列表行和水面效果。',
  ),
  'Calendar days highlight by theme, with a vertical week view, entry notes and optional alarms.':
      (
    'A naptár témához illő kiemelést, függőleges heti nézetet, jegyzeteket és választható riasztásokat kapott.',
    'Le calendrier affiche des jours mis en valeur selon le thème, une semaine verticale, des notes et des alarmes facultatives.',
    'Kalendář má zvýraznění podle motivu, svislý týdenní přehled, poznámky a volitelné budíky.',
    'Der Kalender bietet farblich passende Tagesmarkierungen, eine vertikale Wochenansicht, Notizen und optionale Alarme.',
    '日历新增主题高亮、纵向周视图、条目备注和可选闹钟。',
  ),
  'note': ('jegyzet', 'note', 'poznámka', 'Notiz', '备注'),
  'set time': (
    'idő beállítása',
    'régler l’heure',
    'nastavit čas',
    'Uhrzeit einstellen',
    '设置时间'
  ),
  'clear time': (
    'idő törlése',
    'effacer l’heure',
    'smazat čas',
    'Uhrzeit löschen',
    '清除时间'
  ),
  'alarm': ('riasztás', 'alarme', 'budík', 'Alarm', '闹钟'),
  'Choose an alarm time in the future.': (
    'Válassz jövőbeli időpontot a riasztáshoz.',
    'Choisissez une heure d’alarme à venir.',
    'Zvolte čas budíku v budoucnosti.',
    'Wähle eine Uhrzeit für den Alarm in der Zukunft.',
    '请选择未来的闹钟时间。',
  ),
  'Alarm saved. Allow exact alarms in Android Settings to schedule it.': (
    'A riasztást elmentettük. Engedélyezd a pontos riasztásokat az Android-beállításokban.',
    'Alarme enregistrée. Autorisez les alarmes exactes dans les paramètres Android.',
    'Budík byl uložen. Povolte přesné budíky v nastavení Androidu.',
    'Alarm gespeichert. Erlaube genaue Alarme in den Android-Einstellungen.',
    '闹钟已保存。请在 Android 设置中允许精确闹钟。',
  ),
  'Alarm saved, but Android could not schedule it.': (
    'A riasztást elmentettük, de az Android nem tudta ütemezni.',
    'Alarme enregistrée. Android n’a pas pu la programmer.',
    'Budík byl uložen, ale Android jej nemohl naplánovat.',
    'Alarm gespeichert. Android konnte ihn nicht planen.',
    '闹钟已保存，但 Android 无法安排响铃。',
  ),
  'Refined Cyberpunk, Pixel, Copper and Scribble Valley, and added the version to About.':
      (
    'Finomodott a Cyberpunk, a Pixel, a Copper és a Scribble Valley, és a verziószám bekerült a névjegybe.',
    'Les thèmes Cyberpunk, Pixel, Copper et Scribble Valley ont été affinés, et la version figure dans À propos.',
    'Motivy Cyberpunk, Pixel, Copper a Scribble Valley byly upraveny a verze je uvedena v sekci O aplikaci.',
    'Cyberpunk, Pixel, Copper und Scribble Valley wurden überarbeitet. Unter Info steht jetzt die Version.',
    '优化了 Cyberpunk、Pixel、Copper 和 Scribble Valley 主题，并在“关于”中添加了版本号。',
  ),
  'Added a red Meltdown backdrop and refined Cyberpunk and Pixel controls.': (
    'Piros Meltdown háttéranimáció került az alkalmazásba, és finomodtak a Cyberpunk és Pixel vezérlői.',
    'Ajout d’un fond Meltdown rouge et amélioration des commandes de Cyberpunk et Pixel.',
    'Přibylo červené pozadí Meltdown a upravily se ovládací prvky motivů Cyberpunk a Pixel.',
    'Roter Meltdown-Hintergrund und überarbeitete Bedienelemente für Cyberpunk und Pixel.',
    '新增红色 Meltdown 背景，并优化了 Cyberpunk 和 Pixel 主题的控件。',
  ),
  'Unified Scribble Valley dialog text and adjusted Cyberpunk’s hologram and screen glitch.':
      (
    'Egységes lett a Scribble Valley ablakainak betűmérete, és finomodott a Cyberpunk hologramja és képernyőeffektusa.',
    'La typographie des fenêtres de Scribble Valley a été harmonisée, et l’hologramme et le glitch de Cyberpunk ont été ajustés.',
    'Text v oknech Scribble Valley byl sjednocen a hologram i obrazové rušení Cyberpunku byly upraveny.',
    'Scribble Valley hat einheitliche Dialogschrift. Cyberpunks Hologramm und Bildstörung wurden angepasst.',
    '统一了 Scribble Valley 的弹窗文字，并调整了 Cyberpunk 的全息图和屏幕故障效果。',
  ),
  'Tightened task line spacing and made Scribble Valley’s priority button smaller.':
      (
    'Kisebb lett a feladatok sorköze és a Scribble Valley prioritásgombja.',
    'L’interligne des tâches a été réduit et le bouton de priorité de Scribble Valley est plus petit.',
    'Řádky úkolů mají menší rozestupy a tlačítko priority v motivu Scribble Valley je menší.',
    'Aufgaben haben weniger Zeilenabstand, und die Prioritätstaste in Scribble Valley ist kleiner.',
    '缩小了任务文本的行距和 Scribble Valley 的优先级按钮。',
  ),
  'Refined Cyberpunk’s upright hologram and upward pixel distortion.': (
    'Megújult a Cyberpunk álló hologramja és felfelé futó pixeltorzítása.',
    'L’hologramme vertical et la distorsion ascendante des pixels de Cyberpunk ont été affinés.',
    'Cyberpunk má vylepšený svislý hologram a stoupající deformaci pixelů.',
    'Cyberpunks aufrechtes Hologramm und die aufwärts laufende Pixelverzerrung wurden verfeinert.',
    '改进了 Cyberpunk 的竖立全息图和向上移动的像素失真效果。',
  ),
  'Doubled Scribble Valley popup text and made its reminders taller.': (
    'A Scribble Valley felugró ablakainak betűmérete megduplázódott, az emlékeztetők pedig magasabbak lettek.',
    'Le texte des fenêtres de Scribble Valley a doublé de taille et les rappels sont plus hauts.',
    'Text v oknech Scribble Valley je dvakrát větší a dialog připomínek je vyšší.',
    'Die Dialogtexte in Scribble Valley sind doppelt so groß, und das Erinnerungsfenster ist höher.',
    'Scribble Valley 的弹窗文字加倍放大，提醒窗口也更高了。',
  ),
  'Added a red laser hologram and an upward glitch to Cyberpunk.': (
    'A Cyberpunk piros lézerhologramot és felfelé futó digitális zavart kapott.',
    'Un hologramme laser rouge et un effet de glitch ascendant ont été ajoutés à Cyberpunk.',
    'Cyberpunk má červený laserový hologram a stoupající digitální rušení.',
    'Cyberpunk hat ein rotes Laserhologramm und einen aufwärts laufenden Glitch.',
    'Cyberpunk 新增了红色激光全息图和向上移动的故障效果。',
  ),
  'Added themed cover photo frames, copper checkmarks, and new launcher artwork.':
      (
    'Újdonság a témához illő borítókeret, a rézszínű pipa és az új alkalmazásikon.',
    'Nouveaux cadres de couverture assortis, coches cuivrées et nouvelle icône de lancement.',
    'Přibyly tematické rámečky titulních fotek, měděné fajfky a nová ikona aplikace.',
    'Titelfotos haben passende Rahmen. Dazu kommen kupferne Häkchen und ein neues App-Symbol.',
    '新增主题封面相框、铜色勾选标记和新的应用图标。',
  ),
  'Added a kookaburra and larger calendar editor text in Scribble Valley.': (
    'A Scribble Valley témába egy repülő kookaburra és nagyobb betűk kerültek a naptárszerkesztőbe.',
    'Un martin-chasseur et des textes agrandis dans l’éditeur du calendrier ont été ajoutés à Scribble Valley.',
    'Do motivu Scribble Valley přibyl ledňák a větší písmo v editoru kalendáře.',
    'Scribble Valley hat einen Kookaburra und größere Schrift im Kalendereditor erhalten.',
    'Scribble Valley 新增了飞翔的笑翠鸟，并放大了日历编辑器的文字。',
  ),
  'Copper frames follow device motion, with priority lighting and a Settings shine.':
      (
    'A Copper keretei követik a készülék mozgását, a háttérfény a prioritást jelzi, a beállításikonok pedig megcsillannak.',
    'Les cadres Copper réagissent aux mouvements, le fond s’illumine selon la priorité et les icônes des réglages brillent.',
    'Rámečky Copper reagují na pohyb zařízení, záře pozadí odpovídá prioritě a ikony nastavení se zalesknou.',
    'Copper-Rahmen folgen der Gerätebewegung, der Hintergrund leuchtet je nach Priorität und die Einstellungssymbole glänzen.',
    'Copper 边框随设备移动反光，背景光随优先级变化，设置图标会闪亮。',
  ),
  'Refined calendar controls and added a rainbow colour icon.': (
    'Finomodtak a naptár vezérlői, és szivárványszínű lett a szín ikonja.',
    'Les commandes du calendrier ont été affinées et une icône de couleur arc-en-ciel a été ajoutée.',
    'Ovládání kalendáře bylo vylepšeno a přibyla duhová ikona barvy.',
    'Die Kalendersteuerung wurde überarbeitet und ein Regenbogen-Farbsymbol hinzugefügt.',
    '优化了日历控件，并加入了彩虹颜色图标。',
  ),
  'theme colours': (
    'témaszínek',
    'couleurs du thème',
    'barvy motivu',
    'Designfarben',
    '主题颜色'
  ),
  'custom colours': (
    'egyéni színek',
    'couleurs personnalisées',
    'vlastní barvy',
    'Eigene Farben',
    '自定义颜色'
  ),
  'theme colour {slot}': (
    'témaszín {slot}',
    'couleur du thème {slot}',
    'barva motivu {slot}',
    'Designfarbe {slot}',
    '主题颜色 {slot}'
  ),
  'custom colour {slot}': (
    'egyéni szín {slot}',
    'couleur personnalisée {slot}',
    'vlastní barva {slot}',
    'Eigene Farbe {slot}',
    '自定义颜色 {slot}'
  ),
  'Added colour-coded calendar bars, Scribble Valley, and themed icons.': (
    'Színes naptársávok, Scribble Valley és témához illő ikonok érkeztek.',
    'Ajout des barres colorées du calendrier, de Scribble Valley et des icônes adaptées aux thèmes.',
    'Přidány barevné pruhy kalendáře, Scribble Valley a ikony podle motivu.',
    'Farbige Kalenderbalken, Scribble Valley und Designsymbole hinzugefügt.',
    '新增彩色日历条、Scribble Valley 主题和主题图标。',
  ),
  'calendar settings': (
    'naptárbeállítások',
    'paramètres du calendrier',
    'nastavení kalendáře',
    'Kalendereinstellungen',
    '日历设置'
  ),
  'export calendar': (
    'naptár exportálása',
    'exporter le calendrier',
    'exportovat kalendář',
    'Kalender exportieren',
    '导出日历'
  ),
  'import calendar': (
    'naptár importálása',
    'importer le calendrier',
    'importovat kalendář',
    'Kalender importieren',
    '导入日历'
  ),
  'Calendar exported.': (
    'A naptár exportálva.',
    'Calendrier exporté.',
    'Kalendář byl exportován.',
    'Kalender exportiert.',
    '日历已导出。'
  ),
  'Calendar imported.': (
    'A naptár importálva.',
    'Calendrier importé.',
    'Kalendář byl importován.',
    'Kalender importiert.',
    '日历已导入。'
  ),
  'Could not import calendar.': (
    'Nem sikerült importálni a naptárt.',
    'Impossible d’importer le calendrier.',
    'Kalendář se nepodařilo importovat.',
    'Kalender konnte nicht importiert werden.',
    '无法导入日历。'
  ),
  'Could not export calendar.': (
    'Nem sikerült exportálni a naptárt.',
    'Impossible d’exporter le calendrier.',
    'Kalendář se nepodařilo exportovat.',
    'Kalender konnte nicht exportiert werden.',
    '无法导出日历。'
  ),
  'Add calendar entries and scheduled checklists from this file? Existing items will be kept.':
      (
    'Hozzáadod a fájl naptárbejegyzéseit és ütemezett listáit? A meglévő elemek megmaradnak.',
    'Ajouter les entrées du calendrier et les listes planifiées de ce fichier ? Les éléments existants seront conservés.',
    'Přidat položky kalendáře a naplánované seznamy z tohoto souboru? Stávající položky zůstanou zachovány.',
    'Kalendereinträge und geplante Checklisten aus dieser Datei hinzufügen? Vorhandene Einträge bleiben erhalten.',
    '添加此文件中的日历条目和已安排的清单？现有项目将保留。',
  ),
  'Could not save calendar entry.': (
    'Nem sikerült menteni a naptárbejegyzést.',
    'Impossible d’enregistrer l’entrée du calendrier.',
    'Položku kalendáře se nepodařilo uložit.',
    'Kalendereintrag konnte nicht gespeichert werden.',
    '无法保存日历条目。'
  ),
  'add task or event': (
    'feladat vagy esemény hozzáadása',
    'ajouter une tâche ou un événement',
    'přidat úkol nebo událost',
    'Aufgabe oder Termin hinzufügen',
    '添加任务或活动'
  ),
  'edit calendar entry': (
    'naptárbejegyzés szerkesztése',
    'modifier l’entrée du calendrier',
    'upravit položku kalendáře',
    'Kalendereintrag bearbeiten',
    '编辑日历条目'
  ),
  'task': ('feladat', 'tâche', 'úkol', 'Aufgabe', '任务'),
  'event': ('esemény', 'événement', 'událost', 'Termin', '活动'),
  'title': ('cím', 'titre', 'název', 'Titel', '标题'),
  'start date': (
    'kezdődátum',
    'date de début',
    'datum zahájení',
    'Startdatum',
    '开始日期'
  ),
  'end date': (
    'befejezési dátum',
    'date de fin',
    'datum ukončení',
    'Enddatum',
    '结束日期'
  ),
  'same day': (
    'ugyanaz a nap',
    'même jour',
    'stejný den',
    'gleicher Tag',
    '同一天'
  ),
  'completed': ('kész', 'terminée', 'dokončeno', 'erledigt', '已完成'),
  'Added offline calendar tasks and events, date ranges, and calendar files.': (
    'Offline naptárfeladatok és események, dátumtartományok és naptárfájlok érkeztek.',
    'Ajout des tâches et événements hors ligne, des plages de dates et des fichiers de calendrier.',
    'Přidány offline úkoly a události, rozsahy dat a soubory kalendáře.',
    'Offline-Aufgaben und Termine, Datumsbereiche und Kalenderdateien hinzugefügt.',
    '新增离线日历任务、活动、日期范围和日历文件。',
  ),
};

const _financeTranslations = <String, (String, String, String, String, String)>{
  'budgeting': ('költségvetés', 'budget', 'rozpočet', 'Budgetplanung', '预算'),
  'graphs': ('grafikonok', 'graphiques', 'grafy', 'Diagramme', '图表'),
  'payday': ('fizetésnap', 'jour de paie', 'výplatní den', 'Zahltag', '发薪日'),
  'budget period': ('időszak', 'période', 'období', 'Zeitraum', '预算周期'),
  'lightness': ('világosság', 'luminosité', 'světlost', 'Helligkeit', '亮度'),
  'Budgeting now supports payday periods and four weekly expense graphs.': (
    'A költségvetésben fizetésnaptól számolhatsz, és négy heti kiadási grafikont láthatsz.',
    'Le budget propose des périodes de paie et quatre graphiques hebdomadaires des dépenses.',
    'Rozpočet nabízí období od výplaty a čtyři týdenní grafy výdajů.',
    'Die Budgetplanung bietet Zeiträume ab Zahltag und vier wöchentliche Ausgabendiagramme.',
    '预算新增发薪日周期和四张每周支出图。'
  ),
  'Add and colour categories, and reuse your last account and category.': (
    'Adj hozzá és színezz kategóriákat, és használd az előző számlát és kategóriát.',
    'Ajoutez des catégories en couleur et réutilisez le dernier compte et la dernière catégorie.',
    'Přidejte a obarvěte kategorie a použijte poslední účet a kategorii.',
    'Kategorien hinzufügen und einfärben sowie das letzte Konto und die letzte Kategorie wiederverwenden.',
    '添加分类并设置颜色，沿用上次的账户和分类。'
  ),
  'Updated the sidebar icons and moved the checklist filter to the left.': (
    'Frissültek az oldalsáv ikonjai, a listaszűrő balra került.',
    'Les icônes du volet ont changé et le filtre des listes est passé à gauche.',
    'Nové ikony v panelu a filtr seznamů vlevo.',
    'Neue Seitenleistensymbole und der Listenfilter steht jetzt links.',
    '更新了侧栏图标，并将清单筛选移至左侧。'
  ),
  'finance': ('pénzügyek', 'finances', 'finance', 'Finanzen', '财务'),
  'week numbers': (
    'hetek számai',
    'numéros de semaine',
    'čísla týdnů',
    'Kalenderwochen',
    '周数'
  ),
  'Could not save calendar settings.': (
    'Nem sikerült menteni a naptárbeállításokat.',
    'Impossible d’enregistrer les paramètres du calendrier.',
    'Nastavení kalendáře se nepodařilo uložit.',
    'Kalendereinstellungen konnten nicht gespeichert werden.',
    '无法保存日历设置。'
  ),
  'Added offline Finance, Monday-first months and a week-number switch.': (
    'Új offline Pénzügyek, hétfővel kezdődő hónapnézet és kapcsolható hétszámok.',
    'Finances hors ligne, mois commençant le lundi et numéros de semaine réglables.',
    'Offline finance, měsíce od pondělí a přepínač čísel týdnů.',
    'Offline-Finanzen, Monatsansicht ab Montag und umschaltbare Kalenderwochen.',
    '新增离线财务、周一开始的月视图和周数开关。'
  ),
  'activity': ('tételek', 'opérations', 'transakce', 'Buchungen', '交易'),
  'budgets': ('költségkeretek', 'budgets', 'rozpočty', 'Budgets', '预算'),
  'charts': ('diagramok', 'graphiques', 'grafy', 'Diagramme', '图表'),
  'currency': ('pénznem', 'devise', 'měna', 'Währung', '币种'),
  'income': ('bevétel', 'revenu', 'příjem', 'Einnahmen', '收入'),
  'expenses': ('kiadások', 'dépenses', 'výdaje', 'Ausgaben', '支出'),
  'expense': ('kiadás', 'dépense', 'výdaj', 'Ausgabe', '支出'),
  'balance': ('egyenleg', 'solde', 'zůstatek', 'Saldo', '结余'),
  'add transaction': (
    'tétel hozzáadása',
    'ajouter une opération',
    'přidat transakci',
    'Buchung hinzufügen',
    '添加交易'
  ),
  'edit transaction': (
    'tétel szerkesztése',
    'modifier l’opération',
    'upravit transakci',
    'Buchung bearbeiten',
    '编辑交易'
  ),
  'transaction options': (
    'tételbeállítások',
    'options de l’opération',
    'možnosti transakce',
    'Buchungsoptionen',
    '交易选项'
  ),
  'Delete transaction?': (
    'Törlöd a tételt?',
    'Supprimer l’opération ?',
    'Odstranit transakci?',
    'Buchung löschen?',
    '删除交易？'
  ),
  'all transactions': (
    'minden tétel',
    'toutes les opérations',
    'všechny transakce',
    'alle Buchungen',
    '全部交易'
  ),
  'No transactions to show.': (
    'Nincs megjeleníthető tétel.',
    'Aucune opération à afficher.',
    'Žádné transakce k zobrazení.',
    'Keine Buchungen vorhanden.',
    '没有可显示的交易。'
  ),
  'set budget': (
    'keret beállítása',
    'définir un budget',
    'nastavit rozpočet',
    'Budget festlegen',
    '设置预算'
  ),
  'edit budget': (
    'keret szerkesztése',
    'modifier le budget',
    'upravit rozpočet',
    'Budget bearbeiten',
    '编辑预算'
  ),
  'overall budget': (
    'teljes költségkeret',
    'budget global',
    'celkový rozpočet',
    'Gesamtbudget',
    '总预算'
  ),
  'Set a limit for the month or a spending category.': (
    'Állíts be keretet a hónapra vagy egy kiadási kategóriára.',
    'Fixez une limite pour le mois ou une catégorie de dépenses.',
    'Nastavte limit pro měsíc nebo kategorii výdajů.',
    'Lege ein Limit für den Monat oder eine Ausgabenkategorie fest.',
    '为本月或某类支出设定限额。'
  ),
  '{spent} of {limit}': (
    '{spent} / {limit}',
    '{spent} sur {limit}',
    '{spent} z {limit}',
    '{spent} von {limit}',
    '{spent} / {limit}'
  ),
  '{amount} left': (
    '{amount} maradt',
    '{amount} restants',
    'Zbývá {amount}',
    '{amount} übrig',
    '剩余 {amount}'
  ),
  '{amount} over budget': (
    '{amount} túllépés',
    'Budget dépassé de {amount}',
    'Překročeno o {amount}',
    '{amount} über dem Budget',
    '超出预算 {amount}'
  ),
  'income and expenses': (
    'bevételek és kiadások',
    'revenus et dépenses',
    'příjmy a výdaje',
    'Einnahmen und Ausgaben',
    '收入与支出'
  ),
  'spending by category': (
    'kiadások kategóriánként',
    'dépenses par catégorie',
    'výdaje podle kategorie',
    'Ausgaben nach Kategorie',
    '按类别统计支出'
  ),
  'No expenses this month.': (
    'Ebben a hónapban nincs kiadás.',
    'Aucune dépense ce mois-ci.',
    'Tento měsíc nemá žádné výdaje.',
    'Keine Ausgaben in diesem Monat.',
    '本月没有支出。'
  ),
  'Could not save budgeting data.': (
    'Nem sikerült menteni a pénzügyi adatokat.',
    'Impossible d’enregistrer les données financières.',
    'Finanční údaje se nepodařilo uložit.',
    'Finanzdaten konnten nicht gespeichert werden.',
    '无法保存财务数据。'
  ),
  'Could not open budgeting data. Tap to retry.': (
    'Nem sikerült megnyitni a pénzügyi adatokat. Koppints az újrapróbálkozáshoz.',
    'Impossible d’ouvrir les données financières. Touchez pour réessayer.',
    'Finanční údaje nelze otevřít. Klepněte pro opakování.',
    'Finanzdaten konnten nicht geöffnet werden. Zum Wiederholen tippen.',
    '无法打开财务数据。点击重试。'
  ),
  'amount': ('összeg', 'montant', 'částka', 'Betrag', '金额'),
  'Enter an amount with up to two decimal places.': (
    'Adj meg egy összeget legfeljebb két tizedesjeggyel.',
    'Saisissez un montant avec au plus deux décimales.',
    'Zadejte částku nejvýše se dvěma desetinnými místy.',
    'Gib einen Betrag mit bis zu zwei Nachkommastellen ein.',
    '请输入最多两位小数的金额。'
  ),
  'choose category': (
    'kategória kiválasztása',
    'choisir une catégorie',
    'vybrat kategorii',
    'Kategorie auswählen',
    '选择类别'
  ),
  'Enter a category.': (
    'Adj meg egy kategóriát.',
    'Saisissez une catégorie.',
    'Zadejte kategorii.',
    'Gib eine Kategorie ein.',
    '请输入类别。'
  ),
  'food': ('étel', 'alimentation', 'jídlo', 'Lebensmittel', '餐饮'),
  'housing': ('lakhatás', 'logement', 'bydlení', 'Wohnen', '住房'),
  'transport': ('közlekedés', 'transport', 'doprava', 'Verkehr', '交通'),
  'shopping': ('vásárlás', 'achats', 'nákupy', 'Einkäufe', '购物'),
  'health': ('egészség', 'santé', 'zdraví', 'Gesundheit', '医疗健康'),
  'entertainment': ('szórakozás', 'loisirs', 'zábava', 'Freizeit', '娱乐'),
  'salary': ('fizetés', 'salaire', 'mzda', 'Gehalt', '工资'),
  'gifts': ('ajándékok', 'cadeaux', 'dárky', 'Geschenke', '礼物'),
  'other income': (
    'egyéb bevétel',
    'autres revenus',
    'ostatní příjmy',
    'sonstige Einnahmen',
    '其他收入'
  ),
  'transactions': ('tételek', 'opérations', 'transakce', 'Buchungen', '交易'),
  'stats': ('statisztika', 'statistiques', 'statistiky', 'Statistik', '统计'),
  'daily': ('napi nézet', 'par jour', 'denní', 'Täglich', '每日'),
  'monthly': ('havi', 'mensuel', 'měsíční', 'Monatlich', '每月'),
  'yearly': ('éves', 'annuel', 'roční', 'Jährlich', '每年'),
  'total': ('összesen', 'total', 'celkem', 'Gesamt', '合计'),
  'notes': ('jegyzetek', 'notes', 'poznámky', 'Notizen', '备注'),
  'accounts': ('számlák', 'comptes', 'účty', 'Konten', '账户'),
  'account': ('számla', 'compte', 'účet', 'Konto', '账户'),
  'cash': ('készpénz', 'espèces', 'hotovost', 'Bargeld', '现金'),
  'bank': ('bankszámla', 'banque', 'banka', 'Bank', '银行账户'),
  'card': ('kártya', 'carte', 'karta', 'Karte', '银行卡'),
  'account name': (
    'számlanév',
    'nom du compte',
    'název účtu',
    'Kontoname',
    '账户名称'
  ),
  'add account': (
    'számla hozzáadása',
    'ajouter un compte',
    'přidat účet',
    'Konto hinzufügen',
    '添加账户'
  ),
  'edit account': (
    'számla szerkesztése',
    'modifier le compte',
    'upravit účet',
    'Konto bearbeiten',
    '编辑账户'
  ),
  'assets': ('eszközök', 'actifs', 'aktiva', 'Vermögen', '资产'),
  'liabilities': ('tartozások', 'dettes', 'závazky', 'Verbindlichkeiten', '负债'),
  'net worth': (
    'nettó vagyon',
    'patrimoine net',
    'čisté jmění',
    'Nettovermögen',
    '净资产'
  ),
  'opening balance': (
    'nyitóegyenleg',
    'solde initial',
    'počáteční zůstatek',
    'Anfangssaldo',
    '期初余额'
  ),
  'negative opening balance': (
    'negatív nyitóegyenleg',
    'solde initial négatif',
    'záporný počáteční zůstatek',
    'Negativer Anfangssaldo',
    '负期初余额'
  ),
  'transfer': ('átutalás', 'virement', 'převod', 'Umbuchung', '转账'),
  'transfers': ('átutalások', 'virements', 'převody', 'Umbuchungen', '转账'),
  'from account': (
    'forrásszámla',
    'compte source',
    'zdrojový účet',
    'Quellkonto',
    '转出账户'
  ),
  'to account': (
    'célszámla',
    'compte destinataire',
    'cílový účet',
    'Zielkonto',
    '转入账户'
  ),
  'Choose an account.': (
    'Válassz számlát.',
    'Choisissez un compte.',
    'Vyberte účet.',
    'Wähle ein Konto.',
    '请选择账户。'
  ),
  'saved transactions': (
    'mentett tételek',
    'opérations favorites',
    'uložené transakce',
    'Gespeicherte Buchungen',
    '收藏交易'
  ),
  'No saved transactions.': (
    'Nincsenek mentett tételek.',
    'Aucune opération enregistrée.',
    'Žádné uložené transakce.',
    'Keine gespeicherten Buchungen.',
    '没有收藏的交易。'
  ),
  'Expanded Finance charts and colour-coded calendar transactions.': (
    'Nagyobb pénzügyi diagramok és színkódolt naptári tételek.',
    'Graphiques financiers agrandis et opérations colorées dans le calendrier.',
    'Větší finanční grafy a barevně odlišené transakce v kalendáři.',
    'Größere Finanzdiagramme und farblich markierte Kalenderbuchungen.',
    '扩大了财务图表，并为日历交易添加了颜色区分。'
  ),
  'Added a graphite finish to Pencil and new Cyberpunk holograms.': (
    'A Pencil grafitfelületet, a Cyberpunk új hologramokat kapott.',
    'Pencil adopte un style graphite et Cyberpunk de nouveaux hologrammes.',
    'Pencil má grafitový vzhled a Cyberpunk nové hologramy.',
    'Pencil hat eine Graphitoberfläche und Cyberpunk neue Hologramme.',
    'Pencil 主题新增石墨质感，Cyberpunk 主题新增全息图形。'
  ),
  'Added a pixel-art pie and glowing water budgets to Scribble Valley.': (
    'A Scribble Valley pixelgrafikás kördiagramot és ragyogó vízsávokat kapott a költségkeretekhez.',
    'Scribble Valley reçoit un graphique circulaire en pixel art et des barres de budget en eau lumineuse.',
    'Scribble Valley přidává pixelový koláčový graf a zářící vodní ukazatele rozpočtu.',
    'Scribble Valley erhält ein Pixel-Kreisdiagramm und leuchtende Wasserbalken für Budgets.',
    'Scribble Valley 新增像素饼图和发光的流水预算进度条。'
  ),
  'save as favourite': (
    'mentés kedvencként',
    'ajouter aux favoris',
    'uložit do oblíbených',
    'Als Favorit speichern',
    '收藏'
  ),
  'search transactions': (
    'tételek keresése',
    'rechercher des opérations',
    'hledat transakce',
    'Buchungen suchen',
    '搜索交易'
  ),
  'filter transactions': (
    'tételek szűrése',
    'filtrer les opérations',
    'filtrovat transakce',
    'Buchungen filtern',
    '筛选交易'
  ),
  'stats period': (
    'statisztikai időszak',
    'période des statistiques',
    'období statistik',
    'Statistikzeitraum',
    '统计周期'
  ),
  'income by category': (
    'bevétel kategóriánként',
    'revenus par catégorie',
    'příjmy podle kategorie',
    'Einnahmen nach Kategorie',
    '按类别统计收入'
  ),
  'No income this month.': (
    'Ebben a hónapban nincs bevétel.',
    'Aucun revenu ce mois-ci.',
    'Tento měsíc nemá žádné příjmy.',
    'Keine Einnahmen in diesem Monat.',
    '本月没有收入。'
  ),
  'yearly spending': (
    'éves kiadások',
    'dépenses annuelles',
    'roční výdaje',
    'Jährliche Ausgaben',
    '年度支出'
  ),
  'highest spending': (
    'legmagasabb kiadás',
    'dépenses les plus élevées',
    'nejvyšší výdaje',
    'Höchste Ausgaben',
    '最高支出'
  ),
  'No expenses this year.': (
    'Ebben az évben nincs kiadás.',
    'Aucune dépense cette année.',
    'Letos nejsou žádné výdaje.',
    'Keine Ausgaben in diesem Jahr.',
    '本年没有支出。'
  ),
  'balance trend': (
    'egyenleg alakulása',
    'évolution du solde',
    'vývoj zůstatku',
    'Saldoentwicklung',
    '余额趋势'
  ),
  'categories': ('kategóriák', 'catégories', 'kategorie', 'Kategorien', '类别'),
  'subcategories': (
    'alkategóriák',
    'sous-catégories',
    'podkategorie',
    'Unterkategorien',
    '子类别'
  ),
  'parent category': (
    'főkategória',
    'catégorie parente',
    'nadřazená kategorie',
    'Übergeordnete Kategorie',
    '父类别'
  ),
  'add category': (
    'kategória hozzáadása',
    'ajouter une catégorie',
    'přidat kategorii',
    'Kategorie hinzufügen',
    '添加类别'
  ),
  'edit category': (
    'kategória szerkesztése',
    'modifier la catégorie',
    'upravit kategorii',
    'Kategorie bearbeiten',
    '编辑类别'
  ),
  'This category already exists.': (
    'Ez a kategória már létezik.',
    'Cette catégorie existe déjà.',
    'Tato kategorie již existuje.',
    'Diese Kategorie gibt es bereits.',
    '该类别已存在。'
  ),
  'none': ('nincs', 'aucune', 'žádná', 'Keine', '无'),
  'hidden': ('rejtett', 'masquée', 'skrytá', 'Ausgeblendet', '已隐藏'),
  'move up': (
    'mozgatás feljebb',
    'déplacer vers le haut',
    'posunout nahoru',
    'Nach oben verschieben',
    '上移'
  ),
  'show category': (
    'kategória megjelenítése',
    'afficher la catégorie',
    'zobrazit kategorii',
    'Kategorie anzeigen',
    '显示类别'
  ),
  'hide category': (
    'kategória elrejtése',
    'masquer la catégorie',
    'skrýt kategorii',
    'Kategorie ausblenden',
    '隐藏类别'
  ),
  'pets': ('háziállatok', 'animaux', 'domácí mazlíčci', 'Haustiere', '宠物'),
  'education': ('oktatás', 'éducation', 'vzdělávání', 'Bildung', '教育'),
  'other': ('egyéb', 'autre', 'ostatní', 'Sonstiges', '其他'),
  'tags': ('címkék', 'étiquettes', 'štítky', 'Schlagwörter', '标签'),
  'separate tags with commas': (
    'vesszővel válaszd el a címkéket',
    'séparez les étiquettes par des virgules',
    'oddělte štítky čárkami',
    'Schlagwörter durch Kommas trennen',
    '用逗号分隔标签'
  ),
  'description': ('leírás', 'description', 'popis', 'Beschreibung', '描述'),
  'attach receipt': (
    'nyugta csatolása',
    'joindre un reçu',
    'připojit účtenku',
    'Beleg anhängen',
    '附加收据'
  ),
  'remove receipt': (
    'nyugta eltávolítása',
    'retirer le reçu',
    'odebrat účtenku',
    'Beleg entfernen',
    '移除收据'
  ),
  'Could not open this receipt photo.': (
    'Nem sikerült megnyitni ezt a nyugtafotót.',
    'Impossible d’ouvrir cette photo de reçu.',
    'Fotografii účtenky nelze otevřít.',
    'Dieses Belegfoto konnte nicht geöffnet werden.',
    '无法打开这张收据照片。'
  ),
  'The Finance calculator and dropdown menus now follow each theme.': (
    'A pénzügyi számológép és a legördülő menük az aktuális témát követik.',
    'La calculatrice et les menus déroulants de Finances suivent le thème actif.',
    'Finanční kalkulačka i rozbalovací nabídky mají vzhled aktivního motivu.',
    'Rechner und Auswahllisten in Finanzen passen zum aktiven Design.',
    '财务计算器和下拉菜单现在采用当前主题的样式。'
  ),
  'Android imports check file permissions and avoid leaving copies in the cache.':
      (
    'Az androidos importálás ellenőrzi a fájlhozzáférést, és nem hagy másolatot a gyorsítótárban.',
    'Sous Android, les imports vérifient les autorisations et ne laissent aucune copie dans le cache.',
    'Import v Androidu ověřuje oprávnění k souborům a nezanechává kopie v mezipaměti.',
    'Android-Importe prüfen die Dateiberechtigungen und hinterlassen keine Kopien im Cache.',
    'Android 导入会检查文件访问权限，不会在缓存中留下副本。'
  ),
  'Android links open only in an app you approve.': (
    'Androidon a hivatkozások csak az általad jóváhagyott alkalmazásban nyílnak meg.',
    'Sous Android, les liens s’ouvrent uniquement dans une application que vous avez approuvée.',
    'Odkazy se v Androidu otevírají pouze ve schválené aplikaci.',
    'Unter Android öffnen sich Links nur in einer von dir bestätigten App.',
    'Android 上的链接只会在你批准的应用中打开。'
  ),
  'choose an app': (
    'válassz alkalmazást',
    'choisir une application',
    'vyberte aplikaci',
    'App auswählen',
    '选择应用'
  ),
  'Use this app for {scheme} links.': (
    'Ezt az alkalmazást használd a(z) {scheme} hivatkozásokhoz.',
    'Utiliser cette application pour les liens {scheme}.',
    'Použít tuto aplikaci pro odkazy {scheme}.',
    'Diese App für {scheme}-Links verwenden.',
    '使用此应用打开 {scheme} 链接。'
  ),
  'Hardened Android photo imports, reminders, and clipboard privacy.': (
    'Biztonságosabb Androidos képimportálás, emlékeztetők és vágólap.',
    'Renforcement de la sécurité de l’importation de photos, des rappels et du presse-papiers sur Android.',
    'Lepší ochrana importu fotografií, připomínek a schránky v Androidu.',
    'Verbesserter Schutz für Fotoimporte, Erinnerungen und die Zwischenablage auf Android.',
    '加强了 Android 照片导入、提醒和剪贴板的隐私保护。'
  ),
  'Secured website previews and removed unused Android storage permissions.': (
    'Biztonságosabb webhely-előnézetek és a szükségtelen Android-tárhelyengedélyek eltávolítása.',
    'Les aperçus de sites sont sécurisés et les autorisations de stockage Android inutilisées ont été supprimées.',
    'Náhledy webů jsou zabezpečené a nepotřebná oprávnění Androidu k úložišti byla odstraněna.',
    'Website-Vorschauen sind geschützt und ungenutzte Android-Speicherberechtigungen wurden entfernt.',
    '网站预览更加安全，并移除了未使用的 Android 存储权限。'
  ),
  'The Finance calculator supports long, scrollable calculations.': (
    'A Pénzügyek számológépe hosszú, görgethető számításokat is kezel.',
    'La calculatrice de Finances accepte les longs calculs avec défilement.',
    'Finanční kalkulačka umožňuje zadávat dlouhé výpočty a posouvat je.',
    'Der Finanzrechner unterstützt lange, scrollbare Berechnungen.',
    '财务计算器支持可滚动的长算式。'
  ),
  'privacy policy': (
    'adatvédelmi tájékoztató',
    'politique de confidentialité',
    'ochrana osobních údajů',
    'Datenschutzerklärung',
    '隐私政策'
  ),
  'Could not open the privacy policy.': (
    'Az adatvédelmi tájékoztató nem nyitható meg.',
    'Impossible d’ouvrir la politique de confidentialité.',
    'Zásady ochrany osobních údajů se nepodařilo otevřít.',
    'Die Datenschutzerklärung konnte nicht geöffnet werden.',
    '无法打开隐私政策。'
  ),
  'clear calculator': (
    'számológép törlése',
    'effacer le calcul',
    'vymazat výpočet',
    'Rechner leeren',
    '清除计算'
  ),
  'calculator result': (
    'eredmény',
    'résultat',
    'výsledek',
    'Rechenergebnis',
    '计算结果'
  ),
  'calculator expression': (
    'kifejezés',
    'expression',
    'výraz',
    'Rechenausdruck',
    '算式'
  ),
  'delete digit': (
    'számjegy törlése',
    'effacer un chiffre',
    'smazat číslici',
    'Ziffer löschen',
    '删除数字'
  ),
  'subtract': ('kivonás', 'soustraire', 'odečíst', 'subtrahieren', '减'),
  'multiply': ('szorzás', 'multiplier', 'násobit', 'multiplizieren', '乘'),
  'divide': ('osztás', 'diviser', 'dělit', 'dividieren', '除'),
  'calculator': ('számológép', 'calculatrice', 'kalkulačka', 'Rechner', '计算器'),
  'schedule': ('ütemezés', 'planification', 'plán', 'Zeitplan', '计划'),
  'once': ('egyszer', 'une fois', 'jednou', 'Einmalig', '一次'),
  'repeat monthly': (
    'havi ismétlés',
    'répéter chaque mois',
    'opakovat měsíčně',
    'Monatlich wiederholen',
    '每月重复'
  ),
  'monthly instalments': (
    'havi részletek',
    'mensualités',
    'měsíční splátky',
    'Monatliche Raten',
    '按月分期'
  ),
  'number of payments': (
    'fizetések száma',
    'nombre de paiements',
    'počet plateb',
    'Anzahl der Zahlungen',
    '付款次数'
  ),
  'The schedule needs a valid date and a positive amount for each payment.': (
    'Az ütemezéshez érvényes dátum és fizetésenként pozitív összeg kell.',
    'Choisissez une date valide et un montant positif pour chaque paiement.',
    'Pro plán zadejte platné datum a kladnou částku každé platby.',
    'Der Zeitplan braucht ein gültiges Datum und für jede Zahlung einen positiven Betrag.',
    '请为计划选择有效日期，并确保每笔付款金额大于零。'
  ),
  'account type': (
    'számlatípus',
    'type de compte',
    'typ účtu',
    'Kontotyp',
    '账户类型'
  ),
  'Expanded the Finance calendar and animated its view switches.': (
    'Bővült a Pénzügyek naptára, és animált lett a nézetváltás.',
    'Le calendrier de Finances s’agrandit et les changements de vue sont animés.',
    'Kalendář Financí je větší a přepínání zobrazení je animované.',
    'Der Finanzkalender ist größer und Ansichtswechsel sind animiert.',
    '财务日历已扩展，视图切换新增动画。',
  ),
  'Refined Finance navigation, entry controls and chart tabs.': (
    'Finomodott a Pénzügyek navigációja, beviteli vezérlése és diagramfülei.',
    'Navigation, saisie et onglets des graphiques améliorés dans Finances.',
    'Vylepšena navigace, zadávání a karty grafů ve Financích.',
    'Navigation, Eingabefelder und Diagrammreiter in Finanzen überarbeitet.',
    '改进了财务导航、录入控件和图表选项卡。',
  ),
  'Expanded Finance with accounts, transfers and monthly and yearly charts.': (
    'A Pénzügyek számlákkal, átutalásokkal, havi és éves diagramokkal bővült.',
    'Finances propose des comptes, des virements et des graphiques mensuels et annuels.',
    'Finance mají účty, převody a měsíční i roční grafy.',
    'Finanzen bietet jetzt Konten, Umbuchungen sowie Monats- und Jahresdiagramme.',
    '财务新增账户、转账、月度和年度图表。'
  ),
};

const _tutorialTranslations =
    <String, (String, String, String, String, String)>{
  'Added a hidden Cyberpunk tutorial and refined the Finance pie charts.': (
    'Rejtett Cyberpunk útmutató és egyszerűbb pénzügyi kördiagramok.',
    'Un tutoriel caché dans Cyberpunk et des graphiques financiers simplifiés.',
    'Skrytý průvodce v motivu Cyberpunk a jednodušší finanční grafy.',
    'Eine versteckte Cyberpunk-Anleitung und einfachere Finanzdiagramme.',
    'Cyberpunk 新增隐藏教程，财务饼图更加简洁。'
  ),
  'checklists and notes': (
    'listák és jegyzetek',
    'listes et notes',
    'seznamy a poznámky',
    'Checklisten und Notizen',
    '清单和笔记'
  ),
  'Use CHECKLIST and NOTES to switch workspaces. On a phone, swipe in from the left edge to open the sidebar again.':
      (
    'A CHECKLIST és a NOTES feliratokkal válthatsz nézetet. Telefonon húzd be az ujjad a bal szélről az oldalsáv megnyitásához.',
    'Touchez CHECKLIST ou NOTES pour changer d’espace. Sur téléphone, balayez depuis le bord gauche pour rouvrir le panneau latéral.',
    'Mezi režimy přepínejte pomocí CHECKLIST a NOTES. Na telefonu znovu otevřete postranní panel tahem od levého okraje.',
    'Wechsle mit CHECKLIST und NOTES den Arbeitsbereich. Wische auf dem Handy vom linken Rand nach innen, um die Seitenleiste zu öffnen.',
    '点按 CHECKLIST 或 NOTES 可切换工作区。在手机上，从屏幕左缘向内滑动可重新打开侧栏。'
  ),
  'Give your checklist a name. Select it in the sidebar to see its tasks and progress.':
      (
    'Nevezd el a listát. Válaszd ki az oldalsávon a feladatok és az előrehaladás megtekintéséhez.',
    'Nommez votre liste. Sélectionnez-la dans le panneau latéral pour voir ses tâches et sa progression.',
    'Pojmenujte seznam. Výběrem v postranním panelu zobrazíte úkoly a jejich průběh.',
    'Gib der Checkliste einen Namen. Wähle sie in der Seitenleiste aus, um Aufgaben und Fortschritt zu sehen.',
    '为清单命名。在侧栏选择该清单即可查看任务和进度。'
  ),
  'add tasks': (
    'feladatok hozzáadása',
    'ajouter des tâches',
    'přidat úkoly',
    'Aufgaben hinzufügen',
    '添加任务'
  ),
  'Type a task here and press Done or Enter. Tap its checkbox to complete it. Hold the task text to reorder it, or use its three-dot menu to edit, delete or link a note.':
      (
    'Írj ide egy feladatot, majd nyomd meg a Kész vagy az Enter gombot. A jelölőnégyzettel készre állíthatod. A szöveg hosszan nyomva átrendezhető, a hárompontos menüben pedig szerkesztheted, törölheted vagy jegyzethez kapcsolhatod.',
    'Saisissez une tâche ici, puis validez avec Terminé ou Entrée. Cochez-la pour la terminer. Maintenez son texte pour la déplacer, ou ouvrez le menu à trois points pour la modifier, la supprimer ou y associer une note.',
    'Sem napište úkol a stiskněte Hotovo nebo Enter. Zaškrtnutím ho dokončíte. Podržením textu změníte pořadí a v nabídce se třemi tečkami ho upravíte, smažete nebo propojíte s poznámkou.',
    'Gib hier eine Aufgabe ein und drücke Fertig oder Enter. Tippe auf das Kästchen, um sie abzuhaken. Halte den Aufgabentext zum Sortieren gedrückt. Im Drei-Punkte-Menü kannst du die Aufgabe bearbeiten, löschen oder mit einer Notiz verknüpfen.',
    '在此输入任务，然后按“完成”或回车。点按复选框可标记为完成。长按任务文字可重新排序；通过三点菜单可编辑、删除或关联笔记。'
  ),
  'Choose a date and time for this checklist. On Android, a saved future reminder can sound when the app is closed.':
      (
    'Válassz dátumot és időpontot. Androidon a mentett emlékeztető akkor is megszólalhat, ha az alkalmazás be van zárva.',
    'Choisissez une date et une heure. Sur Android, un rappel enregistré peut sonner même si l’application est fermée.',
    'Vyberte datum a čas. Na Androidu může uložená připomínka zaznít i při zavřené aplikaci.',
    'Wähle Datum und Uhrzeit. Unter Android kann die gespeicherte Erinnerung auch bei geschlossener App klingeln.',
    '为此清单选择日期和时间。在 Android 上，已保存的提醒可以在应用关闭时响铃。'
  ),
  'Give your note a title and an optional category, then select it to write. Notes save as you type. Use B, i and U to format your text.':
      (
    'Adj a jegyzetnek címet és ha szeretnéd, kategóriát. Válaszd ki az íráshoz. A szöveg automatikusan mentődik. A B, i és U gombokkal formázhatod.',
    'Donnez un titre et, si vous le souhaitez, une catégorie à la note. Sélectionnez-la pour écrire. Le texte est enregistré au fil de la frappe. Utilisez B, i et U pour la mise en forme.',
    'Zadejte název a případně kategorii. Poté poznámku vyberte a pište. Psaný text se ukládá automaticky. K formátování použijte B, i a U.',
    'Gib deiner Notiz einen Titel und optional eine Kategorie. Wähle sie zum Schreiben aus. Dein Text wird automatisch gespeichert. Formatiere ihn mit B, i und U.',
    '为笔记添加标题，可选填分类，然后选择它开始写作。笔记会自动保存。使用 B、i 和 U 可设置文字格式。'
  ),
  'Give your note a title and an optional category, then select it in the sidebar to write.':
      (
    'Adj a jegyzetnek címet és ha szeretnéd, kategóriát. Az íráshoz válaszd ki az oldalsávon.',
    'Donnez un titre et, si vous le souhaitez, une catégorie à la note. Sélectionnez-la dans le panneau latéral pour écrire.',
    'Zadejte název a případně kategorii. Poznámku vyberte v postranním panelu a začněte psát.',
    'Gib deiner Notiz einen Titel und optional eine Kategorie. Wähle sie in der Seitenleiste aus, um zu schreiben.',
    '为笔记添加标题，可选填分类，然后在侧栏选择它开始写作。'
  ),
  'write and format notes': (
    'jegyzetírás és formázás',
    'écrire et mettre en forme',
    'psaní a formátování',
    'Notizen schreiben und formatieren',
    '写作和设置格式'
  ),
  'Notes save as you type. Use B, i and U on selected text or before typing. The tag button changes the category.':
      (
    'A jegyzet írás közben mentődik. A B, i és U gombok a kijelölt vagy a következő szöveget formázzák. A címke gombbal módosíthatod a kategóriát.',
    'Les notes sont enregistrées au fil de la frappe. Utilisez B, i et U sur le texte sélectionné ou avant de saisir du texte. Le bouton étiquette change la catégorie.',
    'Poznámky se ukládají při psaní. B, i a U použijte na označený text nebo před psaním. Tlačítko se štítkem mění kategorii.',
    'Notizen werden beim Schreiben gespeichert. Nutze B, i und U für markierten Text oder vor der Eingabe. Über das Etikett änderst du die Kategorie.',
    '笔记会随输入自动保存。可以先选中文字再点按 B、i 或 U，也可以在输入前设置格式。标签按钮可更改分类。'
  ),
  'Open Calendar to see dated checklists and reminders. Tap a day to see its agenda or add a task or event.':
      (
    'A naptárban láthatod a dátumhoz tartozó listákat és emlékeztetőket. Érints meg egy napot a program megtekintéséhez, vagy feladat és esemény hozzáadásához.',
    'Ouvrez le calendrier pour voir les listes datées et les rappels. Touchez un jour pour consulter son agenda ou ajouter une tâche ou un événement.',
    'V kalendáři najdete seznamy s datem a připomínky. Klepněte na den a zobrazte plán nebo přidejte úkol či událost.',
    'Im Kalender siehst du datierte Checklisten und Erinnerungen. Tippe auf einen Tag, um die Tagesübersicht zu öffnen oder eine Aufgabe oder einen Termin hinzuzufügen.',
    '打开日历可查看带日期的清单和提醒。点按某天可查看日程或添加任务和活动。'
  ),
  'Open Budgeting to record income, expenses and transfers. Use Stats to see your breakdown and Total to set a monthly budget.':
      (
    'A Pénzügyekben rögzítheted a bevételeket, kiadásokat és átvezetéseket. A statisztikában látszik a bontás, az összesítésben állítható be a havi keret.',
    'Ouvrez Finances pour enregistrer vos revenus, dépenses et virements. Les statistiques montrent la répartition. L’onglet Total permet de définir un budget mensuel.',
    'Ve Financích evidujte příjmy, výdaje a převody. Statistiky obsahují přehled a na kartě Celkem nastavíte měsíční rozpočet.',
    'Erfasse in Finanzen Einnahmen, Ausgaben und Umbuchungen. Statistik zeigt die Aufschlüsselung. Unter Gesamt legst du ein Monatsbudget fest.',
    '打开财务以记录收入、支出和转账。统计可查看分类明细，总计可设置每月预算。'
  ),
  'Open Settings to change the theme or language, or to import and export a local backup.':
      (
    'A beállításokban témát és nyelvet válthatsz, valamint helyi biztonsági mentést importálhatsz vagy exportálhatsz.',
    'Ouvrez les paramètres pour changer de thème ou de langue, ou pour importer et exporter une sauvegarde locale.',
    'V nastavení změníte motiv nebo jazyk a můžete importovat či exportovat místní zálohu.',
    'In den Einstellungen kannst du das Design oder die Sprache wechseln und eine lokale Sicherung importieren oder exportieren.',
    '打开设置可更改主题或语言，也可以导入或导出本地备份。'
  ),
  'back': ('vissza', 'retour', 'zpět', 'zurück', '返回'),
  'next': ('tovább', 'suivant', 'další', 'weiter', '下一步'),
};

const _securityTranslations =
    <String, (String, String, String, String, String)>{
  'security': ('biztonság', 'sécurité', 'zabezpečení', 'Sicherheit', '安全'),
  'website link': ('webcím', 'lien web', 'webový odkaz', 'Weblink', '网页链接'),
  'set a PIN': (
    'PIN-kód beállítása',
    'définir un code PIN',
    'nastavit PIN',
    'PIN festlegen',
    '设置 PIN'
  ),
  'change PIN': (
    'PIN-kód módosítása',
    'modifier le code PIN',
    'změnit PIN',
    'PIN ändern',
    '更改 PIN'
  ),
  'remove PIN': (
    'PIN-kód eltávolítása',
    'supprimer le code PIN',
    'odebrat PIN',
    'PIN entfernen',
    '移除 PIN'
  ),
  'enable biometrics': (
    'biometria bekapcsolása',
    'activer la biométrie',
    'zapnout biometrii',
    'Biometrie aktivieren',
    '启用生物识别'
  ),
  'turn off biometrics': (
    'biometria kikapcsolása',
    'désactiver la biométrie',
    'vypnout biometrii',
    'Biometrie deaktivieren',
    '关闭生物识别'
  ),
  'Stop or snooze Android alarms from a themed reminder screen.': (
    'Az Android-ébresztők a téma szerinti képernyőn leállíthatók vagy elhalaszthatók.',
    'Arrêtez ou reportez les alarmes Android depuis un écran assorti au thème.',
    'Budíky Androidu můžete zastavit nebo odložit na obrazovce ve zvoleném motivu.',
    'Android-Wecker im gewählten Design stoppen oder verschieben.',
    '在符合当前主题的提醒界面停止或稍后再次响铃。'
  ),
  'Allow full-screen alarms to wake the screen when a reminder rings.': (
    'Engedélyezd a teljes képernyős ébresztést a kijelző felébresztéséhez.',
    'Autorisez les alarmes en plein écran pour réveiller l’écran.',
    'Povolte celoobrazovkové budíky pro probuzení obrazovky.',
    'Erlaube Vollbildalarme, um das Display bei Erinnerungen einzuschalten.',
    '允许全屏闹钟在提醒响起时唤醒屏幕。'
  ),
  'Open Android Settings to allow full-screen alarms.': (
    'Engedélyezd a teljes képernyős ébresztést az Android beállításaiban.',
    'Autorisez les alarmes en plein écran dans les paramètres Android.',
    'Povolte celoobrazovkové budíky v nastavení Androidu.',
    'Erlaube Vollbildalarme in den Android-Einstellungen.',
    '在 Android 设置中允许全屏闹钟。'
  ),
  'stop': ('leállítás', 'arrêter', 'zastavit', 'stoppen', '停止'),
  'snooze': ('szundi', 'reporter', 'odložit', 'schlummern', '稍后提醒'),
  'min': ('perc', 'min', 'min', 'Min.', '分钟'),
  'Could not snooze. Check exact alarm access.': (
    'A szundi sikertelen. Ellenőrizd a pontos ébresztés engedélyét.',
    'Report impossible. Vérifiez l’accès aux alarmes exactes.',
    'Odložení selhalo. Zkontrolujte oprávnění přesných budíků.',
    'Schlummern fehlgeschlagen. Prüfe die Berechtigung für genaue Alarme.',
    '无法延迟提醒。请检查精确闹钟权限。'
  ),
  '1. Calendar widget is added to the app.': (
    '1. Az alkalmazás naptármodullal bővült.',
    '1. Ajout d’un widget calendrier.',
    '1. Přidán widget kalendáře.',
    '1. Kalender-Widget hinzugefügt.',
    '1. 新增日历小组件。'
  ),
  '2. AES-256 encryption and passcode added to the app, with optional PIN or Biometric lock setup.':
      (
    '2. AES-256 titkosítás és jelkód, választható PIN-kódos vagy biometrikus zárolással.',
    '2. Ajout du chiffrement AES-256 et d’un code d’accès avec verrouillage facultatif par code PIN ou biométrie.',
    '2. Přidáno šifrování AES-256 a přístupový kód s volitelným zámkem pomocí PINu nebo biometrie.',
    '2. AES-256-Verschlüsselung und Zugangscode mit optionaler PIN- oder Biometriesperre hinzugefügt.',
    '2. 新增 AES-256 加密和访问密码，可选用 PIN 码或生物识别锁。'
  ),
  "- Removed OCR functionality for the Notes function to strenghten the app's security.":
      (
    "- A biztonság érdekében eltávolítottuk a Jegyzetek szövegfelismerését.",
    "- Suppression de la reconnaissance de texte dans Notes pour renforcer la sécurité.",
    "- Pro vyšší bezpečnost bylo odstraněno rozpoznávání textu v Poznámkách.",
    "- Zur Sicherheit wurde die Texterkennung in Notizen entfernt.",
    "- 为提高安全性，已移除笔记的文字识别功能。"
  ),
  "- Changed the background in Scribble Valley to a handpainted one by me, to an Australian landscape.":
      (
    "- A Scribble Valley háttere most egy általam festett ausztrál táj.",
    "- Le fond de Scribble Valley est désormais un paysage australien que j’ai peint à la main.",
    "- Na pozadí Scribble Valley je nyní australská krajina, kterou jsem ručně namaloval.",
    "- Der Hintergrund von Scribble Valley zeigt jetzt eine von mir handgemalte australische Landschaft.",
    "- Scribble Valley 的背景已换为我手绘的澳大利亚风景。"
  ),
  "- Code obfuscation for easier read.": (
    "- A kiadási kód obfuszkálása.",
    "- Obfuscation du code de la version publiée.",
    "- Obfuskace kódu vydané aplikace.",
    "- Verschleierung des veröffentlichten Codes.",
    "- 对发布版本的代码进行混淆。"
  ),
  "Thank you for using the app and your feedback is always valued": (
    "Köszönöm, hogy használod az alkalmazást, és mindig örülök a visszajelzéseidnek!",
    "Merci d’utiliser l’application. Vos avis sont toujours les bienvenus !",
    "Děkuji, že aplikaci používáte. Vaší zpětné vazby si vždy vážím!",
    "Danke, dass du die App nutzt. Ich freue mich immer über dein Feedback!",
    "感谢使用本应用，随时欢迎你的反馈！"
  ),
  "1. Calendar widget frame cliping fix.": (
    "1. Javítottuk a naptármodul keretének levágását.",
    "1. Correction du cadre tronqué du widget calendrier.",
    "1. Opraveno oříznutí rámečku widgetu kalendáře.",
    "1. Der Rahmen des Kalender-Widgets wird nicht mehr abgeschnitten.",
    "1. 修复日历小组件边框被裁切的问题。"
  ),
  "2. In the calendar's current day highlighting frame is now has a uniqe colour":
      (
    "2. A mai nap kerete most külön színt kapott a naptárban.",
    "2. Le jour actuel a désormais un cadre de couleur distincte.",
    "2. Dnešní den má v kalendáři vlastní barvu rámečku.",
    "2. Der heutige Tag hat im Kalender eine eigene Rahmenfarbe.",
    "2. 日历中今天的边框采用了独特的颜色。"
  ),
  "3. In Scribble Valley the finance theme the daily, monthly and notes panels now has a frame around the entries.":
      (
    "3. A Scribble Valley témában a napi, havi és jegyzetbejegyzések keretet kaptak a Pénzügyekben.",
    "3. Dans Scribble Valley, les vues par jour, par mois et les notes des finances encadrent les écritures.",
    "3. V motivu Scribble Valley mají denní a měsíční záznamy i poznámky ve financích rámeček.",
    "3. Scribble Valley umrahmt die Einträge in der Tages-, Monats- und Notizansicht der Finanzen.",
    "3. 在 Scribble Valley 主题中，财务的每日、每月和笔记面板添加了条目边框。"
  ),
  "4. Redesigned top bar menu switching between the 4 functions: checklist, notes, finance and calendar.":
      (
    "4. Megújult a listák, jegyzetek, pénzügyek és naptár közötti váltás felső menüje.",
    "4. Nouvelle barre de navigation entre listes, notes, finances et calendrier.",
    "4. Nová horní lišta pro přepínání mezi seznamy, poznámkami, financemi a kalendářem.",
    "4. Neue Menüleiste für Listen, Notizen, Finanzen und Kalender.",
    "4. 重新设计了清单、笔记、财务和日历之间的顶部切换菜单。"
  ),
  "5. Other small tweaks": (
    "5. További apró módosítások",
    "5. Autres petits ajustements",
    "5. Další drobné úpravy",
    "5. Weitere kleine Anpassungen",
    "5. 其他小调整"
  ),
  "6. Thank you for using the app :)": (
    "6. Köszönjük, hogy használod az alkalmazást :)",
    "6. Merci d’utiliser l’application :)",
    "6. Děkujeme, že aplikaci používáte :)",
    "6. Danke, dass du die App nutzt :)",
    "6. 感谢你使用本应用 :)"
  ),
  'unlock': ('feloldás', 'déverrouiller', 'odemknout', 'entsperren', '解锁'),
  'unlock with biometrics': (
    'biometrikus feloldás',
    'déverrouiller par biométrie',
    'odemknout biometrií',
    'biometrisch entsperren',
    '使用生物识别解锁'
  ),
  'backup passphrase': (
    'biztonsági mentés jelmondata',
    'phrase de passe de sauvegarde',
    'přístupová fráze zálohy',
    'Passphrase der Sicherung',
    '备份口令'
  ),
  'passphrase': (
    'jelmondat',
    'phrase de passe',
    'přístupová fráze',
    'Passphrase',
    '口令'
  ),
  'confirm': ('megerősítés', 'confirmer', 'potvrdit', 'bestätigen', '确认'),
  'Keep the passphrase to restore this backup.': (
    'Őrizd meg a jelmondatot a mentés visszaállításához.',
    'Conservez la phrase de passe pour restaurer cette sauvegarde.',
    'Pro obnovení zálohy si přístupovou frázi uschovejte.',
    'Bewahre die Passphrase zur Wiederherstellung dieser Sicherung auf.',
    '请保留口令以恢复此备份。'
  ),
  'import old JSON backup': (
    'régi JSON-mentés importálása',
    'importer une ancienne sauvegarde JSON',
    'importovat starou zálohu JSON',
    'alte JSON-Sicherung importieren',
    '导入旧版 JSON 备份'
  ),
  'import old JSON calendar': (
    'régi JSON-naptár importálása',
    'importer un ancien calendrier JSON',
    'importovat starý kalendář JSON',
    'alten JSON-Kalender importieren',
    '导入旧版 JSON 日历'
  ),
  'checklist reminder': (
    'listaemlékeztető',
    'rappel de liste',
    'připomínka seznamu',
    'Checklistenerinnerung',
    '清单提醒'
  ),
  'Secure storage is unavailable.': (
    'A biztonságos tároló nem érhető el.',
    'Le stockage sécurisé est indisponible.',
    'Zabezpečené úložiště není dostupné.',
    'Der sichere Speicher ist nicht verfügbar.',
    '安全存储不可用。'
  ),
  'Incorrect PIN.': (
    'Helytelen PIN-kód.',
    'Code PIN incorrect.',
    'Nesprávný PIN.',
    'Falsche PIN.',
    'PIN 不正确。'
  ),
  'The entries do not match.': (
    'A megadott értékek nem egyeznek.',
    'Les deux saisies diffèrent.',
    'Zadané hodnoty se neshodují.',
    'Die Eingaben stimmen nicht überein.',
    '两次输入不一致。'
  ),
  'Use a PIN of 6 to 12 digits.': (
    'Használj 6–12 számjegyű PIN-kódot.',
    'Utilisez un code PIN de 6 à 12 chiffres.',
    'Použijte PIN s 6 až 12 číslicemi.',
    'Verwende eine PIN mit 6 bis 12 Ziffern.',
    '请使用 6 至 12 位数字的 PIN。'
  ),
  'Use a passphrase with at least 12 characters.': (
    'Használj legalább 12 karakteres jelmondatot.',
    'Utilisez une phrase de passe d’au moins 12 caractères.',
    'Použijte přístupovou frázi s alespoň 12 znaky.',
    'Verwende eine Passphrase mit mindestens 12 Zeichen.',
    '请使用至少 12 个字符的口令。'
  ),
  'The passphrase is incorrect or the backup was changed.': (
    'A jelmondat helytelen, vagy a mentés megváltozott.',
    'La phrase de passe est incorrecte ou la sauvegarde a été modifiée.',
    'Přístupová fráze je nesprávná nebo byla záloha změněna.',
    'Die Passphrase ist falsch oder die Sicherung wurde verändert.',
    '口令不正确，或备份已被修改。'
  ),
  'Too many attempts. Try again shortly.': (
    'Túl sok próbálkozás. Próbáld újra később.',
    'Trop de tentatives. Réessayez dans quelques instants.',
    'Příliš mnoho pokusů. Zkuste to za chvíli.',
    'Zu viele Versuche. Versuche es in Kürze erneut.',
    '尝试次数过多。请稍后再试。'
  ),
};

String? _translation(String language, String text) {
  final translated = _securityTranslations[text] ??
      _financeTranslations[text] ??
      _calendarTranslations[text] ??
      _tutorialTranslations[text];
  return switch (language) {
    'hu' => translated?.$1 ?? _hungarian[text],
    'fr' => translated?.$2 ?? _frenchAndCzech[text]?.$1,
    'cs' => translated?.$3 ?? _frenchAndCzech[text]?.$2,
    'de' => translated?.$4 ?? _germanAndChinese[text]?.$1,
    'zh' => translated?.$5 ?? _germanAndChinese[text]?.$2,
    _ => null,
  };
}

final _argument = RegExp(r'\{([a-z]+)\}');

String localizeText(BuildContext context, String text,
    [Map<String, Object> arguments = const {}]) {
  final language = Localizations.localeOf(context).languageCode;
  final exact = _translation(language, text);
  if (arguments.isNotEmpty) {
    return (exact ?? text).replaceAllMapped(
      _argument,
      (part) => arguments[part[1]]?.toString() ?? part[0]!,
    );
  }
  if (exact != null) return exact;
  if (language == 'en') return text;

  // Translate the app's error summary and retain an unrecognised diagnostic.
  final separator = text.indexOf(': ');
  if (separator < 0) return text;
  final summary = _translation(language, text.substring(0, separator + 1));
  final detail = text.substring(separator + 2);
  if (summary != null) return '$summary ${localizeText(context, detail)}';
  return switch (text.substring(0, separator)) {
    'Bad state' || 'FormatException' => _translation(language, detail) ?? text,
    _ => text,
  };
}

class AppText extends StatelessWidget {
  // The visible Text owns the supplied key so existing widget contracts keep
  // pointing at the rendered text rather than this localization wrapper.
  // ignore: use_key_in_widget_constructors
  const AppText(
    this.data, {
    Key? key,
    this.style,
    this.arguments = const {},
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.semanticsIdentifier,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
  }) : textKey = key;

  final String data;
  final Map<String, Object> arguments;
  final Key? textKey;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final String? semanticsIdentifier;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    return Text(
      localizeText(context, data, arguments),
      key: textKey,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel == null
          ? null
          : localizeText(context, semanticsLabel!),
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}
