local ADDON, ns = ...
local L = ns.T("ruRU")
if not L then return end

L["Raid Note"] = "Заметка рейда"
L["Notiz bearbeiten"] = "Изменить заметку"
L["Neue Notiz"] = "Новая заметка"
L["Umbenennen"] = "Переименовать"
L["Löschen"] = "Удалить"
L["An Raid senden"] = "Отправить рейду"
L["Von Raid anfordern"] = "Запросить у рейда"
L["Als Raid-Notiz setzen"] = "Сделать заметкой рейда"
L["Anzeige umschalten"] = "Показать/скрыть"
L["Sperren"] = "Закрепить"
L["Entsperren"] = "Открепить"
L["Schließen"] = "Закрыть"
L["Speichern"] = "Сохранить"
L["Hilfe"] = "Помощь"
L["Name der Notiz"] = "Название заметки"
L["Nur meine Zeilen"] = "Только мои строки"
L["Namen nach Klasse färben"] = "Красить имена по классу"
L["Im Kampf automatisch anzeigen"] = "Авто-показ в бою"
L["Nur Lead/Assist darf senden"] = "Отправка только лидеру/ассисту"
L["Empfangene Notizen übernehmen"] = "Принимать присланные заметки"
L["Pull-Timer"] = "Таймер пула"
L["Skalierung"] = "Масштаб"
L["Transparenz"] = "Прозрачность"
L["Hintergrund"] = "Фон"

L["Notiz von %s empfangen."] = "Получена заметка от %s."
L["Notiz an den Raid gesendet."] = "Заметка отправлена рейду."
L["Du bist in keiner Gruppe."] = "Вы не в группе."
L["Nur Raidlead/Assist kann die Notiz senden."] = "Отправлять заметку может только лидер/ассист."
L["Notiz angefordert."] = "Заметка запрошена."
L["Keine Notiz vorhanden."] = "Нет доступной заметки."
L["Notiz '%s' erstellt."] = "Заметка '%s' создана."
L["Notiz '%s' gelöscht."] = "Заметка '%s' удалена."
L["Pull in %d"] = "Пул через %d"
L["Pull abgebrochen."] = "Пул отменён."
L["Kampf"] = "Бой"

L["Visual Note"] = "Визуальная заметка"
L["Auswählen"] = "Выбор"
L["Marker"] = "Метка"
L["Text"] = "Текст"
L["Linie"] = "Линия"
L["Pfeil"] = "Стрелка"
L["Rechteck"] = "Прямоугольник"
L["Kreis"] = "Круг"
L["Zeichnen"] = "Рисовать"
L["Farbe"] = "Цвет"
L["Alles löschen"] = "Очистить всё"
L["Objekt löschen"] = "Удалить объект"
L["Hintergrund"] = "Фон"
L["Raster"] = "Сетка"
L["Leer"] = "Пусто"
L["Eigene Textur"] = "Своя текстура"
L["Senden"] = "Отправить"
L["Szene von %s empfangen."] = "Сцена получена от %s."

L["Einstellungen"] = "Настройки"
L["Anzeige"] = "Отображение"
L["Rahmen beim Entsperren"] = "Рамка при разблокировке"
L["Titel anzeigen"] = "Показывать заголовок"
L["Deckkraft"] = "Непрозрачность"
L["Hintergrund-Deckkraft"] = "Непрозрачность фона"
L["Schriftgröße"] = "Размер шрифта"
L["Breite"] = "Ширина"
L["Höhe"] = "Высота"
L["Synchronisation"] = "Синхронизация"
L["Minimap"] = "Миникарта"
L["Minimap-Button ausblenden"] = "Скрыть кнопку на миникарте"
L["Position zurücksetzen"] = "Сбросить позицию"
L["Notiz hier eingeben ..."] = "Введите заметку здесь ..."
L["Text einfärben"] = "Окрасить текст"
L["Tastenkürzel"] = "Горячие клавиши"
L["Nicht gesetzt"] = "Не задано"
L["Linksklick: Taste setzen, Rechtsklick: löschen"] = "ЛКМ: назначить, ПКМ: очистить"

L["RaidNoteHelp"] = [[Разметка для заметок:
{rt1}..{rt8} или {star}{circle}{diamond}{triangle}{moon}{square}{cross}{skull} - метка цели
{spell:17} - иконка заклинания
{icon:Interface/Icons/inv_misc_...} - любая текстура
{time:2:45} - обратный отсчёт до 2:45 после пула
{self} - ваше имя
{p:Имя,Имя2}...{/p} - видно только этим игрокам ({!p:...} скрывает от них)
{c:Mage,Priest}...{/c} - только для этих классов ({!c:...} скрывает)
{T}...{/T} {H}...{/H} {D}...{/D} - только Танки / Лекари / ДД
{g2}...{/g} - только группа 2 ({!g34} скрывает группы 3 и 4)
{0}..{9}...{/0} - заготовленные цвета
|cffff0000красный|r - сырые цветовые коды]]
