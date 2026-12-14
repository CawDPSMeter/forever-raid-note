local ADDON, ns = ...

-- Lightweight ElvUI-style skin built from plain textures only (no WHITE8X8 /
-- SetBackdrop reliance), so it renders opaque even on this old client where
-- backdrop bgFiles do not draw. Flat near-black panels, 1px black borders,
-- purple accent on hover.
local Skin = {}
ns.Skin = Skin

Skin.accent      = { 0.70, 0.55, 1.0, 1 }      -- purple
Skin.panel       = { 0.05, 0.05, 0.06, 1 }     -- fully opaque so overlapping windows never show through
Skin.button      = { 0.12, 0.12, 0.14, 1 }
Skin.buttonHover = { 0.18, 0.16, 0.22, 1 }
Skin.track       = { 0.08, 0.08, 0.09, 1 }
local BLACK      = { 0, 0, 0, 1 }

local function setFill(tex, c)
	if not tex then return end
	if tex.SetColorTexture then tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
	else tex:SetTexture(c[1], c[2], c[3], c[4] or 1) end
end

-- 1px border made of four thin textures, stored on the frame for recolouring
local function ensureBorder(frame, c)
	local e = frame.__rnBorder
	if not e then
		local function edge()
			local t = frame:CreateTexture(nil, "BORDER")
			return t
		end
		e = {}
		e.top = edge();    e.top:SetPoint("TOPLEFT", 0, 0);     e.top:SetPoint("TOPRIGHT", 0, 0);     e.top:SetHeight(1)
		e.bottom = edge(); e.bottom:SetPoint("BOTTOMLEFT", 0, 0); e.bottom:SetPoint("BOTTOMRIGHT", 0, 0); e.bottom:SetHeight(1)
		e.left = edge();   e.left:SetPoint("TOPLEFT", 0, 0);    e.left:SetPoint("BOTTOMLEFT", 0, 0);   e.left:SetWidth(1)
		e.right = edge();  e.right:SetPoint("TOPRIGHT", 0, 0);  e.right:SetPoint("BOTTOMRIGHT", 0, 0); e.right:SetWidth(1)
		frame.__rnBorder = e
	end
	for _, t in pairs(e) do setFill(t, c) end
	return e
end

function Skin.SetBorderColor(frame, c)
	if frame.__rnBorder then
		for _, t in pairs(frame.__rnBorder) do setFill(t, c) end
	end
end

local function ensureBg(frame, layer, c)
	local bg = frame.__rnBg
	if not bg then
		bg = frame:CreateTexture(nil, layer or "BACKGROUND")
		bg:SetAllPoints(frame)
		frame.__rnBg = bg
	end
	setFill(bg, c)
	return bg
end

function Skin.Window(f)
	if not f then return end
	if f.SetBackdrop then pcall(f.SetBackdrop, f, nil) end   -- drop any gold Blizzard backdrop
	ensureBg(f, "BACKGROUND", Skin.panel)
	ensureBorder(f, BLACK)
end

-- thin purple line, e.g. under a title bar
function Skin.AccentLine(parent, yOffset)
	if not parent then return end
	local t = parent:CreateTexture(nil, "ARTWORK")
	setFill(t, Skin.accent)
	t:SetHeight(1)
	t:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, yOffset or -28)
	t:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -6, yOffset or -28)
	return t
end

-- hide a button/checkbox region's Blizzard art
local function hideTex(obj, getter)
	local t = obj[getter] and obj[getter](obj)
	if t then
		if t.SetTexture then t:SetTexture(nil) end
		if t.SetAlpha then t:SetAlpha(0) end
	end
end

function Skin.Button(b)
	if not b or b.__rnSkinned then return end
	b.__rnSkinned = true
	-- Hide EVERY existing Blizzard texture region (normal/pushed/highlight/
	-- disabled and any 3-slice art). GetNormalTexture is unreliable on this
	-- client, so sweep all regions instead. Font strings are left untouched.
	if b.GetRegions then
		for _, r in ipairs({ b:GetRegions() }) do
			if r.GetObjectType and r:GetObjectType() == "Texture" then
				if r.SetTexture then r:SetTexture(nil) end
				if r.SetAlpha then r:SetAlpha(0) end
			end
		end
	end

	ensureBg(b, "BACKGROUND", Skin.button)
	ensureBorder(b, BLACK)

	-- active-state overlay (purple), hidden by default; used for selected tools
	if not b.__rnActive then
		local a = b:CreateTexture(nil, "BORDER")
		a:SetAllPoints(b)
		setFill(a, { Skin.accent[1], Skin.accent[2], Skin.accent[3], 0.30 })
		a:Hide()
		b.__rnActive = a
	end

	b:HookScript("OnEnter", function(s) setFill(s.__rnBg, Skin.buttonHover); Skin.SetBorderColor(s, Skin.accent) end)
	b:HookScript("OnLeave", function(s) setFill(s.__rnBg, Skin.button); Skin.SetBorderColor(s, BLACK) end)

	local fs = b.GetFontString and b:GetFontString()
	if fs then
		fs:SetTextColor(0.86, 0.86, 0.9)
		if fs.SetDrawLayer then fs:SetDrawLayer("OVERLAY") end
	end
end

-- toggle a skinned button's active (selected) highlight
function Skin.SetActive(b, on)
	if b and b.__rnActive then b.__rnActive:SetShown(on and true or false) end
end

-- flat dark check box with a purple tick
function Skin.Check(c)
	if not c or c.__rnSkinned then return end
	c.__rnSkinned = true
	hideTex(c, "GetNormalTexture")
	hideTex(c, "GetPushedTexture")

	ensureBg(c, "BACKGROUND", Skin.button)
	ensureBorder(c, BLACK)

	local hl = c.GetHighlightTexture and c:GetHighlightTexture()
	if hl then
		setFill(hl, { Skin.accent[1], Skin.accent[2], Skin.accent[3], 0.25 })
		if hl.SetAllPoints then hl:SetAllPoints(c) end
	end
	local ck = c.GetCheckedTexture and c:GetCheckedTexture()
	if ck and ck.SetVertexColor then ck:SetVertexColor(Skin.accent[1], Skin.accent[2], Skin.accent[3]) end
end

-- custom Slider: dark fill, 1px border, purple thumb (keeps its Blizzard thumb texture, just tinted)
function Skin.Slider(s)
	if not s then return end
	ensureBg(s, "BACKGROUND", Skin.track)
	ensureBorder(s, BLACK)
	local th = s.GetThumbTexture and s:GetThumbTexture()
	if th and th.SetVertexColor then th:SetVertexColor(Skin.accent[1], Skin.accent[2], Skin.accent[3]) end
end
