local addHook = addHook

local tips = CV_RegisterVar({
	name = "tips_enabled",
	defaultvalue = 1,
	PossibleValue = CV_OnOff
})

--List of prefix colors
GKSGoodies.prefixcolors = {
	["white"] = "\x80",
	["magenta"] = "\x81",
	["yellow"] = "\x82",
	["green"] = "\x83",
	["blue"] = "\x84",
	["red"] = "\x85",
	["gray"] = "\x86",
	["orange"] = "\x87",
	["sky"] = "\x88",
	["purple"] = "\x89",
	["aqua"] = "\x8A",
	["peridot"] = "\x8B",
	["azure"] = "\x8C",
	["brown"] = "\x8D",
	["rosy"] = "\x8E",
	["inverted"] = "\x8F"
}

--Sets a name for the server in the chat (not the dedicated one)
COM_AddCommand("prefix_name", function(p, name)
	if name then
		GKSGoodies.serverprefix.text = name
	else
		CONS_Printf(p, "Sets the server's name in the chat")
	end
end, COM_ADMIN)

--Set a color for the name
COM_AddCommand("prefix_color", function(p, color)
	if color then
		if GKSGoodies.prefixcolors[color] then
			GKSGoodies.serverprefix.color = color
			CONS_Printf(p, "Server's color name in chat has been set to "..color)
		else
			CONS_Printf(p, "Invalid color. see prefix_colorlist to see a list of available colors for it.")
		end
	else
		CONS_Printf(p, "Sets the server's name color in the chat")
	end
end, COM_ADMIN)

--Prints a list of colors to be used for prefix_color
COM_AddCommand("prefix_colorlist", function(p, name)
	CONS_Printf(p, "----List of text colors available for prefix_color----")
	CONS_Printf(p, "")
	for colorname, hex in pairs(GKSGoodies.prefixcolors) do
		CONS_Printf(p, hex..colorname)
	end
end, COM_ADMIN)

--Add a tip
COM_AddCommand("tips_add", function(p, message)
	if message then
		table.insert(GKSGoodies.tips.messages, message)
		CONS_Printf(p, "Message inserted sucessfully to the tips list")
	else
		CONS_Printf(p, "Adds a message for the tips list")
	end
end, COM_ADMIN)

--Remove a tip
COM_AddCommand("tips_remove", function(p, arg)
	local index = tonumber(arg)

	if (index and GKSGoodies.tips.messages[index]) then
		table.remove(GKSGoodies.tips.messages, index)
		CONS_Printf(p, "Message removed sucessfully from the tips list")
	else
		CONS_Printf(p, "Message index not valid or not found.")
	end
end, COM_ADMIN)

-- How much time will a tip appear (in minutes)
local tiptime = CV_RegisterVar({
	name = "tips_time",
	defaultvalue = 4,
	PossibleValue = {MIN=1, MAX=60},
	flags = CV_NETVAR,
})

--Prints the list of tips given
COM_AddCommand("tips_list", function(p)
	if #GKSGoodies.tips.messages then
		CONS_Printf(p, "----List of tips messages stored----")
		CONS_Printf(p, "")
		for i = 1, #GKSGoodies.tips.messages do
			CONS_Printf(p, "\x82"..i..":\x80 "..GKSGoodies.tips.messages[i])
		end
	else
		CONS_Printf(p, "No tips messages found.")
	end
end, COM_ADMIN)

--Remove all the tips
COM_AddCommand("tips_clear", function(p)
	if #GKSGoodies.tips.messages then
		GKSGoodies.tips.messages = {}
		CONS_Printf(p, "Tips list has been cleared sucessfully")
	else
		CONS_Printf(p, "No tips messages found. no need to clear.")
	end
end, COM_ADMIN)

local function TipsHandler()
	if not netgame then return end
	if not #GKSGoodies.tips.messages then return end
	local randomtip = P_RandomRange(1, #GKSGoodies.tips.messages)

	-- Only send tips if there's even active players around.
	local active_players = 0

	for p in players.iterate() do
		if (p and p.valid and p.quittime) then continue end
		active_players = $ + 1
	end

	if not active_players then return end
	if not (consoleplayer and consoleplayer.valid) then return end -- Dedicated Serv. Fix
	local time = consoleplayer.jointime

	if ((time % ((TICRATE * 60) * tiptime.value)) == 0)
	and tips.value then
		local prefix = GKSGoodies.serverprefix.text
		local prefix_color = GKSGoodies.serverprefix.color
		local colors = GKSGoodies.prefixcolors

		local tip_message = GKSGoodies.tips.messages[randomtip]
		local tip_sound = GKSGoodies.tips.sound
		chatprint(colors[prefix_color].."<"..prefix.."> "..colors["yellow"]..tip_message)
		S_StartSound(nil, tip_sound)
	end
end

addHook("ThinkFrame", TipsHandler)
