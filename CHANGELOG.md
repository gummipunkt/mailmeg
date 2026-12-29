# Changelog

Alle nennenswerten Änderungen an MailMeG. Versionen folgen [Semantic Versioning](https://semver.org/lang/de/).
All notable changes to MailMeG. Versions follow [Semantic Versioning](https://semver.org/).

## [1.17.0] – 2026-12-29

- **Neuer Fensteraufbau „Fokus“** (Standard; der bisherige mit drei Spalten bleibt unter Einstellungen → Allgemein → Fensteraufbau wählbar): Links steht eine schmale Leiste mit den Postfächern als Symbolen – per Knopf lässt sie sich mit Namen und Labels verbreitern. Der Posteingang ist eine einzige breite Liste, nach Tagen gruppiert, darüber liegen Bündel (Gmail-Kategorien und eigene Labels mit Ungelesenem), daneben „Dein Tag“ mit den Terminen von heute. Ein Klick auf eine E-Mail zeigt die Konversation anstelle der Liste (zurück mit dem Pfeil, Esc oder ⌘[); daneben steht, mit wem man schreibt: weitere Konversationen mit der Person, der nächste gemeinsame Termin, „Schreiben“ und „Alle E-Mails“
  · **New window layout “Focus”** (default; the previous three columns stay available in Settings → General → Window layout): a slim rail on the left holds the mailboxes as symbols – a button widens it to show names and labels. The inbox is one wide list grouped by day, with bundles above it (Gmail categories and your own labels that hold unread mail) and “Your Day” with today’s events next to it. A click on an email shows the conversation in place of the list (back with the arrow, Esc or ⌘[); next to it is who you are writing with: other conversations with that person, the next event you share, “Write” and “All Email”

- **MCP-Server für Assistenten**: Claude (Code und Desktop) und andere Programme, die das Model Context Protocol sprechen, können E-Mails und Kalender von MailMeG nutzen – suchen, Konversationen lesen, Termine ansehen; je nach Freigabe auch Entwürfe schreiben und Termine anlegen oder senden, archivieren, löschen und Einladungen beantworten. Standard ist aus; eingeschaltet wird er unter Einstellungen → Assistenten, wo auch die fertigen Verbindungsangaben zum Kopieren stehen. Der Server ist nur auf dem eigenen Mac erreichbar, verlangt ein Kennwort und läuft, solange MailMeG geöffnet ist
  · **MCP server for assistants**: Claude (Code and Desktop) and other programs that speak the Model Context Protocol can use MailMeG’s email and calendars – search, read conversations, look at events; depending on what you allow also write drafts and create events, or send, archive, delete and answer invitations. Off by default; switched on in Settings → Assistants, which also shows the connection details ready to copy. The server can only be reached on your own Mac, asks for a token and runs while MailMeG is open

- **Erscheinungsbild wählbar**: „Wie das System“, „Hell“ oder „Dunkel“ (Einstellungen → Allgemein → Darstellung) – unabhängig davon, was macOS gerade eingestellt hat
  · **Appearance can be chosen**: “Match System”, “Light” or “Dark” (Settings → General → Appearance) – independent of what macOS is set to
- **Solarized** als neue Farbstimmung: cremefarbene bzw. tief petrolfarbene Flächen und die acht Solarized-Akzentfarben für Ordner, Profilbilder, Auswahl, Knöpfe und Links. Hell und Dunkel folgen dem Erscheinungsbild
  · **Solarized** as a new colour mood: cream or deep teal surfaces and the eight Solarized accents for folders, pictures, selection, buttons and links. Light and dark follow the appearance

- **Behoben**: Das Schreibfenster konnte abstürzen, wenn macOS beim Tippen einen Wortvorschlag einblendete
  · **Fixed**: the compose window could crash when macOS showed an inline word prediction while typing

## [1.16.0] – 2026-11-26

- **In der Konversation suchen** (⌘F oder die Lupe neben dem Betreff): E-Mails, die den Text enthalten, werden aufgeklappt und ins Bild geholt, die Fundstellen im Text markiert; ↩ springt zur nächsten. Das Postfach durchsucht jetzt ⌥⌘F
  · **Find in the conversation** (⌘F or the magnifier next to the subject): messages containing the text unfold and scroll into view, the matches are marked in the text; ↩ goes to the next. The mailbox search is now ⌥⌘F
- **Alle Anhänge sichern** ist deutlicher: ein Knopf neben dem Betreff sichert alle Dateien der Konversation (auch aus eingeklappten E-Mails), der Knopf in der E-Mail zählt eingebettete Bilder mit, und jede Anhang-Kachel zeigt ihren Sichern-Knopf dauerhaft
  · **Save all attachments** is more obvious: a button next to the subject saves every file of the conversation (also from folded messages), the button inside a message counts embedded images too, and each attachment tile always shows its save button
- **Eingebettete Bilder sichern**: Rechtsklick auf ein Bild in der E-Mail → „Bild sichern unter …“ fragt nach dem Ort und speichert es
  · **Saving embedded images**: right-click an image in the email → “Save Image As…” asks where and saves it
- **⌘← und ⌘→** (oder ⌥ mit den Pfeilen) in der Nachrichtenliste lösen für die Auswahl dieselben Aktionen aus wie das Wischen nach links und rechts; abschaltbar unter Einstellungen → Allgemein
  · **⌘← and ⌘→** (or ⌥ with the arrows) in the message list trigger the same actions for the selection as swiping to the left and right; can be turned off in Settings → General
- **Durchsichtiger Hintergrund** jetzt per Regler statt in fünf Stufen, mit feinerer Abstufung im unteren Bereich: von kaum merklich bis fast ganz
  · **See-through background** is now a slider instead of five steps, with finer gradation at the lower end: from barely noticeable to almost fully

## [1.15.0] – 2026-11-24

- **Native Fenster-Toolbar**: Abrufen, Filter und „Neue E-Mail“ stehen über der Liste, Antworten, Allen antworten, Weiterleiten, Archivieren, Löschen, Labels, Gelesen/Ungelesen und „Weitere Aktionen“ über der Konversation – als System-Toolbar mit Glas-Knöpfen auf macOS 26, mit Überlaufmenü bei schmalem Fenster. Im Kalender liegen Heute, Zurück/Weiter, die Ansichten, „Neuer Termin“ und das System-Suchfeld in der Toolbar
  · **Native window toolbar**: Get Mail, Filter and “New Message” sit above the list, Reply, Reply All, Forward, Archive, Delete, Labels, Read/Unread and “More Actions” above the conversation – as the system toolbar with glass buttons on macOS 26 and an overflow menu in narrow windows. In the calendar, Today, Back/Forward, the views, “New Event” and the system search field are in the toolbar
- **Neues Design**: Das Fenster liegt auf einem kräftigen Farbverlauf (Aurora: Violett und Blau), der als ein Bild hinter allen Spalten und der Glas-Seitenleiste durchläuft; Liste, Konversation und Kalender sind durchscheinende, mattierte Flächen darauf. Ordner haben kräftige Symbolkacheln, Profilbilder leuchtende Verläufe. Unter Einstellungen → Allgemein → Darstellung gibt es vier **Farbstimmungen** (Aurora, Lagune, Abendrot und das ruhige Pastell von bisher) sowie Regler für die Farbintensität und die Deckkraft der Flächen
  · **New design**: the window sits on a vivid gradient (Aurora: violet and blue) that runs as one picture behind all columns and the glass sidebar; the list, the conversation and the calendar are translucent frosted sheets on it. Folders have vivid icon tiles, pictures bright gradients. Settings → General → Appearance offers four **colour moods** (Aurora, Lagoon, Sunset and the calm pastel from before) and sliders for the colour intensity and the opacity of the sheets
- **Dateien aus dem Finder in eine E-Mail ziehen**: Sie werden angehängt, statt dass ihr Pfad im Text landet – im Text, irgendwo im Verfassen-Fenster oder auf dem Schnellantwort-Feld (das dann die ausführliche Antwort öffnet). Im Finder kopierte Dateien lassen sich auch mit ⌘V anhängen; große Dateien gehen wie beim Knopf automatisch über Google Drive
  · **Drag files from the Finder into an email**: they are attached instead of their path ending up in the text – on the text, anywhere in the compose window or on the quick reply field (which then opens the full reply). Files copied in the Finder can also be attached with ⌘V; large files go via Google Drive automatically, as with the button
- **Wischen in der Nachrichtenliste**: mit zwei Fingern nach links archivieren, nach rechts löschen – die Zeile folgt den Fingern, dahinter erscheint die farbige Aktion mit Symbol. Was links und rechts passiert, lässt sich unter Einstellungen → Allgemein wählen (Archivieren, Löschen, Gelesen/Ungelesen, Markieren, Spam, Nichts)
  · **Swiping in the message list**: two fingers to the left archive, to the right delete – the row follows the fingers and reveals the coloured action with its icon. Settings → General chooses what left and right do (Archive, Delete, Read/Unread, Star, Spam, Nothing)
- **Gmail-Filter** in den Einstellungen (neuer Reiter „Filter“): die Filter des Kontos ansehen, neue anlegen, bestehende ändern und löschen – nach Absender, Empfänger, Betreff, Wörtern und Anhang; mit Posteingang überspringen, als gelesen markieren, Stern, Label, wichtig, nie Spam, löschen. Zum Ändern fragt Google einmalig nach einer weiteren Berechtigung
  · **Gmail filters** in Settings (new “Filters” tab): look at the account’s filters, create new ones, change and delete existing ones – by sender, recipient, subject, words and attachment; skip the inbox, mark as read, star, label, important, never spam, delete. Changing them needs one more Google permission, asked once
- **Durchsichtiger Hintergrund** in fünf Stufen (Einstellungen → Allgemein → Darstellung): der Schreibtisch und die Fenster dahinter scheinen durch
  · **See-through background** in five steps (Settings → General → Appearance): the desktop and the windows behind show through
- Dünne, kurze **Trennlinien** zwischen den E-Mails der Liste
  · Thin, short **separator lines** between the emails in the list
- Menü **Kalender**: Heute (⌘T), Tag/Woche/Monat/Agenda (⌥⌘1 bis ⌥⌘4), Zurück/Weiter (⌥⌘← / ⌥⌘→)
  · **Calendar** menu: Today (⌘T), Day/Week/Month/Agenda (⌥⌘1 to ⌥⌘4), Back/Forward (⌥⌘← / ⌥⌘→)
- Vorherige/nächste Konversation: die Pfeile stehen jetzt neben dem Betreff
  · Previous/next conversation: the arrows now sit next to the subject

## [1.14.0] – 2026-11-20

- **Drag & Drop**: E-Mails lassen sich aus der Liste auf einen Ordner oder ein Label in der Seitenleiste ziehen – auch mehrere ausgewählte auf einmal. Auf ein Label gezogen wird die Konversation dorthin verschoben, auf Papierkorb, Spam, Markiert oder Posteingang entsprechend gelöscht, gemeldet, markiert oder zurückgeholt
  · **Drag and drop**: conversations can be dragged from the list onto a folder or label in the sidebar – several selected ones at once, too. Dropped on a label the conversation moves there; Trash, Spam, Starred and Inbox delete, report, star or bring it back
- **„Alle sichern …“** bei E-Mails mit mehreren Anhängen: ein Klick, ein Ordner, alle Dateien (gleichnamige werden nummeriert statt überschrieben)
  · **“Save All…”** for emails with several attachments: one click, one folder, all files (files of the same name are numbered instead of overwritten)
- **Widerrufen (⌘Z) und Wiederholen (⇧⌘Z)** für Archivieren, Löschen, Verschieben, Spam, Labels, Markieren und Gelesen/Ungelesen – auch für mehrere Konversationen und nach Drag & Drop
  · **Undo (⌘Z) and redo (⇧⌘Z)** for archive, delete, move, spam, labels, star and read/unread – for several conversations and after drag and drop as well
- **Suchen (⌘F)** im Menü „Bearbeiten“ setzt den Cursor ins Suchfeld von Mail oder Kalender; die **Entf-Taste** legt die ausgewählten E-Mails in den Papierkorb
  · **Find (⌘F)** in the Edit menu puts the cursor into the search field of Mail or Calendar; the **Delete key** moves the selected emails to the trash
- Liquid Glass nach Apples Leitlinien: benachbarte Glasflächen liegen in gemeinsamen Glas-Containern; „Bewegung reduzieren“ und „Kontrast erhöhen“ aus den Systemeinstellungen werden beachtet, Symbol-Knöpfe haben VoiceOver-Beschriftungen
  · Liquid Glass following Apple’s guidelines: neighbouring glass surfaces share glass containers; “Reduce motion” and “Increase contrast” from System Settings are respected, icon buttons have VoiceOver labels

## [1.13.1] – 2026-11-10

- Kalender: Der Mail/Kalender-Umschalter rutschte auf neueren macOS-Versionen unter die Fensterknöpfe; er sitzt jetzt immer darunter
  · Calendar: on newer macOS versions the Mail/Calendar switch slipped underneath the window buttons; it now always sits below them
- Labels mit sehr heller Gmail-Farbe (bis hin zu Weiß) sind in der Seitenleiste und als Chip wieder gut zu erkennen
  · Labels with a very pale Gmail colour (down to white) are clearly visible again in the sidebar and as chips
- Hat ein Konto keinen Namen, steht die E-Mail-Adresse im Kontokopf nur noch einmal
  · If an account has no name, the header shows its email address only once

## [1.13.0] – 2026-11-10

- **Liquid Glass** auf macOS 26 und neuer: die Seitenleiste ist die schwebende Glasfläche des Systems, durch die der Pastell-Verlauf scheint; Aktionsgruppen, runde Knöpfe und Umschalter sind echtes Glas, „Neue E-Mail“, „Senden“ und „+“ violett getöntes Glas
  · **Liquid Glass** on macOS 26 and later: the sidebar is the system’s floating pane of glass with the pastel gradient showing through; action groups, round buttons and switches are real glass, “New Message”, “Send” and “+” violet-tinted glass
- MailMeG wird jetzt mit Xcode 26 gebaut; auf macOS 14 und 15 bleibt das Pastell-Design unverändert
  · MailMeG is now built with Xcode 26; on macOS 14 and 15 the pastel design stays as it is

## [1.12.1] – 2026-11-10

- Flächen sind nicht mehr reinweiß, sondern milchig-flieder getönt und folgen dem Verlauf des Hintergrunds; gestaltete HTML-E-Mails liegen als abgerundetes weißes Blatt in der Karte
  · Surfaces are no longer pure white but a milky lilac tone that follows the backdrop’s gradient; designed HTML emails lie in their card as a rounded white sheet

## [1.12.0] – 2026-11-10

- **Neues Design in Pastell**: Das ganze Fenster liegt auf einem Verlauf von Flieder über Himmelblau nach Rosé; die Nachrichtenliste, die E-Mails und der Kalender schweben darauf als weiße, abgerundete Flächen mit weichem Schatten
  · **New pastel design**: the whole window sits on a gradient from lilac through sky blue to rosé; the message list, the emails and the calendar float on it as white, rounded surfaces with a soft shadow
- **Farbige Ordner** in der Seitenleiste – jeder mit eigenem Symbol auf einer Pastellkachel, der gewählte Ordner als weiße Pille; **bunte Profilbilder** in mehreren Pastelltönen, jetzt auch in der Nachrichtenliste (abschaltbar)
  · **Colourful folders** in the sidebar – each with its own icon on a pastel tile, the selected folder as a white pill; **colourful pictures** in several pastel hues, now in the message list too (can be turned off)
- Großer Titel über der Liste, sanft hinterlegte Auswahl statt vollflächig violett, Aktionen über der Konversation in gemeinsamen Gruppen, flache Bedienelemente ohne Ränder
  · Big title above the list, a softly tinted selection instead of a solid violet block, the actions above a conversation in shared groups, flat controls without outlines

## [1.11.0] – 2026-11-10

- **Zitierte Nachrichten sind eingeklappt**: unter der Antwort steht „••• Zitat anzeigen“, ein Klick klappt den zitierten Verlauf auf und wieder zu. In den Einstellungen (Allgemein → Konversationen) lässt sich umstellen, dass Zitate immer ausgeklappt sind
  · **Quoted messages are collapsed**: “••• Show quoted text” below the reply opens and closes the quoted history. Settings (General → Conversations) can keep quotes expanded
- **Antworten im Hauptfenster**: Antworten, Allen antworten und Weiterleiten öffnen den Editor mit Formatierung, Anhängen und Adressvorschlägen direkt unter der Konversation; von dort lässt er sich in ein eigenes Fenster verschieben. Wer lieber immer ein eigenes Fenster möchte, stellt das unter Einstellungen → Verfassen um
  · **Replies in the main window**: Reply, Reply All and Forward open the editor with formatting, attachments and address suggestions right below the conversation; it can be moved into a window of its own from there. Settings → Composing switches to always using a separate window
- **Neueste Nachricht zuerst**: Konversationen zeigen die neueste E-Mail oben (umstellbar auf „Älteste zuerst“)
  · **Newest message first**: conversations show the latest email on top (can be switched to “Oldest first”)
- **Website-Symbole als Profilbilder**: Absender bekommen das Favicon ihrer E-Mail-Domain, wenn es eines gibt; private Postfächer wie gmail.com oder web.de behalten die Initialen (abschaltbar)
  · **Website icons as pictures**: senders get the favicon of their email domain where there is one; personal mailboxes such as gmail.com keep their initials (can be turned off)

## [1.10.0] – 2026-10-29

- **Adressvorschläge** beim Tippen in An, Cc und Bcc: Personen, denen du schreibst oder von denen du E-Mails bekommst, und – nach deiner Erlaubnis – deine macOS-Kontakte; mit ↑/↓ wählen, ↩ oder ⇥ übernimmt, Esc blendet aus
  · **Address suggestions** while typing in To, Cc and Bcc: people you write to or get mail from and – with your permission – your macOS contacts; ↑/↓ to pick, ↩ or ⇥ to take one, Esc hides them
- Eingefügter Text übernimmt die Standardschrift der E-Mail; Fett, Kursiv, Unterstreichungen und Links bleiben erhalten, fremde Schriften, Größen und Farben nicht
  · Pasted text takes the email’s standard font; bold, italics, underlines and links are kept, other fonts, sizes and colours are not
- Formatleiste überarbeitet: neue Schriftart-Auswahl (Helvetica, Arial, Verdana, Georgia, Times New Roman, Courier New), deutlichere Symbole, und aktive Formatierungen sind hervorgehoben
  · Format bar reworked: new font menu (Helvetica, Arial, Verdana, Georgia, Times New Roman, Courier New), clearer icons, and active formatting is highlighted
- README zeigt die aktuellen Screenshots mit dem Kalender-Tab
  · The README shows the current screenshots with the calendar tab

## [1.9.0] – 2026-10-07

- **Kalender als eigener Tab**: oben in der Seitenleiste zwischen „Mail“ und „Kalender“ wechseln (⌘1 / ⌘2); der Kalender nutzt die ganze Fensterbreite, das Postfach bleibt beim Zurückwechseln erhalten
  · **Calendar as its own tab**: switch between “Mail” and “Calendar” at the top of the sidebar (⌘1 / ⌘2); the calendar uses the full window width, the mailbox stays as it was when you switch back
- Alle Konten in einem Kalender: die Seitenleiste zeigt den Monat, die Kalender jedes Kontos zum Ein- und Ausblenden (schreibgeschützte mit Schloss) und „Wartet auf deine Antwort“ mit offenen Einladungen
  · All accounts in one calendar: the sidebar shows the month, each account’s calendars to show or hide (read-only ones with a lock) and “Waiting for your answer” with open invitations
- Neue Agenda-Ansicht und Terminsuche (⌘F); ganztägige Termine laufen über mehrere Tage, offene Einladungen sind gestrichelt, Abwesenheiten schraffiert, Fokuszeit markiert, der Arbeitsort steht neben dem Datum
  · New agenda view and event search (⌘F); all-day events span several days, open invitations are dashed, out-of-office time is striped, focus time is marked, the working location is shown next to the date
- **Mehrere E-Mails auswählen**: ⌘A in der Liste, ⇧/⌘-Klick oder „Alle auswählen“ unter der Suche – auf Wunsch über alle Seiten der Suchergebnisse; dann gemeinsam archivieren, löschen, als (un)gelesen oder Spam markieren, per Button, Rechtsklick oder Tastenkürzel
  · **Select several emails**: ⌘A in the list, ⇧/⌘-click or “Select All” below the search – across all pages of search results if you like; then archive, delete, mark as (un)read or spam together, via button, right-click or shortcut

## [1.8.1] – 2026-10-06

- Suchfeld und Kopfzeile der Nachrichtenliste sowie die Buttonleiste über der Konversation haben jetzt einen Milchglas-Hintergrund; beim Scrollen vermischen sich E-Mails nicht mehr mit den Bedienelementen
  · The message list header with the search field and the button bar above the conversation now have a frosted background; scrolling emails no longer mix with the controls

## [1.8.0] – 2026-10-05

- Dateien über Google Drive senden: der neue Button „Google Drive“ lädt Dateien hoch und fügt einen Link in die E-Mail ein – ideal für ZIPs und große Dateien; mit Fortschrittsanzeige
  · Send files via Google Drive: the new “Google Drive” button uploads files and puts a link into the email – ideal for ZIPs and large files; with progress display
- Automatisch über Drive: Anhänge, die die E-Mail über das Gmail-Limit bringen würden, und Dateitypen, die Gmail sperrt (z. B. .dmg, .exe, .iso), gehen als Drive-Link raus
  · Automatically via Drive: attachments that would push the email over Gmail’s limit and file types Gmail blocks (e.g. .dmg, .exe, .iso) are sent as Drive links
- Freigabe wählbar: „Jeder mit dem Link“ oder „Nur Empfänger“; die Dateien liegen in Drive im Ordner „MailMeG-Anhänge“. MailMeG sieht nur Dateien, die es selbst hochgeladen hat
  · Choose the sharing: “Anyone with the link” or “Recipients only”; the files live in the “MailMeG attachments” folder in Drive. MailMeG only sees files it uploaded itself
- Einmalig nötig: „Google Drive API“ im Google-Cloud-Projekt aktivieren und Drive-Zugriff erlauben (MailMeG fragt beim ersten Mal)
  · Needed once: enable the “Google Drive API” in the Google Cloud project and allow Drive access (MailMeG asks the first time)

## [1.7.0] – 2026-10-05

- Termine bearbeiten und löschen: „Bearbeiten …“ im Termin oder per Rechtsklick; Titel, Zeit, Ort, Gäste und Notizen ändern, Gäste werden auf Wunsch informiert
  · Edit and delete events: “Edit…” in the event or via right-click; change title, time, place, guests and notes, guests are notified if you like
- Termine per Drag & Drop verschieben – in der Tagesansicht in 15-Minuten-Schritten, in der Wochenansicht auch auf einen anderen Tag
  · Move events by drag and drop – in 15-minute steps in the day view, and to another day in the week view
- Monatsansicht mit den Terminen jedes Tages; Doppelklick auf einen Tag öffnet die Tagesansicht
  · Month view with each day’s events; double-click a day to open the day view

## [1.6.0] – 2026-10-04

- **Google Kalender** in MailMeG: „Kalender“ in der Seitenleiste mit Mini-Monat, Agenda der nächsten Tage und Tages-/Wochenansicht (⌥⌘K); Termine in den Farben deiner Kalender, Kalender ein- und ausblendbar
  · **Google Calendar** in MailMeG: “Calendar” in the sidebar with a mini month, an agenda of the coming days and a day/week view (⌥⌘K); events in your calendars’ colours, calendars can be shown or hidden
- „Heute“ in der Seitenleiste: die restlichen Termine des Tages auf einen Blick
  · “Today” in the sidebar: the rest of the day’s events at a glance
- Einladungen in E-Mails erscheinen als Karte mit Datum, Ort und Zusagen/Vielleicht/Absagen; die Antwort geht wie in Gmail an den Organisator
  · Invitations in emails appear as a card with date, place and Accept/Maybe/Decline; the answer goes to the organizer like in Gmail
- Neue Termine anlegen (⌥⌘N), auch direkt aus einer E-Mail (⌥⌘E): Betreff und Beteiligte sind schon eingetragen, Einladungen werden auf Wunsch verschickt
  · Create events (⌥⌘N), also straight from an email (⌥⌘E): subject and people are filled in, invitations are sent if you like
- Bestehende Konten verbinden den Kalender einmalig über „Kalender verbinden“; im Google-Cloud-Projekt muss zusätzlich die „Google Calendar API“ aktiviert sein
  · Existing accounts connect the calendar once via “Connect Calendar”; the “Google Calendar API” must also be enabled in the Google Cloud project

## [1.5.1] – 2026-10-03

- Start hängt nicht mehr (Symbol hüpft nur): Die gespeicherten Anmeldungen werden jetzt im Hintergrund aus dem Schlüsselbund gelesen, das Fenster erscheint sofort mit „Konten werden geladen …“ und einem Hinweis, falls macOS nach dem Schlüsselbund fragt
  · Launch no longer hangs (icon only bounces): saved sign-ins are now read from the keychain in the background, the window appears right away with “Loading accounts…” and a hint in case macOS asks about the keychain

## [1.5.0] – 2026-10-02

- Neuer Name: **MailMeG** – „Mail Me Google Mail“. App, Menüs, Fenster, Mitteilungen und Download heißen jetzt so (`MailMeG.app`, `MailMeG.dmg`); Einstellungen und Anmeldungen bleiben erhalten
  · New name: **MailMeG** – “Mail Me Google Mail”. App, menus, windows, notifications and download now use it (`MailMeG.app`, `MailMeG.dmg`); settings and sign-ins are kept

## [1.4.2] – 2026-10-02

- Fenster für Header und Quelltext im MailMeG-Design: Glas-Hintergrund, Karten, runde Buttons, Umschalter Header/Quelltext, Header-Filter, hervorgehobene Header-Namen
  · Headers and source window in the MailMeG design: glass background, cards, round buttons, headers/source switch, header filter, highlighted header names
- App-Symbol mit neu zentriertem Briefträger
  · App icon with the re-centred mail carrier

## [1.4.1] – 2026-10-02

- Antworten gehen zuverlässig von der Adresse raus, an die die E-Mail ging: An und Cc haben Vorrang vor „Delivered-To“ (vorher konnte die Hauptadresse gewinnen), eigene Nachrichten behalten ihren Absender, sonst helfen Weiterleitungs-Header und frühere Nachrichten der Konversation
  · Replies reliably go out from the address the email was sent to: To and Cc take precedence over “Delivered-To” (the main address could win before), own messages keep their sender, otherwise forwarding headers and earlier messages of the conversation are used
- Gmails „Wichtig“-Markierung erscheint jetzt auch in der Nachrichtenliste
  · Gmail's “Important” marker is now also shown in the message list

## [1.4.0] – 2026-10-02

- Neues App-Symbol: der MailMeG-Briefträger
  · New app icon: the MailMeG mail carrier
- Umlaute und Sonderzeichen werden korrekt angezeigt, auch wenn der Absender einen falschen Zeichensatz angibt (z. B. „fÃ¼r“ statt „für“)
  · Umlauts and special characters display correctly even when the sender declares the wrong charset (e.g. “fÃ¼r” instead of “für”)
- Mitteilungen: Klick öffnet die Konversation; Antworten, Als gelesen markieren und Archivieren direkt in der Mitteilung; Banner auch, wenn MailMeG im Vordergrund ist; gelesene Konversationen verschwinden aus der Mitteilungszentrale
  · Notifications: a click opens the conversation; reply, mark as read and archive right from the notification; banners also while MailMeG is in front; read conversations are removed from Notification Center
- Zähler für ungelesene E-Mails im Dock-Symbol aktualisiert sich sofort (abschaltbar); Einstellungen zeigen, ob macOS Mitteilungen erlaubt, mit Test-Mitteilung
  · The unread counter on the Dock icon updates right away (can be turned off); Settings show whether macOS allows notifications, with a test notification

## [1.3.0] – 2026-10-02

- Neues Design im Stil von Airmail: Glas-Oberflächen, runde Buttons, zentrierter Listentitel mit Suchfeld, aufgeräumte Liste ohne Avatare (in den Einstellungen wieder einschaltbar), großer Betreff und Navigation zur vorherigen/nächsten Konversation (⌥⌘↑/↓) – die System-Titelleiste bleibt
  · New Airmail-style design: glass surfaces, round buttons, centred list title with search field, clean list without avatars (can be switched back on in Settings), large subject and previous/next conversation navigation (⌥⌘↑/↓) – the system title bar stays
- Rich-Text-Editor beim Verfassen: Fett (⌘B), Kursiv (⌘I), Unterstrichen (⌘U), Durchgestrichen, Aufzählungen und nummerierte Listen, Links (⌘K), Schriftgröße, Textfarbe; verschickt als HTML mit Gmail-Signatur
  · Rich text editor: bold (⌘B), italic (⌘I), underline (⌘U), strikethrough, bulleted and numbered lists, links (⌘K), text size and colour; sent as HTML together with the Gmail signature
- Empfänger mit genauer Adresse: im Kopf jeder Nachricht steht, an welche Adresse sie ging (auch bei „mich“); „Details“ zeigt Von, Antwort an, An, Cc, Bcc, Zugestellt an, Datum
  · Recipients with their exact address: each message header shows which address it went to (also for “me”); “Details” lists From, Reply-To, To, Cc, Bcc, Delivered-To and Date
- Quelltext (⌥⌘U) und alle Header (⇧⌘H) einer E-Mail in eigenem Fenster, mit Kopieren und Sichern als .eml
  · Message source (⌥⌘U) and all headers (⇧⌘H) in their own window, with copy and save as .eml
- Abrufintervall einstellbar (30 Sekunden bis 1 Stunde oder manuell), Zeit des letzten Abrufs in der Seitenleiste; Labels direkt aus der Konversation zuweisen
  · Configurable fetch interval (30 seconds to 1 hour, or manually), last fetch time in the sidebar; assign labels right from the conversation

## [1.2.0] – 2026-10-01

- Entwürfe: MailMeG sichert E-Mails beim Schreiben automatisch als Gmail-Entwurf (auch beim Schließen des Fensters, ⌘S sofort), synchron mit Gmail im Web und auf dem Handy
  · Drafts: MailMeG saves messages as Gmail drafts while you write (also when closing the window, ⌘S to save now), in sync with Gmail on the web and on your phone
- Entwürfe bearbeiten per Doppelklick im Ordner „Entwürfe“ oder über „Bearbeiten“ in der Konversation; „Verwerfen“ löscht den Entwurf auch in Gmail
  · Edit drafts by double-clicking them in Drafts or via “Edit” in the conversation; “Discard” also deletes the draft in Gmail
- Beim Senden wird der gespeicherte Entwurf entfernt; Entwürfe sind in der Liste markiert
  · Sending removes the saved draft; drafts are marked in the message list

## [1.1.0] – 2026-10-01

- Absender wählbar: alle in Gmail unter „Senden als“ hinterlegten Adressen, Standard-Absender pro Konto in den Einstellungen; Antworten gehen automatisch von der Adresse raus, an die die Mail ging
  · Choose the sender: all Gmail “Send mail as” addresses, default sender per account in Settings; replies automatically use the address the message was sent to
- Signaturen aus Gmail werden eingefügt (auf Wunsch auch bei Antworten) und beim Absenderwechsel getauscht; im Versand bleiben Links und Formatierung der Signatur erhalten
  · Gmail signatures are inserted (optionally in replies too) and swapped when changing the sender; links and formatting are kept when sending
- Einstellung, ob Antworten über oder unter dem Zitat geschrieben werden – der Cursor steht direkt an der richtigen Stelle
  · Setting to write replies above or below the quoted message – the cursor starts in the right place
- Antwort-Adresse („Reply-To“) des Absenders wird übernommen; E-Mails werden zusätzlich als HTML verschickt
  · The sender's reply-to address is used; messages are also sent as HTML

## [1.0.0] – 2026-10-01

Erste Version · First release

- Native macOS-App (SwiftUI), die direkt über die Gmail-API arbeitet – kein Web-Wrapper
  · Native macOS app (SwiftUI) talking to the Gmail API directly – no web wrapper
- Mehrere Konten, Anmeldung per Google OAuth (PKCE), Tokens im Schlüsselbund
  · Multiple accounts, Google OAuth sign-in (PKCE), tokens stored in the Keychain
- Posteingang, Labels, Suche mit Gmail-Syntax, Filter „Ungelesen“
  · Inbox, labels, search with Gmail syntax, “Unread” filter
- Konversationsansicht mit sicherer HTML-Darstellung (externe Inhalte blockiert), Anhänge, Inline-Bilder
  · Conversation view with safe HTML rendering (remote content blocked), attachments, inline images
- Verfassen, Antworten, Allen antworten, Weiterleiten, Schnellantwort
  · Compose, reply, reply all, forward, quick reply
- Archivieren, Löschen, Spam, Gelesen/Ungelesen, Markieren – auch per Hover und Tastenkürzel
  · Archive, delete, spam, read/unread, star – also on hover and via keyboard shortcuts
- Mitteilungen und Dock-Badge bei neuen E-Mails
  · Notifications and Dock badge for new email
- Deutsche und englische Oberfläche, helles und dunkles Erscheinungsbild
  · German and English interface, light and dark appearance
- Demo-Postfach zum Ausprobieren ohne Konto
  · Demo mailbox to try the app without an account
- Sparsamer Umgang mit dem Gmail-Kontingent (Cache, gebündelte Zähler, Backoff)
  · Careful use of the Gmail quota (cache, batched counters, backoff)
