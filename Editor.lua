local ADDON, ns = ...
local L = ns.L

local Editor = {}
ns.Editor = Editor

local STANDARD_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

-- ---------------------------------------------------------------------------
-- Static popups for note name input / delete confirm
-- ---------------------------------------------------------------------------
StaticPopupDialogs["RAIDNOTE_NEW"] = {
	text = L["Name der Notiz"],
	button1 = ACCEPT or "OK",
	button2 = CANCEL or "Cancel",
	hasEditBox = true,
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function(self)
		local name = (self.editBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" then Editor:CreateNote(name) end
	end,
	EditBoxOnEnterPressed = function(self)
		local name = (self:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" then Editor:CreateNote(name) end
		self:GetParent():Hide()
	end,
}
StaticPopupDialogs["RAIDNOTE_RENAME"] = {
	text = L["Name der Notiz"],
	button1 = ACCEPT or "OK",
	button2 = CANCEL or "Cancel",
	hasEditBox = true,
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function(self)
		local name = (self.editBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if name ~= "" then Editor:RenameNote(name) end
	end,
}
StaticPopupDialogs["RAIDNOTE_DELETE"] = {
	text = L["Löschen"] .. ": %s ?",
	button1 = YES or "Yes",
	button2 = NO or "No",
	timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function() Editor:DeleteSelected() end,
}

-- ---------------------------------------------------------------------------
-- Small widget helpers
-- ---------------------------------------------------------------------------
local function Button(parent, text, w, h)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w or 110, h or 22)
	b:SetText(text)
	if ns.Skin then ns.Skin.Button(b) end
	return b
end

local function Check(parent, label, get, set)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(22, 22)
	if ns.Skin then ns.Skin.Check(c) end
	local fs = c:CreateFontString(nil, "OVERLAY")
	fs:SetFont(STANDARD_FONT, 11)
	fs:SetPoint("LEFT", c, "RIGHT", 2, 0)
	fs:SetText(label)
	c.label = fs
	c:SetScript("OnShow", function(self) self:SetChecked(get() and true or false) end)
	c:SetChecked(get() and true or false)
	c:SetScript("OnClick", function(self) set(self:GetChecked() and true or false) end)
	return c
end

-- ---------------------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------------------
function Editor:Build()
	if self.frame then return self.frame end

	local f = CreateFrame("Frame", "RaidNoteEditor", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	self.frame = f
	f:SetSize(620, 480)
	f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG")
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
	tinsert(UISpecialFrames, "RaidNoteEditor")  -- Escape closes
	if ns.Skin then ns.Skin.Window(f) end

	-- title bar (drag)
	local titlebar = CreateFrame("Frame", nil, f)
	titlebar:SetPoint("TOPLEFT", 8, -8)
	titlebar:SetPoint("TOPRIGHT", -8, -8)
	titlebar:SetHeight(22)
	titlebar:EnableMouse(true)
	titlebar:RegisterForDrag("LeftButton")
	titlebar:SetScript("OnDragStart", function() f:StartMoving() end)
	titlebar:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	local title = titlebar:CreateFontString(nil, "OVERLAY")
	title:SetFont(STANDARD_FONT, 14, "OUTLINE")
	title:SetPoint("LEFT")
	title:SetText("|cffb48cff" .. L["Raid Note"] .. "|r  -  " .. L["Notiz bearbeiten"])

	-- buttons must sit ABOVE the draggable title bar or it eats their clicks
	local topLevel = (f:GetFrameLevel() or 0) + 10

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	close:SetFrameLevel(topLevel)
	close:SetScript("OnClick", function() f:Hide() end)

	local bCfg = Button(f, L["Einstellungen"], 110)
	bCfg:SetPoint("TOPRIGHT", close, "TOPLEFT", -2, -3)
	bCfg:SetFrameLevel(topLevel)
	bCfg:SetScript("OnClick", function() if ns.Config then ns.Config:Toggle() end end)

	-- ---- left: note list ----
	local listLabel = f:CreateFontString(nil, "OVERLAY")
	listLabel:SetFont(STANDARD_FONT, 11)
	listLabel:SetPoint("TOPLEFT", 16, -38)
	listLabel:SetText("|cffb48cff" .. L["Raid Note"] .. "|r")

	local listSF = CreateFrame("ScrollFrame", nil, f)
	listSF:SetPoint("TOPLEFT", 16, -56)
	listSF:SetSize(150, 300)
	local listBg = listSF:CreateTexture(nil, "BACKGROUND")
	listBg:SetAllPoints()
	if listBg.SetColorTexture then listBg:SetColorTexture(0, 0, 0, 0.3) else listBg:SetTexture(0, 0, 0, 0.3) end
	local listContent = CreateFrame("Frame", nil, listSF)
	listContent:SetSize(150, 1)
	listSF:SetScrollChild(listContent)
	listSF:EnableMouseWheel(true)
	listSF:SetScript("OnMouseWheel", function(self_, delta)
		local cur, range = self_:GetVerticalScroll(), self_:GetVerticalScrollRange()
		local nv = cur - delta * 24
		if nv < 0 then nv = 0 elseif nv > range then nv = range end
		self_:SetVerticalScroll(nv)
	end)
	self.listSF, self.listContent = listSF, listContent
	self.listButtons = {}

	local bNew = Button(f, L["Neue Notiz"], 150, 22)
	bNew:SetPoint("TOPLEFT", listSF, "BOTTOMLEFT", 0, -6)
	bNew:SetScript("OnClick", function() StaticPopup_Show("RAIDNOTE_NEW") end)

	local bRen = Button(f, L["Umbenennen"], 73, 22)
	bRen:SetPoint("TOPLEFT", bNew, "BOTTOMLEFT", 0, -4)
	bRen:SetScript("OnClick", function()
		if self.selected then StaticPopup_Show("RAIDNOTE_RENAME") end
	end)
	local bDel = Button(f, L["Löschen"], 73, 22)
	bDel:SetPoint("LEFT", bRen, "RIGHT", 4, 0)
	bDel:SetScript("OnClick", function()
		if self.selected then StaticPopup_Show("RAIDNOTE_DELETE", self.selected) end
	end)

	-- ---- right: edit box ----
	-- A direct, both-corner-anchored EditBox: a fixed rectangle that fully
	-- accepts mouse + keyboard on every client (no ScrollFrame to swallow the
	-- click). Multiline edit boxes auto-scroll to keep the caret visible.
	local editBgTex = f:CreateTexture(nil, "BACKGROUND")
	editBgTex:SetPoint("TOPLEFT", 176, -62)
	editBgTex:SetPoint("BOTTOMRIGHT", -16, 150)
	if editBgTex.SetColorTexture then editBgTex:SetColorTexture(0, 0, 0, 0.6) else editBgTex:SetTexture(0, 0, 0, 0.6) end

	local eb = CreateFrame("EditBox", "RaidNoteEdit", f)
	eb:SetPoint("TOPLEFT", 182, -66)
	eb:SetPoint("BOTTOMRIGHT", -22, 156)
	eb:SetMultiLine(true)
	eb:SetAutoFocus(false)
	eb:EnableMouse(true)
	eb:EnableKeyboard(true)
	if eb.SetMaxLetters then eb:SetMaxLetters(0) end
	if eb.SetCountInvisibleLetters then eb:SetCountInvisibleLetters(false) end
	-- a real font object initialises the edit box reliably on old clients;
	-- a bare SetFont(path) sometimes leaves typed text invisible
	if eb.SetFontObject and ChatFontNormal then
		eb:SetFontObject(ChatFontNormal)
	else
		eb:SetFont(STANDARD_FONT, 13)
	end
	eb:SetJustifyH("LEFT")
	eb:SetJustifyV("TOP")
	eb:SetTextInsets(6, 6, 6, 6)
	eb:SetTextColor(1, 1, 1, 1)

	-- placeholder + focus tint (also a visual diagnostic that input works)
	local placeholder = eb:CreateFontString(nil, "ARTWORK")
	if ChatFontNormal then placeholder:SetFontObject(ChatFontNormal) else placeholder:SetFont(STANDARD_FONT, 13) end
	placeholder:SetPoint("TOPLEFT", 6, -6)
	placeholder:SetTextColor(0.55, 0.55, 0.6)
	placeholder:SetText(L["Notiz hier eingeben ..."])
	local function updatePlaceholder()
		placeholder:SetShown((eb:GetText() or "") == "")
	end

	eb:SetScript("OnEscapePressed", function(self_) self_:ClearFocus() end)
	eb:SetScript("OnTextChanged", function(self_, userInput)
		updatePlaceholder()
		if not userInput then return end
		Editor:OnEditboxChanged()
	end)
	eb:SetScript("OnEditFocusGained", function()
		if editBgTex.SetColorTexture then editBgTex:SetColorTexture(0.10, 0.06, 0.16, 0.85)
		else editBgTex:SetTexture(0.10, 0.06, 0.16, 0.85) end
	end)
	eb:SetScript("OnEditFocusLost", function()
		if editBgTex.SetColorTexture then editBgTex:SetColorTexture(0, 0, 0, 0.6)
		else editBgTex:SetTexture(0, 0, 0, 0.6) end
	end)
	self.editBox = eb
	self.editPlaceholder = updatePlaceholder

	-- ---- raid-marker quick-insert bar (above the edit box) ----
	-- clicking an icon inserts its token at the caret, like MRT.
	local markerBar = CreateFrame("Frame", nil, f)
	markerBar:SetPoint("TOPLEFT", 182, -36)
	markerBar:SetSize(8 * 24, 20)
	local MARK_TOKENS = { "{star}", "{circle}", "{diamond}", "{triangle}", "{moon}", "{square}", "{cross}", "{skull}" }
	for i = 1, 8 do
		local mb = CreateFrame("Button", nil, markerBar)
		mb:SetSize(20, 20)
		mb:SetPoint("LEFT", (i - 1) * 24, 0)
		local tex = mb:CreateTexture(nil, "ARTWORK")
		tex:SetAllPoints()
		tex:SetTexture(("Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"):format(i))
		local hl = mb:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		if hl.SetColorTexture then hl:SetColorTexture(1, 1, 1, 0.3) else hl:SetTexture(1, 1, 1, 0.3) end
		local token = MARK_TOKENS[i]
		mb:SetScript("OnClick", function()
			if self.editBox then
				self.editBox:Insert(token)
				self.editBox:SetFocus()
			end
		end)
		mb:SetScript("OnEnter", function(s)
			GameTooltip:SetOwner(s, "ANCHOR_TOP")
			GameTooltip:SetText(token)
			GameTooltip:Show()
		end)
		mb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	-- ---- colour quick-insert bar (next to the markers) ----
	-- clicking a swatch drops a |cff..|r colour pair at the caret and puts the
	-- cursor inside it, so you type straight into the colour. Like MRT.
	local colorBar = CreateFrame("Frame", nil, f)
	colorBar:SetPoint("LEFT", markerBar, "RIGHT", 18, 0)
	colorBar:SetSize(8 * 20, 20)
	local SWATCHES = {
		"ffffff", "ff5555", "ffaa33", "ffd700",
		"55ff55", "55ccff", "5599ff", "cc88ff",
	}
	for i = 1, #SWATCHES do
		local hex = SWATCHES[i]
		local cb = CreateFrame("Button", nil, colorBar)
		cb:SetSize(16, 16)
		cb:SetPoint("LEFT", (i - 1) * 20, 0)
		local bd = cb:CreateTexture(nil, "BACKGROUND")
		bd:SetAllPoints()
		if bd.SetColorTexture then bd:SetColorTexture(0, 0, 0, 1) else bd:SetTexture(0, 0, 0, 1) end
		local sw = cb:CreateTexture(nil, "ARTWORK")
		sw:SetPoint("TOPLEFT", 1, -1)
		sw:SetPoint("BOTTOMRIGHT", -1, 1)
		local r = tonumber(hex:sub(1, 2), 16) / 255
		local g = tonumber(hex:sub(3, 4), 16) / 255
		local b = tonumber(hex:sub(5, 6), 16) / 255
		if sw.SetColorTexture then sw:SetColorTexture(r, g, b, 1) else sw:SetTexture(r, g, b, 1) end
		local hl = cb:CreateTexture(nil, "HIGHLIGHT")
		hl:SetAllPoints()
		if hl.SetColorTexture then hl:SetColorTexture(1, 1, 1, 0.35) else hl:SetTexture(1, 1, 1, 0.35) end
		cb:SetScript("OnClick", function()
			if self.editBox then
				self.editBox:Insert("|cff" .. hex .. "|r")
				local eb3 = self.editBox
				if eb3.GetCursorPosition and eb3.SetCursorPosition then
					local p = eb3:GetCursorPosition()
					if p and p >= 2 then eb3:SetCursorPosition(p - 2) end
				end
				self.editBox:SetFocus()
			end
		end)
		cb:SetScript("OnEnter", function(s)
			GameTooltip:SetOwner(s, "ANCHOR_TOP")
			GameTooltip:SetText("|cff" .. hex .. L["Text einfärben"] .. "|r")
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	-- ---- action buttons ----
	local bSave = Button(f, L["Speichern"], 90)
	bSave:SetPoint("TOPLEFT", eb, "BOTTOMLEFT", -6, -10)
	bSave:SetScript("OnClick", function() Editor:SaveSelected(); ns.Print(L["Speichern"] .. " ✓") end)

	local bSet = Button(f, L["Als Raid-Notiz setzen"], 150)
	bSet:SetPoint("LEFT", bSave, "RIGHT", 6, 0)
	bSet:SetScript("OnClick", function() Editor:SetAsRaidNote() end)

	local bSend = Button(f, L["An Raid senden"], 120)
	bSend:SetPoint("LEFT", bSet, "RIGHT", 6, 0)
	bSend:SetScript("OnClick", function() Editor:SaveSelected(); Editor:SetAsRaidNote(true); ns.Comm_Broadcast() end)

	local bReq = Button(f, L["Von Raid anfordern"], 130)
	bReq:SetPoint("TOPLEFT", bSave, "BOTTOMLEFT", 0, -6)
	bReq:SetScript("OnClick", function() ns.Comm_Request() end)

	local bHelp = Button(f, L["Hilfe"], 60)
	bHelp:SetPoint("LEFT", bReq, "RIGHT", 6, 0)
	bHelp:SetScript("OnClick", function() Editor:ToggleHelp() end)

	local bVis = Button(f, L["Visual Note"], 110)
	bVis:SetPoint("LEFT", bHelp, "RIGHT", 6, 0)
	bVis:SetScript("OnClick", function() if ns.VisNote then ns.VisNote:Toggle() end end)

	-- ---- checkboxes ----
	local d, c = ns.db.display, ns.db.comm
	local cShow = Check(f, L["Anzeige umschalten"], function() return d.shown end,
		function(v) if v then ns.Display:Show() else ns.Display:Hide() end end)
	cShow:SetPoint("TOPLEFT", bReq, "BOTTOMLEFT", 0, -6)

	local cLock = Check(f, L["Sperren"], function() return d.locked end,
		function(v) d.locked = v; ns.Display:ApplyLock() end)
	cLock:SetPoint("LEFT", cShow, "LEFT", 170, 0)

	local cColor = Check(f, L["Namen nach Klasse färben"], function() return d.classColors end,
		function(v) d.classColors = v; ns.Display:Refresh() end)
	cColor:SetPoint("TOPLEFT", cShow, "BOTTOMLEFT", 0, -2)

	local cCombat = Check(f, L["Im Kampf automatisch anzeigen"], function() return d.autoCombat end,
		function(v) d.autoCombat = v end)
	cCombat:SetPoint("LEFT", cColor, "LEFT", 220, 0)

	local cLead = Check(f, L["Nur Lead/Assist darf senden"], function() return c.onlySendLeader end,
		function(v) c.onlySendLeader = v end)
	cLead:SetPoint("TOPLEFT", cColor, "BOTTOMLEFT", 0, -2)

	local cAccept = Check(f, L["Empfangene Notizen übernehmen"], function() return c.accept end,
		function(v) c.accept = v end)
	cAccept:SetPoint("LEFT", cLead, "LEFT", 220, 0)

	-- ---- help panel (overlay on the editbox area) ----
	local help = CreateFrame("Frame", nil, f)
	help:SetPoint("TOPLEFT", 180, -56)
	help:SetPoint("BOTTOMRIGHT", -16, 120)
	local helpBg = help:CreateTexture(nil, "BACKGROUND")
	helpBg:SetAllPoints()
	if helpBg.SetColorTexture then helpBg:SetColorTexture(0, 0, 0, 0.85) else helpBg:SetTexture(0, 0, 0, 0.85) end
	local helpText = help:CreateFontString(nil, "OVERLAY")
	helpText:SetFont(STANDARD_FONT, 11)
	helpText:SetPoint("TOPLEFT", 8, -8)
	helpText:SetPoint("BOTTOMRIGHT", -8, 8)
	helpText:SetJustifyH("LEFT")
	helpText:SetJustifyV("TOP")
	helpText:SetText(L["RaidNoteHelp"])
	help:Hide()
	self.helpPanel = help

	f:Hide()
	self:RefreshList()
	self:LoadSelected()
	return f
end

-- ---------------------------------------------------------------------------
-- Note list
-- ---------------------------------------------------------------------------
local function sortedNames()
	local t = {}
	for k in pairs(ns.db.notes) do t[#t + 1] = k end
	table.sort(t)
	return t
end

function Editor:RefreshList()
	if not self.listContent then return end
	local names = sortedNames()
	local H = 20
	for i, b in ipairs(self.listButtons) do b:Hide() end
	for i, name in ipairs(names) do
		local b = self.listButtons[i]
		if not b then
			b = CreateFrame("Button", nil, self.listContent)
			b:SetHeight(H)
			b:SetPoint("TOPLEFT", 0, -(i - 1) * H)
			b:SetPoint("RIGHT", 0, 0)
			b.fs = b:CreateFontString(nil, "OVERLAY")
			b.fs:SetFont(STANDARD_FONT, 12)
			b.fs:SetPoint("LEFT", 4, 0)
			b.fs:SetPoint("RIGHT", -4, 0)
			b.fs:SetJustifyH("LEFT")
			b.hl = b:CreateTexture(nil, "HIGHLIGHT")
			b.hl:SetAllPoints()
			if b.hl.SetColorTexture then b.hl:SetColorTexture(0.70, 0.55, 1, 0.25) else b.hl:SetTexture(0.70, 0.55, 1, 0.25) end
			b.sel = b:CreateTexture(nil, "BACKGROUND")
			b.sel:SetAllPoints()
			if b.sel.SetColorTexture then b.sel:SetColorTexture(0.70, 0.55, 1, 0.35) else b.sel:SetTexture(0.70, 0.55, 1, 0.35) end
			self.listButtons[i] = b
		end
		b:SetPoint("TOPLEFT", 0, -(i - 1) * H)
		b.name = name
		b.fs:SetText(name)
		b.sel:SetShown(name == self.selected)
		b:SetScript("OnClick", function(self_) Editor:Select(self_.name) end)
		b:Show()
	end
	self.listContent:SetHeight(math.max(1, #names * H))
	if not self.selected or not ns.db.notes[self.selected] then
		self.selected = ns.db.currentName
		if not ns.db.notes[self.selected] then self.selected = names[1] end
	end
end

function Editor:Select(name)
	self.selected = name
	self:RefreshList()
	self:LoadSelected()
end

function Editor:LoadSelected()
	if not self.editBox then return end
	local text = (self.selected and ns.db.notes[self.selected]) or ""
	self.suppress = true
	self.editBox:SetText(text)
	self.suppress = false
end

-- ---------------------------------------------------------------------------
-- Editing / saving
-- ---------------------------------------------------------------------------
function Editor:OnEditboxChanged()
	if self.suppress or not self.selected then return end
	local text = self.editBox:GetText()
	ns.db.notes[self.selected] = text
	-- live preview if this note is the one on display
	if self.selected == ns.db.currentName then
		self.suppressReload = true
		ns.SetCurrent(self.selected, text, nil, time and time() or 0)
		self.suppressReload = false
	end
end

function Editor:SaveSelected()
	if self.selected and self.editBox then
		ns.db.notes[self.selected] = self.editBox:GetText()
	end
end

function Editor:CreateNote(name)
	if ns.db.notes[name] == nil then
		ns.db.notes[name] = ""
		ns.Print(L["Notiz '%s' erstellt."], name)
	end
	self.selected = name
	self:RefreshList()
	self:LoadSelected()
end

function Editor:RenameNote(newName)
	local old = self.selected
	if not old or newName == old then return end
	ns.db.notes[newName] = ns.db.notes[old] or ""
	ns.db.notes[old] = nil
	if ns.db.currentName == old then ns.db.currentName = newName end
	self.selected = newName
	self:RefreshList()
	self:LoadSelected()
end

function Editor:DeleteSelected()
	local name = self.selected
	if not name then return end
	ns.db.notes[name] = nil
	ns.Print(L["Notiz '%s' gelöscht."], name)
	if next(ns.db.notes) == nil then ns.db.notes["Default"] = "" end
	self.selected = nil
	self:RefreshList()
	self:LoadSelected()
end

function Editor:SetAsRaidNote(silent)
	if not self.selected then return end
	self:SaveSelected()
	ns.SetCurrent(self.selected, ns.db.notes[self.selected], nil, time and time() or 0)
	if ns.Display then ns.Display:Show() end
	if not silent then ns.Print(L["Als Raid-Notiz setzen"] .. " ✓") end
end

function Editor:ToggleHelp()
	if self.helpPanel then self.helpPanel:SetShown(not self.helpPanel:IsShown()) end
end

-- called by Core when the live note changes (e.g. received from raid)
function Editor:OnCurrentChanged()
	if self.suppressReload then return end
	if not self.frame then return end
	self:RefreshList()
	-- if viewing the current note, reflect incoming text
	if self.selected == ns.db.currentName and not self.editBox:HasFocus() then
		self:LoadSelected()
	end
end

-- ---------------------------------------------------------------------------
-- Toggle
-- ---------------------------------------------------------------------------
function Editor:Toggle()
	if not self.frame then self:Build() end
	if self.frame:IsShown() then
		self.frame:Hide()
	else
		self:RefreshList()
		self:LoadSelected()
		self.frame:Show()
	end
end
