local ADDON, ns = ...
local L = ns.L

local ICON = "Interface\\Icons\\INV_Misc_Note_01"

local button

local function UpdatePosition()
	if not button then return end
	local angle = math.rad(ns.db.minimap.angle or 215)
	local r = 80
	button:SetPoint("CENTER", Minimap, "CENTER", r * math.cos(angle), r * math.sin(angle))
end

local function OnDragUpdate(self)
	local mx, my = Minimap:GetCenter()
	local px, py = GetCursorPosition()
	local scale = Minimap:GetEffectiveScale()
	px, py = px / scale, py / scale
	ns.db.minimap.angle = math.deg(math.atan2(py - my, px - mx))
	UpdatePosition()
end

local function BuildMinimapButton()
	if button or not Minimap then return end
	button = CreateFrame("Button", "RaidNoteMinimapButton", Minimap)
	button:SetSize(31, 31)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(8)
	button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	button:RegisterForDrag("LeftButton")
	button:SetMovable(true)

	local overlay = button:CreateTexture(nil, "OVERLAY")
	overlay:SetSize(53, 53)
	overlay:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	overlay:SetPoint("TOPLEFT")

	local icon = button:CreateTexture(nil, "BACKGROUND")
	icon:SetSize(19, 19)
	icon:SetTexture(ICON)
	icon:SetPoint("CENTER", 0, 1)

	button:SetScript("OnClick", function(_, btn)
		if IsControlKeyDown() and ns.Config then
			ns.Config:Toggle()
		elseif IsShiftKeyDown() and ns.VisNote then
			ns.VisNote:Toggle()
		elseif btn == "RightButton" then
			ns.Display:ToggleShown()
		else
			ns.ToggleEditor()
		end
	end)
	button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", OnDragUpdate) end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("|cffb48cff" .. L["Raid Note"] .. "|r")
		GameTooltip:AddLine("|cffffffff" .. L["Notiz bearbeiten"] .. "|r (links)", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("|cffffffff" .. L["Anzeige umschalten"] .. "|r (rechts)", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("|cffffffff" .. L["Visual Note"] .. "|r (Shift)", 0.8, 0.8, 0.8)
		GameTooltip:AddLine("|cffffffff" .. L["Einstellungen"] .. "|r (Strg)", 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)

	UpdatePosition()
	if ns.db.minimap.hide then button:Hide() end
end

-- show/hide the minimap button (called from the config panel)
function ns.UpdateMinimap()
	if not button then return end
	if ns.db.minimap.hide then button:Hide() else button:Show() end
	UpdatePosition()
end

-- addon compartment (modern clients only; harmless elsewhere)
function RaidNote_Compartment(_, btn)
	if btn == "RightButton" then ns.Display:ToggleShown() else ns.ToggleEditor() end
end

-- keybind targets (see Bindings.xml)
function RaidNote_ToggleDisplay() if ns.Display then ns.Display:ToggleShown() end end
function RaidNote_ToggleEditor() ns.ToggleEditor() end
function RaidNote_Send() ns.Comm_Broadcast() end

-- keybinding labels
BINDING_HEADER_RAIDNOTE = "Raid Note"
BINDING_NAME_RAIDNOTE_TOGGLEDISPLAY = L["Anzeige umschalten"]
BINDING_NAME_RAIDNOTE_EDITOR = L["Notiz bearbeiten"]
BINDING_NAME_RAIDNOTE_SEND = L["An Raid senden"]

-- final wiring, called from Core after saved vars are ready
function ns.Init()
	BuildMinimapButton()
	ns.Print(L["Raid Note"] .. " v" .. ns.version .. " — /rn")
end
