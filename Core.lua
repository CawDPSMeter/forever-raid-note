local ADDON, ns = ...
local L = ns.L

ns.name = "Raid Note"
ns.version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON, "Version")
	or (GetAddOnMetadata and GetAddOnMetadata(ADDON, "Version")) or "0.1.0"

local LibDeflate = LibStub and LibStub:GetLibrary("LibDeflate", true)

-- ---------------------------------------------------------------------------
-- Compatibility shims (Forever client advertises several flavors)
-- ---------------------------------------------------------------------------
local Ambiguate = Ambiguate or function(name) return (name:gsub("%-.*$", "")) end
local SendAddonMessage = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or _G.SendAddonMessage
local RegisterPrefix = C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix
local PREFIX = "RaidNote"

ns.player = (UnitName and UnitName("player")) or "player"
ns.realm = (GetRealmName and (GetRealmName() or ""):gsub("%s+", "")) or ""
ns.playerFull = ns.realm ~= "" and (ns.player .. "-" .. ns.realm) or ns.player

-- ---------------------------------------------------------------------------
-- Output
-- ---------------------------------------------------------------------------
local PREFIX_TAG = "|cffb48cffRaid Note|r: "
function ns.Print(msg, ...)
	if select("#", ...) > 0 then msg = msg:format(...) end
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX_TAG .. tostring(msg))
end

-- ---------------------------------------------------------------------------
-- Event dispatch
-- ---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
ns.frame = frame
local handlers = {}

function ns.On(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		pcall(frame.RegisterEvent, frame, event)
	end
	handlers[event][#handlers[event] + 1] = fn
end

frame:SetScript("OnEvent", function(_, event, ...)
	local list = handlers[event]
	if not list then return end
	for i = 1, #list do
		list[i](...)
	end
end)

-- Periodic ticker (used by send queue + timers)
local tickers = {}
function ns.AddTicker(fn) tickers[#tickers + 1] = fn end
frame:SetScript("OnUpdate", function(_, elapsed)
	for i = 1, #tickers do tickers[i](elapsed) end
end)

-- ---------------------------------------------------------------------------
-- Saved variables
-- ---------------------------------------------------------------------------
local defaults = {
	notes = { ["Default"] = "" },     -- personal library of named notes
	currentName = "Default",           -- name of the note currently on display
	current = "",                      -- the live note text being displayed
	currentFrom = nil,                 -- who sent the live note (nil = local)
	currentRev = 0,                    -- revision stamp of the live note
	comm = {
		accept = true,                 -- accept notes sent by others
		onlySendLeader = true,         -- only apply notes from lead/assist
	},
	display = {
		shown = false,
		locked = true,
		scale = 1,
		alpha = 1,
		bgAlpha = 0.55,
		width = 300,
		height = 420,
		point = { "CENTER", 0, 0 },
		fontSize = 13,
		onlyMine = false,
		classColors = true,
		autoCombat = false,
		showTitle = true,
		showBorder = true,
	},
	minimap = { hide = false, angle = 215 },
	keys = {},                             -- user keybinds: display / editor / send
	vis = {
		current = "Default",
		boards = { ["Default"] = { bg = { type = "grid" }, objects = {} } },
		display = { point = { "CENTER", 0, 0 }, width = 520, height = 540, scale = 1, locked = false },
		color = { 1, 0.25, 0.25 },
		markerIcon = 1,
		textSize = 14,
		lineWidth = 3,
	},
}

local function CopyDefaults(dst, src)
	if type(dst) ~= "table" then dst = {} end
	for k, v in pairs(src) do
		if type(v) == "table" then
			dst[k] = CopyDefaults(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
	return dst
end

-- ---------------------------------------------------------------------------
-- Group helpers
-- ---------------------------------------------------------------------------
function ns.GroupChannel()
	if IsInGroup and IsInGroup(2) then        -- LE_PARTY_CATEGORY_INSTANCE
		return "INSTANCE_CHAT"
	elseif IsInRaid and IsInRaid() then
		return "RAID"
	elseif IsInGroup and IsInGroup() then
		return "PARTY"
	end
	return nil
end

function ns.AmShort(name) return Ambiguate(name or "", "short") end

function ns.AmIPromoted()
	if not IsInGroup or not IsInGroup() then return false end
	if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
	if IsInRaid and IsInRaid() then
		for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
			local name, rank = GetRaidRosterInfo(i)
			if name and ns.AmShort(name) == ns.player then
				return rank and rank >= 1
			end
		end
	end
	return false
end

function ns.SenderIsPromoted(sender)
	local short = ns.AmShort(sender)
	if IsInRaid and IsInRaid() then
		for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
			local name, rank = GetRaidRosterInfo(i)
			if name and ns.AmShort(name) == short then
				return rank and rank >= 1
			end
		end
		return false
	elseif IsInGroup and IsInGroup() then
		return UnitIsGroupLeader and UnitIsGroupLeader(short) or false
	end
	return false
end

-- ---------------------------------------------------------------------------
-- Current note management
-- ---------------------------------------------------------------------------
function ns.GetCurrentText()
	return ns.db and ns.db.current or ""
end

-- set the live displayed note; from = sender name (nil for local)
function ns.SetCurrent(name, text, from, rev)
	local db = ns.db
	db.current = text or ""
	db.currentName = name or db.currentName
	db.currentFrom = from
	db.currentRev = rev or (time and time() or 0)
	if ns.Display then ns.Display:Refresh() end
	if ns.Editor then ns.Editor:OnCurrentChanged() end
end

-- ---------------------------------------------------------------------------
-- Comm layer: chunked, DEFLATE-compressed, EncodeForPrint payload.
-- Message formats (tab separated; payload is printable only, no tabs):
--   RN1H \t tid \t total \t rev          header
--   RN1D \t tid \t index \t chunk        data chunk
--   RN1R                                  request current note
-- ---------------------------------------------------------------------------
local PROTO = "RN1"
local CHUNK = 220
local sendQueue = {}
local qpos = 1
local sinceSend = 0

local function enqueue(msg, channel, target)
	sendQueue[#sendQueue + 1] = { msg, channel, target }
end
ns.CommEnqueue = enqueue  -- exported for the Visual Note module

ns.AddTicker(function(elapsed)
	if qpos > #sendQueue then
		if #sendQueue > 0 then sendQueue, qpos = {}, 1 end
		return
	end
	sinceSend = sinceSend + elapsed
	if sinceSend < 0.12 then return end
	sinceSend = 0
	local item = sendQueue[qpos]
	qpos = qpos + 1
	if SendAddonMessage and item then
		pcall(SendAddonMessage, PREFIX, item[1], item[2], item[3])
	end
end)

local tidCounter = 0
local function nextTid()
	tidCounter = tidCounter + 1
	return (ns.player:sub(1, 3)) .. tidCounter .. (GetTime and math.floor(GetTime() % 1000) or 0)
end

-- Send name+text to a channel (nil channel+target => auto group channel)
function ns.Comm_Send(name, text, channel, target)
	if not LibDeflate then
		ns.Print("LibDeflate missing — cannot sync.")
		return false
	end
	channel = channel or ns.GroupChannel()
	if not channel then
		ns.Print(L["Du bist in keiner Gruppe."])
		return false
	end
	local raw = (name or "") .. "\001" .. (text or "")
	local comp = LibDeflate:CompressDeflate(raw, { level = 5 })
	local enc = LibDeflate:EncodeForPrint(comp)
	local total = math.max(1, math.ceil(#enc / CHUNK))
	local tid = nextTid()
	local rev = (time and time() or 0)
	enqueue(PROTO .. "H\t" .. tid .. "\t" .. total .. "\t" .. rev, channel, target)
	for i = 1, total do
		local chunk = enc:sub((i - 1) * CHUNK + 1, i * CHUNK)
		enqueue(PROTO .. "D\t" .. tid .. "\t" .. i .. "\t" .. chunk, channel, target)
	end
	return true
end

-- Receiving / reassembly
local inbox = {}   -- inbox[sender][tid] = { total, rev, got, chunks = {} }

local function applyReceived(sender, name, text, rev)
	local db = ns.db
	if not db.comm.accept then return end
	if db.comm.onlySendLeader and not ns.SenderIsPromoted(sender) then return end
	if rev and db.currentFrom and rev < (db.currentRev or 0) then return end
	ns.SetCurrent(name ~= "" and name or db.currentName, text, sender, rev)
	ns.Print(L["Notiz von %s empfangen."], ns.AmShort(sender))
end

local function onData(sender, body)
	local kind = body:sub(1, 1)
	if kind == "R" then
		-- someone requests the current note; promoted holders answer by whisper
		if ns.AmIPromoted() and ns.db.current ~= "" then
			ns.Comm_Send(ns.db.currentName, ns.db.current, "WHISPER", sender)
		end
		return
	end
	local _, tid, a, b = strsplit("\t", body)
	if kind == "H" then
		local total = tonumber(a)
		if not total then return end
		inbox[sender] = inbox[sender] or {}
		inbox[sender][tid] = { total = total, rev = tonumber(b), got = 0, chunks = {} }
	elseif kind == "D" then
		local rec = inbox[sender] and inbox[sender][tid]
		if not rec then return end
		local idx = tonumber(a)
		if not idx or rec.chunks[idx] then return end
		rec.chunks[idx] = b or ""
		rec.got = rec.got + 1
		if rec.got >= rec.total then
			local enc = table.concat(rec.chunks)
			inbox[sender][tid] = nil
			local comp = LibDeflate:DecodeForPrint(enc)
			local raw = comp and LibDeflate:DecompressDeflate(comp)
			if raw then
				local name, text = raw:match("^(.-)\001(.*)$")
				applyReceived(sender, name or "", text or raw, rec.rev)
			end
		end
	end
end

ns.On("CHAT_MSG_ADDON", function(prefix, msg, _, sender)
	if prefix ~= PREFIX or not msg then return end
	if sender and ns.AmShort(sender) == ns.player then return end  -- ignore own echo
	if msg:sub(1, #PROTO) ~= PROTO then return end
	onData(sender, msg:sub(#PROTO + 1))
end)

-- Request current note from the group
function ns.Comm_Request()
	local ch = ns.GroupChannel()
	if not ch then ns.Print(L["Du bist in keiner Gruppe."]); return end
	enqueue(PROTO .. "R", ch)
	ns.Print(L["Notiz angefordert."])
end

-- Push the current note to the group (promoted only unless solo testing)
function ns.Comm_Broadcast()
	if ns.db.current == "" then ns.Print(L["Keine Notiz vorhanden."]); return end
	if not ns.GroupChannel() then ns.Print(L["Du bist in keiner Gruppe."]); return end
	if ns.db.comm.onlySendLeader and not ns.AmIPromoted() then
		ns.Print(L["Nur Raidlead/Assist kann die Notiz senden."])
		return
	end
	if ns.Comm_Send(ns.db.currentName, ns.db.current) then
		ns.Print(L["Notiz an den Raid gesendet."])
	end
end

-- ---------------------------------------------------------------------------
-- Init
-- ---------------------------------------------------------------------------
ns.On("ADDON_LOADED", function(name)
	if name ~= ADDON then return end
	RaidNoteDB = CopyDefaults(RaidNoteDB, defaults)
	RaidNoteCharDB = RaidNoteCharDB or {}
	ns.db = RaidNoteDB
	ns.cdb = RaidNoteCharDB
	-- One-time migration: early builds defaulted the window to open + unlocked
	-- (bright purple move-border). Make it hidden + locked by default instead.
	if (ns.db.schema or 0) < 2 then
		ns.db.display.shown = false
		ns.db.display.locked = true
		if ns.db.display.showBorder == nil then ns.db.display.showBorder = true end
		ns.db.schema = 2
	end
	-- seed the live note from the active library note on first load
	if ns.db.current == "" and ns.db.notes[ns.db.currentName] then
		ns.db.current = ns.db.notes[ns.db.currentName]
	end
	if ns.Init then ns.Init() end
end)

ns.On("PLAYER_LOGIN", function()
	if RegisterPrefix then pcall(RegisterPrefix, PREFIX) end
	if ns.Keys then ns.Keys:Apply() end
	if ns.Display then ns.Display:Build() end
	if ns.db.display.shown then
		if ns.Display then ns.Display:Show() end
	end
	-- ask the group for the current note on login, if any
	if ns.GroupChannel() and C_Timer and C_Timer.After then
		C_Timer.After(3, function() ns.Comm_Request() end)
	end
end)

-- re-request when joining a group
ns.On("GROUP_ROSTER_UPDATE", function()
	if ns.Display then ns.Display:Refresh() end
end)

-- ---------------------------------------------------------------------------
-- Slash command
-- ---------------------------------------------------------------------------
SLASH_RAIDNOTE1 = "/rn"
SLASH_RAIDNOTE2 = "/raidnote"
SlashCmdList["RAIDNOTE"] = function(arg)
	arg = (arg or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local cmd, rest = arg:match("^(%S*)%s*(.*)$")
	cmd = (cmd or ""):lower()
	if cmd == "" or cmd == "edit" then
		if ns.Editor then ns.Editor:Toggle() end
	elseif cmd == "vis" or cmd == "visual" or cmd == "draw" then
		if ns.VisNote then ns.VisNote:Toggle() end
	elseif cmd == "config" or cmd == "options" or cmd == "settings" or cmd == "opt" then
		if ns.Config then ns.Config:Toggle() end
	elseif cmd == "show" then
		if ns.Display then ns.Display:Show() end
	elseif cmd == "hide" then
		if ns.Display then ns.Display:Hide() end
	elseif cmd == "toggle" then
		if ns.Display then ns.Display:ToggleShown() end
	elseif cmd == "send" then
		ns.Comm_Broadcast()
	elseif cmd == "request" or cmd == "get" then
		ns.Comm_Request()
	elseif cmd == "lock" then
		ns.db.display.locked = not ns.db.display.locked
		if ns.Display then ns.Display:ApplyLock() end
	elseif cmd == "pull" then
		local sec = tonumber(rest) or 10
		if ns.Timer then ns.Timer:StartPull(sec, true) end
	else
		ns.Print("/rn  •  /rn vis  •  /rn config  •  /rn send  •  /rn request  •  /rn toggle  •  /rn lock  •  /rn pull <sek>")
	end
end

function ns.ToggleEditor() if ns.Editor then ns.Editor:Toggle() end end
