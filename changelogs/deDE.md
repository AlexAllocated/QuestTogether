# QuestTogether — Änderungsprotokoll

<!-- Generated from canonical release notes; do not edit by hand. -->

## 10.14.4

Beim ersten Start zeigt dir QuestTogether, wie ihr als Gruppe den Überblick über eure Quests behaltet.

### Erster Start

- Das Einführungsvideo läuft nur bei einer Neuinstallation. Schließe es, um direkt eine Voreinstellung zu wählen. Wer QT schon nutzt, sieht es auch auf neuen Charakteren nicht automatisch.

### Video erneut ansehen

- Wähle in den Einstellungen unter „Weitere Addons von Chev“ den Eintrag QuestTogether. Der Katalog öffnet sich im Vollbild. Bei reduzierter Bewegung entfällt die goldene Animation beim Öffnen und Schließen.

## 10.14.3

Sieh vor dem Aufräumen nach, für welche Quests du die Gegenstände in deinen Taschen brauchst.

### Questgegenstände aufräumen

- Mit /qt cleanup siehst du die zugehörigen Quests und die Anzahl der zu prüfenden Stapel. Hinweise zu entfernten Quests kannst du ausschalten.
- Aktive und ungeklärte Gegenstände bleiben erhalten. Vor dem Löschen musst du jeden Stapel einzeln bestätigen.

### Befehle und Videos

- Wenn ein anderes Addon /qt nutzt, öffne die Einstellungen mit /questtogether.
- Stöbere in einem Fenster durch QuestTogether, ChocolateBars und NoPoizen. Für die beiden Einführungsvideos brauchst du kein weiteres Addon.

## 10.14.2

Questfenster übernehmen jetzt das Eis-Sandwich. In der Gruppen-Zielverfolgung bleibt unter dem Titel mehr Platz.

### ChocolateBars und die Abstände in der Zielverfolgung

- Mit dem ChocolateBars-Design erscheint das Eis-Sandwich auch dann, wenn es zufällig ausgewählt wurde. Die Erdnussbutter-Cups haben jetzt einen silbernen Rand.
- Zwischen den Zielen und der Verpackung bleibt oben und unten gleich viel Platz. Texte und Fortschrittsbalken haben auf beiden Seiten den gleichen Abstand zum Rand.

## 10.14.1

QuestTogether und ChocolateBars verwenden jetzt dieselbe Videosteuerung. Beide Addons funktionieren weiterhin unabhängig voneinander.

### Videos im Spiel ansehen

- Mit /qt promo öffnest du den Werbespot für ChocolateBars. Ziehe den Regler auf der Zeitleiste zur gewünschten Szene. Mit CC schaltest du die Untertitel ein oder aus.
- Wenn ein künftiges Update ein Video enthält, findest du es unter /qt notes über den neuesten Patchnotes. Es startet erst, wenn du auf die goldene Wiedergabetaste klickst.

## 10.14.0

QuestTogether arbeitet im Hintergrund sparsamer und findet nach einer Unterbrechung zuverlässiger wieder Anschluss an die Gruppe.

### Questfortschritt in der Gruppe

- Wenn beide Spieler das Update installiert haben, kann QT mehrere Quests auf einmal abfragen. Bei älteren Versionen bleibt es bei Einzelabfragen.
- Gruppenquestlog und Gruppen-Zielverfolgung erkennen veraltete Fortschrittsdaten jetzt nach denselben Regeln. Alte Zähler überschreiben keinen neueren Queststatus mehr.
- QT prüft wartende Nachrichten seltener. Wer die Einstellungen unverändert speichert, unterbricht die Synchronisierung nicht mehr.

### Töne und Fehlersuche

- Bei aktivierten Hinweistönen hörst du jetzt auch, wenn ein Gruppenmitglied den Fund eines queststartenden Gegenstands meldet.
- Stimmt der Fortschritt nicht, gib vor dem Neuladen /qt diagnostics ein. Der Bericht unterscheidet fehlende von veralteten Zählern. Geht die Empfangsbestätigung verloren, kann QT sie erneut senden.

## 10.13.1

Wenn du beide Addons zum ersten Mal einrichtest, öffnen sich die Fenster jetzt nacheinander.

### Erste Schritte

- Zuerst wählst du deine Voreinstellung für QuestTogether. Danach fragt dich ChocolateBars ab Version 1.16.0 nach deinem bevorzugten Stil. Beim Update bleiben deine Einstellungen erhalten.

## 10.13.0

Die Designs von ChocolateBars lassen deinen Quests mehr Platz. Eine Vorschau des Addons findest du direkt in QuestTogether.

### Feinere Rahmen für alle 25 Sorten

- Schmale Folienränder zieren die Fenster. In den Patchnotes und im Gruppenquestlog erscheinen die farbigen Illustrationen nur dort, wo genug Platz zwischen Text und Schaltflächen bleibt.
- Aktiviere ChocolateBars und wähle unter „Darstellung & Barrierefreiheit“ die Option „ChocolateBars“. So übernimmt QuestTogether die global gewählte Sorte.

### Beide Addons im Blick

- Unter „Weitere Addons von Chev“ in den Einstellungen kannst du das Video zu ChocolateBars ansehen und den CurseForge-Link kopieren. Das geht auch ohne installiertes ChocolateBars.
- In der Addonliste von WoW erkennst du QuestTogether an zwei Schriftrollen und QuestTogether Tests an einem goldenen Siegel mit Häkchen.

## 10.12.0

QuestTogether arbeitet im Hintergrund sparsamer. Im Gruppenquestlog erkennst du die Schwierigkeit einer Quest jetzt auch auf hellem Pergament leichter. Deine Einstellungen bleiben erhalten.

### Weniger Arbeit im Hintergrund

- QT prüft den Questfortschritt der Gruppe und ausgehende Nachrichten gezielt bei Änderungen oder wenn die nächste Aktualisierung ansteht. Auch die Questverfolgung und die Spielermarkierungen auf der Minikarte benötigen weniger wiederholte Prüfungen. Wie viel CPU-Zeit das spart, hängt von deinem System und der Spielsituation ab.
- Der Leistungsbericht unter /qt diagnostics enthält jetzt anonyme Messwerte für die einzelnen Funktionen.

### Queststufen auf einen Blick

- Im Gruppenquestlog und bei sichtbaren Schritten einer Questreihe zeigt die Hintergrundfarbe der Stufe Blizzards Schwierigkeitsgrad an. Die Farben reichen von Grau über Grün, Gelb und Orange bis Rot. Die Titelfarbe passt sich dem Design an. Das Pluszeichen bedeutet weiterhin, dass eine Gruppe empfohlen wird.
- Statusanzeigen und Fortschrittsbalken heben sich deutlicher ab. Der Titel der Gruppen-Zielverfolgung erhält einen eigenen Hintergrund, der bei voller Transparenz verschwindet.

## 10.11.0

Mit der neuen Fehlersuche kannst du QuestTogether allein oder mit deiner Gruppe prüfen.

### Wenn die Gruppe nicht synchron ist

- Öffne die Fehlersuche im QT-Menü oder gib /qt diagnostics oder /qt diag ein. Wähle ein Thema oder „Alles prüfen“. Bei Gruppenproblemen kannst du Mitspieler mit der neuen Version einladen. Wer zustimmt, sendet dir automatisch anonyme Testergebnisse.
- Bleibt eine Antwort aus, führt die Prüfung auf beiden Geräten getrennt durch. Mit „Bericht kopieren“ könnt ihr die Ergebnisse selbst weitergeben. Namen und Charakter-IDs fehlen im Bericht. An den Entwickler geht nichts automatisch.

### Lesbarkeit und Controller

- Questlog, Zielverfolgung, Patchnotes und Fehlersuche sind in den QT- und DialogueUI-Designs sowie in allen 25 ChocolateBars-Varianten besser lesbar.
- Wenn WoW eine bestimmte Aktion für Kartenmarkierungen blockiert, bleibt die Controller-Navigation in QT verfügbar.

## 10.10.8

Das Gruppenquestlog erholt sich jetzt selbst, wenn Spielernamen erst später verfügbar sind oder ein Vergleich abbricht.

### Quests in der Gruppe

- QT prüft unvollständige Namen erneut und wiederholt unterbrochene Anfragen. Bleibt eine Antwort aus, erscheint „Warte auf Antwort“.
- Beim Überfahren einer Quest können ihre Ziele vor Hintergrundanfragen geladen werden. Stockt der Abgleich, liefert /qt diagnostics mehr Details.

### Ziele und Karte

- Bei veralteten Gruppendaten übernimmt QT nach Möglichkeit die passenden Zähler von Blizzard. Fehlt dein eigener Fortschritt, fragt QT ihn erneut ab.
- Bei gespeicherten Gruppen siehst du, wie viele Mitglieder bekannt sind. In Retail endet die Ladeanzeige für Questreihen auch dann, wenn keine Daten eintreffen.

## 10.10.7

Drei neue Tipps sind dabei. QT merkt sich weiterhin, welche du schon gesehen hast.

### Tipps im Chat

- Ein Tipp stellt ChocolateBars vor. Zwei weitere führen direkt zu „Darstellung & Barrierefreiheit“. Ist das passende Addon aktiv, kann QT die globale Sorte von ChocolateBars oder das helle bzw. dunkle Design von DialogueUI übernehmen.
- Mit /qt tip holst du dir jederzeit einen weiteren Tipp in deinen Chat, auch wenn du die Tipps beim Einloggen abgeschaltet hast.

## 10.10.6

Der neue ChocolateBars-Spot kommt mit einem hörbaren Knack.

### ChocolateBars

- Kaum ist die Schokoladentastatur ausgepackt, fehlt schon die erste Ecke. Für alle 11 Sprachfassungen haben wir die Grafik überarbeitet und den passenden Knackton eingebaut.
- Du hast den Spot schon gesehen oder Eigenwerbung ausgeblendet? Dann startet er nicht von selbst. Mit /qt promo kannst du ihn jederzeit ansehen.

## 10.10.5

QT verwendet /chicken, /roar, /sexy und /smirk nur noch automatisch, wenn du sie selbst auswählst.

### Emotes verwalten

- Die vier Emotes sind für alle fünf Anlässe zunächst aus, auch beim automatischen Dank und bei Reaktionen auf Spieler in der Nähe. Das gilt ebenso für die Ersatzauswahl in Bewegung. Deine Einstellungen für die übrigen 17 bleiben erhalten.
- Ältere Profile haben nur abgewählte Emotes gespeichert. Unter „Emotes“ → „Emotes verwalten“ kannst du die vier einzeln für einen bestimmten Anlass oder für „Alle Anlässe“ wieder aktivieren.

## 10.10.4

Im ChocolateBars-Werbespot ist jetzt die neue Tastatur zu sehen.

### ChocolateBars-Werbespot

- In allen elf Sprachfassungen hat die ganze Tastatur jetzt vier Reihen mit je zehn Tasten wie in ChocolateBars 1.9.3.
- Mit /qt promo kannst du den Spot noch einmal ansehen. Ob du ihn schon gesehen oder Eigenwerbung ausgeblendet hast, bleibt gespeichert.

## 10.10.3

Der deutsche ChocolateBars-Werbespot hat seine Pointe zurück.

### ChocolateBars-Werbespot

- Die Erklärung zur Bärengestalt ist jetzt in einem Stück eingesprochen. Das Knacken der Schokolade ist deutlicher zu hören, und die Untertitel passen besser zum Kleingedruckten am Schluss.
- Auch in den neun anderen synchronisierten Fassungen haben wir Ton und Untertitel überarbeitet.
- Mit /qt promo kannst du dir den Spot noch einmal ansehen. Wenn du ihn schon gesehen oder Eigenwerbung deaktiviert hast, öffnet er sich nicht von selbst.

## 10.10.2

Das ChocolateBars-Design unterstützt jetzt alle 25 Sorten.

### Fensterdesign von ChocolateBars

- Wenn du in ChocolateBars „Erdnussbutter-Cups“ als globale Sorte wählst, zeigen auch bereits geöffnete QuestTogether-Fenster jetzt die Cups statt Vollmilchschokolade. „Erdnussbutter-Schokolade“ hat ein eigenes Motiv.

## 10.10.1

In QuestTogether gibt es eine neue Fassung des Werbespots für ChocolateBars.

### ChocolateBars

- Mit /qt promo kannst du dir alle 25 Sorten ansehen. Der Spot zeigt, wie die Aktionsleisten zu Tastatur, Keypad und MMO-Maus passen. Die deutsche Fassung hat neue Dialoge und darauf abgestimmte Untertitel.
- Wenn du den Spot schon gesehen hast, öffnet er sich nicht noch einmal von selbst. Deine Einstellung zur Eigenwerbung bleibt erhalten.

## 10.10.0

Du entscheidest, wie dein Charakter feiert und sich bedankt. Lass einfach die automatischen Emotes weg, die nicht zu ihm passen.

### Emotes verwalten

- Öffne „Emotes“ → „Emotes verwalten“. Soll dein Charakter nie brüllen oder gackern, entferne unter „Alle Anlässe“ die Häkchen bei /roar und /chicken.
- Anfangs sind alle 21 Emotes ausgewählt. Pro Profil gibt es fünf Listen für eigene Questabschlüsse und Stufenaufstiege, die entsprechenden Erfolge von Spielern in der Nähe und den automatischen Dank.
- Ein Sternchen bedeutet, dass du stillstehen musst. Bist du in Bewegung oder nutzt jemand in der Nähe ein ausgeschlossenes Emote, wählt QT ein anderes passendes aus deiner Liste. Passt keines, bleibt die Reaktion aus.

## 10.9.4

Der ChocolateBars-Werbespot läuft in QuestTogether jetzt in der Sprache deines WoW-Clients.

### Den Werbespot ansehen

- Mit /qt promo kannst du den Spot erneut ansehen. Stimmen, Schriftzüge auf den Verpackungen und Untertitel passen zur Spielsprache. Alle Sprachfassungen sind im Addon enthalten.
- Die Untertitel sind auch auf Englisch zunächst eingeschaltet. Über CC neben dem Lautstärkeregler blendest du sie ein oder aus. Der Player merkt sich deine Wahl.

## 10.9.3

QuestTogether und ChocolateBars verwenden jetzt dieselbe Technik für ihre Versionshinweise. Beide behalten ihr eigenes Fenster und ihre eigene Community.

### Versionshinweise

- Du suchst Hilfe zu Quests? Über die Discord-Schaltfläche im QuestTogether-Fenster erreichst du weiterhin den QuestTogether-Server, auch wenn ChocolateBars installiert ist.
- Dein Verlauf und bereits angezeigte Ankündigungen bleiben erhalten. Die beiden Addons merken sich unabhängig voneinander, was du gesehen hast.

## 10.9.2

Der Werbespot für ChocolateBars ist in einer neuen Fassung da.

### ChocolateBars-Werbespot

- Der Spot erscheint einmal pro Account, auch wenn du dieses Update überspringst oder automatische Patchnotes deaktiviert hast. Wer keine Eigenwerbung sehen möchte, bekommt ihn weiterhin nicht angezeigt.
- Die Lautstärke kannst du direkt im Player regeln. Mit /qt promo spielst du den Spot erneut ab.

## 10.9.1

Im neuen ChocolateBars-Spot siehst du, was mit einer einzigen Taste alles geht.

### ChocolateBars-Werbespot

- Mit Umschalt löst F einen anderen Zauber aus. In Bärengestalt bekommt dieselbe Taste eine eigene Fähigkeit. Mit /qt promo kannst du den Spot noch einmal ansehen.

## 10.9.0

Deine Questfenster können jetzt die gleiche Verpackung tragen wie deine Aktionsleisten in ChocolateBars.

### Designs von ChocolateBars

- Unter „Darstellung & Barrierefreiheit“ kannst du als Design „ChocolateBars“ wählen. Für jede der 24 Sorten bekommen das Gruppenquestlog und weitere Questfenster ein eigenes Papier, ein kleines Logo und eine Illustration in der Ecke.
- Wechselst du die globale Sorte in ChocolateBars, ändern sich auch bereits geöffnete Fenster. Bei zufälliger Auswahl zum Spielstart verwenden beide Addons dieselbe Sorte.
- Fehlt ChocolateBars oder ist es deaktiviert, kannst du auf den ausgegrauten Eintrag klicken, um den CurseForge-Link zu erhalten.

## 10.8.1

Der Werbespot für ChocolateBars hat jetzt den Charme eines Fernsehspots aus den 90ern.

### ChocolateBars im Fernsehen

- Die Musik und das Knacken der Schokoladenstücke sind auf die Bilder abgestimmt. Mit /qt promo kannst du den Spot noch einmal ansehen.

## 10.8.0

Beim ersten Anmelden mit dieser Version könnt ihr euch ChocolateBars ansehen. In 37 Sekunden zeigt der Spot, wie eine Aktionsleiste in Tastaturform funktioniert.

### Video und Einstellungen

- Mit dem Player könnt ihr pausieren, zu einer Stelle springen oder den Ton ausschalten. Mit /qt promo lässt sich der Spot später erneut öffnen.
- „Keine Eigenwerbung anzeigen“ blendet künftige Werbung für alle eure Charaktere aus. Neuigkeiten und Patchnotes von QuestTogether bleiben verfügbar.

## 10.7.1

Die ChocolateBars-Ankündigung beginnt jetzt mit einer neuen Animation.

### ChocolateBars auspacken

- Zuerst siehst du die Vollmilchtafel: Die Hülle löst sich, die Schokoränder brechen ab und die Tastatur kommt zum Vorschein. Unter dem Text kannst du dir alle 24 Sorten ansehen.
- Mit /qt preview news kannst du die Ankündigung erneut öffnen.

## 10.7.0

Beim ersten Einloggen nach diesem Update gibt es eine Nachricht von Chev.

### Neuigkeiten beim Einloggen

- Chev stellt ChocolateBars vor. Du siehst, wie zwei Zauber auf dieselbe Taste passen, kannst beim Auspacken aller 24 Schokosorten zusehen und findest den Link zu CurseForge.
- Die Nachricht erscheint einmal pro Account. In den Einstellungen kannst du automatische Patchnotes und Ankündigungen ausschalten. Mit /qt notes bleiben die Patchnotes jederzeit erreichbar.

## 10.6.2

Mehr Diagnoseinformationen zum gemeldeten Weltkartenfehler.

### Untersuchung des Weltkartenfehlers

- /qt diagnostics zeigt jetzt an, ob Blizzards Karten- und Questdetaildaten durch ein Addon verunreinigt wurden und welchem Addon dies zugeordnet wird. Blockiert WoW einen QT zugeschriebenen Zugriff auf einen Kartenmarker, hält QT zusätzlich eine begrenzte Momentaufnahme im Debugprotokoll fest. Im Chat erscheint nichts.
- Diese Informationen helfen bei der Untersuchung des Fehlers beim Schließen der Weltkarte im Kampf. Die eigentliche Ursache ist noch nicht bestätigt oder behoben.

## 10.6.1

Die Versionshinweise sind wieder in allen unterstützten Sprachen lesbar.

### Korrigierte Versionshinweise

- In den Hinweisen zum letzten kleineren Versionssprung wurden Apostrophe, Umlaute und übersetzte Texte teilweise durch Fragezeichen ersetzt. Diese Zeichen sind in allen elf Sprachen wiederhergestellt. Die korrigierten Hinweise bleiben auch im Versionsverlauf im Spiel erhalten.

## 10.6.0

QuestTogether ergänzt die Questverfolgung von FlareUI um den Gruppenfortschritt beim Überfahren mit der Maus und die bekannten Fokusfunktionen. Im Gruppenquestlog weist ein neues Kartensymbol den Weg zur Quest.

### Gruppenfortschritt direkt in FlareUI

- Ist FlareUI mit seiner öffentlichen Questtracker-API verfügbar, erkennt QT es automatisch. Öffne mit /qt die Einstellungen und wähle unter „Gruppenverfolgung & Fokus“ bei „Anzeige“ entweder „Quest unter dem Mauszeiger“ oder „Fokus und Mauszeiger“.
- Über Questtiteln und Zielen erscheint nun die Gruppenübersicht von QT anstelle des FlareUI-Questtooltips. Das funktioniert auch bei teilweise sichtbaren Zeilen. Die Übersicht bleibt am Titel ausgerichtet und rückt bei eingerückten Zielen nicht seitlich ein.
- Der Wechsel erfolgt ohne kurzes Aufblitzen des FlareUI-Tooltips. Questgegenstands- und Fokusbuttons behalten ihre Funktion. In Anzeigemodi ohne QT-Mauszeigeransicht bleibt der ursprüngliche Tooltip erhalten.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.6.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tipp: Zum Ausprobieren ohne Gruppe deaktiviere „Außerhalb einer Gruppe ausblenden“ unter „Gruppenverfolgung & Fokus“.

### Fokus und Navigation

- Neben FlareUI-Quests erscheinen die Fokus- und Folgemarkierungen der Gruppe mit den bisherigen QT-Folgefunktionen. Im HUD-Bearbeitungsmodus lässt sich die Übersicht zur fokussierten Quest am aktiven unterstützten Tracker einrasten.
- Ein umrandetes Kartensymbol ersetzt das Buch im Gruppenquestlog. Darüber öffnest du weiterhin die Quest im Blizzard-Questlog und auf der Karte.
- Für andere Tracker ist eine öffentliche Registrierungs-API dokumentiert. Deren Autoren können damit einen Adapter erstellen; andere Tracker werden nicht allein durch ihre Installation unterstützt.

## 10.5.4

Die Questketten in WoW: Forever funktionieren auch mit der neuen QuestieDB-Schnittstelle.

### Kompatibilität mit QuestieDB

- Für Questketten nutzt QuestTogether die neue Schnittstelle von QuestieDB, sofern sie verfügbar ist.
- Ältere QuestieDB-Versionen werden weiterhin unterstützt. Deine Einstellungen bleiben unverändert.

## 10.5.3

Abgabebereite Quests werden in den Gruppenansichten jetzt einheitlich angezeigt.

### Abgabestatus auf einen Blick

- Der Gruppen-Zieltracker und die aufgeklappte Gruppen-Quest?bersicht zeigen bei best?tigt abgeschlossenen Quests die Abgabebereitschaft an, statt einzelne Ziele aufzulisten.
- Das gilt f?r eigene Quests und Gruppenmitglieder mit QT ? auch wenn Zieldaten noch geladen werden oder vom Queststatus abweichen. Ohne best?tigte Abgabebereitschaft bleibt der Zielfortschritt sichtbar.

## 10.5.2

Weniger Hintergrundlast im Kampf und in Dungeons.

### Leistungsverbesserungen

- QT verteilt aufwendigere Hintergrundarbeit jetzt auf mehrere Frames, um Skript-Zeit?berschreitungen vorzubeugen. Gruppensynchronisierung und Ank?ndigungen bleiben im Kampf aktiv.
- Bereits ausgeblendete Minikartenmarkierungen werden nicht mehr in jedem Frame erneut aufger?umt. Auch unn?tige Durchl?ufe der Sendewarteschlange entfallen, solange kein Sendebudget verf?gbar ist.
- Die Wiederaufnahme nach Ladebildschirmen wurde verbessert. Neue Zeitmessungen in der Diagnose helfen, langsame oder unterbrochene Aktualisierungen zu finden.

## 10.5.1

Dieses Update behebt den beim Start mit 10.5.0 eingef?hrten Fehler.

### Fehler beim Anmelden behoben

- Beim Anmelden auf Forever wird keine gesch?tzte Aktion mehr durch die Registrierung der Heilungserkennung ausgel?st. QT pr?ft zuvor den Zugriff auf das Kampflog.
- Korrektur zu 10.5.0: Automatischer Dank f?r Heilung ist auf Forever nicht verf?gbar, da der ben?tigte Kampflog-Zugriff gesperrt ist. Dank f?r St?rkungszauber und Wiederbelebungen bleibt verf?gbar.

## 10.5.0

Mehr Gruppenfortschritt im Blick und ein Dankesch?n f?r helfende H?nde!

### Gruppenfortschritt auch ohne QT

- Fehlen die QT-Details eines Gruppenmitglieds, kann der Gruppen-Zieltracker jetzt die Fortschrittsdaten von Blizzard anzeigen. Das funktioniert auch bei Spielern ohne QuestTogether und ersetzt ?Wird geladen?, sobald das Spiel passende Informationen liefert.
- Deine Anzeige f?r fokussierte Quests oder beim Dar?berfahren bleibt unver?ndert. Die Spieldaten werden automatisch aktualisiert; ausf?hrliche QT-Ziele und best?tigte Abschl?sse haben weiterhin Vorrang. Der Umfang h?ngt von den verf?gbaren Spieldaten ab.

### F?r Heilung und Wiederbelebung bedanken

- Auto-Dank ber?cksichtigt jetzt wirksame Heilung durch Spieler au?erhalb deiner Gruppe. F?r ihre Wiederbelebung bedankt sich QT erst, nachdem du sie angenommen hast und wieder lebst. Wiederholte Heilungen werden zusammengefasst; abgelehnte oder abgelaufene Angebote l?sen keinen Dank aus.
- Unter QT-Einstellungen ? Emotes ? ?Hilfsbereiten Spielern automatisch danken? steuerst du den Dank f?r St?rkungszauber, Heilung und Wiederbelebung gemeinsam. Deine bisherige Einstellung bleibt erhalten.
- QT nutzt denselben Pool freundlicher Emotes, eine kurze zuf?llige Pause und zur Bewegung passende Gesten. Alle Danksagungen teilen sich Abklingzeiten. Lesbare Spieldaten und verf?gbarer Chat sind erforderlich.

## 10.4.4

Weniger Chat-Störungen und eine zuverlässigere Spielersuche im Hintergrund.

### Chat und Spielersuche

- QT fängt Meldungen über nicht gefundene Spieler bei der Hintergrundkommunikation zuverlässiger ab – auch wenn ein anderes Addon die Chatfarben ändert oder einen Chatfilter entfernt.
- Die Spielersuche im Hintergrund pausiert kurz für Spieler, denen ihr gerade geflüstert habt, und sucht währenddessen nach anderen Spielern weiter. Fehlermeldungen zu euren eigenen Flüsternachrichten bleiben sichtbar.

## 10.4.3

Mehr Abwechslung beim Bedanken und gemeinsamen Feiern!

### Freundliche Emotes für jeden Anlass

- Automatisches Bedanken, Questabschlüsse und Stufenaufstiege nutzen jetzt dieselbe Auswahl aus 21 Emotes. Dazu gehören auch /drink und /chicken (mit dem Alias /strut).
- Auch unterwegs geht die Feier weiter: Fällt die Wahl während der Bewegung auf /bow, /curtsey oder /dance, wählt QT erneut zufällig aus 18 bewegungstauglichen Emotes. Deine Emote-Einstellungen und Abklingzeiten bleiben unverändert.

## 10.4.2

Ein freundliches Dankeschön mit mehr Abwechslung – auch unterwegs!

### Automatisch bedanken, auch beim Laufen

- Beim automatischen Bedanken stehen jetzt Danken, Verbeugen, Applaudieren, Jubeln, Salutieren, Lächeln und Knicksen zur Auswahl.
- Bewegst du dich im Moment einer geplanten Verbeugung oder eines Knickses, wählt QT stattdessen zufällig Danken, Applaudieren, Jubeln, Salutieren oder Lächeln. Die natürliche Pause und die bisherigen Abklingzeiten bleiben erhalten.

## 10.4.1

Klarer Queststatus und eine besser lesbare Gruppen-Zielverfolgung.

### Eindeutiger Abgabestatus

- Ist eine Quest nachweislich abgabebereit, obwohl ihre Zieldetails noch unerledigte Aufgaben melden, zeigen POT und PQL jetzt den Abgabestatus statt widersprüchlicher Zähler. Das gilt für dich und andere Spieler. Stimmige abgeschlossene Zieldetails bleiben sichtbar; QT erfindet keine Fortschrittswerte.

### Besser lesbare Gruppen-Zielverfolgung

- Größere Statussymbole, Fließtext in der normalen WoW-Oberflächengröße und eine größere Überschrift verbessern die Lesbarkeit des POT. Die Abstände halten Symbole und Text sauber ausgerichtet.

## 10.4.0

Flüssigere Übergänge in der Gruppen-Zielverfolgung und besser lesbare Themen sorgen für mehr Übersicht beim Questen.

### Gruppen-Zielverfolgung mit flüssigen Übergängen

- Öffne /qt und wähle für die Gruppen-Zielverfolgung „Fokussierte Quest“, „Quest unter dem Mauszeiger“ oder „Fokus und Mauszeiger“. Beim Überfahren ersetzt QT den Blizzard-Questtooltip automatisch. Im ausgeblendeten Modus und bei reinem Fokus bleibt der native Tooltip verfügbar. Die separaten Optionen für Tooltip-Position und -Ersetzung entfallen.
- Der gesamte Questblock im Blizzard-Tracker reagiert auf den Mauszeiger, einschließlich der Ziele. QT erscheint daneben; Fokus- und Questgegenstand-Schaltflächen behalten ihre eigene Funktion. Das Andocken am Tracker betrifft nur noch die Ruheposition der fokussierten Anzeige.
- Die Anzeige gleitet zwischen Questblöcken und ihrer Fokusposition hin und her. Ohne Fokus blendet sie sich nach dem Verlassen mit kurzer Verzögerung aus. Auch das Setzen, Aufheben und Wechseln des Fokus wird sanft überblendet. „Bewegung reduzieren“ schaltet diese Übergänge ab.

### Besser lesbare Themen

- Texte, Statusanzeigen sowie Klassen- und Questschwierigkeitsfarben haben in den hellen und dunklen Themen von QT und DialogueUI mehr Kontrast. Dezentere Auswahl- und Klassenhintergründe sowie klarerer Text auf hellem Grund verbessern die Übersicht.
- Im hellen DialogueUI-Thema sorgt zusätzlicher Abstand unten dafür, dass die Ziele nicht in die Pergamentrolle hineinragen.

### Gezieltere Tracker-Diagnose

- /qt diagnostics enthält jetzt rein lesende Diagnoseinformationen zu Blizzards Zielverfolgung. Sie helfen bei der Fehlersuche; die Ursache des gemeldeten Aura-Taint-Fehlers ist noch ungeklärt und wird mit dieser Version nicht als behoben gemeldet.

## 10.3.0

Mit dem neuen DialogueUI-Design passen eure Questfenster noch besser zusammen. Dazu gibt es mehr Platz für Titel und Schaltflächen.

### Das Design von DialogueUI übernehmen

- Die bisherigen Designs heißen jetzt QT Dunkel und QT Hell. Eure Auswahl bleibt erhalten.
- Installiert und aktiviert DialogueUI und ladet die Oberfläche neu. Öffnet anschließend /qt → Darstellung & Barrierefreiheit → Design und wählt DialogueUI.
- Das Gruppenquestlog samt Vorschau, Versionshinweise, Dialoge und der Gruppentracker verwenden dann die installierten Grafiken und Textfarben von DialogueUI. Hell oder dunkel sowie die Größe der Pergamentdetails richten sich nach dessen Einstellungen. Bedienung und Fensteraufbau bleiben bei QT.
- DialogueUI bleibt optional. Ist es nicht verfügbar, öffnet die ausgegraute Auswahl einen Installationshinweis mit kopierbarer CurseForge-Adresse; das bisherige Design bleibt unverändert. Wird DialogueUI später deaktiviert, verwendet QT wieder euer letztes QT-Design.

### Mehr Platz im Fenster

- Titel und Symbol des Gruppenquestlogs haben jetzt mehr Abstand zum oberen Rand.
- Die Schaltflächen der Versionshinweise und zum Anwenden einer Voreinstellung liegen bei allen Designs im Inhaltsbereich, oberhalb des verzierten unteren Randes.
- Beim Öffnen des Gruppenquestlogs, eines Spielervergleichs oder einer Vorschau wird das gewählte Design vor dem Anzeigen angewendet. Das kurze Aufblitzen des Standarddesigns entfällt.

## 10.2.3

Ein schneller Fix, damit im Chat wieder eure Quests im Mittelpunkt stehen.

### Schluss mit dem Warnungs-Spam

- Die wiederholten Meldungen über eingeschränkte und wieder verfügbare Funktionen beim Betreten oder Verlassen eines Kampfes erscheinen nicht mehr im Chat.
- QT protokolliert Warnungen und Fehler jetzt im Debug-Protokoll, statt sie im Chat auszugeben oder an Fehlerfenster weiterzureichen. Normale Questmeldungen und Aktionsbestätigungen bleiben erhalten.
- Ihr müsst keine Einstellungen ändern. Mit /qt debug könnt ihr das Protokoll bei Bedarf einsehen.

## 10.2.2

Questfortschritt und Gruppeninfos bleiben aktuell – auch bei geöffneter Karte und im Kampf.

### Questfortschritt und Gruppenvergleich

- Eine geöffnete Karte oder ein laufender Kampf hält lesbare Questdaten nicht mehr auf. Fortschritt, Abschlussverlauf und Antworten auf Questvergleiche werden weiter verarbeitet.
- Wenn eine Vergleichsanfrage scheitert oder nicht mehr gültig ist, bleibt die PQL-Spalte des anderen Spielers nicht mehr in bestimmten Fällen dauerhaft beim Laden hängen. Vorübergehend unlesbare Questdaten ersetzen außerdem nicht mehr den letzten gültigen Fortschritt.
- Standort, Gruppenzugehörigkeit und Questfokus können auch bei eingeschränkter Oberfläche weiter gemeldet werden. Für Aktionen, die den Fokus ändern, gelten weiterhin die jeweiligen Einschränkungen.

### Namensplaketten und Dankesgesten

- Die Quest-Erkennung an Namensplaketten wird nicht mehr allein durch das Betreten eines Dungeons oder das Öffnen der Karte abgeschaltet. Verfügbare Einheitendaten werden genutzt; tatsächliche Zugriffs- und Oberflächenbeschränkungen bleiben berücksichtigt.
- Ist der automatische Dank aktiviert, verwirft der Kampfbeginn keine ausstehende Dankesgeste mehr. Sind Stärkungszauber und Zaubernder erkennbar und ist der Chat verfügbar, kann QT sich auch im Kampf bedanken. Die bisherigen Abstände zwischen Dankesgesten bleiben bestehen.

## 10.2.1

Behalte den Fortschritt deiner Gruppe auch im Kampf im Blick.

### Gruppen-Zielverfolgung

- Die Gruppen-Zielverfolgung bleibt beim Kampfbeginn sichtbar und zeigt weiterhin verfügbare Fortschrittsmeldungen an.
- Verschieben, Größenänderung und Bearbeitung werden im Kampf beendet. Andere QT-Fenster schließen sich weiterhin automatisch.

## 10.2.0

Findet leichter gemeinsame Aufgaben: Das Gruppen-Questlog bietet jetzt Gebietsfilter und eine Sortierung nach Queststufe. Auch neu erbeutete Gegenstände, die eine Quest starten, können angekündigt werden.

### Passende Quests finden

- Öffne /qt pql und “Filter”. Wähle unter “Questgebiet” das aktuelle oder ein bekanntes Gebiet. Zusammen mit “Quests, die ich nicht habe” findest du passende Quests aus den Logs deiner Freunde.
- Mit “Queststufe” grenzt du Quests auf deine Stufe oder darunter, höhere Stufen oder unbekannte Stufen ein. “Quests sortieren” bietet aufsteigende oder absteigende Stufen sowie Questtitel; unbekannte Stufen stehen bei der Stufensortierung am Ende.
- Die Auswahl wird pro Profil gespeichert. “Zurücksetzen” stellt die Vorgaben wieder her, einschließlich der Priorität für fehlende Quests. Schritte einer geöffneten Questreihe behalten ihre Beziehungsreihenfolge.
- Das Gebiet stammt aus kompatiblen QuestieDB-Daten auf Forever oder aus Blizzards nächstem Ziel. Nicht jeder Zielort einer Quest wird damit erfasst. Ohne verlässliche Angaben bleibt das Gebiet unbekannt.

### Queststart-Gegenstände bemerken

- Neu erbeutete Gegenstände können angekündigt werden, wenn Blizzard sie als Start einer verfügbaren Quest erkennt. QT nimmt die Quest nicht automatisch an.
- “Queststartende Gegenstände ankündigen” ist unter “Was ankündigen” standardmäßig aktiv und beachtet deine Ankündigungseinstellungen. Taschenwechsel und bereits beim Einloggen vorhandene Gegenstände lösen nichts aus.

### Korrekturen und Diagnose

- Das lokale Entwickler-Symbol an der Minikarte wird nach Ladebildschirmen und bei verzögert verfügbarer Identität wieder korrekt aktualisiert.
- Die Diagnose für automatische Dankesgesten enthält genauere Ergebnisse eines Versuchs, aber keine Empfängernamen. Das hilft bei der Fehlersuche und ist keine Zustellgarantie.

## 10.1.6

Schlagt gemeinsam die nächste Quest vor, hört den vertrauten Auswahlklick und folgt nach Questabgaben zuverlässiger weiter.

### Die nächste Quest vorschlagen

- Wenn du dem Questfokus eines Mitspielers folgst, wähle eine andere Quest und nutze Fokus vorschlagen. Du folgst ihm weiterhin; er kann den Wechsel bestätigen, wenn er die Quest im Log hat. Beide Spieler benötigen dieses Update.
- Beim manuellen Folgen bleiben Abbrechen und Fokus ändern verfügbar. Beim automatischen Folgen des Gruppenanführers kannst du abbrechen oder einen Fokus vorschlagen, den Fokus aber nicht selbst überschreiben.
- Vorschläge zum Questfokus erlauben findest du unter Gruppen & Teilen. Die Voreinstellungen Nur das Questlog und Kleine Abenteurer deaktivieren eingehende Vorschläge. Beim Update bleibt auch deine bisherige Einstellung berücksichtigt, keine QT-Anfragen zum Teilen von Quests zu erhalten.

### Vertrauter Auswahlton

- Für automatische Fokuswechsel wird standardmäßig WoWs eigener Quest-Auswahlklick verwendet. Seine Lautstärke richtet sich nach den WoW-Soundeffekten. Steht einer der beiden QT-Lautstärkeregler auf null, bleibt er stumm. Andere ausgewählte Töne bleiben unverändert.

### Nach der Abgabe weiter folgen

- Entfernte Quests werden nicht mehr als veralteter Fokus geteilt. Überholte Rückfragen zum Beenden des Folgens bei Questabgaben werden verworfen. Das Folgen bleibt für die nächste gemeinsame Quest aktiv.

## 10.1.5

Zuverlässigerer Questabgleich in der Gruppe, weniger doppelte Aktualisierungen und überarbeitete Kompatibilitätsprüfungen.

### Questabgleich in der Gruppe

- Geht eine Antwort mit der Questliste verloren oder bricht die Übertragung ab, kann QT sie jetzt erneut anfordern. Dadurch werden Fälle behoben, in denen ein Gruppenmitglied minutenlang als ladend angezeigt wurde. Das gilt in beide Richtungen zwischen Eltern und Kindern, auch im Kindermodus.

### Einstellungen und Karten

- Der Filter für Spieler auf den Karten startet ausgehende Standortabonnements nicht mehr unnötig neu und sendet Standort und Partnersuchstatus nicht mehr erneut.
- Beim Anwenden einer Voreinstellung oder Wechseln des Profils werden Kartenmarkierungen, Kartenschaltfläche und Data-Broker-Starter nicht mehr mehrfach aktualisiert.

### Kompatibilität und Wartung

- Native Integrationen prüfen die tatsächlich verfügbaren Funktionen und Sicherheitsmechanismen des Spiels, statt eine bestimmte Clientversion vorauszusetzen.
- Interne Zustandsverwaltung wurde zusammengeführt, doppelter und ungenutzter Code entfernt. Bestehende Einstellungen bleiben erhalten.

## 10.1.4

Questmeldungen kommen im Kampf früher an, und die Tooltip-Position bleibt verlässlich.

### Questmeldungen im Kampf

- Fortschritt und Abgabebereitschaft bereits verfolgter Quests können jetzt auch während gewöhnlicher Kämpfe gemeldet werden. Eure Einstellungen für Ankündigungen gelten weiterhin.
- Sind Questdaten nicht lesbar oder andere Einschränkungen aktiv, wartet QT weiterhin auf eine sichere Aktualisierung. Im Kampf ausgegebene Meldungen werden danach nicht erneut angezeigt.

### Position der Gruppen-Zielverfolgung

- Blendet QT den normalen Quest-Tooltip aus, bleibt die angedockte Gruppen-Zielverfolgung jetzt an dessen Position, statt neben Blizzards Zielverfolgung zurückzuspringen. Auch Verschiebungen und Skalierungsänderungen der Questzeile unter dem Mauszeiger werden berücksichtigt.

## 10.1.3

Kompatibilitätskorrektur für die kürzlichen Gefährten auf Forever.

### Kürzliche Gefährten

- Wenn Forever keinen Realmnamen zurückgibt, werden die kürzlichen Gefährten jetzt trotzdem geladen und neue Gruppenmitglieder gespeichert.
- Der bisherige Verlauf bleibt erhalten und wird für deine Charaktere derselben Region zusammengeführt. Pro Spieler zählt der neueste Eintrag. Der Verlauf bleibt privat und speichert weiterhin bis zu 100 Spieler für 90 Tage. Auf Retail und Classic bleibt er nach Realm getrennt.

## 10.1.2

Mit dem Controller weiter auf Abenteuerreise!

### Controller-Kompatibilität

- Ein kompatibles Update von WoW Forever schaltet die Controller-Unterstützung von QT nicht mehr allein wegen einer neuen Buildnummer ab. Die nötigen API- und Sicherheitsprüfungen bleiben erhalten.
- Die bisherige Buildprüfung konnte bei neuen Charakteren die Einrichtung der PQL-Controller-Verknüpfung verhindern. Nach dem Neuladen kann QT sie bei aktivierter automatischer Einrichtung auf den freien Platz LT + RT + Steuerkreuz oben auf Aktionsseite 1 legen. Vorhandene Makros und eigene Belegungen bleiben erhalten.
- Auch die Gruppenmarkierungen auf der Weltkarte benötigen keine exakt passende Buildnummer mehr, solange der Client die erforderlichen Schnittstellen unterstützt.

### Freie Sicht im Kampf

- Sobald ein Kampf beginnt, schließen sich QT-Fenster und ihre Menüs automatisch. So bleibt die Sicht frei und die Controller-Steuerung geht zurück ans Spiel.
- Das gilt auch für das Debug-Protokoll und Diagnoseberichte – selbst wenn QuestTogether in den eigenen Einstellungen deaktiviert ist.

## 10.1.1

Auf Forever gelingt der Einstieg in Questreihen jetzt leichter!

### Questreihen leichter einrichten

- Die CurseForge-App installiert auf Forever jetzt QuestieDB zusammen mit QuestTogether. Für Retail und Classic gibt es eine eigene Download-Datei ohne diese Abhängigkeit.
- Fehlt QuestieDB auf Forever, erscheint im Gruppenquestlog nun ein gut sichtbarer Installationshinweis über der Questliste.
- Wenn du Addons manuell installierst, lade die Forever-Version von QuestieDB herunter, aktiviere sie und starte WoW neu. Die übrigen Funktionen von QuestTogether kannst du auch ohne QuestieDB nutzen.

## 10.1.0

QuestTogether passend zu deinem Abenteuer: Wähle eine Voreinstellung, lass jüngere Mitspieler dem Gruppenanführer folgen und entdecke mehr Möglichkeiten mit verständlicheren Einstellungen und neuen Tipps.

### So viel QT, wie du möchtest

- Bei einer frischen Installation erscheint einmal pro Account die Begrüßung mit Voreinstellungen statt Patchnotes. Das volle Abenteuer ist vorausgewählt. Ein Update wendet keine Voreinstellung auf bestehende Einstellungen an.
- Über Voreinstellungen im Patchnotes-Fenster kannst du die Auswahl ausprobieren. Du erreichst sie jederzeit auch über /qt oder die WoW-Optionen. Das bloße Öffnen und Durchsehen ändert nichts.
- Das volle Abenteuer bietet Karten, Namensplaketten, Gruppentracker, Chatmeldungen, Sprechblasen, Töne und Emotes wie gewohnt. Deinen Questfokus wählst du selbst.
- Entspannt questen behält Karten, Standortfreigabe und Gruppenwerkzeuge, schaltet aber automatische Chatmeldungen, Sprechblasen, Töne, Emotes und Unterbrechungen beim Start oder bei Updates aus.
- Nur das Questlog hält den Gruppenvergleich bei Bedarf bereit, samt Minikarten- und Controller-Zugang. Karten-, Namensplaketten- und Tracker-Ergänzungen, automatische Ausgaben und eingehende QT-Teilungsdialoge bleiben aus.
- Kleine Abenteurer lässt Eltern die Planung übernehmen: keine automatischen QT-Fenster oder Startknöpfe, Meldungen nur an die Gruppe und automatisches Anführerfolgen. Dankes- und Feier-Emotes bleiben aktiv; die WoW-Optionen öffnen weiterhin die Einstellungen.
- Jede Voreinstellung beschreibt ihren Einsatzzweck. Mit Einstellungen anzeigen siehst du alle enthaltenen Optionen. Erst Anwenden übernimmt sie; anschließend kannst du jede Option einzeln ändern. Layouts, Tastenbelegung und private Notizen bleiben erhalten.
- Du kannst die Auswahl für zukünftige Charaktere merken, ohne bestehende oder kopierte Profile zu verändern. Benutzerdefiniert bedeutet lediglich, dass deine Optionen keiner Voreinstellung genau entsprechen.

### Gemeinsam dem Questfokus folgen

- Das automatische Folgen des Gruppenanführers ist eine eigene Option unter Gruppentracker und Fokus. Kleine Abenteurer aktiviert sie. Voraussetzung ist ein kompatibler QT-Fokus des tatsächlichen Anführers und dieselbe Quest in deinem Log; Anführerwechsel werden berücksichtigt.
- Solange dieser Fokus nutzbar ist, hält QT die Quest ohne Wechselwarnung ausgewählt. Zum Beenden schaltest du die Option aus. Fehlt die Quest oder ein nutzbarer Anführerfokus, kannst du vorübergehend selbst wählen; automatisches Folgen setzt später wieder ein.

### Einstellungen mit mehr Klarheit

- Die Optionen sind neu geordnet und ausführlicher erklärt. Data Broker hat eine eigene Seite für kompatible Leisten-Addons. Kontrollkästchen zeigen nun ihre gespeicherten Werte beziehungsweise Standardwerte korrekt an.
- Bei neuen Einstellungen sind alle Klangsignale aktiv; gespeicherte Abschaltungen bleiben erhalten. Unter Audio kannst du Signale einzeln wählen, Klang und Lautstärke anpassen und probehören.
- Für deine Sprechblase gibt es jetzt Nur in einer Gruppe anzeigen, einschließlich Schlachtzügen, als Gegenstück zur Solo-Option. Ausgehende Questmeldungen ändern sich dadurch nicht.

### Noch mehr QT entdecken

- 58 neue Tipps ergänzen den Katalog auf 225: Questreihen, Teilen, Voreinstellungen, Anführerfolgen, Controller, Audio, Karten und private Notizen. Alle unterstützten Sprachen erhalten passende Hinweise mit direkten Zugängen zu den Einstellungen.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.1.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tipp: Mit /qt tip oder /qt hint erhältst du jederzeit einen lokalen Tipp, auch bei deaktivierten Anmeldetipps.

## 10.0.2

Questreihen und Annahmevoraussetzungen im Gruppenquestlog werden übersichtlicher.

### Questreihen im Überblick

- Frühere Schritte, die oberhalb der aufgeklappten Quest erscheinen, zeigen jetzt ihre bekannten Namen – auch nicht abgeschlossene Alternativen für niedrigere Stufen. Namen späterer, noch nicht erreichter Schritte bleiben standardmäßig hinter „Questname ausgeblendet“ verborgen.
- Während Questverknüpfungen geladen werden, erscheint anstelle des Kettensymbols ein Ladering. Danach erscheint das Kettensymbol bei verknüpften Quests; bei eigenständigen Quests oder nicht verfügbaren Ergebnissen verschwindet der Ring.
- Questreihen klappen mit einer Animation direkt an der ursprünglichen Questzeile auf und zu. „Bewegung reduzieren“ überspringt die Animation und hält die Ladeanzeige unbewegt. Gruppenüberschriften werden weiterhin sofort eingeklappt.

### Annahmevoraussetzungen klarer erklärt

- Tooltips gliedern nicht erfüllte, erfüllte und unbekannte Voraussetzungen mit Überschriften, Farben und mehr Abstand. Doppelte Erklärungen zu Questverknüpfungen entfallen, wiederkehrende erfüllte Bedingungen werden zusammengefasst.
- Belegen aktuelle Daten, dass ein Charakter die Höchststufe einer Quest überschritten hat, erscheint „Nicht verfügbar“. Der Tooltip erklärt, dass die Quest wegen dieser Stufengrenze nicht mehr angenommen werden kann. Andere nicht eindeutig belegte dauerhafte Hindernisse erhalten diesen Status nicht.
- Aktive, abgabebereite und abgeschlossene Quests zeigen keine Annahmewarnungen. Fehlende oder veraltete Daten bleiben als unbekannt eingestuft; die angezeigten Voraussetzungen garantieren nicht, dass eine Quest angenommen werden kann.

## 10.0.1

Aufgeräumte Chatkanäle, übersichtlichere Questreihen und zuverlässigeres Folgen des Questfokus – dazu ein automatisches Dankeschön für Stärkungszauber.

### Chatkanäle in der richtigen Reihenfolge

- QT tritt fehlenden Verzeichniskanälen erst zehn Sekunden nach dem Betreten der Welt bei. Bereits verbundene QT-Kanäle bleiben nutzbar; später hinzukommende WoW-Kanäle lösen eine erneute Prüfung der Reihenfolge aus.
- Weitere Fehler mit Kanalaliasen, veralteten Chateingabefeldern, Kanaldaten und unvollständigen Umsortierungen wurden behoben. Gesprächskanäle bleiben vor den QT-Verzeichnissen und behalten ihre Reihenfolge untereinander. Nicht zugängliche Kanalzustände lassen sich weiterhin nicht immer korrigieren.

### Questreihen direkt im Gruppenquestlog

- Beim Öffnen einer Questreihe stehen frühere Schritte über und spätere Schritte unter der ursprünglichen Quest. Diese erscheint nur einmal an ihrer Stelle in der Reihe und behält ihre gewohnten Bedienelemente.
- Ein durchgehender Rahmen, ein hinterlegter Bereich und eine deutlichere Hervorhebung der Ausgangsquest machen die Reihe leichter erkennbar. Mit derselben Kettenschaltfläche klappst du sie wieder zu.

### Dem Questfokus weiter folgen

- Die Annahme einer neuen Quest unterbricht das Folgen des Questfokus eines anderen Spielers nicht mehr durch eine irrtümliche Rückfrage. Wechselst du selbst bewusst zu einer anderen Quest, wird weiterhin nachgefragt.

### Automatischer Dank für Stärkungszauber

- Pro Profil standardmäßig aktiv: Erhältst du außerhalb des Kampfes einen neuen Stärkungszauber mit mindestens 60 Sekunden Dauer von einem erkennbaren anderen Spieler in der Nähe, kann nach einer zufälligen Pause von 2–4 Sekunden /thank, /bow oder /applaud folgen. Dein ausgewähltes Ziel bleibt erhalten.
- Mehrere kurz aufeinanderfolgende Stärkungszauber werden zusammengefasst; zwischen wiederholten Danksagungen liegt eine Wartezeit. Eigene, bereits vorhandene oder nicht sicher zuordenbare Stärkungszauber werden übersprungen. Nicht jeder Zauber löst einen Dank aus.
- Abschalten unter /qt → Wo ankündigen → Spielern automatisch für Stärkungszauber danken.

## 10.0.0

Bereit für die nächste gemeinsame Quest? Mit diesem großen QuestTogether-Update seht ihr im Gruppenquestlog, wie Quests zusammenhängen, wo jedes Gruppenmitglied steht und welche Schritte euch wieder auf denselben Stand bringen. Die neuen Hinweise beim Teilen sparen euch Rätselraten, bevor ihr loszieht.

### Questreihen öffnen

- Öffne das Gruppenquestlog mit /qt pql. Wähle „Questreihe anzeigen“ über das Kettensymbol neben dem Questlog-Symbol oder im Aktionsmenü der Quest. Die Schritte klappen direkt in der Liste auf. Drücke dasselbe Symbol erneut, um sie einzuklappen. Über den Questtitel kannst du weiterhin unabhängig davon die Ziele aufklappen.
- Auf Forever kannst du eine kompatible Forever-Version von QuestieDB installieren und neben QuestTogether aktivieren. Lade danach die Benutzeroberfläche neu und öffne das Gruppenquestlog erneut oder wähle „Aktualisieren“. QuestieDB liefert Zusammenhänge, bekannte Voraussetzungen und verfügbare Startorte. Es wird separat installiert. Für den normalen Questvergleich brauchst du es nicht. Für Fortschritt und Abschlusshistorie brauchen deine Mitspieler ein kompatibles QuestTogether. QuestieDB ist dafür bei ihnen nicht erforderlich. Questdaten für andere Clients werden abgelehnt.
- In Retail nutzt QuestTogether die Reihennamen und zugehörigen Quests aus den WoW-Daten, soweit sie verfügbar sind. Daraus lassen sich weder Voraussetzungen noch Annahmebedingungen oder Questgeber-Koordinaten ableiten. QuestieDB ist dort nicht nötig. Auf anderen unterstützten Clients bleibt der normale Questvergleich verfügbar.

### Den Fortschritt der Gruppe im Blick behalten

- Die Schritte stehen in den gewohnten Spielerspalten. So siehst du pro Person, was läuft, bereit zur Abgabe oder abgeschlossen ist. „Nicht im Questlog“ zeigt nur, dass die Quest fehlt. Bei fehlenden oder ausstehenden Daten siehst du „Unbekannt“ oder „Laden“.
- Unter „Filter“ kannst du „Nach Questreihe gruppieren“ einschalten. Die Einstellung ist anfangs aus und wird pro Profil gespeichert. Aktive Quests stehen dann unter klar abgegrenzten Überschriften. Auf Forever heißt es „Zusammenhängende Quests“ mit einem bekannten Questtitel. In Retail erscheint der von WoW gelieferte Reihenname. Einzelquests bleiben separat.
- Gerade Verläufe bleiben bündig, Abzweigungen sind eingerückt. Du kannst jeweils eine Questreihe im Detail öffnen. Nutze „Frühere Quests anzeigen“ und „Spätere Quests anzeigen“, um den sichtbaren Ausschnitt zu erweitern. Aktive Quests bleiben auch in verschiedenen Zweigen sichtbar. Suche und Filter gelten für die tatsächlichen Gruppenquests. Zusätzliche Schritte erhöhen die Questanzahl nicht.

### Mitspieler auf denselben Stand bringen

- Zeige auf das Feld eines Spielers, dem die Quest fehlt. Dort stehen bekannte Vorquests und Hürden durch Klasse, Volk oder Stufe. Bei laufenden, abgabebereiten und abgeschlossenen Quests entfallen diese Hinweise. Sind Voraussetzungen unklar, kann WoW die Annahme weiterhin ablehnen.
- Blende auf Forever die Kartenmarkierungen über die QT-Schaltfläche auf der Weltkarte ein. Wähle dann einen sichtbaren Schritt in der geöffneten Questreihe. Für jeden bekannten Startort gibt es im Aktionsmenü eigene Einträge. „Questgeber finden“ zeigt den Ort auf der Karte, „Wegpunkt setzen“ markiert dein Ziel. Bei einem Queststart per Gegenstand oder fehlenden Ortsangaben erscheint eine Erklärung. Bei verborgenen Schritten fehlen diese Aktionen.
- Beim Durchsehen bleiben Questfokus, Folgen und Wegpunkte erhalten. Questdetails, Questlog, Fokus, Folgen und die Optionen zum Teilen stehen weiterhin zur Verfügung, wo sie anwendbar sind.

### Spoiler nach Wunsch

- Weitere Questnamen bleiben standardmäßig verborgen und die zugehörigen Zeilen erscheinen gedimmt. Aktuelle Gruppenquests, lokal bestätigte Abschlüsse und Vorquests, deren Name eine bekannte Hürde erklärt, können angezeigt werden.
- Schalte unter „Filter“ die Option „Namen späterer Quests ausblenden“ aus, um alle bekannten Titel zu sehen. Die Auswahl gilt pro Profil. Solange Titel verborgen sind, bleiben sie auch in Suche, Menüs und Tooltips verborgen.

### Vor dem Teilen sehen, was möglich ist

- Wähle „Teilen“, um der Gruppe eine Quest aus deinem Log anzubieten. Fehlt dir eine Quest, die jemand in der Gruppe hat, bitte mit „Teilen anfordern“ darum.
- Unter „Teilen“ und „Teilen anfordern“ siehst du jetzt direkt, wie es um die Voraussetzungen steht. Hat jemand die Quest bereits aktiv oder abgeschlossen, oder steht eine bekannte Voraussetzung wie Klasse, Volk, Stufe oder Vorquest im Weg, hält QuestTogether unnötige Versuche auf. Beim Auslösen und beim Bestätigen einer Anfrage wird anhand der aktuell verfügbaren Daten erneut geprüft.
- „Eignung wird geprüft“ zeigt eine laufende Prüfung an. Bei „Voraussetzungen unklar“ fehlen aktuelle Angaben und du kannst es trotzdem versuchen. „Keine bekannten Hürden“ ist eine Orientierung. Ob jemand die Quest annehmen kann, entscheidet WoW.
- Zeige auf die Aktion, um die Lage für die Empfänger zusammengefasst zu sehen. Für alle bekannten Voraussetzungen kannst du auf das Feld der Person zeigen, der die Quest fehlt. Die Hinweise sind auch per Controller erreichbar. Offene Anfragen und ihre Ergebnisse bleiben sichtbar.
- WoW teilt Quests immer mit der ganzen Gruppe, auch wenn du im Questlog nur eine Person ausgewählt hast. Was einem Mitspieler hilft, kann bei einem anderen zu einer Ablehnung führen. Bei wiederholbaren Quests und fehlender Historie zieht QuestTogether keine voreiligen Schlüsse über offene Vorquests.

### Besser lesbar und leichter zu bedienen

- Queststufen stehen direkt in der Liste, in den Schwierigkeitsfarben von WoW. Ein Plus wie in [25+] kennzeichnet die Gruppenempfehlung des Spiels. Unbekannte Stufen erscheinen als [?]. Im Tooltip hilft die „Quest-ID“, gleichnamige Quests auseinanderzuhalten.
- Maus und Tastatur funktionieren wie gewohnt. Aktiviere auf unterstützten Forever-Clients die Gamepad-Oberfläche von WoW und in QuestTogether unter „Allgemein“ die Option „Native Gamepad-Navigation aktivieren“. Oben und unten wechseln die Zeile, links und rechts das Bedienelement. Wähle einen Questtitel für die Ziele oder einen Reihenschritt für seine Aktionen. Zurück schließt zuerst ein offenes Menü. Liegt die Auswahl in der offenen Questreihe, klappt Zurück die Reihe ein und kehrt zum Ausgangspunkt zurück. Andernfalls schließt es das Gruppenquestlog. Tooltips erscheinen am Mauszeiger oder beim gewählten Bedienelement.
- Doppelpfeile in Klassenfarbe zeigen, wer deinem Questfokus folgt. Das Kettensymbol gehört jetzt den Questreihen.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v10.0.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tipp: Mit /qt pqlpreview chains kannst du echte Questreihen mit simulierten Mitspielern ausprobieren, sofern die passenden Questdaten verfügbar sind. Die Vorschau ist gekennzeichnet, verschickt keine Anfragen und lässt deinen echten Fokus, deine Folgeziele und Wegpunkte unberührt. Schließe sie oder kehre mit /qt pql zurück.

### Neue Lizenz

- Für den projekteigenen Code, die Dokumentation und die Originalgrafiken gilt ab dieser Version GPL-3.0-only. Frühere MIT-Veröffentlichungen behalten ihre Rechte. Lizenzen mitgelieferter Drittanbieter und Ausnahmen für Blizzard-Grafiken gelten weiter. Quellcode, bearbeitbare Originaldateien und Dateien zum Erstellen der Veröffentlichung werden mitgeliefert.

## 9.3.3

Verbesserungen beim Folgen des Questfokus und bei den Namensplaketten-Vorschauen.

### Questfokus beim Annehmen beibehalten

- Eine weitere zeitliche Überschneidung konnte beim Annehmen einer Quest die Nachfrage zum Beenden des Folgens auslösen. Automatische Fokuswechsel lassen das Folgen jetzt aktiv; bei einer bewusst gewählten anderen Quest erscheint die Nachfrage weiterhin.

### Passende Namensplaketten-Vorschauen

- Wenn bei freundlichen Spielern nur Namen angezeigt werden, richten sich alle QT-Symbolpositionen am Namen aus. Links und Präfix liegen dabei an derselben Stelle.
- In Forever stehen die Namen in der Vorschau mittig über dem Gesundheitsbalken, mit der Stufenanzeige rechts daneben. Die Spielervorschau berücksichtigt den Modus ohne Balken und verweist auf die zugehörige Blizzard-Einstellung.
- Retail-Vorschauen berücksichtigen die nativen Stile, Größen, Schriftarten und Einstellungen zur Gesundheitsanzeige.

## 9.3.2

Korrekturen für den Questfokus beim Annehmen neuer Quests und für QT-Symbole neben freundlichen Spielernamen.

### Quests annehmen und weiter folgen

- Folgst du dem Questfokus eines Gruppenmitglieds, löst der automatische Fokuswechsel beim Annehmen einer Quest keine Rückfrage zum Beenden mehr aus. Das Folgen bleibt aktiv; die gemeinsame Quest wird wieder ausgewählt, sobald das Spiel es zulässt.
- Wählst du später selbst eine andere Quest aus, erscheint weiterhin die Rückfrage, ob du dem Gruppenmitglied nicht mehr folgen möchtest.

### Freundliche Namensplaketten ohne Balken

- Wenn WoW auf freundlichen Namensplaketten nur Namen anzeigt, sitzt das QT-Symbol jetzt direkt links neben dem sichtbaren Namen. Schaltest du diese Option aus, wird die gespeicherte QT-Symbolposition wieder verwendet.

## 9.3.1

Korrekturen für geteilte Wegpunkte und den Questfokus sowie eine klarere Anzeige für Mitspieler, die deinem Questfokus folgen.

### Gruppenwegpunkte und Questfokus

- Wenn „Meinen Wegpunkt teilen“ aktiviert ist, werden deine normalen WoW-Kartenwegpunkte wieder mit der Gruppe geteilt und in deiner Klassenfarbe angezeigt.
- Ein gesetzter Kartenwegpunkt blockiert die Aktualisierung von Questfokus und Folgestatus nicht mehr. Wählst du beim Folgen eine andere Quest, erscheint wieder die Bestätigung zum Beenden. Mit „Abbrechen“ folgst du weiterhin demselben Mitspieler.

### Mitspieler, die deinem Questfokus folgen

- In der Zielverfolgung ersetzt ein einzelnes Kettensymbol in Klassenfarbe den hohlen Ring für Mitspieler, die deinem Questfokus folgen. Das zusätzliche Kettensymbol neben dem Ring entfällt.

## 9.3.0

Die Controller-Unterstützung ist jetzt Teil der stabilen Version. Ein Beta-Download ist nicht mehr nötig; die Questfokus-Kurzbefehle, Ringe und VIP-Korrekturen bleiben erhalten.

### Controller-Navigation einschalten

- Unterstützt wird die Gamepad UI von WoW Forever 1.60.1 in den Builds 70888 und 70938. Aktiviere sie in WoW und lasse unter QT → Allgemein die standardmäßig eingeschaltete Option „Native Gamepad-Navigation aktivieren“ ausgewählt. Andere Clients behalten ihre Maus- und Tastatursteuerung.

### QuestTogether öffnen und bedienen

- Bei der Standardbelegung legt QT ein PQL-Makro mit Questbuch-Symbol auf LT + RT + Steuerkreuz oben auf der normalen Aktionsseite 1, sofern der Platz frei ist. Vorhandene Aktionen bleiben erhalten. Du kannst den Button im Aktionsleisteneditor verschieben oder entfernen; solange das Makro noch existiert, setzt QT ihn nicht zurück. Löschst du das Makro selbst, kann QT es neu anlegen und den freien Standardplatz wieder belegen.
- Im Gruppenquestlog wechselst du mit dem Steuerkreuz zwischen Quests und Bedienelementen. Auswählen aktiviert das markierte Element, Zurück schließt das Fenster. Die Liste scrollt mit, damit die ausgewählte Quest sichtbar bleibt.
- Belege in den WoW-Tasteneinstellungen „QuestTogether-Menü öffnen“, um kontextbezogene Aktionen und „Offene Anfragen“ aufzurufen. Dafür ist keine Taste vorbelegt. Menüs im WoW-Stil, Auswahllisten und Bestätigungen lassen sich mit dem Controller bedienen. Eingehende Anfragen übernehmen den Fokus erst, wenn du sie öffnest; bei Bestätigungen ist zunächst Abbrechen oder Ablehnen ausgewählt.
- Automatisch nach einem Update geöffnete Patchnotes erhalten den Controller-Fokus. Der rechte Stick bewegt Text und Scrollbalken, das Steuerkreuz wählt Buttons und Zurück schließt das Fenster. Texteingabe und HUD-Platzierung behalten ihre bisherigen Bedienelemente.

### Zielverfolgung und Weltkarte

- Wenn du WoWs Zielverfolgung mit dem Controller durchgehst, reagiert die Gruppen-Zielverfolgung so, als würdest du auf die jeweilige Quest zeigen. Dabei werden weder Questfokus noch Folgen geändert.
- Das Fadenkreuz auf der Weltkarte hebt QT-Spieler und Spielergruppen hervor. A/Auswählen führt weiterhin die normale Kartenaktion aus und öffnet kein QT-Menü. Eine zugewiesene QT-Menütaste kann die passenden Aktionen öffnen, wobei die Kartensteuerung manche Kombinationen abfangen kann. Verschieben, Zoomen und Wegpunkte funktionieren wie gewohnt.
- Gruppenmarkierungen auf der Weltkarte behalten verifizierte VIP-Sterne und Entwickler-Symbole. Schaltest du die QT-Kartenanzeigen aus, erscheinen wieder WoWs Gruppenmarkierungen. Die Minikarte bleibt unverändert.

## 9.2.0

Neue Questfokus-Befehle, klarere Fokusmarkierungen und Korrekturen für VIP-Sterne.

### Neue Questfokus-Kurzbefehle

- Mit /qt focus folgst du dem Questfokus des Gruppenmitglieds, das du als Ziel ausgewählt hast. Mit /qt focus <name> wählst du ein Gruppenmitglied per Namen; /qt unfollow beendet das Folgen.
- Vollständige Namen mit Nachnamen in WoW Forever oder Realm in Retail werden unterstützt. Passt ein kurzer Name zu mehreren Gruppenmitgliedern, musst du den vollständigen Namen angeben.
- Unter QuestTogether in der WoW-Tastenbelegung findest du „Dem Questfokus des Ziels folgen“ und „Dem Questfokus nicht mehr folgen“. Es werden keine Tasten automatisch belegt. Die Befehle funktionieren auch in Makros und folgen nur dem Questfokus – sie bewegen deinen Charakter nicht.

### Deutlichere Fokusmarkierungen

- Die Questfokus-Markierungen der Gruppenmitglieder in der Zielverfolgung sind jetzt kräftige, innen leere Ringe in Klassenfarbe. Folgst du einem Mitglied, wird dessen Ring mit derselben Farbe gefüllt. Das ersetzt die grüne Umrandung; die Kettensymbole für Spieler, die deinem Questfokus folgen, bleiben erhalten.

### Stabilere VIP-Sterne

- Wiederholte VIP-Erneuerungen konnten den noch gültigen Status eines anderen Spielers aus dem Zwischenspeicher verdrängen. Dieser Fehler ist behoben.
- Nach Änderungen an den Verbindungen zwischen Spielern kann bereits verifizierter VIP-Status wieder weitergegeben werden, ohne seine Gültigkeit zu verlängern. Damit sind zwei Ursachen behoben, durch die VIP-Sterne zu normalen Punkten werden konnten.

## 9.2.0-beta.1

Dieses kleine Beta-Update verbessert die Bedienung der Patchnotes mit dem Controller.

### Patchnotes mit dem Controller

- Automatisch eingeblendete Patchnotes erhalten jetzt den Controller-Fokus. Du kannst sie direkt lesen oder mit Zurück schließen.
- Beim Scrollen mit dem rechten Stick bewegt sich nun auch der Scrollbalken. Die gespeicherte Leseposition bleibt dabei aktuell.
- Beim Wechsel im Verlauf wird die Auswahl sicher versetzt, wenn ein Bedienelement verschwindet oder deaktiviert wird. Nach einem Seitenwechsel wird die Navigation aktualisiert.

## 9.1.0

Du spielst WoW Forever mit Controller? Teste die Controller-Beta von QuestTogether mit uns!

### Controller-Beta ausprobieren

- Die optionale Beta nutzt die native Gamepad UI für das Gruppenquestlog und QT-Menüs. Mit dem Fadenkreuz auf der Weltkarte lassen sich außerdem QT-Markierungen ansehen. Dieses stabile Update kündigt die Beta nur an; die Controller-Unterstützung bleibt vorerst dort.
- Klicke in der CurseForge-App mit der rechten Maustaste auf QuestTogether und wähle "Release Type" → "Beta". Aktualisiere danach das Addon und gib im Spiel /reload ein.
- Lass die Gamepad UI von WoW Forever eingeschaltet und probiere die Beta aus. Sag uns gern, was gut funktioniert und wo es noch hakt. So hilfst du uns bei der Vorbereitung der stabilen Version.

## 9.1.0-beta.1

Diese Beta bringt die native Gamepad-Bedienung von WoW Forever zu QuestTogether. Die Erprobung im Spiel läuft noch.

### Native Gamepad-Bedienung

- Benötigt die Gamepad-Oberfläche von Forever 1.60.1, Build 70888 oder 70938. „Native Gamepad-Navigation aktivieren“ ist in den allgemeinen QT-Einstellungen standardmäßig eingeschaltet. Andere Clients behalten ihre Maus- und Tastaturbedienung.
- Das Gruppenquestlog unterstützt Auswahl, automatisches Scrollen und Zurück. Aktionsmenüs und Auswahllisten nutzen Steuerelemente im vertrauten Blizzard-Stil. Eingehende Anfragen übernehmen nicht automatisch den Eingabefokus.

### Gruppenquestlog öffnen

- Bei der Standardbelegung legt QT ein Makro mit Questbuch-Symbol auf LT + RT + Steuerkreuz oben auf der normalen Aktionsseite 1, sofern der Platz frei ist. Vorhandene Aktionen bleiben erhalten; das Makro lässt sich im Aktionsleisten-Editor verschieben oder entfernen.
- Wird nur die Aktion entfernt, setzt QT sie nicht zurück. Wird das Makro selbst gelöscht, kann QT es neu anlegen und wieder auf den freien Standardplatz setzen. „QuestTogether-Menü öffnen“ lässt sich in WoWs Tastenbelegung zuweisen; es hat keine Standardtaste und bietet Kontextaktionen sowie „Offene Anfragen“.

### Quests und Karte

- Wenn du in Blizzards Zielverfolgung eine Quest mit dem Controller auswählst, zeigt die Gruppen-Zielverfolgung sie wie beim Darüberfahren mit der Maus an. Questfokus und Fokusfolgen ändern sich dabei nicht; die bestehenden Anzeige- und Tooltip-Einstellungen gelten weiterhin.
- Das Kartenfadenkreuz zeigt Tooltips für QT-Spieler und zusammengefasste Markierungen; QT liegt dabei über einem überlappenden Questtooltip. Automatische Kartenmenüs per A sind noch ein privater Versuch und nicht Teil dieser Beta. A behält seine Kartenfunktion. Die Kartensteuerung kann auch selbst zugewiesene QT-Menükombinationen abfangen.
- Auf unterstützten Builds kann QT die Gruppenmarkierungen der Weltkarte samt VIP- und Entwicklersymbolen darstellen. Ohne QT-Kartenanzeigen erscheinen wieder Blizzards Gruppenmarkierungen. Die Minikarte bleibt unverändert.

### Hinweise zum Betatest

- Der PQL-Startknopf, die grundlegende Navigation, kompakte Menüs und Auswahllisten sowie das Kartenfadenkreuz wurden im Spiel bestätigt. Weitere Tests für Gruppen-Zielverfolgung, Einstellungen, Fensterwechsel, erneutes Verbinden des Controllers, Kampf und volle Karten stehen aus. Bitte melde Probleme mit Schritten zum Nachstellen, Client-Build und dem Bericht aus /qt diagnostics.

## 9.0.14

Die QT-Kanäle bleiben wieder hinter euren normalen Chatkanälen.

### Chatkanäle

- Ein Fehler wurde behoben, durch den die versteckten QT-Kanäle vor Allgemein und anderen Chatkanälen stehen bleiben konnten.
- Der globale Kanal zur Spielersuche heißt jetzt QuestTogether.

## 9.0.13

QuestTogether hält seine Kanäle wieder am Ende der Liste und bewahrt dabei deine Chateinstellungen.

### Chatkanäle

- Die ausgeblendeten Kanäle, über die QuestTogether andere Spieler findet, werden wieder hinter die normalen Chatkanäle verschoben. Farben und Einstellungen bleiben beim jeweiligen Kanal; jedes Chatfenster merkt sich weiterhin denselben Kanal zum Schreiben.
- Während du tippst, die Kanaleinstellungen geöffnet hast oder das Spiel Änderungen einschränkt, wartet die Umsortierung. Bei einem unerwarteten Problem wird sie bis zum Neuladen der Oberfläche ausgesetzt.

## 9.0.12

Deine Chatkanäle bleiben in ihrer gewohnten Reihenfolge.

### Reihenfolge der Chatkanäle

- QuestTogether verschiebt seine ausgeblendeten Kanäle nicht mehr automatisch ans Ende der Kanalliste. Dadurch ändert QT keine Kanalnummern mehr und verhindert, dass Chatfarben durcheinandergeraten oder Nachrichten im falschen Kanal landen.
- Bereits veränderte Farben oder Sendeziele werden durch das Update nicht zurückgesetzt. Falls du betroffen bist, wähle den gewünschten Chatkanal erneut aus und stelle seine Farbe in den Chateinstellungen von WoW wieder ein.

## 9.0.11

Dieser Patch verbessert den Questvergleich deiner Gruppe, behebt ein Kartenproblem und verringert den laufenden Aufwand des Addons.

### Korrekturen für Gruppe und Karte

- „Teilen anfordern“ prüft jetzt das ausgewählte Gruppenmitglied korrekt, auch wenn mehrere Spieler dieselbe Quest haben oder Filter im Gruppenquestlog aktiv sind.
- Eingeklappte Spielerspalten bleiben beim Aktualisieren und bei Änderungen an der Gruppe eingeklappt, solange die jeweiligen Spieler weiterhin zur Gruppe gehören.
- Gruppenquestlog und Gruppen-Zielverfolgung bereinigen die Darstellung empfangener Questnamen und Zieltexte, ohne die empfangenen Daten zu verändern.
- Veraltete Schaltflächen zum Anvisieren auf der Karte werden bei wechselnden Oberflächenbeschränkungen entfernt, sobald WoW dies erlaubt. Das geschützte Ausblenden im Kampf bleibt erhalten.

### Leistung

- Die Spielermarkierungen auf der Minikarte benötigen weniger wiederholte Prüfungen und Anzeigeänderungen. Unveränderte Positionsdaten naher Spieler und ihre Koordinatenumrechnungen werden wiederverwendet.
- Beim Austausch der Gruppenquestlisten werden kurzzeitig gemeinsame Zwischenergebnisse genutzt und bei Queständerungen verworfen. Manuelles Aktualisieren liest den aktuellen Stand neu ein; Questziele werden weiterhin frisch abgefragt.

### Tests im Spiel

- Die Tests werden erst bei Bedarf über das mitgelieferte optionale Addon QuestTogether Tests geladen. Dadurch belegt QuestTogether beim normalen Spielen weniger Arbeitsspeicher. Für /qt test muss QuestTogether Tests aktiviert sein; zum Spielen wird es nicht benötigt.

## 9.0.10

Flüssigere Tooltips auf der Weltkarte.

### Leistung auf der Weltkarte

- Weniger FPS-Einbrüche beim Überfahren von Spielermarkierungen auf der Weltkarte, besonders bei zusammengefassten Markierungen und Tooltips mit mehreren Gruppenmitgliedern. Die angezeigten Spielerinformationen werden weiterhin aktualisiert, solange der Tooltip geöffnet ist.

## 9.0.9

Dieser Patch verbessert die Spielersuche und behebt weitere störende Chatmeldungen.

### Spielersuche und Chatmeldungen

- Ein weiterer Fehler wurde behoben, durch den fehlgeschlagene Hintergrundanfragen als Flüsterfehlermeldungen im Chat erscheinen konnten. Fehler beim Versenden deiner eigenen Flüsternachrichten bleiben sichtbar.
- Die Wartezeit nach einem fehlgeschlagenen Kontaktversuch bleibt auch nach einem Gebietswechsel oder dem Neuladen der Benutzeroberfläche erhalten. Veraltete Hinweise führen nicht mehr zu ständigen neuen Versuchen. Funktionierende Verbindungen bleiben bestehen, bis ein Ersatz antwortet.
- Lassen sich die Fehlermeldungen von Hintergrundanfragen nicht sicher zuordnen und ausblenden, pausiert QT diese Anfragen. Die Diagnose unterscheidet nun tatsächlich ausgeblendete Meldungen von solchen, die wegen möglicher eigener Flüsternachrichten sichtbar bleiben.

## 9.0.8

Dieser Patch behebt einen Fehler beim Laden von Gruppendaten.

### Fehlerbehebungen

- Ein mit 9.0.7 eingeführter Fehler konnte beim Zusammenschließen mit anderen QuestTogether-Nutzern auftreten und das Laden der Questdaten verhindern. Die Questdaten der Gruppe werden jetzt wieder ohne diesen Fehler geladen.

## 9.0.7

Dieser Patch verbessert die Hintergrundkommunikation, Phasenhinweise und das Verhalten beim Profilwechsel.

### Kommunikation

- Weitere Fälle unerwünschter „Spieler nicht gefunden“-Meldungen durch QTs Hintergrundflüstern wurden behoben. Das betrifft auch verspätete Meldungen nach einem Gebietswechsel oder nach dem Aus- und Einschalten des Addons. Fehlermeldungen zu deinen eigenen Flüsternachrichten bleiben erhalten.
- Meldet WoW einen Spieler als offline, pausiert QT weitere Versuche und verwirft wartende Sendungen. Unterschiedliche Groß- und Kleinschreibung derselben vollständigen Spieleradresse umgeht diese Wartezeit nicht mehr.
- /qt diagnostics liefert zusätzliche Hinweise zur Fehlersuche bei Hintergrundflüstern. Die neuen Diagnosezähler enthalten weder Spielernamen noch Nachrichteninhalte.

### Karten und Profile

- Bei aktivierter Option „Andere Layer erkennen“ haben eindeutige Phasenangaben von WoW jetzt Vorrang. Der Spielertooltip unterscheidet die bestätigte „Andere Phase“ von der Schätzung „Vermutlich anderer Layer (experimentell)“. Einen Spieler nicht zu sehen oder nicht anvisieren zu können, reicht dafür allein nicht aus.
- Die Klickfläche zum Anvisieren eines Spielers auf der Minikarte folgt jetzt seiner Markierung oder seinem Menü. Klicks auf darüberliegende Fenster werden dadurch nicht mehr abgefangen.
- Beim Profilwechsel werden ausstehende Questvergleiche und verzögerte lokalisierte Ankündigungen des bisherigen Profils verworfen. Verspätete Ergebnisse erscheinen nicht im neuen Profil und aktualisieren es auch nicht.

## 9.0.6

Die Kartenlegende erklärt jetzt auch die VIP- und Entwicklersymbole.

### Kartenlegende

- Wenn du mit der Maus über die QT-Schaltfläche auf der Weltkarte fährst, zeigt die Legende auch den VIP-Stern und das Entwicklerzahnrad mit den passenden QT-Logos.

## 9.0.5

Passe den QuestTogether-Zusatz in Spielertooltips an. Außerdem wurden mehrere Ursachen störender Flüster-Fehlermeldungen behoben.

### QuestTogether im Spielertooltip

- Unter Spieler-Namensplaketten > Spielertooltips > QuestTogether-Tooltip bestimmst du, bei wem der Zusatz erscheint. Standard ist „Bei Freunden ausblenden“. Du kannst ihn bei allen anzeigen oder bei Freunden, Gruppenmitgliedern, Freunden und Gruppenmitgliedern oder allen ausblenden.
- Die Auswahl gilt für den gesamten QT-Zusatz unter dem normalen Spielertooltip: Logo, QT-Kennzeichnung, Status „Suche nach Questpartnern“ und private Notizen. Bei deinem eigenen Charakter bleibt dieser Zusatz immer ausgeblendet.
- Gespeicherte Notizen und deine Freigabeeinstellungen bleiben unverändert.

### Fehlermeldungen beim Flüstern

- Mehrere Fälle behoben, in denen versteckte Addon-Flüsternachrichten von QT „Spieler nicht gefunden“-Meldungen im Chat auslösten, auch verspätet oder nach einer Antwort. Fehler deiner normalen Flüsternachrichten bleiben bei unklarer Zuordnung sichtbar.

## 9.0.4

Dieses Update verbessert die Suche nach anderen QT-Spielern, den Datenaustausch und die Versionsangaben auf der Karte.

### Spielersuche und Datenaustausch

- QT knüpft schneller neue Verbindungen, solange noch wenige bestehen und im Hintergrund Kapazität frei ist. Verbindungsprobleme beim Start wurden behoben.
- Aktualisierte Clients können öffentliche Updates gemeinsam weitergeben und doppelte Übertragungen vermeiden. Bereits geprüfte Daten stehen auch neu hinzukommenden Empfängern zur Verfügung; ausstehende Anfragen und unterbrochene Weiterleitungen werden zuverlässiger erneut versucht.
- Gruppen- und private Daten behalten Vorrang. Die gesamten Sendelimits bleiben gleich; deine Freigabeeinstellungen, die Prüfung der Datenherkunft und das Zurückziehen von Freigaben werden weiterhin berücksichtigt.
- Frühere Versionen der Reihe 9.0.x bleiben kompatibel. Je mehr Spieler aktualisieren, desto stärker wirkt die gemeinsame Weitergabe. QT findet Spieler weiterhin nach und nach; es werden nicht zwangsläufig alle angezeigt.

### Versionsangaben in Karten-Tooltips

- Öffentliche Positionsupdates enthalten jetzt auch die Addon-Version. QT erfährt sie außerdem beim bestätigten Verbindungsaufbau, sodass sie im Karten-Tooltip seltener bis zum Eintreffen weiterer Spielerangaben fehlt.
- Noch gültige Versionsangaben bleiben zusammen mit gespeicherten Kartenpositionen auch nach dem Neuladen der Benutzeroberfläche erhalten. Verspätete Daten können veraltete Angaben nicht wieder aktuell erscheinen lassen.

## 9.0.3

Verbesserungen bei der Spielersuche, der Gruppenchat-Erinnerung und der Kartennavigation.

### Spielersuche und Verbindungen

- QT findet mögliche Kontakte jetzt auch über Freunde, die gerade online sind, kompatible WoW-Charaktere von Battle.net-Freunden, Absender im Spielchat und sichtbare freundliche Spieler. Ein bekannter Name allein erzeugt keine Kartenmarkierung; deine Freigabe- und Anzeigeeinstellungen bleiben bestehen.
- Bereits kontaktierte Spieler kommen bei erneuten Verbindungsversuchen fairer zum Zug, auch wenn laufend neue Spieler entdeckt werden.
- Bei ausgelasteten Empfängern können Verbindungsanfragen begrenzt warten und später erneut versucht werden. Beide Spieler sollten QT aktualisieren. Die bisherigen Limits gelten weiterhin; Verbindungen entstehen nicht unbedingt sofort.
- Die Diagnose unterscheidet deutlicher zwischen ausgelasteten Empfängern, fehlender eigener Verbindungskapazität, Sendefehlern, nicht verfügbaren Spielern und Zeitüberschreitungen.

### Gruppenchat-Erinnerung

- „Aktiviert lassen“ speichert „Nicht erneut erinnern“ jetzt auch dann für dein Profil, wenn QT während des Klicks ein Gruppenmitglied erkennt. Der Hinweis erscheint danach auch beim Beitritt weiterer Gruppenmitglieder nicht erneut.
- Beim Aktualisieren der Mitgliederliste im geöffneten Hinweis bleibt das Häkchen erhalten. Neue Hinweise, andere Profile und Vorschauen übernehmen keine unbestätigte Auswahl.

### Kartennavigation

- Die Karten- und Questlog-Navigation wurde angepasst, um Fehler durch blockierte Aktionen beim späteren Öffnen der Karte im Kampf zu verringern.

## 9.0.2

Dieses Update behebt ausbleibende Antworten auf Rundfragen mit /qt ping und berücksichtigt weiterhin deine Diagnoseeinstellungen.

### Ping-Diagnose

- Spieler, die Diagnosedaten freigeben, können nun wieder auf Rundfragen mit /qt ping antworten.
- Auch mit deaktivierter Diagnosefreigabe können Spieler diese geprüften Anfragen weiterleiten, ohne selbst zu antworten. Schaltest du die Freigabe während der Prüfung einer Anfrage aus, wird deine Antwort verworfen – auch wenn du die Freigabe danach wieder einschaltest.
- Auch die antwortenden Spieler müssen auf Version 9.0.2 aktualisieren. Es genügt nicht, wenn nur der Entwickler, der den Befehl ausführt, das Update installiert.

## 9.0.1

Dieses Update verringert Fehlermeldungen durch Hintergrundnachrichten und korrigiert Quest-Tooltips sowie Rückmeldungen beim Teilen von Quests.

### Kommunikation im Hintergrund

- QuestTogether blendet „Spieler nicht gefunden“-Meldungen aus, die seinen Hintergrundnachrichten zugeordnet werden können. Ausstehende Nachrichten an diesen Spieler werden verworfen und weitere Versuche kurz ausgesetzt. Zuletzt bekannte Questdaten bleiben erhalten; Fehler werden weiterhin in der Diagnose erfasst.
- Kann eine Meldung auch von einer selbst gesendeten Flüsternachricht stammen, bleibt sie sichtbar.

### Quest-Tooltips

- „Blizzards Quest-Tooltip ausblenden“ ist für neue Profile und nach dem Zurücksetzen des Tracker-Layouts standardmäßig aktiviert. Bereits gewählte Einstellungen bleiben erhalten.
- Blizzards Quest-Tooltip wird nur ausgeblendet, wenn die Gruppen-Zielverfolgung sichtbar ist und dieselbe Quest unter dem Mauszeiger anzeigt. Bei ausgeblendeter Zielverfolgung oder im Bearbeitungsmodus sowie für andere Tooltips greift dies nicht.

### Quests teilen

- Ein Fehler wurde behoben, durch den QuestTogether Blizzards Rückmeldungen zum Teilen von Quests nicht korrekt empfing.

## 9.0.0

QuestTogether stellt seine Kommunikation um. Damit ihr weiterhin QT-Daten austauschen könnt, müssen alle Beteiligten das Addon aktualisieren.

### Gemeinsam aktualisieren

- Ältere QuestTogether-Versionen können mit dieser Version keine Daten austauschen. Eure Einstellungen, Profile, VIP-Freischaltungen und Einstellungen zum Folgen eines Questfokus bleiben erhalten.

### So findet QT andere Spieler

- Die Mitgliederlisten der Chatkanäle dienen QT nur noch dazu, andere Spieler zu finden. Addon-Daten werden über Flüsternachrichten und Gruppenkanäle übertragen, nicht mehr über benutzerdefinierte Chatkanäle.
- Andere QT-Spieler können öffentliche Meldungen weiterleiten; ihre Herkunft wird vor der Verwendung geprüft. Vorrang haben euer aktuelles Gebiet und das auf der Karte betrachtete Gebiet. Das Netz baut sich nach und nach auf und erreicht möglicherweise nicht jeden Spieler.

### Freigaben und Übertragung

- Gruppenquestlogs, Questziele, Questfokus, Wegpunkte und private Antworten werden weiterhin direkt übertragen. Diagnosedaten erhält nur der verifizierte Entwickler, sofern ihr sie freigebt. Eure Freigabeeinstellungen gelten unverändert.
- QT begrenzt den Datenverkehr im Hintergrund, damit Platz für Gruppenaktualisierungen bleibt. Verbindungsprüfung und Wiederherstellung wurden verbessert; Verzögerungen oder ausbleibende Übertragungen sind dennoch möglich.

### Gruppen-Zielverfolgung

- Charakterfenster, Taschen und Gegenstands-Tooltips verdecken nun die Gruppen-Zielverfolgung, statt von ihr überlagert zu werden. Das Andocken an Blizzards Quest-Tooltip bleibt erhalten.

## 8.4.0

Wähle, wann deine eigene Chatblase erscheint, passe QT-Hinweistöne an und behalte den Questfokus deiner Gruppe leichter im Blick.

### Deine eigene Chatblase

- Unter „Wo ankündigen“ bietet „Meine Chatblase“ jetzt „Immer anzeigen“, „Nur solo anzeigen“ und „Immer ausblenden“. Ist „Chatblasen anzeigen“ ausgeschaltet, bleibt die Auswahl sichtbar, ist aber deaktiviert. Deine bisherige Einstellung wird übernommen.
- „Nur solo anzeigen“ blendet deine laufende Blase sofort aus, sobald du einer Gruppe, einem Schlachtzug oder einer Instanzgruppe beitrittst. Nach dem Verlassen können neue Blasen erscheinen. Die Auswahl betrifft nur deine Anzeige; Blasen anderer Spieler, Chatprotokolle und gesendete Ankündigungen bleiben unverändert.

### Eigene QT-Hinweistöne

- Sechs eigens für QT erstellte Klänge stehen zur Auswahl. Standardmäßig sind dezente Töne für Anfragen und Bestätigungsdialoge sowie für automatische Questfokuswechsel beim Folgen eines Mitspielers aktiv. Alle anderen Ereignistöne sind zunächst ausgeschaltet.
- Unter „Audio“ kannst du QT-Sounds insgesamt ein- oder ausschalten und ihre Gesamtlautstärke regeln. Für jedes Ereignis gibt es einen Schalter, Klangauswahl, Lautstärke und Hörprobe. Außerdem kannst du Töne im Kampf stummschalten, einen Mindestabstand festlegen oder die Audiostandards wiederherstellen. WoWs Einstellungen für Soundeffekte gelten weiterhin.
- Zusätzliche Töne lassen sich für Gruppenwegpunkte, abgabebereite und abgegebene Gruppenquests, Fortschritte bei Gruppenzielen, eingehenden QT-Chat und Ergebnisse beim Teilen von Quests aktivieren.

### Gruppen-Zielverfolgung am Tooltip

- Ist das Einrasten an Blizzards Zielverfolgung aktiv, kann die Gruppen-Zielverfolgung beim Überfahren einer Quest an deren sichtbarem Blizzard-Tooltip andocken. Unter „Gruppen & Teilen“ und im Bearbeitungsmodus der Gruppen-Zielverfolgung bietet „Position am Tooltip“ die Auswahl „Oben“ (Standard), „Unten“ und „Seitlich“. Die normale Position der fokussierten Ansicht wird getrennt davon verwendet.
- Fehlt Platz auf der gewählten Seite, nutzt QT eine andere Seite. Verlässt der Mauszeiger die Quest, kehrt die Anzeige an ihren üblichen Platz zurück. „Blizzards Quest-Tooltip ausblenden“ ist zunächst ausgeschaltet und betrifft nur den passenden Tooltip zur Quest unter dem Mauszeiger, während die Gruppen-Zielverfolgung sichtbar ist.

### Erkennen, wer welchem Questfokus folgt

- Ein limettengrüner Ring markiert den Mitspieler, dessen Questfokus du folgst. Ein Kettensymbol zeigt, wer deinem Questfokus folgt; beim Überfahren erhältst du eine Erklärung.
- Fokuspunkte, Ringe und Symbole werden vom Gruppenquestlog und anderen Fenstern verdeckt, statt durch sie hindurch sichtbar zu bleiben.

### QT in kompatiblen Symbolleisten

- Symbolleisten-Addons wie Bazooka können einen QT-Starter anzeigen, wenn ein anderes installiertes Addon LibDataBroker bereitstellt. QT bringt diese Bibliothek nicht mit und benötigt sie nicht. Der Starter funktioniert unabhängig von der Sichtbarkeit der Minikartenschaltfläche.
- Unter „Allgemein“ kannst du die Data-Broker-Aktionen für Links- und Rechtsklick wählen. Standardmäßig öffnen sie das Gruppenquestlog und das QT-Menü. Außerdem stehen das Umschalten der Suche nach Questpartnern, die Einstellungen oder keine Aktion zur Wahl.

### Weniger abgewiesene Kanalnachrichten

- Weist ein von QT verwendeter benutzerdefinierter Kanal Nachrichten ab, wartet QT vor neuen Versuchen auf diesem Kanal zunehmend länger: zunächst etwa 5 Sekunden, höchstens 120 Sekunden. Gruppenchat, Flüsternachrichten und andere funktionierende Kanäle können weiter genutzt werden.
- QT vermeidet dabei, alte Nachrichten anzusammeln und später gesammelt zu senden, und versucht nach der Pause wieder aktuelle Nachrichten. Das verringert wiederholte Abweisungen, hebt aber keine Serverbeschränkungen auf und garantiert keine Zustellung.

## 8.3.1

Das Gruppenquestlog lässt sich jetzt zuverlässiger aktualisieren.

### Aktualisierung des Gruppenquestlogs

- „Aktualisieren“ fordert eine neue Questliste an, auch wenn eine ältere Anfrage festhängt oder noch weitere Questdaten geladen werden.
- Wenn die Spielmeldung bestätigt, dass ein Gruppenmitglied eine geteilte Quest angenommen hat oder sie bereits besitzt, wird dessen Questliste automatisch neu angefordert.
- Verspätete Antworten können neuere Angaben zu Quests und Zielen nicht mehr überschreiben. Bereits erfasster Zielfortschritt bleibt erhalten, wenn sich die Questübersicht nicht geändert hat.

## 8.3.0

Questfokus im Blick, leichteres Folgen und übersichtlichere Questfenster und Namensplaketten.

### Questfokus in der Gruppe

- In Gruppen mit bis zu fünf Spielern zeigen größere Punkte in Klassenfarben links neben Blizzards Questfokus-Schaltfläche, wer welche Quest ausgewählt hat. Beim Darüberfahren erscheint der Name. Die Punkte mehrerer Spieler mit derselben Quest stehen nebeneinander; ein weißer Rand kennzeichnet den Spieler, dessen Questfokus du folgst, ohne seine Klassenfarbe zu verdecken.
- Ein Linksklick auf einen Punkt fragt standardmäßig nach, bevor du dem Questfokus folgst. Mit „Nicht erneut fragen“ überspringst du künftige Nachfragen in deinem aktuellen QT-Profil.
- Wählst du beim Folgen selbst eine andere Quest aus, bleibt sie während der Nachfrage zum Beenden ausgewählt. Bestätigen beendet das Folgen und behält deine Auswahl. Abbrechen, Schließen oder Escape stellt den neuesten Questfokus des anderen Spielers wieder her, sofern du die Quest ebenfalls hast.

### Questfenster und Namensplaketten

- Das Gruppenquestlog sortiert beim Scrollen nicht mehr ständig neu, wenn abgeschlossene Quests aus dem sichtbaren Bereich verschwinden. Neue Questdaten können die Reihenfolge weiterhin ändern.
- Die Gruppen-Zielverfolgung liegt jetzt über Blizzards Quest-Tooltips.
- Quest- und QT-Spielersymbole auf Namensplaketten sitzen besser: Rechts verdecken sie nicht mehr die Stufenanzeige von Forever, und oben haben sie etwas mehr Abstand zum Namen. Vorangestellte Symbole richten sich bei zentrierten oder rechtsbündigen Namen am sichtbaren Text aus.

## 8.2.1

Questdaten der Gruppe werden jetzt auch im Hintergrund aktualisiert. Neue Anzeigen machen Questfokus und Status leichter erkennbar.

### Questdaten der Gruppe

- In Gruppen mit bis zu fünf Spielern aktualisiert QT Questlisten und Ziele auch dann, wenn das Gruppenquestlog geschlossen und die Gruppen-Zielverfolgung ausgeblendet ist. Die Daten erscheinen nach und nach; Verzögerungen bei der Nachrichtenübertragung im Spiel bleiben möglich.
- Ihr müsst den Mauszeiger nicht mehr auf einer Quest lassen, bis die Gruppendaten geladen sind. Die Abfrage läuft weiter, und bereits empfangener Fortschritt bleibt beim erneuten Anzeigen verfügbar.

### Questfokus und Status

- Punkte in Klassenfarben neben den Questtiteln in Blizzards Zielverfolgung zeigen, welche Quests eure Gruppenmitglieder im Fokus haben. Das funktioniert unabhängig davon, ob ihr jemandem folgt.
- In der Gruppen-Zielverfolgung zeigen Symbole bei jedem Spieler, ob eine Quest aktiv, zur Abgabe bereit oder bereits abgeschlossen ist. Für ausstehende und unbekannte Daten gibt es eigene Anzeigen. Ein bekannter Abgabestatus bleibt sichtbar, während Zieldetails nachgeladen werden.
- Im Modus „Fokus und Mauszeiger“ verschwindet die fokussierte Quest nicht mehr, nur weil sich davon unabhängige Wegpunktdaten nicht auslesen lassen.

## 8.2.0

Du folgst dem Questfokus deines Gruppenmitglieds weiter, auch wenn dir die passende Quest noch fehlt.

### Beim Folgen auf gemeinsame Quests warten

- Mit „Questfokus folgen“ kannst du einem Gruppenmitglied auch ohne gemeinsame Quest folgen. Ihr benötigt beide QT, und das Gruppenmitglied muss seinen Questfokus teilen.
- Fehlt dir die aktive Quest des Gruppenmitglieds, bleibt das Folgen nun bestehen. Das Gruppenquestlog zeigt „Warte auf eine gemeinsame Quest“, deine aktuelle Navigation bleibt erhalten und der bisherige Hinweisdialog entfällt.
- Sobald das Gruppenmitglied eine Quest auswählt, die du ebenfalls hast, oder du seine bereits ausgewählte Quest annimmst, wird der Questfokus automatisch wieder synchronisiert. Du musst „Questfokus folgen“ nicht erneut auswählen.
- Automatische Fokuswechsel beim Annehmen oder Abgeben von Quests beenden das Folgen während der Wartezeit nicht. Wie bisher merkt sich QT das gefolgte Gruppenmitglied pro Charakter über das Neuladen der Benutzeroberfläche hinweg und wartet danach auf aktuelle Gruppendaten.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v8.2.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tipp: Öffne /qt pql, dann das Spielermenü eines Gruppenmitglieds und wähle „Questfokus folgen“. Mit „Nicht mehr folgen“ beendest du das Folgen.

## 8.1.2

QuestTogether protokolliert Kommunikationsfehler jetzt nur noch intern.

### Weniger störende Fehlermeldungen

- Wenn der Server eine Kanalaktion ablehnt oder eine Addon-Nachricht nicht gesendet werden kann, löst QT dafür keine Meldung mehr in BugSack oder der globalen Fehleranzeige von WoW aus.
- Im QT-Debugprotokoll und unter /qt diagnostics bleiben die Fehler nachvollziehbar. Die bisherigen Zähler und die Begrenzung wiederholter Einträge bleiben erhalten.

## 8.1.1

Probleme bei der Kommunikation über Kanäle lassen sich jetzt besser nachvollziehen.

### Fehlermeldungen zur Kommunikation

- Lehnt der Server eine Aktion in einem QuestTogether-Kanal ab, wird das nun im QT-Debugprotokoll und in Fehler-Addons wie BugSack erfasst. Das gilt auch dann, wenn der Sendeversuch zunächst als erfolgreich gemeldet wurde.
- Wiederholte Fehlermeldungen werden begrenzt, damit sie das Protokoll nicht überfluten. Unter /qt diagnostics werden weiterhin alle erkannten Ablehnungen gezählt.
- Der Patch verbessert die Fehlererfassung. Eine vom Server blockierte Kommunikation wird dadurch nicht wiederhergestellt.

## 8.1.0

Dieses Update behebt Fehler beim Austausch von Gruppendaten. Bitte beachte zuerst den Hinweis zu den aktuellen Nachrichtenproblemen auf WoW Forever.

### Aktuelle Nachrichtenprobleme auf WoW Forever

- Dem Entwickler ist bekannt, dass Addon-Nachrichten seit dem Start von Forever verspätet oder gar nicht ankommen. Dadurch können Spieler auf der Karte und Ankündigungen fehlen oder Gruppendaten beim Laden hängen bleiben.
- Eine hohe Belastung der Blizzard-Server wird als möglicher Mitverursacher vermutet. Die Diagnosedaten belegen jedoch nicht, dass Überlastung hinter jedem Vorfall steckt.
- Dieses Update behebt nachgewiesene Fehler in QuestTogether. Es kann die Zustellung über Blizzards Nachrichtendienst nicht garantieren.

### Questdaten in der Gruppe

- Gruppenquestlog und Gruppen-Zielverfolgung nutzen für Anfragen und Antworten zwischen Gruppenmitgliedern jetzt den jeweiligen Gruppen-, Schlachtzugs- oder Instanzkanal. Vergleiche mit Spielern außerhalb der Gruppe laufen weiterhin über Flüsternachrichten.
- Damit beide Richtungen den Gruppenkanal nutzen, müssen alle beteiligten Spieler aktualisieren. Ältere Versionen bleiben kompatibel, können aber noch per Flüsternachricht antworten.
- Wird das Senden einer Anfrage eindeutig abgelehnt, endet das Warten jetzt sofort, statt die Ladeanzeige bis zum langen Zeitlimit stehen zu lassen.
- Wenn du den Mauszeiger von einer Quest weg oder auf eine andere bewegst, werden nicht mehr benötigte Antwortübertragungen freigegeben. Alte, zurückgehaltene Datenstände können so keine Antwortplätze mehr belegen und spätere Anfragen blockieren.

### Diagnose der Verbindung

- Eindeutige Fehler beim Senden über WoW werden jetzt an die Lua-Fehlerbehandlung gemeldet und damit auch für Fehlerfänger-Addons sichtbar. QT hält sie außerdem in seinen Diagnosedaten und im Debugprotokoll fest; identische Meldungen werden begrenzt. Normale Drosselung und uneindeutige Sendeergebnisse gelten dabei nicht als harte Fehler.
- Falls Daten weiter beim Laden hängen bleiben, liefert /qt diagnostics dem Entwickler genauere Angaben zum verwendeten Kanal, zum Sendeergebnis und zu ausstehenden Anfragen.

## 8.0.6

Die Gruppen-Zielverfolgung verwendet jetzt standardmäßig „Quest unter dem Mauszeiger“.

### Gruppen-Zielverfolgung

- Ist noch kein Anzeigemodus gespeichert, wird nur die Quest angezeigt, über der sich der Mauszeiger in Blizzards Zielverfolgung befindet. Die Einstellung zum Ausblenden beim Solospiel gilt weiterhin.
- Auch beim Zurücksetzen auf die Standardwerte wird „Quest unter dem Mauszeiger“ gewählt.
- Gespeicherte Anzeigemodi bleiben erhalten. Alle vier Modi stehen weiterhin zur Auswahl.

## 8.0.5

Ruhigere Punkte auf der Minikarte und besser lesbare Spieler-Tooltips.

### Kartenmarkierungen und Spieler-Tooltips

- Die Spielerpunkte auf der Minikarte bewegen sich flüssiger mit, wenn du läufst oder dich drehst. Punkte von Spielern, die stillstehen, springen dadurch weniger hin und her.
- Auf Weltkarte und Minikarte bleiben Tooltips an ihrer Position lesbar, solange du den Mauszeiger stillhältst, auch wenn sich die Spielerpunkte weiterbewegen. Zusammengefasste Punkte behalten dabei die anfangs angezeigten Spieler im Tooltip. Bewegst du den Mauszeiger weg, schließt er sich.
- Auch Tooltips einzelner Spieler zeigen Gruppen jetzt mit weißem Rahmen, Gruppensymbol und Gesamtzahl an. Wer allein unterwegs ist, erhält weder einen Gruppenrahmen noch eine zusätzliche Solo-Kennzeichnung.
- Bei Gruppen mit mehr als fünf Spielern zeigt der Tooltip eines Spielers den Gruppenleiter zuerst und danach den Spieler unter dem Mauszeiger. Ist dieser selbst der Leiter, erscheint er nur einmal. Die Gesamtzahl bleibt sichtbar; der betreffende Spieler kann auch bei noch unvollständiger Mitgliederliste angezeigt werden.

## 8.0.4

Markierungen auf der Weltkarte folgen Kartenbewegungen jetzt flüssiger.

### Markierungen auf der Weltkarte

- Spielerpunkte und geteilte Gruppenwegpunkte bewegen sich beim Zoomen mit dem Mausrad und beim Verschieben flüssig mit der Karte.
- Beim Wechsel der Kartenebene werden die Markierungen sofort aktualisiert, auch beim Zurückkehren per Rechtsklick. Punkte aus der vorherigen Zone bleiben nicht stehen.

## 8.0.3

Die Versionshinweise wurden sprachlich überarbeitet. Außerdem haben wir einen fehlenden Eintrag im Versionsverlauf ergänzt.

### Versionshinweise und Versionsverlauf

- Die aktuellen und älteren Versionshinweise wurden in allen zehn unterstützten Sprachen außer Englisch sprachlich überarbeitet, damit sie sich natürlicher lesen und leichter verständlich sind.
- Der bisher fehlende Eintrag zu 7.4.4 ist wieder im Versionsverlauf und in den Änderungsprotokollen enthalten.

## 8.0.2

Kartenpunkte und VIP-Sterne bleiben bei Unterbrechungen zuverlässiger sichtbar.

### Zuverlässigere Spielermarkierungen

- Nach einem Ladebildschirm bleiben die zuvor erkannten VIP-Sterne erhalten. Gleichzeitige VIP-Aktualisierungen blockieren sich nicht mehr gegenseitig.
- Eine Standortmeldung, die vorübergehend keine Koordinaten enthält, lässt einen Kartenpunkt nicht mehr versehentlich verschwinden.
- Der Datenaustausch arbeitet zuverlässiger, wenn der Kanal den Nachrichtenversand drosselt.

## 8.0.1

Das Gruppenquestlog lässt sich direkt per Tastatur bedienen, ohne vorher einen zusätzlichen Knopf anzuklicken.

### Tastaturbedienung im Gruppenquestlog

- Beim Öffnen des Gruppenquestlogs oder beim Anklicken einer Quest erhält die Liste automatisch den Tastaturfokus. Der bisherige Tastaturknopf entfällt. Mit den Pfeiltasten wählst du eine Quest, mit Enter klappst du ihre Ziele auf oder zu.
- Tab wechselt zwischen Liste und Suche. Aus der Liste schließt Escape das Fenster. Ein Klick außerhalb gibt den Tastaturfokus frei; eingehende Questaktualisierungen holen ihn nicht zurück.

## 8.0.0

QuestTogether führt VIP ein: eine dauerhafte kosmetische Auszeichnung für Unterstützer.

### Das VIP-Aussehen

- VIP-Spieler erscheinen auf der Karte als Stern in Klassenfarbe. Im QT-Chat und am Minimapknopf tragen sie ein QT-Logo mit goldenem Stern; ihr individueller Spielertooltip zeigt „QuestTogether VIP“. Die Auszeichnung ist rein kosmetisch und verleiht keinen Entwicklerzugriff.

**Forever**

![Das VIP-Aussehen — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v8.0.0/Media/ReleaseNotes/VIPCosmetics.png)

### So wirst du VIP

- Teile den Downloadlink von QuestTogether mit Freunden, deiner Gilde, in einem passenden Discord oder in sozialen Medien. Mache einen Screenshot deiner abgesendeten Nachricht oder deines veröffentlichten Beitrags, auf dem der QT-Link und der Ort der Veröffentlichung erkennbar sind. Schicke das Bild zur Prüfung per Discord-Direktnachricht an @chevcast. Tritt vorher dem QT-Discord bei oder sende @chevcast eine Freundschaftsanfrage, damit deine Nachricht ankommt. Im VIP-Fenster findest du den kopierbaren Link und die Schritte zur Aktivierung nach der Freigabe.

### Die Auszeichnung aktivieren

- Öffne das VIP-Fenster über das Minimapmenü, die Einstellungen oder /qt vip. Warte zuerst auf die Bestätigung von @chevcast, dass deinem Discord-Konto VIP gewährt wurde. Der Discord-Befehl /qt claim funktioniert erst danach.

Kopiere anschließend deinen Anforderungscode mit Strg+C und sende ihn an @chevcast oder verwende /qt claim auf dem QT-Discord. Den privat erhaltenen Aktivierungscode fügst du ins VIP-Fenster ein und wählst „VIP aktivieren“. Wiederhole die Aktivierung auf Retail beziehungsweise Forever, wenn du die Auszeichnung auch dort nutzen möchtest.

### Dauerhaft und freiwillig sichtbar

- Die Auszeichnung ist an dein Discord-Konto gebunden und gilt für alle Charaktere der jeweiligen Installation. Für Retail und Forever forderst du sie separat an. Mit „Meine VIP-Kosmetik anzeigen“ kannst du die Darstellung abschalten, ohne VIP zu verlieren. Normale, VIP- und Entwickler-Minimapknöpfe haben jetzt goldene Ränder entlang ihrer Symbolform. Das Entwickleraussehen hat Vorrang vor VIP.

## 7.4.4

Neue Funktionen und die dazugehörigen Korrekturen stehen in den Versionshinweisen jetzt gemeinsam auf einer Seite.

### Zusammengehörige Updates gemeinsam lesen

- Das Hinweisfenster beginnt jede Seite mit einer Nebenversion und hängt deren Patches in Reihenfolge darunter an, jeweils mit Versionsnummer und Datum. Die Verlaufsauswahl wechselt zwischen diesen zusammengefassten Seiten.
- Ältere Patchhinweise wurden von wiederholten Funktionsanleitungen, Tipps und Bildern bereinigt und beschreiben nur ihre eigenen Änderungen. Reine Patchupdates öffnen das Fenster weiterhin nicht automatisch. Mit /qt notes kannst du es jederzeit aufrufen.

## 7.4.3

Die Gruppenwerkzeuge haben passendere Namen und leichter erreichbare Einstellungen.

### Quests gemeinsam verfolgen

- Aus der Questverfolgung wird die Gruppen-Zielverfolgung (Party Objective Tracker, POT). Deine bisherigen Anzeigeeinstellungen und die Fensterposition bleiben erhalten.
- /qt pql öffnet das Gruppenquestlog. /qt compare funktioniert weiterhin als Alias; Hilfe und Tipps verwenden jetzt /qt pql.
- „Außerhalb einer Gruppe ausblenden“ findest du sowohl im HUD-Bearbeitungsmodus als auch unter Einstellungen > Gruppen & Teilen > Gruppen-Zielverfolgung. Beide Schalter ändern denselben Wert. Neue Profile und „Standardwerte wiederherstellen“ schalten die Option ein; vorhandene gespeicherte Entscheidungen bleiben erhalten.

## 7.4.2

Die Versionshinweise verwenden zuverlässig darstellbare Trennzeichen.

### Textdarstellung in Versionshinweisen

- Nicht unterstützte Trennzeichen wurden durch einfachen Text ersetzt, damit keine leeren Kästchen mehr erscheinen.

## 7.4.1

Die Gruppen-Zielverfolgung erhält neue Anordnungsoptionen und zeigt unvollständige Einzelschritte korrekt an.

### Zielfortschritt korrigiert

- Unfertige einstufige Ziele in Forever erscheinen nicht mehr fälschlich als 1/1, darunter „Use Walk on Air“. Die Korrektur gilt für Gruppen-Zielverfolgung und Gruppenquestlog.

### Allein ausblenden

- Im HUD-Bearbeitungsmodus kannst du „Außerhalb einer Gruppe ausblenden“ einschalten. Die Option ist zunächst aus. Die Platzierungsvorschau bleibt im Bearbeitungsmodus auch ohne Gruppe verfügbar.

### Größe und Verankerung

- Die Verankerung an Blizzards Zielverfolgung ist standardmäßig aktiv. QT liegt bündig an deren äußerem Rand. Ziehst du das Fenster weg, wird die Verankerung ausgeschaltet und die Größenänderung an den Ecken freigegeben. Erneutes Einschalten setzt die Position zurück. Breite und maximale Höhe lassen sich in beiden Modi per Regler ändern.
- Das Fenster schrumpft auf die benötigte Inhaltshöhe, bis zur eingestellten maximalen Höhe; darüber wird gescrollt. Der neue Standard für die maximale Höhe ist 600. Bereits gespeicherte Größen bleiben erhalten.
- Die klassenfarbigen Spielerbereiche haben konstant 25 % Deckkraft, unabhängig vom Regler für den Fensterhintergrund.

## 7.4.0

Die neue Gruppen-Zielverfolgung hält den Questfortschritt deiner Gruppe direkt auf dem Bildschirm sichtbar.

### Gruppen-Zielverfolgung

- Ein kompaktes Fenster mit Klassenfarben zeigt Zielzähler und Fortschrittsbalken deiner Gruppe. Andere Mitglieder benötigen QuestTogether, um ihren Fortschritt zu teilen.
- Eingehende Gruppenmeldungen aktualisieren die Anzeige sofort, unabhängig von der Anzeige im Chat oder in Blasen. Hat eine Quest keine Zielzähler, erscheint stattdessen ihr Status, etwa die Bereitschaft zur Abgabe.

**Forever**

![Gruppen-Zielverfolgung — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTracker.png)

### Welche Quest angezeigt wird

- Du kannst „Ausgeblendet“, „Fokussierte Quest“, „Quest unter dem Mauszeiger“ oder „Fokus und Mauszeiger“ wählen. Letzteres ist voreingestellt: Das Fenster zeigt die Quest unter dem Mauszeiger in Blizzards Zielverfolgung und kehrt danach zur Fokusquest zurück.
- Ohne passende Quest bleibt das Fenster verborgen. Den Anzeigemodus änderst du im HUD-Bearbeitungsmodus oder unter Einstellungen > Gruppen & Teilen > Gruppen-Zielverfolgung.

**Forever**

![Welche Quest angezeigt wird — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTrackerDisplay.png)

### An deine Oberfläche anpassen

- Wähle die Gruppen-Zielverfolgung im HUD-Bearbeitungsmodus aus, um sie zu verschieben, ihre Größe zu ändern oder die Hintergrunddeckkraft einzustellen. „Änderungen speichern“, „Änderungen verwerfen“ und „Standardwerte wiederherstellen“ berücksichtigen Anzeigemodus und Anordnung.
- Die Spielerbereiche nutzen die verfügbare Breite und lassen sich bei Bedarf scrollen. Helles und dunkles Design werden unterstützt. Auch bei null Hintergrunddeckkraft bleiben der Text lesbar und die Spielerbereiche leicht hinterlegt.

**Forever**

![An deine Oberfläche anpassen — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.4.0/Media/ReleaseNotes/QuestTrackerEditMode.png)

## 7.3.5

Kartenmarkierungen sind klarer lesbar, Spieler leichter zu finden und Gruppenangaben besser auf dem aktuellen Stand.

### Karten und Spielerdaten

- Der Tooltip des QT-Kartenknopfs enthält eine bebilderte Legende der Symbole und Zustände.
- Ein Linksklick auf einen Weltkartenpunkt hebt den Spieler hervor und öffnet die detaillierteste verfügbare Karte seines Standorts. Auf der letzten Kartenebene öffnet Linksklick das Spielermenü; Rechtsklick öffnet es immer.
- Auch „Auf Karte finden“ führt zur detailliertesten verfügbaren Karte. Der grüne Schimmer bleibt beim Kartenwechsel erhalten und endet nach einer Minute, beim Schließen der Karte oder bei der Auswahl eines anderen Spielers.
- Beim Überfahren eines Spielers, einer Punktgruppe oder eines geteilten Wegpunkts werden Karte und unbeteiligte Markierungen abgedunkelt. Die hervorgehobenen Markierungen bleiben hell. Der QT-Knopf dunkelt die Karte beim Überfahren nicht mehr ab.
- Alle Spielerschimmer verwenden denselben Effekt. Spielertooltips und Punktgruppen nutzen aktuellere Mitgliedschaftsdaten und erholen sich besser von verspäteten Anfragen.
- Die Entwicklerdiagnosen wurden verbessert. Diagnosefreigaben und der Schutz nicht öffentlich geteilter Standorte bleiben gewahrt.

## 7.3.4

Spielertooltips zeigen QT-Nutzung schneller an und halten Statushinweise in Mitgliederlisten kompakt.

### Spielertooltips und Chat

- Sobald gültige Standortdaten eines Spielers vorliegen, erscheint sein QT-Symbol in Gruppenlisten – auch nach dem Neuladen.
- Gruppen- und Punktgruppenlisten verwenden kompakte Statussymbole. Erläuterungen zum Entwicklerstatus oder zu einem verborgenen Standort stehen nur beim direkten Überfahren des jeweiligen Spielers. Hinweise auf verborgene Standorte sind weiterhin ausschließlich für den Entwickler sichtbar.
- Meldungen eines bestätigten Entwicklers erhalten ein Schriftrollen-Zahnrad-Symbol. Bei aktiver Partnersuche leuchtet es golden.

## 7.3.3

Die Listen in Punktgruppen-Tooltips kommen mit weniger Zusatztext aus.

### Entwicklersymbol im Tooltip

- In Punktgruppen kennzeichnet nur das klassenfarbige Zahnrad den QuestTogether-Entwickler. Der erläuternde Text bleibt im individuellen Spielertooltip erhalten.

## 7.3.2

Gruppendaten werden auf der Karte einheitlicher verwendet. Auch aus der Weltansicht führen Punktgruppen zur passenden Detailkarte.

### Einheitliche Gruppenangaben und Kartennavigation

- Spielertooltips, Punktgruppen-Tooltips und Gruppenhervorhebung verwenden dieselben bekannten Gruppenangaben. Das vermeidet wiederholtes Laden und widersprüchliche Zuordnungen.
- Neben dem weißen Gruppensymbol steht die Gesamtgröße der Gruppe.
- Auch auf der vollständigen Weltkarte öffnet ein Klick auf eine Punktgruppe nun die detaillierteste Karte mit allen enthaltenen Spielern. Falls nötig, klappt die Gruppe dort anschließend auf.

## 7.3.1

Gruppenzugehörigkeit und ausgeblendete Kartenmarkierungen sind leichter zu erkennen.

### Gruppen und Kartenschalter

- In Tooltips von Punktgruppen stehen Mitglieder derselben bekannten Gruppe gemeinsam in einem weißen Rahmen mit abgerundeten Ecken und Gruppensymbol. Ein einzelner Spieler behält den Gruppenhinweis auch dann, wenn seine Gefährten außerhalb der Punktgruppe sind.
- Der QT-Knopf auf der Weltkarte bleibt beim Ausblenden der Markierungen gut sichtbar und trägt ein rotes X.
- Sind QT-Markierungen ausgeblendet, dunkelt das Überfahren des Knopfs die Karte nicht mehr ab.

## 7.3.0

Volle Karten bleiben übersichtlich, frühere Questgefährten sind leichter wiederzufinden und schnelle Fortschrittsschritte ergeben weniger einzelne Meldungen.

### Spieler auf der Karte finden

- Überlappende Weltkartenpunkte werden zu Gruppen zusammengefasst. Das ist standardmäßig eingeschaltet und lässt sich unter „Spielerstandorte“ deaktivieren.
- Ein Klick auf eine Punktgruppe öffnet die detaillierteste Karte, auf der alle enthaltenen Spieler liegen. Bleibt dort eine Gruppe übrig, klappt sie in einzelne Punkte mit den üblichen Tooltips und Menüs auf. Bei größeren Gruppen blätterst du mit dem Mausrad darüber.
- Der QT-Knopf oben rechts auf der Weltkarte schaltet QT-Spielermarkierungen und geteilte Wegpunkte um. Beim Überfahren wird die Karte dahinter abgedunkelt. Minimap-Markierungen und Standortfreigabe bleiben davon unberührt.
- „Auf Karte finden“ öffnet den zuletzt freigegebenen aktuellen Standort eines Spielers und hebt seinen Punkt hervor.

### Frühere Gefährten wiederfinden

- /qt companions oder das Minimapmenü öffnet eine private Liste früherer Gruppenmitglieder. Ihre Spielermenüs bieten Flüstern, Einladen und private Notizen.
- Die Liste gilt gemeinsam für deine Charaktere auf demselben Client und Realm. Sie speichert höchstens 100 Gefährten für 90 Tage. Einzelne Einträge oder die gesamte Liste kannst du jederzeit löschen.

### Fortschritt und Spielerstatus

- Rasche Änderungen desselben Ziels werden zu einer Meldung mit dem neuesten Stand zusammengefasst. Abgeschlossene Ziele werden weiterhin zügig gemeldet.
- Durch Signatur bestätigte QT-Entwickler erhalten ein Zahnrad in Klassenfarbe und einen Entwicklerhinweis im Tooltip. Die Listen über Punktgruppen verwenden dieselben Klassenfarben, QT-Symbole und Suchstatusanzeigen wie Gruppenlisten.

## 7.2.1

Private Notizen lassen sich angenehmer bearbeiten, und eingeklappte Questspalten zeigen verlässliche Symbole.

### Korrekturen an Notizen und Questspalten

- Der fehlende Textcursor im Notizeditor ist behoben. Der Fokusrahmen ist dezenter.
- Beim Bearbeiten längerer Notizen wurde das Scrollverhalten verbessert.
- Eingeklappte Spalten im Gruppenquestlog verwenden für abgabebereite und abgeschlossene Quests Symbole statt Schriftzeichen, die als leere Kästchen erscheinen konnten.

## 7.2.0

Private Spielernotizen, übersichtlichere Questspalten und hilfreiche Direktlinks ergänzen QuestTogether.

### Private Notizen zu Spielern

- Im QT-Menü eines Spielers kannst du eine persönliche Notiz anlegen, bearbeiten oder löschen. Sie erscheint, wenn du den Spieler überfährst.
- Die Notizen gelten für deine Charaktere gemeinsam und bleiben auf deinem Computer. Sie werden weder anderen Spielern gesendet noch in Diagnosen aufgenommen.

### Mehr Übersicht im Gruppenquestlog

- Klappe einzelne Spielerspalten ein, um Platz zu schaffen. Bei Bedarf kannst du sie jederzeit wieder ausklappen.
- Mit dem Knopf „Tastatur“ aktivierst du die Bedienung per Pfeiltasten. Enter klappt Ziele auf, die Leertaste öffnet Questaktionen. Escape kehrt zur normalen Steuerung zurück.
- Kann das aktualisierte Addon eines Mitspielers dessen Questhistorie bestätigen, unterscheidet QT abgeschlossene von fehlenden Quests. Bei unbekannter Historie bleibt die Angabe „Nicht im Questlog“.
- Verständlichere Erklärungen zeigen, warum eine Teilanfrage nicht möglich war. Spielertooltips enthalten außerdem die jüngsten vom Spiel gemeldeten Ergebnisse des Teilens.

### Tipps und Spielertooltips

- Viele Chat-Tipps enthalten anklickbare Verknüpfungen zum passenden Fenster oder zur Einstellung.
- Beim Überfahren eines entfernten Spielers fordert QT aktuelle Angaben und die vollständige Liste seiner kleinen Gruppe an. Solange du dort verweilst, werden nötige Anfragen wiederholt.

> <img src="https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v7.2.0/Media/QuestTogetherTipIcon.png" width="20" height="20" alt=""> Tipp: Mit /qt tip oder /qt hint erhältst du einen Tipp. Seine anklickbaren Verknüpfungen führen dich direkt zu den passenden QT-Funktionen.

## 7.1.3

QT findet Questtexte in deiner Client-Sprache zuverlässiger, auch wenn die Daten etwas später eintreffen.

### Questtexte zuverlässiger laden

- Questmeldungen, Gruppenquestlog und Hinweise zur Questfolge übernehmen lokal verfügbare Questnamen zuverlässiger.
- Während Namen laden, bleibt die Reihenfolge der Questmeldungen erhalten. Auch das Questdetailfenster erholt sich korrekt, wenn Tooltiptexte verspätet eintreffen.
- Die Verarbeitung von Questnamen anderer Spieler wurde verbessert.

## 7.1.2

Du kannst Starttipps abschalten. Die Hauptseite der Einstellungen ist übersichtlicher geworden.

### Tipps und Einstellungen

- Automatische Tipps lassen sich unter „Allgemein“ auf der QT-Hauptseite ausschalten. /qt tip und /qt hint funktionieren weiterhin.
- Die Hauptseite wurde vereinfacht; zwischen hellem und dunklem Design wählst du jetzt in einem Dropdown.

## 7.1.1

Tipps haben ein besser lesbares Symbol und neue Textfarben.

### Symbol und Farben für Tipps

- Ein QT-Glühbirnensymbol ersetzt das nicht unterstützte Emoji. Die Beschriftung ist golden, der Tipptext cremefarben.

## 7.1.0

Mit kurzen Tipps lernst du weitere Möglichkeiten von QuestTogether kennen.

### Tipps von QuestTogether

- Beim Einloggen oder Neuladen zeigt QT einen Tipp aus einem gemischten Vorrat. Erst wenn alle einmal erschienen sind, beginnt die Auswahl von vorn.

> 💡 Tipp: Mit /qt tip oder /qt hint kannst du dir jederzeit einen weiteren QuestTogether-Tipp anzeigen lassen.

## 7.0.2

Questtexte sind leichter zugänglich; die optionalen Entwicklerdiagnosen arbeiten zuverlässiger.

### Verbesserungen

- Ein neues Questdetailfenster zeigt verfügbare Questtexte an.
- Die optionalen Entwicklerdiagnosen und die Kommunikation wurden verbessert. Deine Einstellung zur Diagnosefreigabe wird berücksichtigt.

## 7.0.1

Die Bedienelemente von QuestTogether passen sich enger an Blizzards aktuelle Oberfläche an.

### Bedienelemente im Blizzard-Stil

- Schieberegler haben Pfeilknöpfe für kleine Anpassungen und zeigen ihren Wert neben der Leiste.
- Kontrollkästchen, Farbfelder, Scrollleisten und Standardknöpfe verwenden Blizzards aktuelles Erscheinungsbild.
- Die Suche im Gruppenquestlog und Debugfenster bietet ein Suchsymbol und einen Knopf zum Leeren.

### Scrollen und Größenänderungen

- Das Scrollverhalten in Einstellungen, Gruppenquestlog, Versionshinweisen und Debugfenster wurde überarbeitet, einschließlich Größenänderungen und Ausrichtung der Questzeilen.
- Beim Schließen eines Fensters enden auch laufende Pfeil- und Ziehaktionen an der nativen Scrollleiste sauber.

## 7.0.0

Für den Start von WoW Forever haben wir die Kommunikation von QuestTogether neu aufgebaut. Diese Hauptversion wechselt das Protokoll; bitte aktualisiert gemeinsam.

### Wichtig: keine Kommunikation mit älteren Versionen

- QuestTogether 7.x kann mit 6.x und älteren Versionen weder Standorte und Questfortschritt noch Gruppenquestlog-Daten oder andere Addon-Nachrichten austauschen. Bitte deine Questpartner deshalb ebenfalls um ein Update.

### Vorbereitung auf den Forever-Start

- Wir nehmen diese größeren, nicht abwärtskompatiblen Änderungen bewusst vor dem Start von WoW Forever vor, um die Kommunikation auf eine verlässlichere Grundlage zu stellen.
- Nach dem Start werden wir stärker auf Abwärtskompatibilität zwischen Addon-Versionen achten und störende gemeinsame Updatepflichten vermeiden. Sollte ein weiterer Protokollbruch nötig werden, kündigen wir ihn klar an.

### Aktuelle Daten dort, wo du hinsiehst

- Dein aktuelles Gebiet und ein länger auf der Karte geöffnetes Gebiet werden bevorzugt aktualisiert. Weiter entfernte Standorte erneuert QT langsamer im Hintergrund.
- Nahe Bewegung verwendet kurze, gezielte Meldungen. Suchanfragen werden zusammengefasst und zeitlich verteilt, damit volle Gebiete weniger Nachrichten auslösen.

### Zuverlässiger Daten austauschen

- Questmeldungen, Gruppenquestlog-Übertragungen, Spielerdetails und Diagnosen nutzen einen gemeinsamen getakteten Versand. Große Antworten lassen so Platz für andere Aktivitäten.
- Fehlende Teile großer Antworten können nachgefordert werden, ohne alles neu zu übertragen. Verspätete Standorte behalten ihr ursprüngliches Alter und überschreiben weder neuere Positionen noch zurückgezogene Freigaben.
- Änderungen der Standortfreigabe entfernen wartende öffentliche Koordinaten. Beim Ausloggen oder vor einem Ladebildschirm versucht QT eine letzte Abmeldung; trifft sie nicht ein, bleibt die Ablaufzeit die Absicherung.

## 6.5.11

Neue Tastenbelegungen öffnen QT-Werkzeuge und schalten die Questpartnersuche direkt um.

### QT-Aktionen einer Taste zuweisen

- Unter Einstellungen > Tastenbelegung erscheint QuestTogether jetzt mit korrekter Überschrift statt HEADER_QUESTTOGETHER.
- Du kannst Tasten für das QT-Menü, das Gruppenquestlog, die Partnersuche, das Beenden der Questfolge, den QT-Chat und die QT-Einstellungen vergeben.
- Deine bisherige Belegung für das Gruppenquestlog bleibt erhalten. Neue Aktionen sind zunächst unbelegt. Die Menütaste funktioniert auch bei ausgeblendetem Minimaplogo.

## 6.5.10

Queststände bleiben besser aktuell. Profilwechsel, Dialoge und Fortschrittsblasen berücksichtigen gespeicherte Einstellungen zuverlässiger.

### Aktualisierungen im Gruppenquestlog

- Bei automatischer Aktualisierung verursachen unveränderte Questlisten weniger Addon-Verkehr. Ein manuelles „Aktualisieren“ fordert weiterhin den vollständigen Stand an.
- Nach Zieländerungen sowie dem Ignorieren und erneuten Zulassen eines Spielers erholen sich Questlisten korrekt, statt alten Fortschritt zu behalten oder dauerhaft zu laden.

### Fenster und Profile

- Beim Wechseln, Kopieren oder Zurücksetzen eines Profils werden dessen Fensteranordnung oder die Standardwerte wiederhergestellt. Änderungen der Bildschirmgröße halten Fenster weiter sichtbar, ohne deine bevorzugte Größe und Position zu verwerfen.
- Nach dem Schließen einer Beitritts- oder Teilbestätigung wird die nächste wartende Anfrage angezeigt.
- Öffnest du während Blizzards Bearbeitungsmodus die Einstellungen, kann „Zurücksetzen“ anschließend trotzdem die ursprüngliche Anordnung deiner Fortschrittsblase wiederherstellen.
- Offene Hilfsfenster passen sich auch bei deaktiviertem QT weiter an Design- und Anzeigeänderungen an.

### Quests und Kommunikation

- Abgelaufene oder nicht mehr benötigte Beitritts- und Teilanfragen werden vor dem Versand verworfen.
- Abschlüsse von Bonuszielen und Weltquests behalten ihren richtigen Meldungstyp, auch wenn die Quest schon vor dem Abschlussereignis aus dem Log verschwindet.
- Bei einer manuellen Standortaktualisierung können öffentliche Antworten älterer QT-Versionen nun normale Kartenpunkte erneuern. Neuere Koordinaten und die Standortfreigaben bleiben dabei maßgeblich.

## 6.5.9

Gruppendaten erholen sich besser nach Unterbrechungen. Kartenpunkte und Fenster bleiben auch beim Ausblenden der Oberfläche stimmig.

### Gruppenquestlog und Fenster

- Das Aus- und Einblenden der Oberfläche mit Alt+Z erhält offene Fokusbestätigungen und die klassenfarbigen Hintergründe der Spielernamen.
- Anfragen des Gruppenquestlogs erholen sich zuverlässiger nach Neuladen, Ladebildschirmen oder fehlenden Nachrichtenteilen. Spieler bleiben dadurch seltener auf „Lädt“ stehen.
- Fenster und persönliche Fortschrittsblasen passen sich kleineren Bildschirmen besser an. Das Zurücksetzen der Fensteranordnung verwirft keine offenen Dialogentscheidungen.

### Karten und Gruppenzustand

- Veraltete Standort-, Gruppen- und Fokusmeldungen werden abgewiesen. Verspätete Antworten können dadurch weder ausgeschiedene Spieler zurückbringen noch neuere Daten überschreiben.
- Beim Verlassen der Spielwelt versucht QT eine Abmeldung zu senden. Erreicht sie andere Spieler, können diese deinen Punkt früher entfernen; andernfalls greift weiter die normale Ablaufzeit. Auch die Verfügbarkeit für Gruppenbeitritte erholt sich nach Ladebildschirmen.
- Mitglieder deiner eigenen Gruppe verwenden Blizzards Karten- und Minimap-Markierungen, ohne doppelte QT-Punkte. Der Kartenfilter bietet alle QT-Spieler, Spieler auf Partnersuche oder niemand. Deine Standortfreigabe bleibt unabhängig davon.

### Questerfassung und Nachrichten

- QT erholt sich von einem beim Login unvollständigen Questlog. Viele Questereignisse schieben eine bereits anstehende Aktualisierung nicht mehr immer weiter auf.
- Ausgehende Nachrichten teilen sich eine getaktete Warteschlange. Entwickleranfragen werden in kleinen Schritten geprüft, um Bildruckler zu reduzieren. Das Abschalten der Diagnosefreigabe bricht wartende Diagnosearbeit ab.
- Große Diagnoseantworten haben mehr Zeit zum Abschluss. Passt ein Bericht für einen älteren Anfragenden nicht in die erlaubte Größe, erhält dieser ausdrücklich eine Größenbegrenzungsantwort statt eines stillen Zeitablaufs.

## 6.5.8

Native WoW-Dropdowns vereinheitlichen die Einstellungen. Kartenfilter werden einfacher, Entwicklerdiagnosen erhalten einen eigenen Bereich.

### Einstellungen und Kartenfilter

- Alle neun Dropdowns in den Einstellungen verwenden native WoW-Bedienelemente mit goldener Auswahl, schwarzen Menüs und Vor-/Zurück-Knöpfen.
- „Auf Karten angezeigte Spieler“ ersetzt die getrennten Schalter für Sichtbarkeit und Gruppenausnahme. Zur Wahl stehen alle QT-Spieler, Spieler auf Partnersuche mit oder ohne eigene Gruppe, nur die Gruppe oder niemand. Bisherige Vorgaben werden übernommen. Die Freigabe deines eigenen Standorts bleibt separat.
- Die neue Kategorie „Entwickler“ enthält das Debugfenster, das erneute Einlesen des Questlogs und die Diagnosefreigabe.

### Private Antworten auf Diagnoseanfragen

- „Diagnosedaten mit dem Entwickler teilen“ ist standardmäßig eingeschaltet. Nach einer authentifizierten Entwickleranfrage dürfen QT-Diagnosen, Addon-Einstellungen sowie Charakter-, Gruppen- und Standortdaten aus dem Spiel übertragen werden – auch bei ausgeschalteter öffentlicher Standortfreigabe. Unter „Entwickler“ kannst du diese Freigabe abschalten.
- Die Antworten laufen über private Addon-Flüsternachrichten. Größere Antworten werden in zeitlich verteilte Seiten aufgeteilt, damit ihre Felder erhalten bleiben. Beide Seiten benötigen mindestens 6.5.8; veröffentlichte 6.5.7-Clients können diese Anfragen nicht beantworten.

## 6.5.7

Minimap-Punkte lassen sich zum Anwählen verwenden. Gruppen- und Fokussymbole sind klarer erkennbar.

### Spieler anwählen und Status erkennen

- Außerhalb des Kampfes kannst du einen Spieler per Linksklick auf seinen Minimap-Punkt anwählen, sofern das Spiel ihn als Ziel zulässt. Rechtsklick öffnet weiterhin das Menü; „Anvisieren“ steht darin zuerst. Weltkartenmenüs verhalten sich unverändert.
- Partnersuchsymbole haben einen deutlich kräftigeren Goldrand. Auch in Gruppenlisten innerhalb von Tooltips erscheint bei aktiver Suche das leuchtende QT-Logo.
- Die Questsymbole der Fokusknöpfe im Gruppenquestlog liegen auf einer eigenen Vordergrundebene, damit der Knopfhintergrund sie nicht verdeckt.

## 6.5.6

Im QT-Protokoll erkennst du leichter, wer gerade Questpartner sucht.

### Partnersuche im Protokoll hervorheben

- Das Partnersuchsymbol hat einen helleren goldenen Umriss und einen kräftigeren Schimmer, damit es auch klein gut erkennbar bleibt.
- Beginnt eine Meldung mit dem QT-Logo, leuchtet dieses bei aktiver Partnersuche des Spielers. Questspezifische Symbole und Sprechblasensymbole behalten ihr bisheriges Aussehen.

## 6.5.5

Die Fokusknöpfe im Gruppenquestlog zeigen ihre Questsymbole nach dem Scrollen wieder zuverlässig.

### Leere Symbolkreise behoben

- Wiederverwendete Fokusknöpfe setzen ihre Grafik beim Scrollen oder Aktualisieren der Liste korrekt zurück. So bleiben keine leeren Kreise zurück. Kann die angeforderte Grafik nicht dargestellt werden, verwendet QT ein Ersatzsymbol.

## 6.5.3

Drei bebilderte Abschnitte ergänzen die Anleitung zum Gruppenquestlog. Am Spielverhalten ändert sich nichts; die Bilder zeigen simulierte Forever-Mitspieler.

### Die Gruppe auf einen Blick

- Die Anleitung enthält jetzt eine Übersichtsaufnahme des Gruppenquestlogs.

**Forever**

![Die Gruppe auf einen Blick — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestOverviewForever.png)

### Eine Quest wählen oder einem Mitspieler folgen

- Ein neues Bild zeigt die Bedienelemente für die Questfolge.

**Forever**

![Eine Quest wählen oder einem Mitspieler folgen — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestFollowingForever.png)

### Fokuswechsel bestätigen

- Ein weiteres Bild zeigt die Rückfrage beim Ändern des Fokus.

**Forever**

![Fokuswechsel bestätigen — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.5.3/Media/ReleaseNotes/PartyQuestFocusWarningForever.png)

## 6.5.2

Das Folgen deiner echten Gruppe setzt nach der Vorschau wieder ein.

### Korrektur an der Vergleichsvorschau

- Wenn du die Vorschau des Gruppenquestlogs schließt, wird dein bereits bestehendes Folgen eines echten Gruppenmitglieds fortgesetzt.

## 6.5.1

Die Fokusknöpfe sind eindeutiger, ein Wechsel beim Folgen wird bestätigt und die Questsymbole passen zu Blizzards Zielverfolgung.

### Farbige und graue Fokusknöpfe

- Beim Folgen bleibt nur die aktive Quest des verfolgten Spielers farbig. Ohne Folgen sind deine eigenen Knöpfe und die aktiven Quests der Mitspieler farbig. Alle übrigen Knöpfe sind grau, ohne Verblassen. Aktive Quests der Mitspieler bleiben anklickbar, um das Folgen zu beginnen oder zu wechseln.

### Fokuswechsel bestätigen

- Wählst du eine eigene Quest oder einen anderen Mitspieler, fragt QT vor dem Ende des bisherigen Folgens nach. Das gilt auch beim Ändern oder Löschen des Fokus in Blizzards Zielverfolgung: Bis zur Entscheidung stellt QT den verfolgten Fokus wieder her. Abbrechen setzt das Folgen fort, „Fokus ändern“ übernimmt deine Wahl. /qt preview unfollow zeigt den Dialog.

### Passende Symbole für abgabebereite Quests

- QT nutzt für die Abgabebereitschaft nun dieselbe Abschlussabfrage wie Blizzards Zielverfolgung. Lieferquests zeigen dadurch korrekt ein Fragezeichen statt eines Fortschrittssymbols. Der korrigierte Status wird auch im Gruppenquestlog geteilt.

### Vorschau mit deinen eigenen Quests

- Die Vergleichsvorschau verwendet dein echtes Questlog mit vier simulierten Mitspielern und zusätzlich fehlenden Quests. Fokusaktionen verändern dabei deine echte Blizzard-Navigation; das Teilen bleibt simuliert. Im Namensmenü eines Mitspielers kannst du dessen Fokus weiterschalten. Bei nicht teilbaren Quests steht mittig „Nicht teilbar“ oder „Teilbarkeit unbekannt“, statt eine leere Aktionsspalte zu zeigen.

## 6.5.0

Du steuerst den Questfokus jetzt direkt im Gruppenquestlog. Das Folgen eines Mitspielers bleibt auch nach dem Neuladen erhalten.

### Questfokus über die Spalten wählen

- Questknöpfe im Blizzard-Stil ersetzen die Fokustitel in den Spielerüberschriften. In deiner Spalte wählst du damit deine hervorgehobene Quest. Die ausgewählten Knöpfe der Mitspieler zeigen deren Fokus; ein Klick darauf beginnt das Folgen.

### Folgen über Unterbrechungen hinweg

- Deine Auswahl wird pro Charakter gespeichert und übersteht das Neuladen sowie vorübergehende Datenlücken. Frische Gruppenmeldungen gleichen deinen Fokus an, sofern du die Quest besitzt. Eigene Navigation, das Ausscheiden des verfolgten Mitglieds, die Auflösung der Gruppe oder die Umwandlung in einen Schlachtzug beenden das Folgen.

### Wenn dir die nächste Quest fehlt

- Wechselt der verfolgte Spieler zu einer Quest, die du nicht besitzt, endet das Folgen, ohne deine Navigation zu ändern. Ein Dialog erklärt den Grund und öffnet das Gruppenquestlog, damit du die Quest anfragen und danach erneut folgen kannst. Mit /qt preview focus siehst du den Dialog; /qt preview compare lässt dich Knöpfe und simulierte Fokuswechsel ausprobieren.

## 6.4.3

Dein Questfokus wird zuverlässiger angezeigt. Gruppenlisten reagieren schneller, und die Kartenanzeige hat eine einfachere Einstellung.

### Dein eigener Questfokus

- Die Überschrift im Gruppenquestlog liest deine hervorgehobene Quest direkt aus dem Spiel, auch allein oder bei ausgeschalteter Fokusfreigabe. Ein Fokuswechsel erscheint ohne manuelle Aktualisierung.

### Gruppenmitglieder im Tooltip

- Während die vollständige Liste einer kleinen Gruppe lädt, stehen der überfahrene Spieler und der Leiter bereits darin. Der Ladehinweis erscheint nur, solange weitere Mitglieder fehlen. Gruppen über fünf Spielern zeigen weiterhin nur den Leiter.

### Ein Schalter für beide Karten

- „Andere Spieler auf Karte und Minimap anzeigen“ steuert jetzt beide Ansichten gemeinsam. Deine eigene Standortfreigabe bleibt davon unabhängig. War bisher mindestens eine Kartenanzeige eingeschaltet, bleibt die Anzeige aktiv; waren beide aus, bleibt sie aus.

## 6.4.2

Du kannst Queststände gezielter aktualisieren, Kartenanzeigen getrennt steuern und QT-Fenster besser an deine Darstellung anpassen. Für Rückmeldungen und Hilfe erreichst du uns weiterhin auf Discord.

### Queststände gezielt erneuern

- Die Spielerüberschriften zeigen, wie aktuell die jeweilige Questliste ist. Im Menü eines Spielers kannst du nur dessen Daten neu anfordern.
- Unter „Filter“ lässt sich eine automatische Aktualisierung einschalten. Solange das echte Gruppenquestlog geöffnet ist, fordert sie etwa alle 30 Sekunden einen neuen Stand an.
- Suche, aufgeklappte Quests, horizontale Position und möglichst auch die sichtbare Questposition bleiben beim Eintreffen neuer Daten erhalten.
- Fokusangaben unterscheiden nun wartende, abgelaufene und nicht unterstützte Daten. Kann QT fehlende Freigabe und fehlende Verfügbarkeit nicht auseinanderhalten, wird das ausdrücklich so benannt. Das Menü warnt außerdem vor einer Schleife beim Folgen.

### Fenstergröße und Barrierefreiheit

- Die neuen Barrierefreiheitsoptionen bieten eine Fensterskalierung von 80 % bis 150 % und reduzierte Bewegung. Letztere ersetzt weiches Scrollen und Aufklappen durch sofortige Änderungen.
- Die Skalierung vergrößert Text und Bedienelemente gemeinsam. Falls nötig, begrenzt QT sie so, dass das gesamte Fenster auf den Bildschirm passt.
- Gruppenquestlog und Willkommensfenster speichern Größe und relative Bildschirmposition je Profil. Nach Änderungen an Auflösung oder UI-Skalierung werden QT-Fenster wieder eingepasst.
- Mit „Fensteranordnung zurücksetzen“ unter Barrierefreiheit oder /qt resetlayout löschst du gespeicherte QT-Fensterpositionen und zentrierst die Fenster erneut.

### Standortanzeigen auswählen

- Weltkarten- und Minimap-Anzeige lassen sich unabhängig voneinander und von der Standortfreigabe schalten. Das Ausblenden deiner Anzeige ändert also nicht, was du selbst freigibst.
- Der Spielerfilter bietet alle QT-Spieler, Questpartner oder nur die eigene Gruppe.
- „Meine Gruppe immer anzeigen“ ist standardmäßig aktiv. Dadurch bleibt sie auch beim Questpartnerfilter sichtbar, soweit die Standortfreigaben der Mitglieder das zulassen.

### Weitere Verbesserungen

- Die experimentelle Ebenenerkennung behält ihre Einstellungen und Oberfläche. Ändern sich lokale Beobachtungen oder warten nahe Kandidaten noch auf eine neue Anfrage, läuft die Anfrageverwaltung gleichmäßiger.
- QT-Dialoge schließen mit Escape über ihren normalen Schließvorgang. Dem Gruppenquestlog kannst du in WoWs Tastenbelegung eine Taste zuweisen; voreingestellt ist keine.
- Überfahre Quest- und Zielzeilen, um ihren vollständigen Text zu lesen. Die Regler für Fensterskalierung und Umkreis haben hellere Leisten mit dunklem Umriss.

## 6.4.1

QT kann versuchsweise erkennen, ob nahe Spieler wahrscheinlich auf einer anderen Ebene spielen.

### Experimentelle Ebenenerkennung

- Die Erkennung ist unter Einstellungen > QuestTogether > Experimentell standardmäßig eingeschaltet. Schaltest du „Unterschiedliche Ebenen erkennen“ aus, beendet QT die Vergleiche und blendet abgeleitete Phasensymbole aus.
- In Forevers offener Welt vergleichen nahe kompatible QT-Clients ihre NPC-Beobachtungen und sichtbaren Spieler. Ein Phasensymbol weist auf eine wahrscheinlich andere Ebene hin; der Tooltip erklärt Näheres. Dafür muss die Standortfreigabe aktiv sein.
- Die Einschätzung kann falsch sein. Ein nicht sichtbarer Spieler allein genügt nicht als Nachweis. Sehen sich beide Spieler oder sehen sie denselben weiteren Spieler, hat das Vorrang vor dem NPC-Vergleich. Veraltete Beobachtungen verfallen automatisch. Ältere QT-Clients nehmen nicht teil.

### Abbildungen auf Discord

- Bilder aus den Versionshinweisen werden direkt zu Discord hochgeladen, damit sie in den Changelog-Beiträgen sichtbar bleiben.

## 6.4.0

Das Gruppenquestlog ist schneller erreichbar, zeigt kompaktere Zielbereiche und fügt sich mit den übrigen QT-Fenstern in ein einheitliches Design ein.

### Die Gruppe im Questlog überblicken

- Das mit 6.3 eingeführte Gruppenquestlog vergleicht bis zu fünf Spieler in klassenfarbigen Spalten. Du siehst, wer eine Quest besitzt, wem sie fehlt und ob alle abgabebereit sind. Suche und kombiniere Besitz-, Fortschritts- und Aktionsfilter. Wo möglich, stehen Teilen und Teilanfrage bereit.
- Die Spielerüberschrift zeigt die Fokusquest. Über den Namen eines Mitspielers kannst du seinem Fokus folgen; das ist freiwillig und lässt deine Navigation unangetastet, wenn dir die Quest fehlt. „Aktualisieren“ lädt einen neuen Stand der anderen Spieler. Die Abbildungen verwenden erfundene Vorschaudaten.
- Bei eigenen Quests öffnet ein kleiner Buchknopf die Details in Blizzards Questlog. Ein Klick auf die Zeile klappt weiterhin die Ziele auf.
- Eine Krone kennzeichnet den Gruppenleiter und folgt einem Leiterwechsel. Deine eigene Spalte steht immer zuerst.

**Retail**

![Die Gruppe im Questlog überblicken — Retail](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestLogRetail.png)

**Forever**

![Die Gruppe im Questlog überblicken — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestLogForever.png)

### Alle Ziele einer Quest aufklappen

- Ein Klick auf die Quest zeigt die Zähler, Fortschrittsbalken und abgeschlossenen Schritte aller Mitglieder. Mehrere Quests können offen bleiben. Die Bereiche sind jetzt kompakter; Überschrift und Inhalt verwenden passende Klassenfarben. Eine typische Fünfergruppe mit je zwei Zielen passt bei Standardgröße ins Fenster. Längere Quests können weiterhin Scrollen erfordern.

**Forever**

![Alle Ziele einer Quest aufklappen — Forever](https://raw.githubusercontent.com/AlexAllocated/QuestTogether/v6.4.0/Media/ReleaseNotes/PartyQuestObjectivesForever.png)

### Fenster und Minimapbedienung

- Ein Linksklick auf das Minimaplogo öffnet oder schließt das Gruppenquestlog, ein Rechtsklick das Menü. Die Einstellungen sind wieder im Menü enthalten; der Tooltip erklärt die Tastenkombinationen.
- Gruppenchat-Hinweise, Teil- und Beitrittsanfragen, Blaseneinstellungen und der Discord-Linkdialog nutzen nun QTs Schriftrollenrahmen und helles oder dunkles Design. Mehr Innenabstand schafft auch Platz für Reglerwerte.
- Beim Verschieben bleibt der Abstand zum Mauszeiger erhalten, auch in der Vergleichsvorschau. Menüs und Tooltips nennen Blizzards Fenster jetzt einheitlich Questlog.

### Vorschauen ausprobieren

- /qt preview listet die Fenster- und Meldungsvorschauen auf. Die bisherigen Vorschau-Befehle funktionieren weiter. Simulierte Aktionen laden niemanden ein, teilen keine Quests und versenden keine Nachrichten.
- Die Vergleichsvorschau enthält jetzt eine volle Fünfergruppe mit Jäger und Schurke, verschiedenen Zielen, Fokusquests und Leiterkrone.

## 6.3.1

Die Zielbereiche im Gruppenquestlog haben mehr Luft zum Rand.

### Besserer Abstand in aufgeklappten Quests

- Unter den Fortschrittsbalken bleibt jetzt zusätzlicher Platz, damit sie nicht am Rahmen anliegen. Scrollen und Aufklappanimation berücksichtigen den Abstand.
- Hinweise wie „Keine Zieldetails verfügbar“ stehen neben dem Spielernamen vertikal mittig statt dicht am oberen Rand.

## 6.3.0

Mit dem Gruppenquestlog, geteilten Wegpunkten und optionaler Questfolge behält deine Gruppe ihre gemeinsamen Ziele besser im Blick.

### Das Gruppenquestlog

- Aus dem Gruppenquestvergleich wird das Gruppenquestlog. Du kannst mehrere Quests gleichzeitig aufklappen und die Ziele sowie den Fortschritt jedes Mitglieds sehen. Eine Zusammenfassung zeigt, wie weit die Gruppe insgesamt ist.
- Suche nach Quests und kombiniere Filter für Questbesitz, Fortschritt und Teilen. „Aktualisieren“ fordert neue Daten der anderen Spieler an. Ältere Clients können weiterhin Questlisten vergleichen, liefern aber keine Zieldetails.
- Das Pergamentfenster lässt sich skalieren und weich scrollen. Klassenfarbige Spalten, großzügigere anklickbare Spielerüberschriften und abgerundete Zielbereiche erleichtern das Lesen.

### Questfokus und gemeinsame Wegpunkte

- Unter jedem Namen steht die aktive Quest. Über die Spielerüberschrift oder das QT-Menü kannst du dem Questfokus dieses Mitglieds folgen, sofern du die jeweilige Quest besitzt. Fehlende oder gelöschte Quests verändern deine Navigation nicht. Eigene Navigation, Verlassen der Gruppe oder Neuladen beenden das Folgen.
- Blizzard-Wegpunkte anderer Mitglieder erscheinen in ihrer Klassenfarbe auf der Weltkarte und in der Nähe auf der Minimap. Überlappende Punkte nennen alle Besitzer. „Hierhin navigieren“ verwendet TomTom oder die Spielnavigation. Ein empfangener Punkt ändert dein Ziel nicht automatisch und bestätigt keine gemeinsame Phase.
- Unter „Gruppen & Teilen“ sind das Teilen der eigenen Fokusquest und des eigenen Wegpunkts sowie das Anzeigen von Gruppenwegpunkten zunächst eingeschaltet. Sie sind unabhängig von öffentlicher Standortfreigabe und Partnersuche. Das Folgen muss ausdrücklich aktiviert werden. Die Funktionen benötigen aktualisierte Clients und Gruppen mit höchstens fünf Spielern, auch in Dungeons; Schlachtzüge sind ausgeschlossen.

### Fenster und Menüs

- Versionshinweise nutzen jetzt ebenfalls das dunkle Pergamentdesign; ein helles Design ist wählbar. Du kannst das Fenster verschieben und vergrößern, den übersichtlicheren Verlauf verwenden und per Pfeil zwischen Versionen oder an dessen Anfang und Ende springen. Discord und Einstellungen findest du in der Fußzeile.
- Spielertooltips passen sich ihrem Inhalt enger an. Das Minimapmenü trennt Questwerkzeuge von Versionshinweisen, Protokollplatzierung und Iconsichtbarkeit. Einstellungen und das Senden einer QT-Chatnachricht entfallen dort; die Einstellungen erreichst du weiter über /qt options.

## 6.2.3

QT meldet die Abgabebereitschaft einer Quest nicht mehr wiederholt, wenn sich nur die Datenlage aktualisiert.

### Abgabebereitschaft ohne Wiederholungen

- Ist eine Quest beim Beginn der Erfassung schon abgabebereit oder abgeschlossen, wird sie still vermerkt. Fehlende Statusangaben und spätere Aktualisierungen lösen keine bereits beobachtete Bereitschaftsmeldung erneut aus.
- Neue Abschlüsse werden weiter gemeldet. Nimmst du dieselbe Quest erneut an, beginnt ihre Meldungshistorie von vorn. Die Korrektur muss beim Absender installiert sein; ältere Versionen können weiterhin mehrere Meldungen auslösen.

## 6.2.2

Fortschrittsmeldungen behalten ihre verständliche Zielbeschreibung, auch wenn die Gruppe unterschiedliche Sprachen verwendet.

### Zieltext und Zähler bleiben erhalten

- Fortschritt von Quests, Weltquests und Bonuszielen verwendet im Chat und in Blasen wieder den ursprünglichen Text samt Zähler des Absenders. Allgemeine Ersatztexte wie „Ziel 1: 5/5“ entfallen.
- Beim Annehmen und Abschließen von Quests bleiben die Ereignisbezeichnungen übersetzt; verfügbare lokale Questtitel werden weiterhin verwendet.

## 6.2.1

Du erkennst leichter, wann QT zusätzlich in den normalen Gruppenchat schreibt, und kannst vorher darüber entscheiden.

### Gruppenchatmeldungen bewusst einschalten

- Die Einstellung unter „Wo ankündigen“ erklärt nun ausdrücklich: QT schreibt auch in den Gruppenchat, wenn ein Mitglied nicht als QT-Nutzer erkannt wird. Die Option bleibt standardmäßig eingeschaltet.
- Nach einer kurzen Erkennungsphase erscheint ein Dialog mit QT-Logo. Bevor die Weiterleitung beginnt, kannst du sie eingeschaltet lassen oder ausschalten. „Nicht erneut erinnern“ speichert deine Bestätigung im aktuellen Profil.
- Der übersetzte Hinweis nennt die betroffenen Mitglieder und kann bei neuen, noch nicht erkannten Mitgliedern wieder erscheinen. Sobald sie als QT-Nutzer erkannt werden, verschwindet er. Während des Wartens zurückgehaltene Ereignisse werden nicht nachträglich gesendet.

## 6.2.0

Nahe Kartenpunkte bewegen sich flüssiger, Spielerdetails laden schneller und die Kommunikation arbeitet zuverlässiger.

### Flüssigere Bewegung auf der Minimap

- Nahe Spieler können ihre Positionen nun über zeitlich begrenzte Addon-Flüsternachrichten austauschen. Bis zu vier der nächsten geeigneten Spieler werden bevorzugt. Freigaben, Filter, Ignorierliste und Verkehrsgrenzen gelten auch für diesen Austausch.
- Für diese Standortübertragung und direkte Antworten auf Hover-Anfragen brauchen beide Seiten das Update. Ältere Versionen senden weiterhin ihre normalen Meldungen. Verzögerungen und Einschränkungen des Servers können die Zustellung nach wie vor beeinflussen.

### Spieler und Gruppen schneller kennenlernen

- Beim Überfahren eines Namens oder Punkts kann QT aktuelle Angaben direkt anfordern. Die Anfragehäufigkeit ist begrenzt. Unveränderte Gruppenlisten verfallen nicht mehr schon nach zwei Minuten.
- Aktuelle Standorte, Suchstatus und bekannte Gruppenangaben bleiben über /reload hinweg erhalten, höchstens jedoch drei Minuten ab ihrer ursprünglichen Erfassung. Beim Gebietswechsel fragt QT außerdem zeitlich verteilte Aktualisierungen an.
- Während die genaue Gruppengröße noch fehlt, nutzt der Tooltip den bekannten Allein- oder Gruppenstatus. Ein kleines Logo kennzeichnet QT-Nutzer in der Mitgliederliste; die Namen bleiben bündig.

### Verständliche Texte und Symbole

- Volksnamen, Ping-Angaben, Questdaten und weitere Oberflächentexte verwenden verfügbare lokale Übersetzungen. Fehlen Questübersetzungen, bleibt der lesbare Absendertext erhalten. Fortschrittsmeldungen übernehmen keine unpassenden lokalen Zielbeschreibungen.
- Allgemeine Meldungen tragen jetzt das QT-Logo. Die Questpartnersuche steht im Minimapmenü an erster Stelle.

### Zuverlässiger und mit weniger Wiederholungen

- Questvergleiche, Gruppenlisten, Beitritts- und Teilanfragen sowie Ping-Antworten bevorzugen bei kompatiblen Clients direkte Flüsternachrichten. Zusammengefasste Statusmeldungen und weniger Wiederholungen unveränderter Standorte entlasten die öffentlichen Kanäle.
- Behoben wurden wiederholte Questdurchläufe, übermäßig viele erneute Versuche an Namensplaketten und Dialoge, die sich bei Spielbeschränkungen nicht schließen ließen. /qt set akzeptiert nur noch Ein-Aus-Einstellungen. Das Abschalten der Standortfreigabe verwirft keine anderen wartenden Anfragen mehr.

## 6.1.2

Nahe Spielerpunkte werden schneller aktualisiert. Questmeldungen verwenden auch bei fehlenden Questdaten die Ereignisbezeichnung in deiner Sprache.

### Fehlende Minimap-Punkte

- Liefert die Minimap keine Karten-ID, greift QT auf deine aktuelle Karte zurück. Dadurch erscheinen Spielerpunkte, die in diesem Fall bisher fehlten.

### Häufigere Standortmeldungen in kleinen Gruppen

- Bei weniger als 10 bekannten QT-Nutzern im Gebiet liegt das Zielintervall nun bei einer Sekunde, bei 10–19 bei 5–10 Sekunden und bei 100 bei 15–20 Sekunden. Dazwischen steigen die Abstände schrittweise an. Ab 500 Nutzern bleibt der Rhythmus unverändert.
- Die schnellen Meldungen enthalten kompakte, frisch erfasste Koordinaten. Andere Spielerdetails werden weiterhin seltener übertragen. Die bisherigen Verkehrsgrenzen gelten weiter, sodass volle Kanäle die Zustellung verzögern können. Für häufigere Standortmeldungen müssen die jeweiligen Absender aktualisieren.

### Meldungen in deiner Sprache

- Bezeichnungen wie „Quest angenommen“ verwenden deine Sprache auch dann, wenn ein lokaler Questtitel oder zusätzliche Übersetzungsangaben fehlen.
- Findet WoW keinen lokalen Questnamen, bleibt der lesbare Titel des Absenders erhalten. Fortschrittstexte werden ebenfalls unverändert übernommen, wenn sie sich nicht verlässlich neu zusammensetzen lassen.

## 6.1.1

Die Menüs für Spieler- und Questnamen enthalten weniger Umwege.

### Aufgeräumte Kontextmenüs

- Die Auswahl des Protokollfensters entfällt in den Menüs für Spieler- und Questnamen. Ob QT im Hauptchat oder in einem eigenen Fenster protokolliert, stellst du weiterhin im Minimapmenü oder in den Einstellungen ein.

## 6.1.0

Auf der Karte erkennst du jetzt, wer zusammen questet. Spielertooltips zeigen die Gruppe, und Beitrittsanfragen können über ein beliebiges Mitglied an den Leiter gelangen.

### Gruppen auf der Karte erkennen

- Gruppierte Spieler tragen ein kleines Zweipersonensymbol an ihren Weltkarten- und Minimap-Punkten. Beim Überfahren eines Mitglieds erhalten seine Gefährten einen weißen Umriss, andere Punkte werden abgedunkelt und der Leiter bekommt eine Krone. Der goldene Schimmer der Partnersuche bleibt sichtbar.
- Im Tooltip stehen die Gruppenmitglieder mit klassenfarbigen Punkten und Namen; der Leiter erscheint mit Krone zuerst. Bis fünf Mitglieder werden alle aufgeführt, bei größeren Gruppen nur der Leiter. Diese Angaben erscheinen auch über Spielernamen im QT-Protokoll.
- Für deine eigene Gruppe nutzt QT die Spielerliste des Spiels. Angaben zu anderen Gruppen werden bei Bedarf von aktualisierten QT-Clients angefordert und zwischengespeichert; die Anfragen sind begrenzt. Ältere Clients behalten ihre normalen Punkte und die einfache Gruppengröße. Für vollständige Angaben muss die Gegenstelle aktualisiert sein.

### Beitrittsanfragen weiterleiten

- Du kannst den Beitritt auch über jemanden anfragen, der selbst nicht einladen darf. Nutzt dessen Gruppenleiter QT und kann er einladen, wird die Anfrage mit den üblichen Bestätigungs- und Freigabeeinstellungen an ihn weitergeleitet.
- Ist beim Leiter keine QT-Nutzung bekannt, kann das Mitglied bei eingeschalteten Gruppenchatmeldungen stattdessen im Gruppenchat auf deine Anfrage hinweisen. Jemand mit Einladungsrecht muss dich dann von Hand einladen.
- Für die Weiterleitung brauchen sowohl der Anfragende als auch das weiterleitende Mitglied diese Version. Die bisherigen Prüfungen auf volle Gruppen, Einschränkungen, ignorierte Spieler, abgelaufene Anfragen und Anfragehäufigkeit gelten weiterhin.

### Übersichtlichere Spielertooltips

- Die Gruppe steht direkt unter Stufe, Volk und Klasse. Die Mitgliederzeilen sind kompakter, die Abschnitte haben mehr Abstand. Allianz- und Hordezeichen sind doppelt so groß.
- Die Addon-Version steht am Ende in der Kurzform vX.Y.Z. Wird das Alter des Standorts angezeigt, steht die letzte Aktualisierung direkt darüber.
- Die Zahl erfasster Quests entfällt in Spieler- und Minimapknopf-Tooltips. Die aktive Quest von Spielern auf Partnersuche bleibt sichtbar.

## 6.0.2

Du kannst ältere Versionshinweise jetzt direkt im Spiel und in deiner Sprache durchblättern. Außerdem findet QT Questnamen nach der Abgabe zuverlässiger wieder.

### Frühere Versionen nachlesen

- Das Willkommensfenster bietet Knöpfe für ältere und neuere Hinweise, einen Sprung zur neuesten Version sowie eine Verlaufsauswahl mit Versionsnummern und Datum. Beim Öffnen beginnst du mit der neuesten Ausgabe.
- Der Verlauf umfasst alle bisherigen Veröffentlichungen einschließlich der frühen Betas. Die Hinweise sind für alle unterstützten WoW-Sprachen enthalten und stehen auch in den jeweiligen Changelogs des Repositorys.
- Am Ende des Verlaufs werden die entsprechenden Navigationsknöpfe deaktiviert. Das Lesen älterer Hinweise ändert nicht, welches Upgrade du bereits bestätigt hast. Automatisch öffnet sich das Fenster weiterhin nur bei Haupt- und Nebenversionen; mit /qt notes erreichst du es jederzeit.

### Questnamen nach der Abgabe

- Verschwindet eine Quest aus deinem Log, bevor QT einen brauchbaren Namen erfasst hat, fragt die Abschlussmeldung nun zunächst die verfügbaren Questtitel-Funktionen des Spiels ab. Ein gefundener Name bleibt erhalten, unabhängig von der Reihenfolge der Abgabe- und Entfernen-Ereignisse.
- Kann dein Client keinen lokalen Titel ermitteln, bleibt der Text des Absenders erhalten. Haben beide Seiten keinen Namen, dient weiterhin die Quest-ID als Ersatz. Die bessere Erfassung beim Absender setzt dessen Aktualisierung voraus.

## 6.0.1

QT feiert den Fortschritt anderer Spieler nur noch mit, wenn du sie tatsächlich in deiner Nähe sehen kannst.

### Feier-Emotes für sichtbare Spieler

- Eine Reaktion auf den Questabschluss oder Stufenaufstieg eines anderen Spielers setzt jetzt eine passende sichtbare Spielereinheit voraus. Ein Name oder Kartenkoordinaten allein lösen kein Emote mehr aus, auch nicht mit devlogall.
- Empfangene Emotes müssen in QTs eigener Liste für Feieraktionen stehen. Andere Emotes, darunter mountspecial und Fraktionsrufe, werden ohne Ersatz ignoriert.
- Deine eigenen Feieraktionen bei Questabschluss und Stufenaufstieg funktionieren samt Einstellungen wie bisher.

## 6.0.0

QuestTogether 6.0 bereitet die Kommunikation auf den Start von Forever und eine wachsende Spielergemeinschaft vor. Lokale Aktivitäten verursachen dadurch weniger Verkehr außerhalb ihres Gebiets.

### Aktuelles aus dem Gebiet, Spieler aus aller Welt

- Questmeldungen und häufige Spieleraktualisierungen laufen jetzt über Gebietskanäle. Gruppenmeldungen erreichen deine Gruppe weiterhin über Gebietsgrenzen hinweg.
- Kartenpunkte bleiben weltweit verfügbar, werden außerhalb deines Gebiets aber seltener erneuert. Öffnest du ein anderes Gebiet auf der Weltkarte, empfängst du vorübergehend auch dessen Aktualisierungen.
- Der geschriebene QT-Chat bleibt im globalen Kanal QuestTogether. Ob du globale oder nur gebietsbezogene Chatnachrichten siehst, bestimmst du weiterhin selbst.

### Weniger Nachrichten im Hintergrund

- Anwesenheit, Version, Questzahl, Suchstatus und Standort werden in kompakten Meldungen gebündelt. In vollen Gebieten werden sie seltener gesendet.
- Questmeldungen werden dosiert versendet und vor Hintergrundaktualisierungen eingeordnet. Ping-Antworten verteilen sich zeitlich, damit nicht alle gleichzeitig eintreffen. WoW kann die Zustellung trotzdem verzögern; sofortige Übertragung ist damit nicht garantiert.
- Spielertooltips zeigen das Alter älterer Standorte. In Diagnosen findest du jetzt Nachrichtenzahlen, Drosselungen und vom Absender gemeldete Verzögerungen bei Ankündigungen.

### Die Umstellung erfolgt während der Beta

- Wir nehmen diese größere Änderung im Vorfeld des Forever-Starts vor. In der Beta lassen sich solche Grundlagen noch anpassen, bevor sich mehr Spieler auf das bisherige Verhalten verlassen.
- Version 6.0 verlässt QuestTogetherAnnounce1 und sendet oder empfängt dort nicht mehr. Globale Gespräche und Spielersuche verwenden QuestTogether, lokale Aktivitäten die Gebietskanäle.
- Die QT-Kanäle stehen hinter deinen übrigen Chatkanälen, mit dem Hauptkanal vor den Gebietskanälen. Standortfreigabe, Ignorierliste und Meldungseinstellungen bleiben erhalten.

### Bitte gemeinsam aktualisieren

- Ältere Versionen verstehen die gebündelten Spielerdaten nicht und hören nicht auf den neuen Gebietskanälen mit. Bei unterschiedlichen Versionen können deshalb Kartenpunkte, Suchstatus und nahe Questmeldungen fehlen.
- Spieler, die nur den alten Kanal verwenden, werden darüber von 6.0 nicht mehr erkannt. Mit neueren 5.x-Versionen können einzelne Nachrichten über den gemeinsamen globalen Kanal oder die Gruppe noch funktionieren; das ist jedoch nur eine teilweise Kompatibilität.
- Der manuelle Befehl /qt ping verwendet weiterhin den globalen Kanal und kann dort kompatible ältere Clients erreichen. Er hilft bei der Suche, liefert aber keine vollständige Zählung aller QT-Spieler.

## 5.17.2

Chatnachrichten und Questmeldungen lassen sich farblich leichter auseinanderhalten.

### QT-Chat in Weiß

- Geschriebene QT-Chatnachrichten erscheinen im Protokoll und in den Blasen jetzt in Weiß.
- Spielernamen behalten ihre Klassenfarbe, Questmeldungen ihren gelben Text.

## 5.17.1

Spielertooltips geben mehr Auskunft über deine Questgefährten. Deinen eigenen Queststand kannst du direkt im Chat nachsehen.

### Mehr Angaben zu Spielern

- Bei Spielernamen und Kartenpunkten siehst du jetzt die Zahl der von QT erfassten Quests sowie „Allein“ oder die Gruppengröße. Dein eigener Tooltip verwendet die aktuellen lokalen Daten.
- Auch der Minimaptooltip zählt nun die von QT erfassten Quests, passend zur Startmeldung. Bisher zählte er nur die Quests in WoWs Zielverfolgung.
- Questzahl und Gruppengröße anderer Spieler benötigen einen aktualisierten Client. Sie werden etwa alle 80 Sekunden in den vorhandenen Statusmeldungen erneuert, ohne zusätzliche Nachrichten. Fehlende oder veraltete Angaben erscheinen als unbekannt. Ältere Versionen erhalten weiterhin kompatible Versionsmeldungen.

### Queststand beim Überfahren

- Über einem Questnamen im QT-Protokoll zeigt ein Tooltip neben dem Mauszeiger deinen Status, die Teilbarkeit, die Quest-ID und deinen lokal erfassten Zielfortschritt.
- Der bisherige Menüpunkt „Status“ entfällt. Mit einem Klick auf den Questnamen erreichst du weiterhin Teilen, Öffnen im Questlog, Gruppenquestvergleich und die Auswahl des Protokollfensters.
- Die neuen Beschriftungen sind in allen unterstützten Sprachen verfügbar. Der angezeigte Queststand ist deiner, nicht der des Absenders.

## 5.17.0

Unterhalte dich im QT-Chat, finde Questpartner in deinem Gebiet und erfahre mehr über andere Spieler direkt im Tooltip.

### Mit anderen QT-Spielern chatten

- Mit /qt <text> schreibst du in den QT-Chat. Alternativ kannst du im Minimapmenü „QT-Chatnachricht senden“ wählen. Nachrichten erscheinen mit einem Sprechblasensymbol im QT-Protokoll und bei nahen Spielern über dem Kopf. Die bisherigen Befehle bleiben verfügbar.
- Du kannst zwischen globalem Chat, nur deinem Gebiet und ausgeblendetem QT-Chat wählen. Standard ist global. Für die Gebietsauswahl braucht QT einen aktuellen freigegebenen Standort des Absenders; beim globalen Chat ist das nicht nötig.
- Der neue Kanal QuestTogether läuft während der Umstellung neben QuestTogetherAnnounce1. Soweit der Client es unterstützt, stehen beide hinter deinen anderen Kanälen, mit QuestTogether zuerst. Geschriebene Chatnachrichten verwenden ausschließlich den neuen Kanal.

### Questpartner finden

- Wenn du die Questpartnersuche einschaltest, meldet QT deine Suche im gesamten Gebiet mit golden leuchtendem Logo und einem Smiley. Dafür muss die Standortfreigabe eingeschaltet sein; deine Meldungseinstellungen werden berücksichtigt. Beim Ausschalten wird keine Meldung versendet.
- Unter „Was ankündigen“ legst du fest, ob diese Meldungen erscheinen. Zwischen wiederholten Suchmeldungen liegen mindestens 30 Sekunden; Status und Schimmer ändern sich trotzdem sofort. Auf Wunsch endet die Suche beim Gruppenbeitritt automatisch. Diese Option ist zunächst ausgeschaltet.
- Mit Umschalt-Klick auf den Minimapknopf schaltest du die Suche um. Solange sie aktiv ist, hebt ein hellerer, pulsierender Goldring den Knopf hervor, ohne das Logo abzuschneiden.

### Reichweite und Spielerdetails

- Die Einstellung für nahe Spieler reicht nun von 5 % bis zum gesamten Gebiet; voreingestellt sind 25 %. Sie bemisst die Entfernung anhand der Gebietsgröße. Für Gruppenmitglieder und direkt sichtbare Spieler gelten weiterhin die bisherigen Regeln.
- Überfahre einen Namen im QT-Protokoll, um denselben erweiterten Tooltip wie bei Kartenpunkten zu sehen: klassenfarbiger Name, Stufe, Volk, Klasse, Fraktionswappen, Suchstatus, gegebenenfalls die verfolgte Quest und QT-Version. Der Tooltip steht jetzt neben dem Mauszeiger.
- Bei aktiver Partnersuche zeigt dein eigener Namenstooltip deine aktuell hervorgehobene Quest. Aktualisierte Clients übermitteln ihre Version etwa alle 40 Sekunden in den vorhandenen Statusmeldungen; ältere Clients behalten ihren bisherigen Rhythmus.

### Bessere Erläuterungen und Questnamen

- Der Minimaptooltip zeigt QT-Version, Suchstatus, Chatbereich, Zahl der verfolgten Quests, Umkreis und Standortfreigabe.
- In den Einstellungen erklären übersetzte Tooltips auch Dropdowns, Schieberegler, Profilaktionen und Farbauswahl.
- Findet dein Client keinen Questtitel in deiner Sprache, behalten Protokoll und Blasen den lesbaren Titel des Absenders bei. Sobald ein lokaler Titel verfügbar ist, verwenden spätere Meldungen wieder diesen.

## 5.16.7

Die Versionshinweise sind jetzt im Spiel, auf Discord und in den Changelog-Dateien aufeinander abgestimmt – auch in deiner Sprache.

### Einheitliche Versionshinweise in allen Sprachen

- Das englische Changelog verwendet dieselben Zusammenfassungen und Punkte wie das Willkommensfenster und die Discord-Beiträge.
- Für jede unterstützte Sprache gibt es eine Changelog-Datei mit den bereits übersetzten früheren Versionen. Die älteren, von Hand geschriebenen englischen Hinweise bleiben separat erhalten.
- Die Release-Prüfungen gleichen die Dateien mit den maßgeblichen Versionshinweisen und ihren Sprachfassungen ab.

## 5.16.6

Am Minimapknopf erkennst du sofort, ob deine Questpartnersuche eingeschaltet ist.

### Goldener Hinweis auf die Partnersuche

- Während du nach Questpartnern suchst, pulsiert dein QT-Minimapknopf mit demselben goldenen Logoschimmer wie die Spieler-Namensplaketten.
- Der Schimmer folgt deinem Suchstatus und endet, wenn QT deaktiviert oder der Knopf ausgeblendet wird. Knopf und Logo behalten ihre bisherige Größe.

## 5.16.5

Gruppenmeldungen nehmen mit einem kürzeren Präfix weniger Platz ein.

### Kompakte Gruppenmeldungen

- Questfortschritt für Gruppenmitglieder ohne QuestTogether beginnt wieder mit [QT] statt [QuestTogether].
- Die Nachrichten halten weiterhin die Chatlängengrenze ein und schneiden in keiner Sprache einzelne Zeichen ab.

## 5.16.4

Deine Blaseneinstellungen bleiben nach dem Bearbeitungsmodus erhalten. Auf vollen Karten bekommen Spieler in deiner Nähe Vorrang.

### Blaseneinstellungen behalten

- Beim Schließen des HUD-Bearbeitungsmodus bleiben Schriftgröße, Anzeigedauer und Position deiner QT-Blase erhalten, statt zurückgesetzt zu werden.
- Das QT-Blasenfenster hat einen eigenen Knopf zum Speichern und einen Hinweis auf den Speicherstand. Änderungen werden sofort angewendet; „Änderungen speichern“ legt fest, wohin „Änderungen verwerfen“ zurückkehrt.
- Wenn du nach dem Speichern weiter anpasst, stellt das Zurücksetzen die zuletzt gespeicherten QT-Einstellungen wieder her.

### Nahe Spieler bevorzugen

- Kommen mehr als 128 passende Kartenpunkte infrage, zeigt die Weltkarte beziehungsweise Minimap bevorzugt die Spieler mit der geringsten Entfernung zu deinem Charakter.
- Ist der Cache mit 512 Standorten voll, bleiben nahe Spieler vor weiter entfernten Neuankömmlingen gespeichert. Verschieben und Zoomen der Karte ändern diese Entfernungspriorität nicht.
- Die bisherigen Obergrenzen bleiben bestehen. Für diese Auswahl werden keine zusätzlichen Nachrichten gesendet.

## 5.16.3

Die Einstellungen sind übersichtlicher angeordnet. Eine verlinkte Statusübersicht zeigt dir die wichtigsten gespeicherten Vorgaben.

### Einstellungen nach Aufgabe geordnet

- „Gruppen & Teilen“ ersetzt „Verschiedenes“ und bündelt Partnersuche, Beitrittsanfragen und die Erlaubnis zum Teilen von Quests.
- Feier-Emotes findest du unter „Wo ankündigen“. Die Sichtbarkeit des Minimapknopfs liegt auf der Hauptseite unter „Allgemein“; Debugwerkzeuge und erneute Questerfassung sind unter „Fehlerbehebung“ zusammengefasst.
- Gruppenquestvergleich und Questpartnersuche stehen bei den Schnellaktionen an erster Stelle. Deine bisherigen Einstellungen bleiben erhalten.

### Statusübersicht mit direkten Links

- Die Übersicht zeigt Partnersuche, Standortfreigabe und -anzeige, Anfrageregeln, Meldungsausgabe sowie Einstellungen für Quest- und Spieler-Namensplaketten.
- Du siehst das aktive Profil, die installierte Version und gegebenenfalls eine erkannte neuere Version. Bei deaktiviertem QT ist ausdrücklich erkennbar, dass die Übersicht gespeicherte Vorgaben zeigt.
- Ein Klick auf eine Abschnittsüberschrift öffnet die zugehörigen Einstellungen. Die Übersicht wächst mit dem Text und hält sich bei geöffneter Seite aktuell.

## 5.16.2

Spielertooltips zeigen jetzt, wer QuestTogether verwendet. Der goldene Schimmer macht Spieler auf Partnersuche deutlicher sichtbar.

### QT im Spielertooltip

- Wenn du den Charakter, die Namensplakette oder den Einheitenrahmen eines QT-Spielers überfährst, zeigt der Tooltip einen Hinweis auf QuestTogether. Bei aktiver Partnersuche kommen der Suchstatus und ein leuchtendes QT-Logo hinzu.
- Der QT-Bereich passt sich Breite und Skalierung des Tooltips an und hält Abstand zu dessen Gesundheitsleiste. Ist unten zu wenig Platz, erscheint er oberhalb des Tooltips.

### Deutlichere Partnersuche

- Der goldene Schimmer an Namensplaketten reicht jetzt doppelt so weit um das Logo; das Logo selbst bleibt gleich groß.
- Symbole und Schimmer zeigen tatsächliche QT-Nutzer und ihren aktuellen Suchstatus an.

## 5.16.1

Spieler auf Questpartnersuche sind besser erkennbar. Auf der Karte kannst du außerdem sehen, welche Quest sie gerade verfolgen.

### Leuchtende Spielerlogos

- Das Namensplakettenlogo von Spielern auf Partnersuche erhält einen kräftigeren goldenen Schimmer, der sanft pulsiert. Das Logo selbst bleibt ruhig.

### Die aktuell verfolgte Quest

- Überfahre den Weltkarten- oder Minimap-Punkt eines suchenden Spielers, um seine für die Navigation ausgewählte Quest zu sehen. Beide Spieler benötigen dieses Update.
- Die Questangabe wird ungefähr alle 20 Sekunden erneuert und nur geteilt, solange sowohl Questpartnersuche als auch Standortfreigabe aktiv sind.
- Wenn möglich, erscheint der Titel in deiner Sprache; andernfalls wird der Titel des Absenders oder die Quest-ID verwendet. Ältere QT-Versionen behalten ihre vorhandenen Punkte und Suchstatusanzeigen.

## 5.16.0

QT unterstützt jetzt alle WoW-Sprachen. Unterstützte Questereignisse anderer Spieler können in deiner Spielsprache erscheinen.

### Alle WoW-Sprachvarianten

- Menüs, Einstellungen und Versionshinweise gibt es auf Englisch, Deutsch, Französisch, europäischem und lateinamerikanischem Spanisch, brasilianischem Portugiesisch, Russisch, Italienisch, Koreanisch sowie in vereinfachtem und traditionellem Chinesisch.
- Lateinamerikanisches Spanisch hat eigene Texte und verwendet nicht mehr die europäische Variante.

### Questfortschritt in deiner Sprache

- Unterstützte Ereignisse aktualisierter QT-Clients können in Chatprotokollen und Blasen in deiner Sprache erscheinen. Wo verfügbar, werden lokale Questtitel verwendet; die Fortschrittszahlen stammen weiterhin vom Absender.
- Lässt sich ein übersetzter Zieltext nicht sicher zuordnen, zeigt QT stattdessen eine lokalisierte Zielnummer mit Anzahl, Prozentwert, Abschluss- oder Fortschrittsstatus.
- Bei älteren QT-Versionen und im öffentlichen Gruppenchat bleibt die Formulierung des Absenders erhalten. Liefert WoW keinen lokalen Questtitel, verwendet QT den ursprünglichen Titel oder die Quest-ID. Gleichsprachige Meldungen behalten ihren ausführlichen Wortlaut.

### Questtitel

- Der Questvergleich bevorzugt verfügbare Titel in deiner Sprache. Lokalisierte Questlinks mit Satzzeichen außerhalb des ASCII-Zeichensatzes bleiben zuverlässiger anklickbar.

## 5.15.0

Über das QT-Spielermenü kannst du anfragen, ob du einer Questgruppe beitreten darfst.

### Einer Gruppe beitreten

- Liegt eine aktuelle Gruppeninformation vor, zeigt das Menü gruppierter QT-Spieler „Beitritt anfragen“ statt „Einladen“. Beide Spieler brauchen dieses Update; der anfragende Spieler muss allein sein.
- Der Empfänger kann ablehnen oder eine gewöhnliche WoW-Einladung schicken, sofern er einladen darf und in einer normalen Gruppe noch Platz ist. Zum Beitritt nimmst du die WoW-Einladung wie üblich selbst an.

### Einladungen auf Wunsch automatisieren

- Zwei neue Optionen erlauben automatische Einladungen: für Charakterfreunde oder für andere Spieler, solange du nach Questpartnern suchst. Beide sind standardmäßig aus und im Anfragedialog sowie unter „Verschiedenes“ verfügbar. Battle.net-Accountfreunde zählen nicht dazu.
- Anfragen laufen ab und berücksichtigen Ignorierlisten, Gruppenwechsel und Spielbeschränkungen. QT verlässt deine Gruppe nicht und nimmt keine Einladungen für dich an.

## 5.14.1

Gruppenmeldungen nennen das Addon jetzt ausgeschrieben.

### Gruppenchat

- Vor Meldungen im Gruppenchat steht [QuestTogether] statt [QT]. So können andere Spieler das Addon leichter finden.

## 5.14.0

QuestTogether ist in fünf weiteren Sprachen verfügbar. Außerdem kannst du Gruppenmitglieder ohne QT über den Gruppenchat auf dem Laufenden halten.

### Deine Spielsprache

- Die Oberfläche unterstützt jetzt Deutsch, Französisch, Spanisch, brasilianisches Portugiesisch und Russisch. QT richtet sich nach deiner Spielsprache; fehlt ein Text, wird Englisch verwendet.
- Einstellungen, Menüs, Tooltips, Questvergleiche und Versionshinweise sind lokalisiert. Questnamen und Fortschrittstexte anderer Spieler bleiben in deren Originalsprache.
- Auf unserem Discord gibt es die Versionsmeldungen auch in fünf eigenen Sprachkanälen.

### Auch Gruppenmitglieder ohne QT informieren

- Unter „Wo ankündigen“ kannst du deine eingeschalteten Ereignismeldungen zusätzlich im Gruppenchat ausgeben lassen, wenn mindestens ein Gruppenmitglied noch nicht als QT-Nutzer erkannt wurde. Die Option ist anfangs aktiv und lässt sich abschalten.
- Das gilt auch für automatisch zusammengestellte Instanzgruppen, nicht aber für Schlachtzüge oder Solospiel. Meldungen anderer Spieler werden nicht weitergeleitet.

## 5.13.1

Diese Wartung verbessert die Erholung von Questmarkierungen und entfernt veraltete Blasen und Spielerlogos. Einstellungen und Debugfenster reagieren ebenfalls zuverlässiger.

### Questmarkierungen und Spieleranzeigen

- Nach dem Schließen gesperrter Ansichten kehren Questsymbole und Gesundheitsleistenfarben korrekt zurück. Verzögerte Questerfassungen behalten ihre Wartezeit; bei kurzzeitig fehlenden Tooltipdaten bleiben die vorgesehenen Wiederholungsversuche erhalten.
- Meldungsblasen werden entfernt, wenn eine Spieler-Namensplakette im Kampf verschwindet oder anderweitig verwendet wird. Bei geschützten oder unzugänglichen Frames wartet die Bereinigung, bis sie zulässig ist.
- Standorte und Anwesenheitsdaten erholen sich nach Deaktivierung von QT, Gebietswechsel und erneuter Aktivierung. Späte Rücknahmen von Standort- oder Suchstatusmeldungen geben bereits abgemeldeten Spielern kein neues QT-Logo mehr.

### Einstellungen und Fenster

- Die Option zur Questpartnersuche bleibt mit Änderungen durch Befehle, Menüs und Profile synchron.
- Das Debugfenster beendet unterbrochenes Ziehen und Größenändern korrekt, sobald Beschränkungen enden – auch wenn das Fenster inzwischen ausgeblendet wurde.

### Prüfungen und Veröffentlichung

- Die Tests erkennen unzulässige Framezugriffe auch dann, wenn ein Fehler intern abgefangen wird.
- Die Veröffentlichungsprüfung bricht ab, solange Implementierungsänderungen noch nicht eingecheckt sind. So landen die vorgesehenen Korrekturen auch im Download.

## 5.13.0

Ein goldener Schimmer kennzeichnet Spieler auf Partnersuche. Dazu kommen einfachere Standortoptionen und ein Hinweis, wenn andere Spieler bereits eine neuere stabile QT-Version nutzen.

### Questpartner auf einen Blick

- Wer nach Questpartnern sucht, erhält einen sanften goldenen Schimmer um seinen klassenfarbigen Punkt auf Weltkarte und Minimap sowie um sein QT-Namensplakettenlogo. Wird der Status beendet oder läuft er ab, verschwinden die Hervorhebungen.
- Unter „Spielerstandorte“ kannst du beide Karten auf Spieler beschränken, die nach Questpartnern suchen. Dieser Filter ist standardmäßig aus.
- Das Neuigkeitenfenster im Spiel stellt normale und leuchtende Logos und Kartenpunkte nebeneinander dar. Gold bedeutet: Dieser Spieler sucht Questpartner.

### Einfachere Standortfreigabe

- „Meinen Standort teilen“ und „Andere Spieler anzeigen“ gelten jeweils gemeinsam für Weltkarte und Minimap.
- In neuen Profilen sind beide Optionen aktiv. Bereits abgeschaltete Standortfreigaben bleiben beim Update abgeschaltet.

### Hinweise auf neuere Versionen

- Meldet ein anderer Spieler eine neuere stabile QT-Version, erscheint in deinem gewählten QT-Chatfenster ein Updatehinweis.
- Die erkannte Version wird charakterübergreifend gespeichert. Der Hinweis erscheint einmal pro Neuladen, bis du diese oder eine neuere Version installierst. Alpha- und Betaversionen lösen ihn nicht aus.
- Versionsmeldungen sind klein und werden selten gesendet. QT erkennt Versionsangaben auch in vorhandenen Pingantworten.

## 5.12.0

Mit „Suche nach Questpartnern“ zeigst du anderen, dass du Gesellschaft suchst. Standortanzeigen und Minimap-Tooltips wurden ebenfalls überarbeitet; Forever und Retail behandeln Kriegsmodus und Realms jetzt getrennt.

### Gesellschaft zum Questen suchen

- Dein Suchstatus erscheint im Spielermenü und in den Tooltips deiner Kartenpunkte. Er schaltet weder Standortfreigaben ein noch verschickt er Einladungen.
- Umschalten kannst du ihn im Minimapmenü, unter „Verschiedenes“ oder mit /qt lfg. Mit /qt lfg on, off oder status setzt oder prüfst du ihn gezielt. Er ist anfangs aus und wird pro Profil gespeichert.
- Bleiben Aktualisierungen aus, verfällt der Status. Ignorierte Spieler werden ausgeschlossen; bei deaktiviertem QT wird deine Suchmeldung pausiert.

### Retail und Forever

- In Forever entfallen Kriegsmodusangaben in Spielerpunkt-Tooltips, Queststandorten und Pingausgaben. Pings lassen dort auch Realmnamen weg, behalten aber vollständige Spielernamen bei.
- Nahe Questmeldungen benötigen in Forever keine Retail-Kriegsmodusdaten mehr. Kartenpunkte bleiben auch über Phasengrenzen sichtbar, damit du Spieler zum Gruppieren finden kannst.
- In Retail wird der aktive Kriegsmodus verwendet, sofern er bekannt ist. Unbekannter oder nicht unterstützter Kriegsmodus erscheint nicht mehr fälschlich als ausgeschaltet.

### Stabilere Kartenpunkte

- Kurzzeitig fehlende Koordinaten lassen deinen Punkt nicht sofort verschwinden. Die letzte gemeldete Position bleibt bis zu zwei Minuten erhalten; ältere Angaben zeigen ihr Alter im Tooltip. Widerrufene Standortfreigaben werden bei verfügbarer Kommunikation weiterhin sofort zurückgezogen.
- Bewegungsmeldungen werden höchstens alle zehn Sekunden gesendet. Für unbewegte Spieler bleiben die Anwesenheitsmeldungen im Abstand von zwanzig Sekunden erhalten, damit ältere Clients kompatibel bleiben.
- Der Standortcache fasst bis zu 512 Spieler. Pro Karte werden weiterhin höchstens 128 Punkte gezeichnet. Spieler außerhalb des angezeigten Kartenausschnitts verbrauchen dafür keinen Platz mehr.

### Zuverlässigere Spielerlogos

- QT liest die aktuelle Einstellung für freundliche Spieler-Namensplaketten und behebt dadurch fehlende Logos in aktuellen Forever- und Retail-Clients.
- Links platzierte Logos rücken bei sichtbaren Buffs nach außen und kehren zurück, sobald die Buffs verschwinden.
- Alle unterstützten QT-Nachrichten identifizieren ihren Absender. Ein begrenzter Cache merkt sich QT-Spieler bis zum Neuladen der Oberfläche; verpasste Anwesenheitsmeldungen allein entfernen ihr Logo daher nicht mehr. Ausdrückliche Abmeldungen und ignorierte Spieler werden weiterhin entfernt. Zusätzliche Nachrichten sind dafür nicht nötig.

### Minimap-Tooltip

- Der QT-Minimap-Tooltip verwendet eine eigene Darstellungsebene und kann dadurch über Aktionsleisten erscheinen. Er verschwindet, wenn der Knopf nicht mehr verfügbar ist oder Spielbeschränkungen einsetzen.

## 5.11.0

Finde QT-Spieler auf der Karte, erkenne sie an Namensplaketten und vergleiche gezielt ihre Quests. Du entscheidest selbst, welche Standortdaten du teilst und welche du sehen möchtest.

### QuestTogether-Spieler finden

- Bei eingeschalteten freundlichen WoW-Namensplaketten kann neben QT-Spielern das Rollenlogo erscheinen. „Spieler-Namensplaketten“ ist standardmäßig aktiv; das Logo sitzt mit Abstand links. Du kannst auch rechts, oben oder vor dem Namen wählen, ohne die Gesundheitsleisten einzufärben.
- Spieler, die ihren Standort teilen, erscheinen auf Weltkarte und Minimap als klassenfarbige Punkte. Darüberfahren zeigt Name, Fraktion, Volk, Klasse und Stufe; ein Klick öffnet das QT-Spielermenü.
- Unter „Spielerstandorte“ sind Teilen und Anzeigen für Weltkarte und Minimap getrennt einstellbar. Alle vier Optionen sind anfangs aktiv. Die Anwesenheit für Namensplakettenlogos kann weiterhin gemeldet werden, auch wenn beide Standortfreigaben aus sind.
- Standorte werden regelmäßig erneuert und nach Ablauf entfernt. Beide Spieler brauchen das aktualisierte Addon. Ein Kartenpunkt bestätigt nicht, dass ihr euch in derselben Phase oder auf demselben Layer befindet.

### Einzelne Spieler oder die ganze Gruppe vergleichen

- „Quests vergleichen“ im Spielermenü vergleicht nun nur dich mit dem ausgewählten Spieler – auch mit erreichbaren QT-Spielern außerhalb deiner Gruppe. Den Gruppenvergleich findest du weiterhin im Minimapmenü, in Questnamen-Menüs und unter /qt compare.
- Quests teilen und anfordern bleibt Gruppenmitgliedern vorbehalten. Der Einzelvergleich erklärt, wann dafür eine Gruppe nötig ist oder der ausgewählte Spieler QT benötigt, um antworten zu können.
- Wartet bereits eine Teilanfrage auf einen anderen Spieler, zeigt der Vergleich auch nach einem Zielwechsel an, von wem die Antwort aussteht.

### Feedback und Unterstützung

- Begrüßungsfenster und Einstellungsstartseite bieten einen Discord-Link für Feedback und Hilfe. Er öffnet eine kopierbare Einladung. Kann das Linkfenster nicht erscheinen, wird die Einladung im Chat ausgegeben.

### Fehlerbehebungen

- Ignorierte Spieler werden umfassender ausgefiltert: Neue Protokolleinträge, Blasen, Kartenpunkte, Vergleiche und Teilanfragen werden unterdrückt. Bei Änderungen an der Ignorierliste verschwinden bereits angezeigte Blasen und Standorte.
- Fehlende Questblockgrenzen in Tooltips führen nicht mehr dazu, dass Zieltexte einer anderen Quest fälschlich eine Namensplakette markieren.
- Nach vorübergehenden Kommunikationsfehlern wird das Abschalten einer Standortfreigabe erneut gemeldet. Sind beide Freigaben aus, enthalten auch andere Addonmeldungen keine Standortangaben mehr.
- Spielerlogos werden korrekt entfernt, wenn eine Anwesenheitsmeldung kurz vor dem Weggang abläuft. „Flüstern“ an Kartenpunkten öffnet deinen Chat. Das Protokollziel lässt sich während Spielbeschränkungen nicht über die Einstellungen wechseln.

## 5.10.0

Behalte den Questfortschritt deiner Gruppe und naher Spieler im Blick. Über den Minimapknopf erreichst du Einstellungen, Questvergleich, Questjournal und die neuesten Versionshinweise.

### Quests vergleichen und teilen

- Öffne den Gruppenvergleich über die Minimap, ein Quest- oder Spielermenü oder mit /qt compare. Du siehst, wer welche Quest hat und wie weit die einzelnen Spieler sind.
- Zunächst werden alle Quests der Gruppe angezeigt. Mit der Option zum Ausblenden von Quests, die du nicht hast, beschränkst du die Ansicht auf dein eigenes Journal.
- Bei Gruppenmitgliedern mit dem aktualisierten Addon kannst du teilbare Quests anfordern. Standardmäßig wird um Erlaubnis gefragt; automatisches Teilen lässt sich auf Wunsch einschalten.
- Vergleiche erholen sich nach Karten- oder Kampfbeschränkungen. Neuere Antworten ersetzen ältere. Hinweise zu Wartezeiten und Fehlern erklären, wann eine erneute Anfrage möglich ist.

### Schnellzugriffe und Questmenüs

- Den rollenförmigen Minimapknopf kannst du an eine andere Stelle ziehen. Sein Menü öffnet Einstellungen, Vergleiche, Questjournal und Versionshinweise und lässt dich das Zielfenster des Protokolls ändern. Du kannst den Knopf im Menü ausblenden und unter „Verschiedenes“ wieder einblenden.
- Das Menü eines Questnamens bietet Status, Teilen, Öffnen im Questjournal und den Gruppenvergleich. Beim Teilen oder Öffnen werden die aktuelle Quest und mögliche Spielbeschränkungen erneut geprüft.
- Questtitel in Statuslinks bleiben erhalten, wenn die Quest dein Log verlässt. Die Option zum automatischen Teilen folgt jetzt auch gespeicherten Einstellungen und Profilwechseln.

### Hilfe und Versionshinweise

- Begrüßung und aktuelle Änderungen erscheinen in einem eigenen Fenster statt wiederholt im Chat. Du erreichst es über „Versionshinweise“ im Minimapmenü oder auf der Einstellungsstartseite sowie mit /qt notes, /qt changelog oder /qt patchnotes.
- Bei größeren Versionssprüngen und neuen Funktionsversionen öffnet sich das Fenster automatisch. Kleine Patchupdates enthalten ebenfalls neue Hinweise, öffnen das Fenster aber nicht von selbst.
- Mit /qt help siehst du die normalen Befehle; /qt help debug zeigt Vorschauen, Diagnosen und Entwicklerbefehle.

## 5.9.2

Questnamen im QT-Protokoll öffnen ihr Menü mit einem Links- oder Rechtsklick. Dort stehen zuerst „Status“ und dann „Teilen“.

### Questmenüs im Protokoll

- „Teilen“ verwendet den aktuellen Questlogeintrag, ohne Blizzards ausgewählte Quest zu ändern. Allein, bei Spielbeschränkungen oder bei nicht teilbaren Quests ist die Aktion nicht verfügbar.
- Nach einer Trennlinie lässt sich das QuestTogether-Protokoll zwischen Hauptchat und eigenem Fenster verschieben. Das entspricht der Funktion im Spielernamen-Menü von QT.
- Auch Questnamen in Statusmeldungen sind anklickbar, einschließlich Ersatztiteln aus den Logs anderer Spieler. Beim Formatieren abgeschlossener Questvergleiche bleiben vorhandene Questlinks erhalten; Statusangaben landen nicht mehr in einem zweiten, defekten Link.
- Alle 521 Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2. Sechs Clientprofile, Lua- und Shell-Syntax, die exakte libchev-Revision und Diff-Prüfungen sind erfolgreich. Menüverhalten im Spiel, Zustellung geteilter Quests und Taint auf Engine-Ebene müssen zusätzlich geprüft werden.

## 5.9.1

Eine umfassende Prüfung hat Fehler bei Questerfassung, Namensplaketten, Gebietsaufgaben, Kommunikation und Spieleraktionen behoben.

### Korrekturen aus der Prüfung

- Getrennte Questblöcke in Tooltips übernehmen nicht mehr versehentlich denselben Zieltext. Gültiger Gruppenfortschritt bleibt erhalten; Namensplaketten erholen sich nach Karten-, Instanz-, Gruppen- und Queständerungen.
- Neu angenommene Quests und die erste Erfassung warten auf lesbare Daten. Fortschrittsschritte, die Einordnung von Gebietsaufgaben und unbekannte Standorte bleiben erhalten, ohne falsche Gebietsabgänge oder doppelte Einträge auszulösen.
- Lokalisierte Meldungen und Questvergleiche wurden überarbeitet, einschließlich Nachrichtengrößen, Sendetakt, Wiederholungen, Abbruch und Angaben zur Teilbarkeit.
- Schlägt ein nativer Wegpunkt fehl, folgt QT keinem alten Marker mehr. Während QT deaktiviert ist, werden gesperrte Klickaktionen abgelehnt, ohne wartende Aufgaben zu verlieren.
- Blasentests sind lokale Vorschauen. Sie akzeptieren vollständige Forever-Namen und Namen in Anführungszeichen, ohne die genaue Spieleridentität zu verändern.
- Ein- und Ausschalten, Profilwechsel, das Öffnen des HUD-Bearbeitungsmodus, zulässige Feier-Emotes und Diagnosen wurden korrigiert.
- Die im Spiel verwendbaren Tests sind besser isoliert. Fehlerhafte Testannahmen wurden berichtigt und die Regressionstests erweitert. Lua-Syntaxfehler führen nun auch in der CI zu einem Fehlschlag.
- Alle 516 Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2. Auch die sechs Clientprofile, Syntax, exakte libchev-Revision und Diff-Prüfungen sind erfolgreich. Darstellung im Spiel, Zustellung zwischen zwei Clients und Taint auf Engine-Ebene bleiben gesondert zu prüfen.

## 5.9.0

Feiere Stufenaufstiege gemeinsam mit QuestTogether-Spielern in deiner Nähe. Außerdem reagieren Questmarkierungen zuverlässiger auf Kämpfe und abgeschlossene Ziele.

### Emotes und Questmarkierungen

- Eigene Stufenaufstiege und die von QT-Spielern in der Nähe lösen abgestimmte Emotes aus. Unter „Verschiedenes“ stehen dafür eigene, standardmäßig eingeschaltete Optionen neben den Emotes zum Questabschluss. Die bisherigen Vorgaben zur Spielerauswahl und Entfernung gelten weiterhin.
- Bestätigte Questzielabschlüsse werden sowohl für einzelne Kreaturen als auch für deren Kreaturentyp gemerkt. Taucht im Kampf eine neue Kreatur auf und sind ihre Tooltipdaten nicht verfügbar, bleibt sie unmarkiert – auch wenn ein früheres Exemplar noch als benötigt gespeichert war. Neue offene Ziele können die Markierung wiederherstellen; Änderungen am Queststatus löschen die Abschlussmerker. Unvollständige oder gesperrte Tooltipdaten bedeuten niemals automatisch, dass alle fertig sind.
- Ist die Beutezuordnung einer Kreatur für dich gesperrt, verschwinden Questsymbol und Gesundheitsleistenfärbung sofort, auch im Kampf. QT reagiert auf Besitzerwechsel und prüft die Zuordnung erneut bei Gesundheits- und Bedrohungsänderungen.
- Neue Questgegner lassen sich während gewöhnlicher Kämpfe in der offenen Welt anhand lesbarer Einheitentooltips erkennen. Namensplaketten werden beim Zurückkehren ins Kamerabild, beim Anvisieren und beim Überfahren mit der Maus erneuert. Verzögerte Frames, GUIDs und Questzeilen werden begrenzt erneut geprüft; beim Entfernen einer Einheit wird alte Arbeit verworfen. Symbol und Färbung kehren gemeinsam zurück.
- Die bisherigen Schutzprüfungen für Karten, Instanzen, unzugängliche Daten und geschützte Frames bleiben erhalten. Die Erkennung im Kampf ruft weder Questie noch versteckte Tooltipfenster auf.
- Alle 374 Offline-Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2. Sechs Clientprofile, Lua-Syntax, die exakte Bibliotheksrevision und Diff-Prüfungen sind erfolgreich; die Abschlusscache-Tests reproduzierten zuvor den Fehler. Spielverhalten und Taint müssen zusätzlich im Client geprüft werden.

## 5.8.6

QT geht robuster mit unzugänglichen oder fehlerhaften Namen, Questtiteln, Klassenangaben und eigenen Klassenfarben um.

### Abgesicherte Daten und Bereinigung

- Optionale Daten aus TomTom und Questie werden vor der Verwendung geprüft. Beim Lesen von Questie-Tooltips bricht QT ab, sobald Daten nicht zugänglich sind. Blasensichtbarkeit und Bearbeitungsmodus werden vor der Übergabe an Bedienelemente auf eindeutige Wahrheitswerte normalisiert.
- Der Handler für Ladebildschirme wurde zusammengeführt. Ungenutzte private Argumente und ein ungenutzter Zweig für Beschränkungswerte wurden entfernt; Rückrufe und Rückgabewerte sind klarer behandelt. Die Ausweichwege für moderne und ältere Clients sowie die festgelegte private Bibliotheksrevision bleiben bestehen.
- Alle 336 Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2, einschließlich erweiterter Anpassungsprüfungen für sechs Clientprofile. Neue Regressionstests schlagen mit der vorherigen Implementierung fehl. Lua-Syntax, Bibliotheksrevision und Diff-Prüfungen sind erfolgreich.
- Die verbleibenden Ketho-WoW-API-/LuaLS-Hinweise wurden auch ohne simulierte Offline-Clients geprüft. Beibehaltene Hinweise sind jeweils durch Kompatibilität, Schutzprüfungen, Rückrufe, Bibliotheksverhalten oder Testdaten begründet. Die Spielprüfung in Retail und Forever bleibt davon getrennt.

## 5.8.5

Gebietsaufgaben und Weltquests werden auf modernen Clients wieder richtig auf der Karte erkannt. Auch Abschluss-Emotes kommen besser mit unterschiedlichen Spiel-APIs zurecht.

### API-Kompatibilität und Prüfung

- Auf modernen Clients liest QT questID aus C_TaskQuest.GetQuestsOnMap; für ältere Clients bleiben die frühere API und das Feld questId erhalten. Abschluss-Emotes verwenden bevorzugt C_ChatInfo.PerformEmote und funktionieren damit auch bei abgeschalteten veralteten globalen Funktionen. Fehlende oder fehlschlagende Emote-APIs werden abgefangen.
- Eine ungenutzte Fingerprint-Berechnung für die Gruppenliste und ungenutzte lokale Variablen wurden entfernt. Die Offline-Prüfungen decken moderne und ältere Aufgaben-/Emote-APIs, deren Vorrang, unzugängliche Questdaten sowie fehlende oder fehlerhafte APIs ab.
- Alle 334 Tests bestehen in normaler und umgekehrter Reihenfolge unter Lua 5.1 und 5.2. Die erweiterten API-Prüfungen für sechs Clientprofile, Lua-Syntax und die exakte Bibliotheksrevision sind ebenfalls geprüft. Das tatsächliche Spielverhalten in Retail und Forever muss gesondert bestätigt werden.

## 5.8.4

Diese Wartung betrifft nur die Ablage der Entwicklungsunterlagen.

### Repository aufgeräumt

- Lokale Entwicklungsnotizen gehören nicht mehr zum versionierten Quellcode oder zu den Veröffentlichungspaketen. Am Spielverhalten ändert sich nichts.

## 5.8.3

Beim Einloggen oder Neuladen der Oberfläche zeigt QT einmalig seine Version, die unterstützten Clients und den Befehl zum Öffnen der Einstellungen an.

### Startmeldung und Feedbacklinks

- Die Meldung enthält passende Links zu CurseForge und GitHub für Feedback. Ein Klick öffnet ein Kopierfenster im WoW-Stil. Falls die Linkregistrierung oder das Kopierfenster nicht verfügbar ist, steht die vollständige Adresse direkt im Chat.
- Meldungsverhalten und abgesichertes Kopierfenster werden über die private Bibliothek libchev 1.2.0 bereitgestellt. Ein nicht verfügbarer Helfer für die Startmeldung unterbricht den normalen Addonstart nicht.
- Alle 334 Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2. Client-APIs, Lua-Syntax und die exakte Bibliotheksrevision wurden geprüft. NoPoizen-Smoke-Simulationen prüfen beide Feedbacklinks in sieben Client-/Regelprofilen. Die Darstellung muss zusätzlich im Spiel überprüft werden.

## 5.8.2

Zwei Fehlalarme in /qt test sind behoben. Die Namensplaketten im normalen Spielbetrieb verhalten sich unverändert.

### Isolierte Testdaten

- Die GUID-Abfragen der Testdaten sind von echten Spielern in der Nähe getrennt. Dadurch schlagen Tooltip- und Symbolcache-Prüfungen nicht mehr fälschlich fehl, wenn eine reale Einheit gerade denselben Namensplaketten-Token belegt.
- Die Offline-Testumgebung bildet diesen Zusammenstoß nun nach und reproduziert beide Fehler ohne die Korrektur. Mit der Korrektur bestehen alle 333 Tests in beiden Reihenfolgen unter Lua 5.1 und 5.2 sowie die API-Prüfungen für sechs Clientprofile. Die Bestätigung im Spiel bleibt eine eigene Prüfung.

## 5.8.1

QuestTogether ist in der Addon-Liste leichter zu erkennen.

### Symbol in der Addon-Liste

- Neben QuestTogether erscheint jetzt Blizzards Questsymbol statt des allgemeinen Fragezeichens.

## 5.8.0

QuestTogether unterstützt die aktuellen Classic-Clients zuverlässiger. Das Verhalten in Retail und Forever sowie die gemeinsamen Debugfunktionen bleiben erhalten.

### Classic-Kompatibilität

- QT verarbeitet die Ereignisdaten beim Annehmen von Quests passend zum Client und nutzt abgesicherte Ausweichwege für Questziel-APIs. Ist unbekannt, ob sich eine Quest teilen lässt, wird diese Unsicherheit beibehalten. Hinzu kommen Metadaten für die jeweiligen Spielvarianten und API-Regressionstests für sechs Clients.
- Alle 333 Tests bestehen in beiden Reihenfolgen unter Lua 5.1 und 5.2. Geprüft wurden außerdem sechs Clientprofile, Lua-Syntax, die exakte eingebettete Bibliotheksrevision sowie NoPoizen-Smoke-Tests und das Paket. Die neuen API-Anpassungen müssen noch im Spiel bestätigt werden.
- CLIENT_COMPATIBILITY.md enthält die zugrunde liegenden Quellen, den Geltungsbereich und die Grenzen der bisherigen Prüfungen.

## 5.7.7

Überlappende Debugfenster und ihre Bedienelemente bleiben mit libchev 1.1.3 in einer gemeinsamen WoW-Stapelgruppe. Kategoriemenüs gehören dadurch sichtbar zu ihrer Konsole.

### Namensplaketten und Charakternamen

- Neue Einstellungen platzieren Questzielsymbole links an der Namensplakette. Bereits gespeicherte Positionen werden nicht verändert.
- Bei deinem eigenen Namen berücksichtigt QT in Forever die Einstellung „My Last Name“. Die Nachnamen anderer Spieler bleiben wie im Spiel selbst sichtbar. Für Kommunikation, Gruppenabgleich, Namensplaketten und Spieleraktionen werden weiterhin vollständige Namen verwendet; vorhandene Profil- und Positionsschlüssel deiner persönlichen Blase bleiben erhalten.
- Eigene Questmeldungen erscheinen nicht mehr doppelt, wenn der Kanal deinen vollständigen Namen in einem anderen Format zurückliefert. Regressionstests decken die lokale Meldung samt Kanal- und Gruppenecho sowie einen anderen Charakter mit gleichem Vornamen ab.
- Alle 331 Tests bestehen in beiden Reihenfolgen unter Lua 5.1/5.2. Die neue Standardposition der Symbole und das Zusammenspiel mehrerer Fenster müssen zusätzlich im Spiel bestätigt werden.

## 5.7.6

Alle drei Addons verwenden dieselbe private Debugkonsole aus libchev 1.1.2. Ihre WoW-Fenstergrafik wird jetzt ohne Verzerrung dargestellt.

### Debugkonsole und Prüfung

- Die gemeinsame Konsole bietet Kategorie- und Suchfilter, Kopierfunktionen, Testergebnisse, Diagnoseberichte und, soweit verfügbar, Zeitstempel. Am Ende eines Testlaufs erscheint genau eine Zusammenfassung. Explizite Texturgrenzen beheben die gestreckte Rahmengrafik.
- QuestTogether liefert weiterhin seine eigenen Questdiagnosen und isolierten Tests; die Bibliothek übernimmt Konsole und allgemeine Debugfunktionen. Die Befehle dafür sind /qt test, /qt debug und /qt diagnostics.
- Alle 324 Tests bestehen in beiden Reihenfolgen unter Lua 5.1/5.2. Die korrigierte Fenstergestaltung wurde im Spiel bestätigt. Weitere Prüfungen von Spielbeschränkungen und tatsächlichem Spielverhalten stehen davon getrennt.

## 5.7.6-beta.3

Die gemeinsame Debugkonsole verwendet jetzt libchev 1.1.1 und erhält wieder die vertraute WoW-Fenstergestaltung.

### Darstellung und Testergebnisse

- Die Konsole sieht in allen beteiligten Addons wieder wie ein WoW-Fenster aus. Die doppelte Testzusammenfassung entfällt; die abschließende Zusammenfassung bleibt im begrenzten Verlauf erhalten.
- Suche, Kategorien, Kopieren, Scrollen, Tests und Diagnosen funktionieren weiterhin gemeinsam. Die vorhandenen Prüfungen auf Spielbeschränkungen bleiben bestehen.
- Für beta.2 wurden alle 324 QT-Tests in Forever 1.60.1, Build 70009, als bestanden gemeldet. Die sieben im Spiel geladenen Testdateien wurden außerdem auf ungültige Rechenoperationen untersucht: Es gab weder absichtliche NaN-Erzeugung noch Divisionen durch null. Dieses frühere Spielergebnis bestätigt jedoch nicht die neue Fenstergestaltung.
- Bitte nach /reload die Konsole mit /qtd öffnen, /qt test ausführen und Fenstergestaltung sowie die einmalige Zusammenfassung prüfen. Darstellung und Beschränkungs-/Taint-Verhalten dieser Revision müssen weiterhin im Spiel bestätigt werden.
- Alle 324 Tests bestehen vorwärts und rückwärts unter Lua 5.1.5 und 5.2.4; jeder Kommandozeilendurchlauf liefert genau eine Zusammenfassung. Das entpackte Installations-ZIP mit 26 Dateien besteht die Tests unter beiden Versionen. Die 23 Lua-Dateien, 22 TOC-Einträge, das Bibliotheksmanifest sowie Formatierungs- und Diff-Prüfungen sind ebenfalls geprüft.
- Verwendete Bibliotheksrevision: 2feea04bab60ba1c1b91bd01ab8a58ce02e091a9. Für QT ist noch keine GitHub-CI eingerichtet; die CI der Bibliothek ist erfolgreich durchgelaufen.

## 5.7.6-beta.2

Das bisherige Debugfenster weicht der gemeinsamen Konsole aus libchev v1.1. Die Bibliothek wird mitgeliefert und braucht keine eigene Installation.

### Die gemeinsame Debugkonsole

- Die Konsole bietet für alle Addons dieselben Kategoriefilter, eine Suche mit unscharfen Treffern oder exakten Ausdrücken in Anführungszeichen sowie Auswählen, Kopieren, Leeren, Neuladen, Tests und Diagnosen. Auch das automatische Mitrollen des Protokolls ist vereinheitlicht.
- Mit /qt test öffnest du die aktuellen Ergebnisse. Ein weiterer Durchlauf ersetzt die alten TEST-Einträge und entfernt überholte Suchfilter.
- Mit /qt diagnostics [questID] oder /qt diag [questID] wird der aktuelle zwischengespeicherte Bericht in derselben Konsole neu aufgebaut. Innerhalb der gemeinsamen Exportgrenze bleiben die jüngsten Ereignisse erhalten.
- Die Bibliothek übernimmt die bisherigen Konsolen-Rückrufe und Dropdowns von QT samt Prüfungen auf Spielbeschränkungen und addon-eigene Fenster. Questdaten, Ankündigungen, Namensplaketten, Kommunikation und die Isolation der QT-Tests bleiben bei QuestTogether.
- Darstellung und Taint-Verhalten dieser Beta sind in Retail und Forever noch zu prüfen. Nach /reload bitte /qt test und /qt diagnostics ausführen und Filter, Suche, Kopieren, Leeren, Größenänderung, Scrollen, wiederholte Tests sowie den Wechsel zwischen Berichten und Protokollen ausprobieren – mit den üblichen Addons und auch bei Kampf- und Beschränkungswechseln.
- Alle 324/324 Tests bestehen in beiden Reihenfolgen unter Lua 5.1.5 und 5.2.4. Die 23 Lua-Dateien, 22 TOC-Einträge und das Manifest der festgelegten Bibliotheksrevision wurden geprüft. Auch das entpackte Installations-ZIP besteht sämtliche 324 Tests in der separaten Offline-Testumgebung. Bibliotheksrevision: 1f2cd0eaabb692fd0befd51dbdadeb7e07beb3c6.

## 5.7.6-beta.1

Die Together-Addons nutzen künftig gemeinsame Hilfsfunktionen aus libchev v1.0.0. Die Bibliothek ist bereits enthalten; du musst nichts zusätzlich installieren.

### Änderungen dieser Beta

- Protokolle, Diagnosen, abgesicherte Rückrufe, aufgeschobene Aufgaben und die Testausführung werden über libchev gemeinsam bereitgestellt. QuestTogether verwaltet Quests, Gruppen, Namensplaketten und den Umgang mit gesperrten Spielaktionen weiterhin selbst. Die Laufzeitdaten der einzelnen Addons bleiben getrennt.
- Diagnoseberichte enthalten Angaben zu Spielclient, Addon und Bibliothek. Wird das Kopierfenster voll, bleiben die neuesten Ereignisse erhalten.
- Koordinatenlinks lassen sich auch bei deaktiviertem QT verwenden, soweit das Spiel es zulässt. Hintergrundaufgaben bleiben angehalten; veraltete Timer werden verworfen.
- Mit /qt test stehen 315 Prüfungen bereit: die bisherigen 300, zehn Prüfungen der gemeinsamen Bibliothek und fünf zusätzliche Regressionstests für die Einbindung.
- Alle 315 Tests bestehen in beiden Ausführungsreihenfolgen unter Lua 5.1.5 und 5.2.4. Auch Lua-Syntax, Ladereihenfolge in der TOC und das Manifest der eingebetteten Revision samt Prüfsummen wurden geprüft. Verwendeter libchev-Stand: 09ac76eb6fe8e9589b809188652950c3cd9e444c.
- Diese Fassung ist eine Beta. Darstellung und Taint-Verhalten nach der Auslagerung müssen noch in Retail und Forever geprüft werden. Lade die Oberfläche neu, führe /qt test und /qt diagnostics aus und probiere Quests, Fortschrittsblasen, Namensplaketten und Koordinatenlinks mit deinen üblichen Addons aus – auch im Kampf, beim Gebietswechsel, nach Aus- und Einschalten von QT und nach dem Neuladen.
- Die frühere Bestätigung der 300 Tests in Retail bezog sich auf v5.7.5; sie bestätigt nicht die Änderungen dieser Beta.
