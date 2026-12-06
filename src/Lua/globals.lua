local addHook = addHook

rawset(_G, "GKSGoodies", {
    overtime = false,
    lowtime = false,
    currentmusicplaying = mapmusname,
	racestart_musics = {"RCSTR1", "RCSTR2", "RCSTR3", "RCSTR4"},
	overtime_musics = {"_OVRTM", "OVTM1", "OVTM2", "HURRY1", "HURRY2", "HURRY3", "UNHBSS", "NORTRN"},
	lowtime_musics = {"_PINCH", "LWTM1", "LWTM2", "LWTM3", "LWTM4", "LWTM5"},
	serversettings = {
		overtime_sky,
		overtime_weather
	},
	serverprefix = { --For Tips
		text = "Server",
		color = "red"
	},
	tips = {
		sound = sfx_radio,
		messages = {}
	}
})

-- To be used for map related commands.
-- TODO: Remove for v2.2.16 since aparently we are gonna use strings instead of numbers.

rawset(_G, "MAP_SLOTS", {})

-- Map slots: 01–99
for slot = 1, 99 do
	local s = tostring(slot)
	local key = slot < 10 and "0" .. s or s
	MAP_SLOTS[key] = slot
end

-- Map slots: MAPA0–MAPZZ (100–1035)
for mapnum = 100, 1035 do
	local offset = mapnum - 100
	local suffixIndex = offset % 36
	local letterIndex = (offset - suffixIndex) / 36
	local letter = string.char(65 + letterIndex)
	local suffix

	if suffixIndex < 10 then
		suffix = tostring(suffixIndex)
	else
		suffix = string.char(65 + suffixIndex - 10)
	end

	MAP_SLOTS[letter .. suffix] = mapnum
end

--Sync for everyone
addHook("NetVars", function(network)
	GKSGoodies.currentmusicplaying = network($)
	GKSGoodies.serversettings = network($)
	GKSGoodies.overtime = network($)
	GKSGoodies.lowtime = network($)
	GKSGoodies.serverprefix = network($)
	GKSGoodies.tips = network($)
end)