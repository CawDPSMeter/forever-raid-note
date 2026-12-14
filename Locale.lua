local ADDON, ns = ...

-- Localization: the German source string IS the key. Any string without a
-- translation for the active locale falls back to the German key itself.
local L = setmetatable({}, { __index = function(t, k) return k end })
ns.L = L

-- Locale files call ns.T(locale) and, if it matches the client, fill L.
function ns.T(locale)
	if GetLocale and GetLocale() == locale then
		return L
	end
	return nil
end
