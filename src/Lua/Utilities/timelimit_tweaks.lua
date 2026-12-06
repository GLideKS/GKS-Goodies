local gd = GKSGoodies
local LowTime_Trigger = 30*TICRATE --which seconds remaining will the music trigger
local settings = GKSGoodies.serversettings --settings of the server
local addHook = addHook

-- Main toggle
local timelimitmus = CV_RegisterVar({
	name = "timelimit_music",
	defaultvalue = 1,
	PossibleValue = CV_OnOff,
	flags = CV_NETVAR,
})

--Function to update overtime settings
local function update_overtime()
    local sky = CV_FindVar("overtime_sky") and CV_FindVar("overtime_sky").value
    local weather = CV_FindVar("overtime_weather") and CV_FindVar("overtime_weather").value
    settings.overtime_sky = sky
    settings.overtime_weather = weather
end

--Set overtime's sky
CV_RegisterVar({
	name = "overtime_sky",
	defaultvalue = 12,
	PossibleValue = CV_Unsigned,
	flags = CV_CALL|CV_NETVAR,
	func = update_overtime
})

--Set overtime's weather
CV_RegisterVar({
	name = "overtime_weather",
	defaultvalue = 1,
	PossibleValue = {MIN = 0, MAX = 6},
	flags = CV_CALL|CV_NETVAR,
	func = update_overtime
})

--Get how many time is left
local function getRemainingTics()
    local totalTics = timelimit * 60 * TICRATE
    local elapsedTics = leveltime
    local remainingTics = totalTics - elapsedTics
    return remainingTics
end

--Main Overtime and lowtime trigger
local function Main()
	if not timelimitmus.value then return end
	if gamestate != GS_LEVEL then return end
	if not (gametyperules & GTR_TIMELIMIT) then return end
	if CBW_Battle then return end -- BattleMod has already this kind of stuff
	if not gamemap then return end

	--Did the player joined mid game? play the current music and weather going on
	for p in players.iterate do
		if gd.lowtime and S_MusicName(p) != gd.currentmusicplaying then
			S_ChangeGlobalMusic(gd.currentmusicplaying)
		end
		if gd.overtime and S_MusicName(p) != gd.currentmusicplaying then
			S_ChangeGlobalMusic(gd.currentmusicplaying, globalweather, globallevelskynum)
		end
	end

	local ptsr_chance = P_RandomChance(FU/7) --around 14% chance. very low
	--Low Time
	if ((timelimit and (getRemainingTics() > 0 and (getRemainingTics() <= LowTime_Trigger)))
	or (((redscore == pointlimit-1) or (bluescore == pointlimit-1)) and (gametyperules & GTR_TEAMFLAGS)))
	and not gd.lowtime then
		local lowtmmus = gd.lowtime_musics[P_RandomRange(1, #gd.lowtime_musics)]
		S_ChangeGlobalMusic(lowtmmus)
		gd.lowtime = true
	end

	if not (gametyperules & GTR_OVERTIME) then return end

	--Overtime
	if ((timelimit and getRemainingTics() == 0)
	or ((redscore == pointlimit-1 and bluescore == pointlimit-1) and (gametyperules & GTR_TEAMFLAGS)))
	and not gd.overtime then
		if not ptsr_chance then
			local ovtmmus = gd.overtime_musics[P_RandomRange(1, #gd.overtime_musics)]
			S_ChangeGlobalMusic(ovtmmus, settings.overtime_weather, settings.overtime_sky)
		else --hehe
			S_StartSound(nil, sfx_litng2)
			S_ChangeGlobalMusic("OTPTSR", nil, 34)
		end
		gd.overtime = true
	end
end

addHook("ThinkFrame", Main)

--reset the music checks
local resetmus = function()
	gd.overtime = false
	gd.lowtime = false
	gd.currentmusicplaying = mapmusname
end
addHook("MapChange", resetmus)
addHook("MapLoad", resetmus)