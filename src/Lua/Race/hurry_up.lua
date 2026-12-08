local gd = GKSGoodies
local settings = GKSGoodies.serversettings
local addHook = addHook
rawset(_G, "race_finished", false)

addHook("NetVars", function(net)
	race_finished = net($)
end)

-- [[ Main Hurry Up trigger ]] --

local function HurryUpMusic()
	if not (gametyperules & GTR_RACE) then return end
	if not (gamestate & GS_LEVEL) then return end
	if race_finished then return end

	for p in players.iterate do
		if (p.pflags & PF_FINISHED) then
			local hurrymusic = gd.overtime_musics[P_RandomRange(1, #gd.overtime_musics)]

			S_ChangeGlobalMusic(hurrymusic, settings.overtime_weather, settings.overtime_sky)
			S_StartSound(nil, 43)
			P_StartQuake(3*FU, -1)
			race_finished = true
		end
	end
end

addHook("ThinkFrame", HurryUpMusic)
addHook("MapLoad", function()
	race_finished = false
end)
