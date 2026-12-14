local ADDON, ns = ...
local L = ns.L

local VisNote = {}
ns.VisNote = VisNote

local LibDeflate = LibStub and LibStub:GetLibrary("LibDeflate", true)
local STANDARD_FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local RT_TEX = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_%d"
local floor, abs, sqrt, cos, sin, atan2, pi = math.floor, math.abs, math.sqrt, math.cos, math.sin, math.atan2, math.pi
local format = string.format

local PROTO = "RNV1"
local CHUNK = 220

-- ---------------------------------------------------------------------------
-- Board / state helpers
-- ---------------------------------------------------------------------------
function VisNote:Board()
	local v = ns.db.vis
	local b = v.boards[v.current]
	if not b then b = { bg = { type = "grid" }, objects = {} } v.boards[v.current] = b end
	b.objects = b.objects or {}
	b.bg = b.bg or { type = "grid" }
	return b
end

local function col() return ns.db.vis.color end

-- ---------------------------------------------------------------------------
-- Geometry
-- ---------------------------------------------------------------------------
function VisNote:Dim()
	return self.canvas:GetWidth(), self.canvas:GetHeight()
end

function VisNote:CursorNorm()
	local c = self.canvas
	local s = c:GetEffectiveScale()
	local cx, cy = GetCursorPosition()
	cx, cy = cx / s, cy / s
	local l, t = c:GetLeft(), c:GetTop()
	local w, h = c:GetWidth(), c:GetHeight()
	if not l or w == 0 or h == 0 then return 0, 0 end
	local nx = (cx - l) / w
	local ny = (t - cy) / h
	if nx < 0 then nx = 0 elseif nx > 1 then nx = 1 end
	if ny < 0 then ny = 0 elseif ny > 1 then ny = 1 end
	return nx, ny
end

local function clamp01(v) if v < 0 then return 0 elseif v > 1 then return 1 end return v end

function VisNote:Centroid(o)
	local t = o.t
	if t == "l" or t == "a" then return (o.x1 + o.x2) / 2, (o.y1 + o.y2) / 2
	elseif t == "r" then return o.x + o.w / 2, o.y + o.h / 2
	elseif t == "d" then
		local p, sx, sy, n = o.points, 0, 0, 0
		for i = 1, #p, 2 do sx = sx + p[i]; sy = sy + p[i + 1]; n = n + 1 end
		if n == 0 then return 0.5, 0.5 end
		return sx / n, sy / n
	else return o.x, o.y end
end

function VisNote:Translate(o, dx, dy)
	local t = o.t
	if t == "l" or t == "a" then
		o.x1 = clamp01(o.x1 + dx); o.y1 = clamp01(o.y1 + dy)
		o.x2 = clamp01(o.x2 + dx); o.y2 = clamp01(o.y2 + dy)
	elseif t == "d" then
		local p = o.points
		for i = 1, #p, 2 do p[i] = clamp01(p[i] + dx); p[i + 1] = clamp01(p[i + 1] + dy) end
	else
		o.x = clamp01((o.x or 0) + dx); o.y = clamp01((o.y or 0) + dy)
	end
end

function VisNote:PickNearest(nx, ny)
	local best, bestD
	for _, o in ipairs(self:Board().objects) do
		local cx, cy = self:Centroid(o)
		local d = (cx - nx) ^ 2 + (cy - ny) ^ 2
		if not bestD or d < bestD then bestD, best = d, o end
	end
	if best and bestD <= 0.06 ^ 2 then return best end
	return nil
end

-- ---------------------------------------------------------------------------
-- Visual pools
-- ---------------------------------------------------------------------------
function VisNote:AcquireLine()
	self.nLine = self.nLine + 1
	local ln = self.lines[self.nLine]
	if not ln then
		ln = self.canvas:CreateLine(nil, "ARTWORK")
		self.lines[self.nLine] = ln
	end
	ln:Show()
	return ln
end

function VisNote:AcquireTex()
	self.nTex = self.nTex + 1
	local tx = self.texes[self.nTex]
	if not tx then
		tx = self.canvas:CreateTexture(nil, "OVERLAY")
		self.texes[self.nTex] = tx
	end
	tx:Show()
	return tx
end

function VisNote:AcquireFS()
	self.nFS = self.nFS + 1
	local fs = self.fses[self.nFS]
	if not fs then
		fs = self.canvas:CreateFontString(nil, "OVERLAY")
		self.fses[self.nFS] = fs
	end
	fs:Show()
	return fs
end

function VisNote:DrawLinePx(x1, y1, x2, y2, w, r, g, b, a)
	if not self.canvas.CreateLine then return end
	local ln = self:AcquireLine()
	ln:SetThickness(w or 2)
	ln:SetColorTexture(r or 1, g or 1, b or 1, a or 1)
	ln:SetStartPoint("TOPLEFT", self.canvas, x1, -y1)
	ln:SetEndPoint("TOPLEFT", self.canvas, x2, -y2)
	return ln
end

-- ---------------------------------------------------------------------------
-- Rendering
-- ---------------------------------------------------------------------------
function VisNote:RenderObject(o, w, h)
	local c = o.color or { 1, 1, 1 }
	local r, g, b = c[1], c[2], c[3]
	local t = o.t
	if t == "m" then
		local tx = self:AcquireTex()
		local size = (o.size or 0.06) * math.min(w, h)
		if size < 10 then size = 10 end
		tx:SetTexture(format(RT_TEX, o.icon or 1))
		tx:SetSize(size, size)
		tx:ClearAllPoints()
		tx:SetPoint("CENTER", self.canvas, "TOPLEFT", o.x * w, -o.y * h)
	elseif t == "t" then
		local fs = self:AcquireFS()
		fs:SetFont(STANDARD_FONT, o.size or 14, "OUTLINE")
		fs:SetText(o.text or "")
		fs:SetTextColor(r, g, b)
		fs:ClearAllPoints()
		fs:SetPoint("CENTER", self.canvas, "TOPLEFT", o.x * w, -o.y * h)
	elseif t == "l" then
		self:DrawLinePx(o.x1 * w, o.y1 * h, o.x2 * w, o.y2 * h, o.width or 3, r, g, b)
	elseif t == "a" then
		local x1, y1, x2, y2 = o.x1 * w, o.y1 * h, o.x2 * w, o.y2 * h
		self:DrawLinePx(x1, y1, x2, y2, o.width or 3, r, g, b)
		local ang = atan2(y2 - y1, x2 - x1)
		local hl = 12 + (o.width or 3) * 1.5
		for _, da in ipairs({ pi - 0.5, pi + 0.5 }) do
			self:DrawLinePx(x2, y2, x2 + hl * cos(ang + da), y2 + hl * sin(ang + da), o.width or 3, r, g, b)
		end
	elseif t == "r" then
		local x, y, rw, rh = o.x * w, o.y * h, o.w * w, o.h * h
		self:DrawLinePx(x, y, x + rw, y, o.width or 3, r, g, b)
		self:DrawLinePx(x + rw, y, x + rw, y + rh, o.width or 3, r, g, b)
		self:DrawLinePx(x + rw, y + rh, x, y + rh, o.width or 3, r, g, b)
		self:DrawLinePx(x, y + rh, x, y, o.width or 3, r, g, b)
	elseif t == "c" then
		local cx, cy, rad = o.x * w, o.y * h, (o.r or 0.1) * math.min(w, h)
		local seg, prevx, prevy = 28
		for i = 0, seg do
			local a = (i / seg) * 2 * pi
			local px, py = cx + rad * cos(a), cy + rad * sin(a)
			if i > 0 then self:DrawLinePx(prevx, prevy, px, py, o.width or 3, r, g, b) end
			prevx, prevy = px, py
		end
	elseif t == "d" then
		local p = o.points
		for i = 1, #p - 2, 2 do
			self:DrawLinePx(p[i] * w, p[i + 1] * h, p[i + 2] * w, p[i + 3] * h, o.width or 3, r, g, b)
		end
	end
end

function VisNote:Render()
	if not self.canvas then return end
	self.nLine, self.nTex, self.nFS = 0, 0, 0
	local w, h = self:Dim()
	local board = self:Board()

	-- background
	local bg = board.bg
	if bg.type == "custom" and bg.path and bg.path ~= "" then
		self.bgTex:SetTexture(bg.path)
		self.bgTex:SetVertexColor(1, 1, 1, 1)
	else
		if self.bgTex.SetColorTexture then self.bgTex:SetColorTexture(0.07, 0.07, 0.10, 1)
		else self.bgTex:SetTexture(0.07, 0.07, 0.10, 1) end
	end
	-- grid
	if bg.type == "grid" then
		for i = 1, 9 do
			self:DrawLinePx(i / 10 * w, 0, i / 10 * w, h, 1, 0.3, 0.3, 0.38, 0.35)
			self:DrawLinePx(0, i / 10 * h, w, i / 10 * h, 1, 0.3, 0.3, 0.38, 0.35)
		end
	end

	for _, o in ipairs(board.objects) do self:RenderObject(o, w, h) end
	if self.preview then self:RenderObject(self.preview, w, h) end

	-- selection marker
	if self.selected then
		local cx, cy = self:Centroid(self.selected)
		cx, cy = cx * w, cy * h
		local s = 9
		self:DrawLinePx(cx - s, cy - s, cx + s, cy - s, 2, 0.70, 0.55, 1, 1)
		self:DrawLinePx(cx + s, cy - s, cx + s, cy + s, 2, 0.70, 0.55, 1, 1)
		self:DrawLinePx(cx + s, cy + s, cx - s, cy + s, 2, 0.70, 0.55, 1, 1)
		self:DrawLinePx(cx - s, cy + s, cx - s, cy - s, 2, 0.70, 0.55, 1, 1)
	end

	-- hide unused pool entries
	for i = self.nLine + 1, #self.lines do self.lines[i]:Hide() end
	for i = self.nTex + 1, #self.texes do self.texes[i]:Hide() end
	for i = self.nFS + 1, #self.fses do self.fses[i]:Hide() end
end

-- ---------------------------------------------------------------------------
-- Object creation from a drag
-- ---------------------------------------------------------------------------
function VisNote:MakeDragObject(tool, x1, y1, x2, y2)
	local c = col()
	local color = { c[1], c[2], c[3] }
	if tool == "line" then
		return { t = "l", x1 = x1, y1 = y1, x2 = x2, y2 = y2, width = ns.db.vis.lineWidth, color = color }
	elseif tool == "arrow" then
		return { t = "a", x1 = x1, y1 = y1, x2 = x2, y2 = y2, width = ns.db.vis.lineWidth, color = color }
	elseif tool == "rect" then
		return { t = "r", x = math.min(x1, x2), y = math.min(y1, y2), w = abs(x2 - x1), h = abs(y2 - y1), width = ns.db.vis.lineWidth, color = color }
	elseif tool == "circle" then
		local dx, dy = x2 - x1, y2 - y1
		return { t = "c", x = x1, y = y1, r = sqrt(dx * dx + dy * dy), width = ns.db.vis.lineWidth, color = color }
	end
end

-- ---------------------------------------------------------------------------
-- Canvas interaction
-- ---------------------------------------------------------------------------
local DRAG_TOOLS = { line = true, arrow = true, rect = true, circle = true }

function VisNote:OnCanvasDown(button)
	if ns.db.vis.display.locked then return end
	if button == "RightButton" then
		self.tool = "select"
		self:UpdateToolButtons()
		return
	end
	local nx, ny = self:CursorNorm()
	local tool = self.tool
	if tool == "select" then
		self.selected = self:PickNearest(nx, ny)
		if self.selected then
			self.mode = "move"; self.lastX, self.lastY = nx, ny
		end
		self:Render()
	elseif tool == "marker" then
		table.insert(self:Board().objects, { t = "m", x = nx, y = ny, size = 0.06, icon = ns.db.vis.markerIcon })
		self:Changed()
	elseif tool == "text" then
		self.pendingPos = { nx, ny }
		StaticPopup_Show("RAIDNOTE_VIS_TEXT")
	elseif tool == "draw" then
		self.mode = "draw"; self.freehand = { nx, ny }
	elseif DRAG_TOOLS[tool] then
		self.mode = "draw"; self.startX, self.startY = nx, ny
		self.preview = self:MakeDragObject(tool, nx, ny, nx, ny)
	end
	if self.mode then self.canvas:SetScript("OnUpdate", function() self:OnCanvasUpdate() end) end
end

function VisNote:OnCanvasUpdate()
	-- end cleanly even if the mouse button was released off the canvas
	if not IsMouseButtonDown("LeftButton") then
		self:OnCanvasUp()
		return
	end
	local nx, ny = self:CursorNorm()
	if self.mode == "move" and self.selected then
		self:Translate(self.selected, nx - self.lastX, ny - self.lastY)
		self.lastX, self.lastY = nx, ny
		self:Render()
	elseif self.mode == "draw" then
		if self.tool == "draw" then
			local p = self.freehand
			local lx, ly = p[#p - 1], p[#p]
			if (nx - lx) ^ 2 + (ny - ly) ^ 2 > 0.0004 then
				p[#p + 1] = nx; p[#p + 1] = ny
				self.preview = { t = "d", points = p, width = ns.db.vis.lineWidth, color = { col()[1], col()[2], col()[3] } }
				self:Render()
			end
		else
			self.preview = self:MakeDragObject(self.tool, self.startX, self.startY, nx, ny)
			self:Render()
		end
	end
end

function VisNote:OnCanvasUp()
	self.canvas:SetScript("OnUpdate", nil)
	if self.mode == "draw" then
		if self.tool == "draw" then
			if self.freehand and #self.freehand >= 4 then
				table.insert(self:Board().objects, { t = "d", points = self.freehand, width = ns.db.vis.lineWidth, color = { col()[1], col()[2], col()[3] } })
			end
			self.freehand = nil
		else
			local nx, ny = self:CursorNorm()
			local o = self:MakeDragObject(self.tool, self.startX, self.startY, nx, ny)
			-- ignore zero-size accidental clicks
			local cx, cy = self:Centroid(o)
			if (self.startX - nx) ^ 2 + (self.startY - ny) ^ 2 > 0.0002 then
				table.insert(self:Board().objects, o)
			end
		end
		self.preview = nil
		self:Changed()
	elseif self.mode == "move" then
		self:Changed()
	end
	self.mode = nil
end

-- object/scene changed locally
function VisNote:Changed()
	self:Render()
	if self.autoSend and ns.GroupChannel() and ns.AmIPromoted() then
		self:Broadcast(true)
	end
end

function VisNote:DeleteSelected()
	if not self.selected then return end
	local objs = self:Board().objects
	for i, o in ipairs(objs) do
		if o == self.selected then table.remove(objs, i) break end
	end
	self.selected = nil
	self:Changed()
end

function VisNote:Clear()
	wipe(self:Board().objects)
	self.selected = nil
	self:Changed()
end

-- ---------------------------------------------------------------------------
-- Serialization (own compact format; standalone sync)
-- ---------------------------------------------------------------------------
local F, R = "\31", "\30"
local function n(v) return format("%.4f", v or 0) end
local function cstr(c) c = c or { 1, 1, 1 } return format("%.3f,%.3f,%.3f", c[1], c[2], c[3]) end
local function cparse(s)
	local a, b, d = s:match("([^,]+),([^,]+),([^,]+)")
	return { tonumber(a) or 1, tonumber(b) or 1, tonumber(d) or 1 }
end
local function sanitize(s) return (tostring(s or ""):gsub("[%z\1-\31]", " ")) end

function VisNote:EncodeObj(o)
	local t = o.t
	if t == "m" then
		return table.concat({ "m", n(o.x), n(o.y), n(o.size or 0.06), tostring(o.icon or 1) }, F)
	elseif t == "t" then
		return table.concat({ "t", n(o.x), n(o.y), tostring(o.size or 14), cstr(o.color), sanitize(o.text) }, F)
	elseif t == "l" or t == "a" then
		return table.concat({ t, n(o.x1), n(o.y1), n(o.x2), n(o.y2), tostring(o.width or 3), cstr(o.color) }, F)
	elseif t == "r" then
		return table.concat({ "r", n(o.x), n(o.y), n(o.w), n(o.h), tostring(o.width or 3), cstr(o.color) }, F)
	elseif t == "c" then
		return table.concat({ "c", n(o.x), n(o.y), n(o.r), tostring(o.width or 3), cstr(o.color) }, F)
	elseif t == "d" then
		local pts = {}
		for i = 1, #o.points do pts[i] = n(o.points[i]) end
		return table.concat({ "d", tostring(o.width or 3), cstr(o.color), table.concat(pts, ",") }, F)
	end
	return ""
end

function VisNote:DecodeObj(str)
	local f = { strsplit(F, str) }
	local t = f[1]
	if t == "m" then
		return { t = "m", x = tonumber(f[2]), y = tonumber(f[3]), size = tonumber(f[4]), icon = tonumber(f[5]) or 1 }
	elseif t == "t" then
		return { t = "t", x = tonumber(f[2]), y = tonumber(f[3]), size = tonumber(f[4]) or 14, color = cparse(f[5] or ""), text = f[6] or "" }
	elseif t == "l" or t == "a" then
		return { t = t, x1 = tonumber(f[2]), y1 = tonumber(f[3]), x2 = tonumber(f[4]), y2 = tonumber(f[5]), width = tonumber(f[6]) or 3, color = cparse(f[7] or "") }
	elseif t == "r" then
		return { t = "r", x = tonumber(f[2]), y = tonumber(f[3]), w = tonumber(f[4]), h = tonumber(f[5]), width = tonumber(f[6]) or 3, color = cparse(f[7] or "") }
	elseif t == "c" then
		return { t = "c", x = tonumber(f[2]), y = tonumber(f[3]), r = tonumber(f[4]), width = tonumber(f[5]) or 3, color = cparse(f[6] or "") }
	elseif t == "d" then
		local pts = {}
		for v in (f[4] or ""):gmatch("[^,]+") do pts[#pts + 1] = tonumber(v) end
		return { t = "d", width = tonumber(f[2]) or 3, color = cparse(f[3] or ""), points = pts }
	end
	return nil
end

function VisNote:Serialize(board)
	local parts = { "BG" .. F .. (board.bg.type or "grid") .. F .. (board.bg.path or "") }
	for _, o in ipairs(board.objects) do
		local e = self:EncodeObj(o)
		if e ~= "" then parts[#parts + 1] = e end
	end
	return table.concat(parts, R)
end

function VisNote:Deserialize(str)
	local board = { bg = { type = "grid" }, objects = {} }
	for rec in (str .. R):gmatch("(.-)" .. R) do
		if rec:sub(1, 3) == "BG" .. F then
			local _, bt, bp = strsplit(F, rec)
			board.bg = { type = bt or "grid", path = bp }
		elseif rec ~= "" then
			local o = self:DecodeObj(rec)
			if o then board.objects[#board.objects + 1] = o end
		end
	end
	return board
end

-- ---------------------------------------------------------------------------
-- Sync
-- ---------------------------------------------------------------------------
local tidCounter = 0
local function nextTid() tidCounter = tidCounter + 1 return (ns.player:sub(1, 3)) .. "v" .. tidCounter end

function VisNote:Broadcast(silent)
	if not LibDeflate then ns.Print("LibDeflate missing.") return end
	local ch = ns.GroupChannel()
	if not ch then if not silent then ns.Print(L["Du bist in keiner Gruppe."]) end return end
	if ns.db.comm.onlySendLeader and not ns.AmIPromoted() then
		if not silent then ns.Print(L["Nur Raidlead/Assist kann die Notiz senden."]) end
		return
	end
	local raw = (ns.db.vis.current or "") .. "\001" .. self:Serialize(self:Board())
	local enc = LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(raw, { level = 5 }))
	local total = math.max(1, math.ceil(#enc / CHUNK))
	local tid, rev = nextTid(), (time and time() or 0)
	ns.CommEnqueue(PROTO .. "H\t" .. tid .. "\t" .. total .. "\t" .. rev, ch)
	for i = 1, total do
		ns.CommEnqueue(PROTO .. "D\t" .. tid .. "\t" .. i .. "\t" .. enc:sub((i - 1) * CHUNK + 1, i * CHUNK), ch)
	end
	if not silent then ns.Print(L["Visual Note"] .. ": " .. L["Notiz an den Raid gesendet."]) end
end

function VisNote:Request()
	local ch = ns.GroupChannel()
	if not ch then ns.Print(L["Du bist in keiner Gruppe."]) return end
	ns.CommEnqueue(PROTO .. "R", ch)
end

local inbox = {}
local function applyScene(self, sender, name, board, rev)
	if not ns.db.comm.accept then return end
	if ns.db.comm.onlySendLeader and not ns.SenderIsPromoted(sender) then return end
	ns.db.vis.boards[name ~= "" and name or ns.db.vis.current] = board
	if name ~= "" then ns.db.vis.current = name end
	self.selected = nil
	if self.frame then self:Render() end
	ns.Print(L["Szene von %s empfangen."], ns.AmShort(sender))
end

ns.On("CHAT_MSG_ADDON", function(prefix, msg, _, sender)
	if prefix ~= "RaidNote" or not msg or msg:sub(1, #PROTO) ~= PROTO then return end
	if ns.AmShort(sender) == ns.player then return end
	local body = msg:sub(#PROTO + 1)
	local kind = body:sub(1, 1)
	if kind == "R" then
		if ns.AmIPromoted() then VisNote:Broadcast(true) end
		return
	end
	local _, tid, a, b = strsplit("\t", body)
	if kind == "H" then
		inbox[sender] = inbox[sender] or {}
		inbox[sender][tid] = { total = tonumber(a), rev = tonumber(b), got = 0, chunks = {} }
	elseif kind == "D" then
		local rec = inbox[sender] and inbox[sender][tid]
		if not rec then return end
		local idx = tonumber(a)
		if not idx or rec.chunks[idx] then return end
		rec.chunks[idx] = b or ""
		rec.got = rec.got + 1
		if rec.got >= rec.total then
			inbox[sender][tid] = nil
			local comp = LibDeflate and LibDeflate:DecodeForPrint(table.concat(rec.chunks))
			local raw = comp and LibDeflate:DecompressDeflate(comp)
			if raw then
				local nm, scene = raw:match("^(.-)\001(.*)$")
				applyScene(VisNote, sender, nm or "", VisNote:Deserialize(scene or raw), rec.rev)
			end
		end
	end
end)

-- ---------------------------------------------------------------------------
-- Text input popup
-- ---------------------------------------------------------------------------
StaticPopupDialogs["RAIDNOTE_VIS_TEXT"] = {
	text = L["Text"],
	button1 = ACCEPT or "OK", button2 = CANCEL or "Cancel",
	hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function(self)
		local txt = self.editBox:GetText() or ""
		local pos = VisNote.pendingPos
		if txt ~= "" and pos then
			table.insert(VisNote:Board().objects, { t = "t", x = pos[1], y = pos[2], size = ns.db.vis.textSize, text = txt, color = { col()[1], col()[2], col()[3] } })
			VisNote:Changed()
		end
	end,
}

-- ---------------------------------------------------------------------------
-- UI
-- ---------------------------------------------------------------------------
local function TBButton(parent, text, w)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w or 52, 20)
	b:SetText(text)
	if ns.Skin then ns.Skin.Button(b) end
	return b
end

function VisNote:UpdateToolButtons()
	if not self.toolButtons then return end
	for name, b in pairs(self.toolButtons) do
		local on = (name == self.tool)
		if ns.Skin and ns.Skin.SetActive and b.__rnActive then
			ns.Skin.SetActive(b, on)
		elseif on then b:LockHighlight() else b:UnlockHighlight() end
	end
end

function VisNote:Build()
	if self.frame then return self.frame end
	self.lines, self.texes, self.fses = {}, {}, {}
	self.nLine, self.nTex, self.nFS = 0, 0, 0
	self.tool = "select"
	self.toolButtons = {}

	local d = ns.db.vis.display
	local f = CreateFrame("Frame", "RaidNoteVis", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	self.frame = f
	f:SetSize(d.width, d.height)
	local p = d.point or { "CENTER", 0, 0 }
	f:ClearAllPoints()
	f:SetPoint(p[1] or "CENTER", UIParent, p[1] or "CENTER", p[2] or 0, p[3] or 0)
	f:SetFrameStrata("HIGH")
	f:SetMovable(true); f:SetResizable(true); f:EnableMouse(true)
	f:SetClampedToScreen(true)
	if f.SetResizeBounds then f:SetResizeBounds(360, 320) elseif f.SetMinResize then f:SetMinResize(360, 320) end
	if f.SetBackdrop then
		f:SetBackdrop({
			bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
			edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true, tileSize = 32, edgeSize = 24,
			insets = { left = 6, right = 6, top = 6, bottom = 6 },
		})
	end
	tinsert(UISpecialFrames, "RaidNoteVis")
	if ns.Skin then ns.Skin.Window(f) end

	-- title drag
	local tb = CreateFrame("Frame", nil, f)
	tb:SetPoint("TOPLEFT", 8, -8); tb:SetPoint("TOPRIGHT", -8, -8); tb:SetHeight(20)
	tb:EnableMouse(true); tb:RegisterForDrag("LeftButton")
	tb:SetScript("OnDragStart", function() f:StartMoving() end)
	tb:SetScript("OnDragStop", function()
		f:StopMovingOrSizing()
		local pt, _, _, x, y = f:GetPoint(1)
		d.point = { pt or "CENTER", floor(x or 0), floor(y or 0) }
	end)
	local title = tb:CreateFontString(nil, "OVERLAY")
	title:SetFont(STANDARD_FONT, 13, "OUTLINE")
	title:SetPoint("LEFT")
	title:SetText("|cffb48cff" .. L["Raid Note"] .. "|r - " .. L["Visual Note"])

	local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 0, 0)
	close:SetFrameLevel((f:GetFrameLevel() or 0) + 10)
	close:SetScript("OnClick", function() f:Hide() end)

	-- toolbar
	local tools = {
		{ "select", L["Auswählen"] }, { "marker", L["Marker"] }, { "text", L["Text"] },
		{ "line", L["Linie"] }, { "arrow", L["Pfeil"] }, { "rect", L["Rechteck"] },
		{ "circle", L["Kreis"] }, { "draw", L["Zeichnen"] },
	}
	local prev
	for i, t in ipairs(tools) do
		local b = TBButton(f, t[2])
		if i == 1 then b:SetPoint("TOPLEFT", 14, -32) else b:SetPoint("LEFT", prev, "RIGHT", 2, 0) end
		b:SetScript("OnClick", function() self.tool = t[1]; self.selected = nil; self:UpdateToolButtons(); self:Render() end)
		self.toolButtons[t[1]] = b
		prev = b
	end

	-- second row: markers 1-8
	local mprev
	for i = 1, 8 do
		local mb = CreateFrame("Button", nil, f)
		mb:SetSize(18, 18)
		if i == 1 then mb:SetPoint("TOPLEFT", 14, -56) else mb:SetPoint("LEFT", mprev, "RIGHT", 2, 0) end
		local ic = mb:CreateTexture(nil, "ARTWORK"); ic:SetAllPoints(); ic:SetTexture(format(RT_TEX, i))
		mb:SetScript("OnClick", function() ns.db.vis.markerIcon = i; self.tool = "marker"; self:UpdateToolButtons() end)
		mprev = mb
	end

	-- color swatch
	local swatch = CreateFrame("Button", nil, f)
	swatch:SetSize(18, 18)
	swatch:SetPoint("LEFT", mprev, "RIGHT", 10, 0)
	local sw = swatch:CreateTexture(nil, "ARTWORK"); sw:SetAllPoints()
	local function updSwatch() local c = col(); if sw.SetColorTexture then sw:SetColorTexture(c[1], c[2], c[3]) else sw:SetTexture(c[1], c[2], c[3]) end end
	updSwatch()
	swatch:SetScript("OnClick", function()
		local c = col()
		local function apply()
			local r, g, b = ColorPickerFrame:GetColorRGB()
			c[1], c[2], c[3] = r, g, b; updSwatch()
			if self.selected and self.selected.color then self.selected.color = { r, g, b }; self:Changed() end
		end
		if ColorPickerFrame.SetupColorPickerAndShow then
			ColorPickerFrame:SetupColorPickerAndShow({ r = c[1], g = c[2], b = c[3], swatchFunc = apply, hasOpacity = false })
		else
			ColorPickerFrame.func = apply; ColorPickerFrame.swatchFunc = apply; ColorPickerFrame.cancelFunc = nil
			ColorPickerFrame:SetColorRGB(c[1], c[2], c[3])
			ColorPickerFrame.previousValues = { c[1], c[2], c[3] }
			ColorPickerFrame:Hide(); ColorPickerFrame:Show()
		end
	end)
	local swLabel = f:CreateFontString(nil, "OVERLAY"); swLabel:SetFont(STANDARD_FONT, 10); swLabel:SetPoint("LEFT", swatch, "RIGHT", 3, 0); swLabel:SetText(L["Farbe"])

	-- canvas
	local canvas = CreateFrame("Frame", nil, f)
	canvas:SetPoint("TOPLEFT", 14, -80)
	canvas:SetPoint("BOTTOMRIGHT", -14, 40)
	if canvas.SetClipsChildren then canvas:SetClipsChildren(true) end
	self.canvas = canvas
	local bgTex = canvas:CreateTexture(nil, "BACKGROUND")
	bgTex:SetAllPoints()
	self.bgTex = bgTex
	local cborder = CreateFrame("Frame", nil, canvas, BackdropTemplateMixin and "BackdropTemplate" or nil)
	cborder:SetAllPoints()
	if cborder.SetBackdrop then
		cborder:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
		cborder:SetBackdropBorderColor(0.70, 0.55, 1, 0.8)
	end

	canvas:EnableMouse(true)
	canvas:SetScript("OnMouseDown", function(_, button) self:OnCanvasDown(button) end)
	canvas:SetScript("OnMouseUp", function() self:OnCanvasUp() end)
	f:SetScript("OnSizeChanged", function() self:Render() end)

	if not canvas.CreateLine then
		ns.Print("|cffff5555Visual Note: dieser Client unterstützt keine CreateLine — Linien/Formen werden nicht gezeichnet.|r")
	end

	-- bottom bar
	local bClear = TBButton(f, L["Alles löschen"], 90)
	bClear:SetPoint("BOTTOMLEFT", 14, 12)
	bClear:SetScript("OnClick", function() self:Clear() end)

	local bDel = TBButton(f, L["Objekt löschen"], 90)
	bDel:SetPoint("LEFT", bClear, "RIGHT", 4, 0)
	bDel:SetScript("OnClick", function() self:DeleteSelected() end)

	local bgTypes = { "grid", "blank", "custom" }
	local bgLabel = { grid = L["Raster"], blank = L["Leer"], custom = L["Eigene Textur"] }
	local bBg = TBButton(f, L["Hintergrund"], 90)
	bBg:SetPoint("LEFT", bDel, "RIGHT", 4, 0)
	bBg:SetScript("OnClick", function()
		local board = self:Board()
		local cur = board.bg.type or "grid"
		local idx = 1
		for i, v in ipairs(bgTypes) do if v == cur then idx = i end end
		local nextType = bgTypes[(idx % #bgTypes) + 1]
		if nextType == "custom" then
			StaticPopup_Show("RAIDNOTE_VIS_BG")
		else
			board.bg = { type = nextType }
			self:Changed()
		end
	end)

	local bSend = TBButton(f, L["Senden"], 70)
	bSend:SetPoint("LEFT", bBg, "RIGHT", 4, 0)
	bSend:SetScript("OnClick", function() self:Broadcast() end)

	local bReq = TBButton(f, L["Von Raid anfordern"], 120)
	bReq:SetPoint("LEFT", bSend, "RIGHT", 4, 0)
	bReq:SetScript("OnClick", function() self:Request() end)

	-- resize grip
	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16); grip:SetPoint("BOTTOMRIGHT", -2, 2)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetScript("OnMouseDown", function() f:StartSizing("BOTTOMRIGHT") end)
	grip:SetScript("OnMouseUp", function()
		f:StopMovingOrSizing()
		d.width, d.height = f:GetWidth(), f:GetHeight()
		self:Render()
	end)

	f:Hide()
	self:UpdateToolButtons()
	return f
end

StaticPopupDialogs["RAIDNOTE_VIS_BG"] = {
	text = L["Eigene Textur"] .. " (z.B. Interface\\Icons\\...)",
	button1 = ACCEPT or "OK", button2 = CANCEL or "Cancel",
	hasEditBox = true, timeout = 0, whileDead = true, hideOnEscape = true,
	OnAccept = function(self)
		local path = (self.editBox:GetText() or ""):gsub("^%s+", ""):gsub("%s+$", "")
		VisNote:Board().bg = { type = "custom", path = path }
		VisNote:Changed()
	end,
}

function VisNote:Toggle()
	if not self.frame then self:Build() end
	if self.frame:IsShown() then
		self.frame:Hide()
	else
		self.frame:Show()
		self:Render()
	end
end
