local ADDON, ns = ...
local L = ns.L

local Config = {}
ns.Config = Config

local STANDARD_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- ---------------------------------------------------------------------------
-- Live apply helpers
-- ---------------------------------------------------------------------------
local function applyDisplay()
	if ns.Display and ns.Display.frame then
		ns.Display:ApplySettings()
		ns.Display:ApplyLock()
	end
end

-- ---------------------------------------------------------------------------
-- Widget helpers
-- ---------------------------------------------------------------------------
local function Header(parent, text, anchor, yoff)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_FONT, 13, "OUTLINE")
	fs:SetText("|cffb48cff" .. text .. "|r")
	fs:SetPoint("TOPLEFT", anchor or parent, "TOPLEFT", 16, yoff or -40)
	return fs
end

local function Check(parent, label, get, set)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	if ns.Skin then ns.Skin.Check(c) end
	local fs = c:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_FONT, 11)
	fs:SetPoint("LEFT", c, "RIGHT", 2, 0)
	fs:SetText(label)
	c.label = fs
	c:SetChecked(get() and true or false)
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	c.Refresh = function() c:SetChecked(get() and true or false) end
	return c
end

local function Slider(parent, label, lo, hi, step, get, set, isInt)
	local s = CreateFrame("Slider", nil, parent)
	s:SetSize(200, 16)
	s:SetOrientation("HORIZONTAL")
	s:SetMinMaxValues(lo, hi)
	s:SetValueStep(step)
	if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end

	local track = s:CreateTexture(nil, "BACKGROUND")
	if track.SetColorTexture then track:SetColorTexture(0, 0, 0, 0.5) else track:SetTexture(0, 0, 0, 0.5) end
	track:SetPoint("LEFT", 0, 0)
	track:SetPoint("RIGHT", 0, 0)
	track:SetHeight(4)

	s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	local th = s:GetThumbTexture()
	if th then th:SetSize(18, 18) end

	local title = s:CreateFontString(nil, "OVERLAY")
	title:SetFont(STANDARD_FONT, 11)
	title:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 3)
	title:SetText(label)

	local val = s:CreateFontString(nil, "OVERLAY")
	val:SetFont(STANDARD_FONT, 11)
	val:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 3)

	local function fmt(v)
		if isInt then return tostring(math.floor(v + 0.5)) end
		return string.format("%.2f", v)
	end

	s.suppress = true
	s:SetValue(get())
	s.suppress = false
	val:SetText(fmt(get()))

	s:SetScript("OnValueChanged", function(self, v)
		if isInt then v = math.floor(v + 0.5) end
		val:SetText(fmt(v))
		if self.suppress then return end
		set(v)
	end)
	s.Refresh = function()
		s.suppress = true
		s:SetValue(get())
		s.suppress = false
		val:SetText(fmt(get()))
	end
	if ns.Skin then ns.Skin.Slider(s) end
	return s
end

local function Button(parent, text, w)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w or 120, 22)
	b:SetText(text)
	if ns.Skin then ns.Skin.Button(b) end
	return b
end

-- a label + a button that captures the next key chord (right-click clears)
local function KeybindRow(parent, id, x, yy)
	local a = ns.Keys and ns.Keys.actions and ns.Keys.actions[id]
	local lbl = parent:CreateFontString(nil, "OVERLAY")
	lbl:SetFont(STANDARD_FONT, 11)
	lbl:SetPoint("TOPLEFT", parent, "TOPLEFT", x, yy - 4)
	lbl:SetText(a and a.label or id)

	local btn = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	btn:SetSize(150, 22)
	btn:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 160, yy)
	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	if ns.Skin then ns.Skin.Button(btn) end

	local function refresh()
		if btn.listening then return end
		local k = ns.Keys and ns.Keys:Get(id)
		btn:SetText(k and k ~= "" and k or L["Nicht gesetzt"])
	end

	local function stop()
		btn.listening = false
		btn:EnableKeyboard(false)
		if btn.SetPropagateKeyboardInput then btn:SetPropagateKeyboardInput(true) end
		refresh()
	end

	btn:SetScript("OnClick", function(self, mouseBtn)
		if mouseBtn == "RightButton" then
			if ns.Keys then ns.Keys:Clear(id) end
			stop()
			return
		end
		self.listening = true
		self:SetText("> ? <")
		self:EnableKeyboard(true)
		if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
	end)

	btn:SetScript("OnKeyDown", function(self, key)
		if not self.listening then return end
		if key == "ESCAPE" then stop() return end
		if key == "LSHIFT" or key == "RSHIFT" or key == "LCTRL" or key == "RCTRL"
			or key == "LALT" or key == "RALT" or key == "UNKNOWN" then return end
		local chord = ""
		if IsControlKeyDown() then chord = chord .. "CTRL-" end
		if IsShiftKeyDown() then chord = chord .. "SHIFT-" end
		if IsAltKeyDown() then chord = chord .. "ALT-" end
		chord = chord .. key
		self.listening = false
		self:EnableKeyboard(false)
		if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(true) end
		if ns.Keys then ns.Keys:Set(id, chord) end
		refresh()
	end)
	btn:SetScript("OnHide", stop)

	btn.refresh = refresh
	refresh()
	return btn
end

-- ---------------------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------------------
function Config:Build()
	if self.frame then return self.frame end
	self.widgets = {}

	local f = CreateFrame("Frame", "RaidNoteConfig", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	self.frame = f
	f:SetSize(460, 690)
	f:SetPoint("CENTER")
	f:SetFrameStrata("FULLSCREEN_DIALOG")  -- above the editor so contents never interleave
	f:SetMovable(true)
	f:EnableMouse(true)
	f:SetClampedToScreen(true)
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
			edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true, tileSize = 32, edgeSize = 24,
			insets = { left = 6, right = 6, top = 6, bottom = 6 },
		})
	end
	tinsert(UISpecialFrames, "RaidNoteConfig")
	if ns.Skin then ns.Skin.Window(f) end

	-- title + drag
	local tb = CreateFrame("Frame", nil, f)
	tb:SetPoint("TOPLEFT", 8, -8); tb:SetPoint("TOPRIGHT", -8, -8); tb:SetHeight(22)
	tb:EnableMouse(true); tb:RegisterForDrag("LeftButton")
	tb:SetScript("OnDragStart", function() f:StartMoving() end)
	tb:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	local title = tb:CreateFontString(nil, "OVERLAY")
	title:SetFont(STANDARD_FONT, 14, "OUTLINE")
	title:SetPoint("LEFT")
	title:SetText("|cffb48cff" .. L["Raid Note"] .. "|r  -  " .. L["Einstellungen"])

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	close:SetFrameLevel((f:GetFrameLevel() or 0) + 10)
	close:SetScript("OnClick", function() f:Hide() end)

	local d, c = ns.db.display, ns.db.comm
	local W = self.widgets

	-- left column x, right column x
	local LX, RX = 16, 236
	local y = -38

	local function add(w) W[#W + 1] = w; return w end
	local function placeCheck(w, col, yy)
		w:SetPoint("TOPLEFT", f, "TOPLEFT", col, yy)
	end

	-- ===== Anzeige =====
	Header(f, L["Anzeige"], f, y)
	y = y - 22

	local cShown = add(Check(f, L["Anzeige umschalten"], function() return d.shown end,
		function(v) if v then ns.Display:Show() else ns.Display:Hide() end end))
	placeCheck(cShown, LX, y)
	local cLock = add(Check(f, L["Sperren"], function() return d.locked end,
		function(v) d.locked = v; if ns.Display then ns.Display:ApplyLock() end end))
	placeCheck(cLock, RX, y)
	y = y - 26

	local cBorder = add(Check(f, L["Rahmen beim Entsperren"], function() return d.showBorder ~= false end,
		function(v) d.showBorder = v; if ns.Display then ns.Display:ApplyLock() end end))
	placeCheck(cBorder, LX, y)
	local cTitle = add(Check(f, L["Titel anzeigen"], function() return d.showTitle end,
		function(v) d.showTitle = v; if ns.Display then ns.Display:Refresh() end end))
	placeCheck(cTitle, RX, y)
	y = y - 26

	local cClass = add(Check(f, L["Namen nach Klasse färben"], function() return d.classColors end,
		function(v) d.classColors = v; if ns.Display then ns.Display:Refresh() end end))
	placeCheck(cClass, LX, y)
	local cCombat = add(Check(f, L["Im Kampf automatisch anzeigen"], function() return d.autoCombat end,
		function(v) d.autoCombat = v end))
	placeCheck(cCombat, RX, y)
	y = y - 34

	-- sliders (two per row)
	local function placeSlider(w, col, yy)
		w:SetPoint("TOPLEFT", f, "TOPLEFT", col, yy)
		w:SetWidth(190)
	end

	local sScale = add(Slider(f, L["Skalierung"], 0.5, 2.0, 0.05,
		function() return d.scale end, function(v) d.scale = v; applyDisplay() end))
	placeSlider(sScale, LX, y)
	local sAlpha = add(Slider(f, L["Deckkraft"], 0.1, 1.0, 0.05,
		function() return d.alpha end, function(v) d.alpha = v; applyDisplay() end))
	placeSlider(sAlpha, RX, y)
	y = y - 44

	local sBg = add(Slider(f, L["Hintergrund-Deckkraft"], 0.0, 1.0, 0.05,
		function() return d.bgAlpha end, function(v) d.bgAlpha = v; applyDisplay() end))
	placeSlider(sBg, LX, y)
	local sFont = add(Slider(f, L["Schriftgröße"], 8, 24, 1,
		function() return d.fontSize end, function(v) d.fontSize = v; applyDisplay() end, true))
	placeSlider(sFont, RX, y)
	y = y - 44

	local sW = add(Slider(f, L["Breite"], 140, 800, 10,
		function() return d.width end, function(v) d.width = v; applyDisplay() end, true))
	placeSlider(sW, LX, y)
	local sH = add(Slider(f, L["Höhe"], 48, 900, 10,
		function() return d.height end, function(v) d.height = v; applyDisplay() end, true))
	placeSlider(sH, RX, y)
	y = y - 50

	-- ===== Synchronisation =====
	local hComm = f:CreateFontString(nil, "OVERLAY")
	hComm:SetFont(STANDARD_FONT, 13, "OUTLINE")
	hComm:SetText("|cffb48cff" .. L["Synchronisation"] .. "|r")
	hComm:SetPoint("TOPLEFT", f, "TOPLEFT", LX, y)
	y = y - 22

	local cAccept = add(Check(f, L["Empfangene Notizen übernehmen"], function() return c.accept end,
		function(v) c.accept = v end))
	placeCheck(cAccept, LX, y)
	y = y - 26
	local cLead = add(Check(f, L["Nur Lead/Assist darf senden"], function() return c.onlySendLeader end,
		function(v) c.onlySendLeader = v end))
	placeCheck(cLead, LX, y)
	y = y - 34

	-- ===== Minimap =====
	local hMap = f:CreateFontString(nil, "OVERLAY")
	hMap:SetFont(STANDARD_FONT, 13, "OUTLINE")
	hMap:SetText("|cffb48cff" .. L["Minimap"] .. "|r")
	hMap:SetPoint("TOPLEFT", f, "TOPLEFT", LX, y)
	y = y - 22
	local cMap = add(Check(f, L["Minimap-Button ausblenden"], function() return ns.db.minimap.hide end,
		function(v) ns.db.minimap.hide = v; if ns.UpdateMinimap then ns.UpdateMinimap() end end))
	placeCheck(cMap, LX, y)
	y = y - 36

	-- ===== Tastenkürzel =====
	local hKeys = f:CreateFontString(nil, "OVERLAY")
	hKeys:SetFont(STANDARD_FONT, 13, "OUTLINE")
	hKeys:SetText("|cffb48cff" .. L["Tastenkürzel"] .. "|r")
	hKeys:SetPoint("TOPLEFT", f, "TOPLEFT", LX, y)
	y = y - 18
	local hKeysHint = f:CreateFontString(nil, "OVERLAY")
	hKeysHint:SetFont(STANDARD_FONT, 10)
	hKeysHint:SetTextColor(0.7, 0.7, 0.7)
	hKeysHint:SetText(L["Linksklick: Taste setzen, Rechtsklick: löschen"])
	hKeysHint:SetPoint("TOPLEFT", f, "TOPLEFT", LX, y)
	y = y - 20
	self.keyRows = {}
	for _, id in ipairs((ns.Keys and ns.Keys.order) or {}) do
		self.keyRows[#self.keyRows + 1] = KeybindRow(f, id, LX, y)
		y = y - 26
	end
	y = y - 14

	-- ===== Buttons =====
	local bEdit = Button(f, L["Notiz bearbeiten"], 140)
	bEdit:SetPoint("TOPLEFT", f, "TOPLEFT", LX, y)
	bEdit:SetScript("OnClick", function() ns.ToggleEditor() end)

	local bVis = Button(f, L["Visual Note"], 120)
	bVis:SetPoint("LEFT", bEdit, "RIGHT", 6, 0)
	bVis:SetScript("OnClick", function() if ns.VisNote then ns.VisNote:Toggle() end end)

	local bReset = Button(f, L["Position zurücksetzen"], 150)
	bReset:SetPoint("TOPLEFT", bEdit, "BOTTOMLEFT", 0, -8)
	bReset:SetScript("OnClick", function()
		d.point = { "CENTER", 0, 0 }
		if ns.Display and ns.Display.frame then
			ns.Display.frame:ClearAllPoints()
			ns.Display.frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		end
	end)

	f:Hide()
	return f
end

function Config:Refresh()
	if not self.widgets then return end
	for _, w in ipairs(self.widgets) do
		if w.Refresh then w.Refresh() end
	end
	if self.keyRows then
		for _, b in ipairs(self.keyRows) do
			if b.refresh then b.refresh() end
		end
	end
end

function Config:Toggle()
	if not self.frame then self:Build() end
	if self.frame:IsShown() then
		self.frame:Hide()
	else
		self:Refresh()
		-- open beside the editor so the two windows don't overlap
		self.frame:ClearAllPoints()
		local ed = ns.Editor and ns.Editor.frame
		if ed and ed:IsShown() then
			local relLeft = (ed:GetLeft() or 0)
			local myW = self.frame:GetWidth()
			if relLeft - myW - 10 > 0 then
				-- room on the left of the editor
				self.frame:SetPoint("TOPRIGHT", ed, "TOPLEFT", -10, 0)
			else
				-- otherwise to the right
				self.frame:SetPoint("TOPLEFT", ed, "TOPRIGHT", 10, 0)
			end
		else
			self.frame:SetPoint("CENTER")
		end
		self.frame:Show()
		self.frame:Raise()
	end
end
