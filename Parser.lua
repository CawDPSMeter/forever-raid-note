local ADDON, ns = ...

local Parser = {}
ns.Parser = Parser

local gsub, find, match, lower, format = string.gsub, string.find, string.match, string.lower, string.format

-- ---------------------------------------------------------------------------
-- Static data
-- ---------------------------------------------------------------------------
local RT_NAMED = {
	star = 1, circle = 2, diamond = 3, triangle = 4,
	moon = 5, square = 6, cross = 7, skull = 8,
}
local RT_TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"

local CLASS_EN = {
	WARRIOR = "Warrior", PALADIN = "Paladin", HUNTER = "Hunter", ROGUE = "Rogue",
	PRIEST = "Priest", DEATHKNIGHT = "Death Knight", SHAMAN = "Shaman", MAGE = "Mage",
	WARLOCK = "Warlock", MONK = "Monk", DRUID = "Druid", DEMONHUNTER = "Demon Hunter",
	EVOKER = "Evoker",
}

-- preset colors for {0}..{9}
local PALETTE = {
	["0"] = "ffffff", ["1"] = "ff5555", ["2"] = "55ff55", ["3"] = "5599ff",
	["4"] = "ffff55", ["5"] = "ff55ff", ["6"] = "55ffff", ["7"] = "ff9933",
	["8"] = "b48cff", ["9"] = "999999",
}

local function norm(s) return (lower(s or ""):gsub("%s+", "")) end
local function trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- spell texture with wide client compatibility
local function spellTexture(id)
	id = tonumber(id)
	if not id then return nil end
	if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(id) end
	if GetSpellTexture then return (GetSpellTexture(id)) end
	return nil
end

-- ---------------------------------------------------------------------------
-- Viewer context (always the local player — the display is per-viewer)
-- ---------------------------------------------------------------------------
function Parser:BuildViewer()
	local name = ns.player
	local locClass, classToken = UnitClass("player")
	local role = (UnitGroupRolesAssigned and UnitGroupRolesAssigned("player")) or "NONE"
	local locRace, raceFile = UnitRace("player")
	local group
	if IsInRaid and IsInRaid() then
		for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
			local n, _, subgroup = GetRaidRosterInfo(i)
			if n and ns.AmShort(n) == name then group = subgroup break end
		end
	else
		group = 1
	end
	self.viewer = {
		name = lower(name),
		class = classToken, classLoc = locClass,
		role = role,
		raceFile = raceFile, raceLoc = locRace,
		group = group,
	}
	return self.viewer
end

-- ---------------------------------------------------------------------------
-- Filter predicates (evaluated for the viewer)
-- ---------------------------------------------------------------------------
local function listHas(args, test)
	for part in (args .. ","):gmatch("(.-),") do
		part = trim(part)
		if part ~= "" and test(part) then return true end
	end
	return false
end

function Parser:playerMatches(args)
	local v = self.viewer
	return listHas(args, function(p)
		return lower(ns.AmShort(p)) == v.name
	end)
end

function Parser:classMatches(args)
	local v = self.viewer
	if not v.class then return true end  -- unknown -> permissive
	local tok, en, loc = norm(v.class), norm(CLASS_EN[v.class] or v.class), norm(v.classLoc or "")
	return listHas(args, function(c)
		c = norm(c)
		return c == tok or c == en or c == loc
	end)
end

function Parser:roleMatches(letter)
	local r = self.viewer.role
	if not r or r == "NONE" then return true end  -- unknown -> show
	if letter == "T" then return r == "TANK"
	elseif letter == "H" then return r == "HEALER"
	elseif letter == "D" then return r == "DAMAGER" end
	return true
end

function Parser:groupMatches(digits)
	local g = self.viewer.group
	if not g then return true end
	return find(digits, tostring(g), 1, true) ~= nil
end

function Parser:raceMatches(args)
	local v = self.viewer
	if not v.raceFile then return true end
	local f, loc = norm(v.raceFile), norm(v.raceLoc or "")
	return listHas(args, function(r)
		r = norm(r)
		return r == f or r == loc
	end)
end

-- ---------------------------------------------------------------------------
-- Block filters: {tag}...{/tag}, include/exclude via leading '!'
-- ---------------------------------------------------------------------------
local function pairPass(text, pattern, decide)
	return (gsub(text, pattern, function(bang, args, content)
		local inc = decide(args)
		local show = (bang == "!") and (not inc) or (bang ~= "!" and inc)
		return show and content or ""
	end))
end

function Parser:applyBlockFilters(text)
	-- repeat a few times to resolve simple nesting
	for _ = 1, 4 do
		local before = text
		text = pairPass(text, "{(!?)[pP]:(.-)}(.-){/[pP]}", function(a) return self:playerMatches(a) end)
		text = pairPass(text, "{(!?)[cC]:(.-)}(.-){/[cC]}", function(a) return self:classMatches(a) end)
		text = pairPass(text, "{(!?)[rR]ace:(.-)}(.-){/[rR]ace}", function(a) return self:raceMatches(a) end)
		-- group: {g34}...{/g}
		text = gsub(text, "{(!?)[gG](%d+)}(.-){/[gG]}", function(bang, digits, content)
			local inc = self:groupMatches(digits)
			local show = (bang == "!") and (not inc) or (bang ~= "!" and inc)
			return show and content or ""
		end)
		-- roles: {T}...{/T} {H}...{/H} {D}...{/D}
		for _, letter in ipairs({ "T", "H", "D" }) do
			text = gsub(text, "{" .. letter .. "}(.-){/" .. letter .. "}", function(content)
				return self:roleMatches(letter) and content or ""
			end)
		end
		if text == before then break end
	end
	return text
end

-- ---------------------------------------------------------------------------
-- Inline replacements (icons, names, colors) — NOT {time:}, left for live pass
-- ---------------------------------------------------------------------------
function Parser:applyInline(text)
	-- {self}
	text = gsub(text, "{[sS]elf}", ns.player)
	-- {everyone} marker -> nothing
	text = gsub(text, "{[eE]veryone}", "")
	-- named raid targets
	text = gsub(text, "{(%a+)}", function(w)
		local idx = RT_NAMED[lower(w)]
		if idx then return "|T" .. format(RT_TEX, idx) .. ":0|t" end
		return "{" .. w .. "}"
	end)
	-- numeric raid targets {rt1}..{rt8}
	text = gsub(text, "{[rR][tT]([1-8])}", function(n)
		return "|T" .. format(RT_TEX, tonumber(n)) .. ":0|t"
	end)
	-- spell icons {spell:ID}
	text = gsub(text, "{[sS]pell:(%d+)}", function(id)
		local tex = spellTexture(id)
		return tex and ("|T" .. tex .. ":0|t") or ""
	end)
	-- arbitrary icons {icon:path or fileID}
	text = gsub(text, "{[iI]con:(.-)}", function(p)
		p = trim(p)
		if p == "" then return "" end
		return "|T" .. p .. ":0|t"
	end)
	-- preset colors {0}..{9}...{/0}..{/9}
	for digit, hex in pairs(PALETTE) do
		text = gsub(text, "{" .. digit .. "}(.-){/" .. digit .. "}", function(content)
			return "|cff" .. hex .. content .. "|r"
		end)
	end
	return text
end

-- ---------------------------------------------------------------------------
-- Optional: color raid-member names found in the text by their class
-- ---------------------------------------------------------------------------
function Parser:applyClassColors(text)
	if not (IsInGroup and IsInGroup()) then return text end
	local colors = (CUSTOM_CLASS_COLORS or RAID_CLASS_COLORS)
	if not colors then return text end
	local unit = (IsInRaid and IsInRaid()) and "raid" or "party"
	local count = (GetNumGroupMembers and GetNumGroupMembers() or 0)
	local floor = math.floor
	local function hex(col) return format("%02x%02x%02x", floor(col.r * 255 + 0.5), floor(col.g * 255 + 0.5), floor(col.b * 255 + 0.5)) end
	local map = {}
	for i = 1, count do
		local u = unit .. i
		local n = UnitName(u)
		local _, c = UnitClass(u)
		if n and c and colors[c] then
			map[n] = hex(colors[c])
		end
	end
	-- also the player themself
	do
		local _, c = UnitClass("player")
		if c and colors[c] then
			map[ns.player] = hex(colors[c])
		end
	end
	for n, hex in pairs(map) do
		text = gsub(text, "%f[%a]" .. n .. "%f[%A]", "|cff" .. hex .. n .. "|r")
	end
	return text
end

-- ---------------------------------------------------------------------------
-- Line cleanup: drop lines emptied out by filters
-- ---------------------------------------------------------------------------
local function cleanupLines(text)
	local out = {}
	for line in (text .. "\n"):gmatch("(.-)\n") do
		if trim(line) ~= "" then
			out[#out + 1] = line
		end
	end
	return table.concat(out, "\n")
end

-- ---------------------------------------------------------------------------
-- Public: Prepare once (static), then ResolveTime each display tick
-- ---------------------------------------------------------------------------
function Parser:Prepare(text)
	if not text or text == "" then return "" end
	-- old clients hand back editbox text with doubled pipes ("||cff"); collapse
	-- to single pipes so raw colour codes render as colour, not literal text.
	text = (text:gsub("||", "|"))
	self:BuildViewer()
	text = self:applyBlockFilters(text)
	if ns.db and ns.db.display.classColors then
		text = self:applyClassColors(text)
	end
	text = self:applyInline(text)
	text = cleanupLines(text)
	return text
end

function Parser:HasTimers(prepared)
	return prepared and find(prepared, "{[tT]ime:") ~= nil
end

local function fmtTime(sec)
	if sec < 0 then sec = 0 end
	local m = math.floor(sec / 60)
	local s = math.floor(sec % 60)
	return format("%d:%02d", m, s)
end

function Parser:ResolveTime(prepared)
	if not prepared then return "" end
	local running, elapsed = false, 0
	if ns.Timer then running, elapsed = ns.Timer:GetState() end
	return (gsub(prepared, "{[tT]ime:(.-)}", function(args)
		local field = match(args, "^([^,]*)") or args
		field = (field:gsub("%s+", ""))
		local target
		local mm, ss = match(field, "^(%d+):(%d+)$")
		if mm then
			target = tonumber(mm) * 60 + tonumber(ss)
		else
			target = tonumber(field)
		end
		if not target then return "" end
		if running then
			local remain = target - elapsed
			local hex = remain <= 5 and "ff5555" or (remain <= 10 and "ffff55" or "ffffff")
			return "|cff" .. hex .. fmtTime(remain) .. "|r"
		else
			return "|cff888888" .. fmtTime(target) .. "|r"
		end
	end))
end
