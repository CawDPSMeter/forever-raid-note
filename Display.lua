local ADDON, ns = ...
local L = ns.L

local Display = {}
ns.Display = Display

local STANDARD_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local function setBg(tex, r, g, b, a)
	if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a) else tex:SetTexture(r, g, b, a) end
end

-- ---------------------------------------------------------------------------
-- Build
-- ---------------------------------------------------------------------------
function Display:Build()
	if self.frame then return self.frame end
	local d = ns.db.display

	local f = CreateFrame("Frame", "RaidNoteDisplay", UIParent)
	self.frame = f
	f:SetSize(d.width, d.height)
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetResizable(true)
	if f.SetResizeBounds then f:SetResizeBounds(140, 48)
	elseif f.SetMinResize then f:SetMinResize(140, 48) end
	f:SetFrameStrata("MEDIUM")

	-- position
	local p = d.point or { "CENTER", 0, 0 }
	f:ClearAllPoints()
	f:SetPoint(p[1] or "CENTER", UIParent, p[1] or "CENTER", p[2] or 0, p[3] or 0)

	-- background
	local bg = f:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	setBg(bg, 0, 0, 0, d.bgAlpha)
	f.bg = bg

	-- subtle move border (only shown while unlocked, and only if enabled)
	local border = {}
	local function edge() local t = f:CreateTexture(nil, "BORDER"); setBg(t, 0.55, 0.55, 0.6, 0.6); return t end
	border.top = edge();    border.top:SetPoint("TOPLEFT");    border.top:SetPoint("TOPRIGHT");    border.top:SetHeight(1)
	border.bottom = edge(); border.bottom:SetPoint("BOTTOMLEFT"); border.bottom:SetPoint("BOTTOMRIGHT"); border.bottom:SetHeight(1)
	border.left = edge();   border.left:SetPoint("TOPLEFT");   border.left:SetPoint("BOTTOMLEFT");  border.left:SetWidth(1)
	border.right = edge();  border.right:SetPoint("TOPRIGHT"); border.right:SetPoint("BOTTOMRIGHT"); border.right:SetWidth(1)
	f.border = border

	-- title
	local title = f:CreateFontString(nil, "OVERLAY")
	title:SetFont(STANDARD_FONT, 11, "OUTLINE")
	title:SetPoint("TOPLEFT", 6, -4)
	title:SetText("|cffb48cff" .. L["Raid Note"] .. "|r")
	f.title = title

	-- scroll area
	local topInset = -20
	local sf = CreateFrame("ScrollFrame", nil, f)
	sf:SetPoint("TOPLEFT", 6, topInset)
	sf:SetPoint("BOTTOMRIGHT", -6, 6)
	f.scroll = sf
	local content = CreateFrame("Frame", nil, sf)
	content:SetSize(1, 1)
	sf:SetScrollChild(content)
	f.content = content

	local fs = content:CreateFontString(nil, "ARTWORK")
	fs:SetFont(STANDARD_FONT, d.fontSize)
	fs:SetPoint("TOPLEFT")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP")
	fs:SetSpacing(2)
	self.fs = fs

	sf:EnableMouseWheel(true)
	sf:SetScript("OnMouseWheel", function(self_, delta)
		local cur = self_:GetVerticalScroll()
		local range = self_:GetVerticalScrollRange()
		local nv = cur - delta * 20
		if nv < 0 then nv = 0 elseif nv > range then nv = range end
		self_:SetVerticalScroll(nv)
	end)
	sf:SetScript("OnSizeChanged", function(_, w)
		content:SetWidth(w)
		fs:SetWidth(w)
		Display:LayoutText()
	end)

	-- dragging
	f:EnableMouse(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(self_)
		if not ns.db.display.locked then self_:StartMoving() end
	end)
	f:SetScript("OnDragStop", function(self_)
		self_:StopMovingOrSizing()
		Display:SavePosition()
	end)
	f:SetScript("OnMouseUp", function(self_, button)
		if button == "RightButton" and not ns.db.display.locked then
			ns.ToggleEditor()
		end
	end)

	-- resize grip
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", 0, 0)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetScript("OnMouseDown", function() if not ns.db.display.locked then f:StartSizing("BOTTOMRIGHT") end end)
	grip:SetScript("OnMouseUp", function()
		f:StopMovingOrSizing()
		ns.db.display.width = f:GetWidth()
		ns.db.display.height = f:GetHeight()
		Display:SavePosition()
	end)
	f.grip = grip

	f:SetScale(d.scale)
	f:SetAlpha(d.alpha)
	f:Hide()

	self:ApplyLock()
	self:Refresh()
	return f
end

-- ---------------------------------------------------------------------------
-- Layout / content
-- ---------------------------------------------------------------------------
function Display:LayoutText()
	if not self.content or not self.fs then return end
	local h = self.fs:GetStringHeight() or 0
	self.content:SetHeight(h + 2)
end

function Display:Refresh()
	if not self.frame then return end
	local d = ns.db.display
	self.frame.title:SetShown(d.showTitle)
	self.prepared = ns.Parser:Prepare(ns.GetCurrentText())
	self.hasTimers = ns.Parser:HasTimers(self.prepared)
	self.fs:SetFont(STANDARD_FONT, d.fontSize)
	self.fs:SetText(ns.Parser:ResolveTime(self.prepared))
	self:LayoutText()
end

function Display:ApplySettings()
	if not self.frame then return end
	local d = ns.db.display
	self.frame:SetScale(d.scale)
	self.frame:SetAlpha(d.alpha)
	setBg(self.frame.bg, 0, 0, 0, d.bgAlpha)
	self.frame:SetSize(d.width, d.height)
	self:Refresh()
end

function Display:ApplyLock()
	if not self.frame then return end
	local d = ns.db.display
	local locked = d.locked
	local border = (not locked) and (d.showBorder ~= false)
	for _, t in pairs(self.frame.border) do t:SetShown(border) end
	self.frame.grip:SetShown(not locked)
	-- when locked, let clicks pass through to the game world where possible
	self.frame:EnableMouse(not locked)
end

-- ---------------------------------------------------------------------------
-- Visibility
-- ---------------------------------------------------------------------------
function Display:Show()
	if not self.frame then self:Build() end
	ns.db.display.shown = true
	self.frame:Show()
	self:Refresh()
end

function Display:Hide()
	ns.db.display.shown = false
	if self.frame then self.frame:Hide() end
end

function Display:ToggleShown()
	if self.frame and self.frame:IsShown() then self:Hide() else self:Show() end
end

function Display:SavePosition()
	if not self.frame then return end
	local point, _, _, x, y = self.frame:GetPoint(1)
	ns.db.display.point = { point or "CENTER", math.floor(x or 0), math.floor(y or 0) }
end

-- live timer refresh
local sinceTick = 0
ns.AddTicker(function(elapsed)
	local d = Display
	if not d.frame or not d.frame:IsShown() or not d.hasTimers then return end
	sinceTick = sinceTick + elapsed
	if sinceTick < 0.1 then return end
	sinceTick = 0
	d.fs:SetText(ns.Parser:ResolveTime(d.prepared))
	d:LayoutText()
end)
