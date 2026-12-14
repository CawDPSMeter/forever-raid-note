local ADDON, ns = ...
local L = ns.L

local Timer = {}
ns.Timer = Timer

local SendAddonMessage = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage
local GetTime = GetTime

Timer.running = false
Timer.start = 0
Timer.pulling = false
Timer.pullAt = 0
Timer.lastAnnounce = nil

-- running, elapsedSeconds
function Timer:GetState()
	if self.running then
		return true, (GetTime() - self.start)
	end
	return false, 0
end

function Timer:Begin()
	self.running = true
	self.start = GetTime()
	self.pulling = false
	self.lastAnnounce = nil
	if ns.db and ns.db.display.autoCombat and ns.Display then
		ns.Display:Show()
	end
	if ns.Display then ns.Display:Refresh() end
end

function Timer:Stop()
	self.running = false
	self.pulling = false
	if ns.Display then ns.Display:Refresh() end
end

function Timer:StartPull(sec, broadcast)
	sec = tonumber(sec) or 10
	if sec <= 0 then self:Begin() return end
	self.pulling = true
	self.pullAt = GetTime() + sec
	self.lastAnnounce = nil
	ns.Print(L["Pull in %d"], sec)
	if broadcast and ns.GroupChannel() and SendAddonMessage then
		pcall(SendAddonMessage, "RaidNote", "RN1P\t" .. sec, ns.GroupChannel())
	end
end

function Timer:CancelPull()
	if self.pulling then
		self.pulling = false
		ns.Print(L["Pull abgebrochen."])
	end
end

-- drive the pull countdown
ns.AddTicker(function()
	if Timer.pulling then
		local remain = Timer.pullAt - GetTime()
		if remain <= 0 then
			Timer:Begin()
		end
	end
end)

-- automatic combat/encounter detection
ns.On("PLAYER_REGEN_DISABLED", function()
	if not Timer.running and not Timer.pulling then Timer:Begin() end
end)
ns.On("PLAYER_REGEN_ENABLED", function()
	Timer:Stop()
end)
ns.On("ENCOUNTER_START", function()
	Timer:Begin()
end)
ns.On("ENCOUNTER_END", function()
	Timer:Stop()
end)

-- receive a synced pull from the group
ns.On("CHAT_MSG_ADDON", function(prefix, msg, _, sender)
	if prefix ~= "RaidNote" or not msg then return end
	local sec = msg:match("^RN1P\t(%d+)")
	if sec and ns.AmShort(sender) ~= ns.player then
		Timer:StartPull(tonumber(sec), false)
	end
end)
