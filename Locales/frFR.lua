local ADDON, ns = ...
local L = ns.T("frFR")
if not L then return end

L["Raid Note"] = "Note de raid"
L["Notiz bearbeiten"] = "Modifier la note"
L["Neue Notiz"] = "Nouvelle note"
L["Umbenennen"] = "Renommer"
L["Löschen"] = "Supprimer"
L["An Raid senden"] = "Envoyer au raid"
L["Von Raid anfordern"] = "Demander au raid"
L["Als Raid-Notiz setzen"] = "Definir comme note de raid"
L["Anzeige umschalten"] = "Afficher/Masquer"
L["Sperren"] = "Verrouiller"
L["Entsperren"] = "Deverrouiller"
L["Schließen"] = "Fermer"
L["Speichern"] = "Enregistrer"
L["Hilfe"] = "Aide"
L["Name der Notiz"] = "Nom de la note"
L["Nur meine Zeilen"] = "Seulement mes lignes"
L["Namen nach Klasse färben"] = "Colorer les noms par classe"
L["Im Kampf automatisch anzeigen"] = "Afficher auto. en combat"
L["Nur Lead/Assist darf senden"] = "Seul chef/assist peut envoyer"
L["Empfangene Notizen übernehmen"] = "Accepter les notes recues"
L["Pull-Timer"] = "Minuteur de pull"
L["Skalierung"] = "Echelle"
L["Transparenz"] = "Opacite"
L["Hintergrund"] = "Arriere-plan"

L["Notiz von %s empfangen."] = "Note recue de %s."
L["Notiz an den Raid gesendet."] = "Note envoyee au raid."
L["Du bist in keiner Gruppe."] = "Vous n'etes pas en groupe."
L["Nur Raidlead/Assist kann die Notiz senden."] = "Seul le chef/assistant peut envoyer la note."
L["Notiz angefordert."] = "Note demandee."
L["Keine Notiz vorhanden."] = "Aucune note disponible."
L["Notiz '%s' erstellt."] = "Note '%s' creee."
L["Notiz '%s' gelöscht."] = "Note '%s' supprimee."
L["Pull in %d"] = "Pull dans %d"
L["Pull abgebrochen."] = "Pull annule."
L["Kampf"] = "Combat"

L["Visual Note"] = "Note visuelle"
L["Auswählen"] = "Selectionner"
L["Marker"] = "Marque"
L["Text"] = "Texte"
L["Linie"] = "Ligne"
L["Pfeil"] = "Fleche"
L["Rechteck"] = "Rectangle"
L["Kreis"] = "Cercle"
L["Zeichnen"] = "Dessiner"
L["Farbe"] = "Couleur"
L["Alles löschen"] = "Tout effacer"
L["Objekt löschen"] = "Supprimer l'objet"
L["Hintergrund"] = "Arriere-plan"
L["Raster"] = "Grille"
L["Leer"] = "Vide"
L["Eigene Textur"] = "Texture perso"
L["Senden"] = "Envoyer"
L["Szene von %s empfangen."] = "Scene recue de %s."

L["Einstellungen"] = "Options"
L["Anzeige"] = "Affichage"
L["Rahmen beim Entsperren"] = "Bordure si deverrouille"
L["Titel anzeigen"] = "Afficher le titre"
L["Deckkraft"] = "Opacite"
L["Hintergrund-Deckkraft"] = "Opacite du fond"
L["Schriftgröße"] = "Taille du texte"
L["Breite"] = "Largeur"
L["Höhe"] = "Hauteur"
L["Synchronisation"] = "Synchronisation"
L["Minimap"] = "Minicarte"
L["Minimap-Button ausblenden"] = "Masquer le bouton minicarte"
L["Position zurücksetzen"] = "Reinitialiser la position"
L["Notiz hier eingeben ..."] = "Saisissez votre note ici ..."
L["Text einfärben"] = "Colorer le texte"
L["Tastenkürzel"] = "Raccourcis"
L["Nicht gesetzt"] = "Non defini"
L["Linksklick: Taste setzen, Rechtsklick: löschen"] = "Clic gauche : definir, clic droit : effacer"

L["RaidNoteHelp"] = [[Balises utilisables dans une note :
{rt1}..{rt8} ou {star}{circle}{diamond}{triangle}{moon}{square}{cross}{skull} - icone de cible
{spell:17} - icone de sort
{icon:Interface/Icons/inv_misc_...} - n'importe quelle texture
{time:2:45} - compte a rebours vers 2:45 apres le pull
{self} - votre propre nom
{p:Nom,Nom2}...{/p} - visible seulement par ces joueurs ({!p:...} les masque)
{c:Mage,Pretre}...{/c} - seulement ces classes ({!c:...} masque)
{T}...{/T} {H}...{/H} {D}...{/D} - Tanks / Soigneurs / DPS uniquement
{g2}...{/g} - seulement le groupe 2 ({!g34} masque les groupes 3 et 4)
{0}..{9}...{/0} - couleurs predefinies
|cffff0000rouge|r - codes couleur bruts]]
