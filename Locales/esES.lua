local ADDON, ns = ...
local L = ns.T("esES") or ns.T("esMX")
if not L then return end

L["Raid Note"] = "Nota de banda"
L["Notiz bearbeiten"] = "Editar nota"
L["Neue Notiz"] = "Nueva nota"
L["Umbenennen"] = "Renombrar"
L["Löschen"] = "Eliminar"
L["An Raid senden"] = "Enviar a la banda"
L["Von Raid anfordern"] = "Pedir a la banda"
L["Als Raid-Notiz setzen"] = "Fijar como nota de banda"
L["Anzeige umschalten"] = "Mostrar/Ocultar"
L["Sperren"] = "Bloquear"
L["Entsperren"] = "Desbloquear"
L["Schließen"] = "Cerrar"
L["Speichern"] = "Guardar"
L["Hilfe"] = "Ayuda"
L["Name der Notiz"] = "Nombre de la nota"
L["Nur meine Zeilen"] = "Solo mis lineas"
L["Namen nach Klasse färben"] = "Colorear nombres por clase"
L["Im Kampf automatisch anzeigen"] = "Mostrar auto. en combate"
L["Nur Lead/Assist darf senden"] = "Solo lider/asist. puede enviar"
L["Empfangene Notizen übernehmen"] = "Aceptar notas recibidas"
L["Pull-Timer"] = "Temporizador de pull"
L["Skalierung"] = "Escala"
L["Transparenz"] = "Opacidad"
L["Hintergrund"] = "Fondo"

L["Notiz von %s empfangen."] = "Nota recibida de %s."
L["Notiz an den Raid gesendet."] = "Nota enviada a la banda."
L["Du bist in keiner Gruppe."] = "No estas en un grupo."
L["Nur Raidlead/Assist kann die Notiz senden."] = "Solo el lider/asistente puede enviar la nota."
L["Notiz angefordert."] = "Nota solicitada."
L["Keine Notiz vorhanden."] = "No hay nota disponible."
L["Notiz '%s' erstellt."] = "Nota '%s' creada."
L["Notiz '%s' gelöscht."] = "Nota '%s' eliminada."
L["Pull in %d"] = "Pull en %d"
L["Pull abgebrochen."] = "Pull cancelado."
L["Kampf"] = "Combate"

L["Visual Note"] = "Nota visual"
L["Auswählen"] = "Seleccionar"
L["Marker"] = "Marca"
L["Text"] = "Texto"
L["Linie"] = "Linea"
L["Pfeil"] = "Flecha"
L["Rechteck"] = "Rectangulo"
L["Kreis"] = "Circulo"
L["Zeichnen"] = "Dibujar"
L["Farbe"] = "Color"
L["Alles löschen"] = "Borrar todo"
L["Objekt löschen"] = "Borrar objeto"
L["Hintergrund"] = "Fondo"
L["Raster"] = "Cuadricula"
L["Leer"] = "Vacio"
L["Eigene Textur"] = "Textura propia"
L["Senden"] = "Enviar"
L["Szene von %s empfangen."] = "Escena recibida de %s."

L["Einstellungen"] = "Opciones"
L["Anzeige"] = "Visualizacion"
L["Rahmen beim Entsperren"] = "Borde al desbloquear"
L["Titel anzeigen"] = "Mostrar titulo"
L["Deckkraft"] = "Opacidad"
L["Hintergrund-Deckkraft"] = "Opacidad del fondo"
L["Schriftgröße"] = "Tamano de fuente"
L["Breite"] = "Ancho"
L["Höhe"] = "Alto"
L["Synchronisation"] = "Sincronizacion"
L["Minimap"] = "Minimapa"
L["Minimap-Button ausblenden"] = "Ocultar boton del minimapa"
L["Position zurücksetzen"] = "Restablecer posicion"
L["Notiz hier eingeben ..."] = "Escribe tu nota aqui ..."
L["Text einfärben"] = "Colorear texto"
L["Tastenkürzel"] = "Atajos"
L["Nicht gesetzt"] = "Sin asignar"
L["Linksklick: Taste setzen, Rechtsklick: löschen"] = "Clic izq.: asignar, clic der.: borrar"

L["RaidNoteHelp"] = [[Marcas que puedes usar en una nota:
{rt1}..{rt8} o {star}{circle}{diamond}{triangle}{moon}{square}{cross}{skull} - icono de objetivo
{spell:17} - icono de hechizo
{icon:Interface/Icons/inv_misc_...} - cualquier textura
{time:2:45} - cuenta atras hasta 2:45 tras el pull
{self} - tu propio nombre
{p:Nombre,Nombre2}...{/p} - solo visible para esos jugadores ({!p:...} los oculta)
{c:Mago,Sacerdote}...{/c} - solo esas clases ({!c:...} oculta)
{T}...{/T} {H}...{/H} {D}...{/D} - solo Tanques / Sanadores / DPS
{g2}...{/g} - solo el grupo 2 ({!g34} oculta los grupos 3 y 4)
{0}..{9}...{/0} - colores predefinidos
|cffff0000rojo|r - codigos de color directos]]
