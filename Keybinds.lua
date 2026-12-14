local ADDON, ns = ...
local L = ns.L

-- Lua-driven keybinds (this client's XML parser rejects Bindings.xml).
-- We bind user-chosen keys to hidden click targets via override bindings,
-- and persist the choices in SavedVariables ourselves.
local Keys = {}
ns.Keys = Keys

local owner = CreateFrame("Frame", "RaidNoteKeyOwner")

-- ordered list so the UI shows a stable order
Keys.order = { "display", "editor", "send" }
Keys.actions = {
	display = { btn = "RaidNoteKeyBtnDisplay", label = L["Anzeige umschalten"],
		fn = function() if ns.Display then ns.Display:ToggleShown() end end },
	editor  = { btn = "RaidNoteKeyBtnEditor",  label = L["Notiz bearbeiten"],
		fn = function() ns.ToggleEditor() end },
	send    = { btn = "RaidNoteKeyBtnSend",    label = L["An Raid senden"],
		fn = function() ns.Comm_Broadcast() end },
}

function Keys:EnsureButtons()
	if self.built then return end
	for _, a in pairs(self.actions) do
		local b = CreateFrame("Button", a.btn, UIParent)
		b:RegisterForClicks("AnyUp")
		b:SetScript("OnClick", a.fn)
		b:Hide()
	end
	self.built = true
end

-- (re)apply every stored binding
function Keys:Apply()
	self:EnsureButtons()
	local db = ns.db and ns.db.keys
	if ClearOverrideBindings then pcall(ClearOverrideBindings, owner) end
	if not db then return end
	for id, a in pairs(self.actions) do
		local key = db[id]
		if key and key ~= "" then
			if SetOverrideBindingClick then
				pcall(SetOverrideBindingClick, owner, true, key, a.btn)
			elseif SetBindingClick then
				pcall(SetBindingClick, key, a.btn)
			end
		end
	end
end

function Keys:Get(id)
	return ns.db and ns.db.keys and ns.db.keys[id]
end

function Keys:Set(id, key)
	ns.db.keys = ns.db.keys or {}
	-- a key can only drive one action: drop it from any other
	for oid in pairs(self.actions) do
		if ns.db.keys[oid] == key then ns.db.keys[oid] = nil end
	end
	ns.db.keys[id] = key
	self:Apply()
end

function Keys:Clear(id)
	if ns.db.keys then ns.db.keys[id] = nil end
	self:Apply()
end
