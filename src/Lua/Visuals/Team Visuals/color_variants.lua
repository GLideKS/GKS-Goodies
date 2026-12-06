local teamvariants = CV_RegisterVar({ -- Server's choice to allow this feature or not.
	name = "teamcolorvariants",
	defaultvalue = 1,
	PossibleValue = CV_OnOff,
    flags = CV_NETVAR,
})

-- [[ Colors ]] --

local addHook = addHook

GKSGoodies.TeamColors = {
	--List of blue color variants for the Blue Team
	blue = {
		SKINCOLOR_WAVE,
		SKINCOLOR_COBALT,
		SKINCOLOR_SAPPHIRE,
		SKINCOLOR_CORNFLOWER,
		SKINCOLOR_BLUE,
		SKINCOLOR_GALAXY,
		SKINCOLOR_DAYBREAK,
		SKINCOLOR_CERULEAN,
		SKINCOLOR_MARINE,
		SKINCOLOR_SKY,
		SKINCOLOR_OCEAN
	},
	--List of red color variants for the Red Team
	red = {
		SKINCOLOR_RUBY,
		SKINCOLOR_CHERRY,
		SKINCOLOR_SALMON,
		SKINCOLOR_PEPPER,
		SKINCOLOR_RED,
		SKINCOLOR_CRIMSON,
		SKINCOLOR_GARNET,
		SKINCOLOR_KETCHUP
	}
}

-- [[ Main Behavior ]] --

local t = GKSGoodies.TeamColors

local function TeamVariants(p)
	if not teamvariants.value then return end
	if not (gametyperules & GTR_TEAMS) then return end
	if not p.ctfteam then return end -- There's a very small chance that this could be 0 or nil so...

	local mo = p.mo
	if not (mo and mo.valid) then return end -- Pretty sure will throw a warning about valid checks since it's a PlayerSpawn so.

	-- Set up the colors!
	if p.ctfteam == 1 then -- Red team
		mo.color = t.red[P_RandomRange(1, #t.red)]
	elseif p.ctfteam == 2 then --Blue team
		mo.color = t.blue[P_RandomRange(1, #t.blue)]
	end
end

addHook("PlayerSpawn", TeamVariants)
