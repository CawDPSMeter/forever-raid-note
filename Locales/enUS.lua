local ADDON, ns = ...
local L = ns.T("enUS")
if not L then return end

L["Raid Note"] = "Raid Note"
L["Notiz bearbeiten"] = "Edit note"
L["Neue Notiz"] = "New note"
L["Umbenennen"] = "Rename"
L["Löschen"] = "Delete"
L["An Raid senden"] = "Send to raid"
L["Von Raid anfordern"] = "Request from raid"
L["Als Raid-Notiz setzen"] = "Set as raid note"
L["Anzeige umschalten"] = "Toggle display"
L["Sperren"] = "Lock"
L["Entsperren"] = "Unlock"
L["Schließen"] = "Close"
L["Speichern"] = "Save"
L["Hilfe"] = "Help"
L["Name der Notiz"] = "Note name"
L["Nur meine Zeilen"] = "Only my lines"
L["Namen nach Klasse färben"] = "Color names by class"
L["Im Kampf automatisch anzeigen"] = "Auto-show in combat"
L["Nur Lead/Assist darf senden"] = "Only lead/assist may send"
L["Empfangene Notizen übernehmen"] = "Accept received notes"
L["Pull-Timer"] = "Pull timer"
L["Skalierung"] = "Scale"
L["Transparenz"] = "Opacity"
L["Hintergrund"] = "Background"

L["Notiz von %s empfangen."] = "Received note from %s."
L["Notiz an den Raid gesendet."] = "Note sent to the raid."
L["Du bist in keiner Gruppe."] = "You are not in a group."
L["Nur Raidlead/Assist kann die Notiz senden."] = "Only raid lead/assist can send the note."
L["Notiz angefordert."] = "Note requested."
L["Keine Notiz vorhanden."] = "No note available."
L["Notiz '%s' erstellt."] = "Created note '%s'."
L["Notiz '%s' gelöscht."] = "Deleted note '%s'."
L["Pull in %d"] = "Pull in %d"
L["Pull abgebrochen."] = "Pull cancelled."
L["Kampf"] = "Combat"

L["Visual Note"] = "Visual Note"
L["Auswählen"] = "Select"
L["Marker"] = "Marker"
L["Text"] = "Text"
L["Linie"] = "Line"
L["Pfeil"] = "Arrow"
L["Rechteck"] = "Rectangle"
L["Kreis"] = "Circle"
L["Zeichnen"] = "Draw"
L["Farbe"] = "Color"
L["Alles löschen"] = "Clear all"
L["Objekt löschen"] = "Delete object"
L["Hintergrund"] = "Background"
L["Raster"] = "Grid"
L["Leer"] = "Blank"
L["Eigene Textur"] = "Custom texture"
L["Senden"] = "Send"
L["Szene von %s empfangen."] = "Received scene from %s."

L["Einstellungen"] = "Settings"
L["Anzeige"] = "Display"
L["Rahmen beim Entsperren"] = "Border when unlocked"
L["Titel anzeigen"] = "Show title"
L["Deckkraft"] = "Opacity"
L["Hintergrund-Deckkraft"] = "Background opacity"
L["Schriftgröße"] = "Font size"
L["Breite"] = "Width"
L["Höhe"] = "Height"
L["Synchronisation"] = "Sync"
L["Minimap"] = "Minimap"
L["Minimap-Button ausblenden"] = "Hide minimap button"
L["Position zurücksetzen"] = "Reset position"
L["Notiz hier eingeben ..."] = "Type your note here ..."
L["Text einfärben"] = "Colour text"
L["Tastenkürzel"] = "Keybinds"
L["Nicht gesetzt"] = "Not set"
L["Linksklick: Taste setzen, Rechtsklick: löschen"] = "Left-click: set key, right-click: clear"

L["RaidNoteHelp"] = [[Markup you can use in a note:
{rt1}..{rt8} or {star}{circle}{diamond}{triangle}{moon}{square}{cross}{skull} - raid target icon
{spell:17} - spell icon
{icon:Interface/Icons/inv_misc_...} - any texture
{time:2:45} - live countdown to 2:45 after the pull
{self} - your own name
{p:Name,Name2}...{/p} - only shown to those players ({!p:...} hides from them)
{c:Mage,Priest}...{/c} - only shown to those classes ({!c:...} hides)
{T}...{/T} {H}...{/H} {D}...{/D} - only Tanks / Healers / DPS
{g2}...{/g} - only raid group 2 ({!g34} hides groups 3 and 4)
{0}..{9}...{/0} - preset colors
|cffff0000red|r - raw color codes]]
