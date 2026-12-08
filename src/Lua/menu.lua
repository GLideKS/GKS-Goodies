-- TODO: In a future replace with a menu library that supports GC_ JA_ game controls to not be keyboard only
-- I doubt Lugent wants to support gamepad users sooo better find one that supports it if possible.

-- NOTE: v2.2.16 will feature CV_MENU for cvars, maybe I'll consider to use it when it comes out.

local MENU = LugentMenu

local function COM_Execute(command)
    COM_BufInsertText(consoleplayer, command)
    S_StartSound(nil, sfx_strpst, consoleplayer)
end

local GDMenu = {
    {
        x_pos = 30,
        y_pos = 30,
        header_text = "Goodies Menu",
        header_color = V_YELLOWMAP,
        intermission = true,
        start_item = 2,
        previous_page = -1,
        previous_item = -1,
        no_background = false,
        scroll = true,
        entries = {
            {header = true, text = "User Options"},
            {text = "\x88".."Nametags...", press_action = function() MENU:GoToPage(2) end},
            {text = "\x88".."Boss Health Bar...", press_action = function() MENU:GoToPage(5) end},
            {text = "Toggle Super Sparkles", press_action = function() COM_Execute("toggle_supersparkles") end},
            {text = "Toggle Windlines", press_action = function() COM_Execute("toggle_windlines") end},
            {text = "Use always original skin color", press_action = function() COM_Execute("alwayscharcolor") end},
            {text = "Bubble Status", cvar = CV_FindVar("bubble_status")},
            {text = "Race voices", cvar = CV_FindVar("race_voices")},
            {text = "Server tips", cvar = CV_FindVar("tips_enabled")},

            {space = true},

            {header = true, text = "Server Options"},
            {text = "\x88".."Friendly Fire tweaks...", press_action = function() MENU:GoToPage(3) end},
            {text = "\x88".."Race/Competition tweaks...", press_action = function() MENU:GoToPage(4) end},
            {text = "Goal Ring", cvar = CV_FindVar("goalring")},
            {text = "Per-player Goal Ring", cvar = CV_FindVar("goalring_clientsided")},
            {text = "Allow Ring Sharing", cvar = CV_FindVar("ring_sharing")},
            {text = "Allow Nametags", cvar = CV_FindVar("allownametags")},
            {text = "Allow Windlines", cvar = CV_FindVar("globalwindlines")},
            {text = "Allow Always Char Color", cvar = CV_FindVar("allowcharcolor")},
            {text = "Token Alternative", cvar = CV_FindVar("token_alt")},
            {text = "Team Color Variants", cvar = CV_FindVar("teamcolorvariants")},
            {text = "CTF Flag Hold visual", cvar = CV_FindVar("ctf_flaghold")},
            {text = "CTF Capture Fireworks", cvar = CV_FindVar("ctf_flagfireworks")}
        },
        on_open = function(page)
            if not (isserver or IsPlayerAdmin(consoleplayer)) then
                for i = 11, #page.entries do -- So let's assume the next entries are admin related stuff
                    if page.entries[i].header then continue end
                    page.entries[i].disabled = true
                end
            end
        end
    },
    {
        x_pos = 30,
        y_pos = 30,
        header_text = "Nametags",
        header_color = V_SKYMAP,
        start_item = 1,
        previous_page = 1,
        intermission = true,
        previous_item = 2,
        no_background = false,
        scroll = false,
        entries = {
            {text = "Nametags", cvar = CV_FindVar("nametags")},
            {text = "Scale", cvar = CV_FindVar("nametags_scale")},
            {text = "Self Nametag", cvar = CV_FindVar("nametags_self")},
            {text = "Distance", cvar = CV_FindVar("nametags_dist")},
        }
    },
    {
        x_pos = 30,
        y_pos = 30,
        header_text = "Friendly Fire Tweaks",
        header_color = V_REDMAP,
        start_item = 1,
        intermission = true,
        previous_page = 1,
        previous_item = 11,
        no_background = false,
        scroll = false,
        entries = {
            {text = "Main Toggle", cvar = CV_FindVar("friendlyfire_enhanced")},
            {text = "Hit colission", cvar = CV_FindVar("ff_collision")},
            {text = "Hit with abilities only", cvar = CV_FindVar("ff_onlyabilities")},
            {text = "Hit type", cvar = CV_FindVar("ff_hittype")},
            {text = "Momentum on hit", cvar = CV_FindVar("ff_momentum")},
        },
        thinker = function(page)
            local ffenh = CV_FindVar("friendlyfire_enhanced").value
            for i = 2, #page.entries do
                if page.entries[i].header then continue end
                if ffenh then
                    page.entries[i].disabled = false
                else
                    page.entries[i].disabled = true
                end
            end
        end
    },
    {
        x_pos = 30,
        y_pos = 30,
        header_text = "Race/Competition Tweaks",
        header_color = V_SKYMAP,
        start_item = 1,
        intermission = true,
        previous_page = 1,
        previous_item = 12,
        no_background = false,
        scroll = false,
        entries = {
            {text = "Prevent damage on countdown", cvar = CV_FindVar("race_nocountdowndamage")},
            {text = "Race starting music", cvar = CV_FindVar("race_startmusic")}
        },
    },
    {
        x_pos = 30,
        y_pos = 90,
        start_item = 1,
        previous_page = 1,
        previous_item = 3,
        intermission = true,
        no_background = false,
        scroll = false,
        entries = {
            {text = "Health Bar", cvar = CV_FindVar("bosshud")},
            {text = "Horizontal Pos.", cvar = CV_FindVar("bosshud_x"), press_action = function(menu, item) CV_Set(item.cvar, item.cvar.defaultvalue) end},
            {text = "Vertical Pos.", cvar = CV_FindVar("bosshud_y"), press_action = function(menu, item) CV_Set(item.cvar, item.cvar.defaultvalue) end},
            {text = "Width", cvar = CV_FindVar("bosshud_width"), press_action = function(menu, item) CV_Set(item.cvar, item.cvar.defaultvalue) end},
            {text = "Height", cvar = CV_FindVar("bosshud_height"), press_action = function(menu, item) CV_Set(item.cvar, item.cvar.defaultvalue) end},
        },
        thinker = function(page)
            local enabled = CV_FindVar("bosshud").value
            for i = 2, #page.entries do
                if page.entries[i].header then continue end
                if enabled then
                    page.entries[i].disabled = false
                else
                    page.entries[i].disabled = true
                end
            end
        end,
        drawer = function(v, page)
            MENU:DrawStandard(v, page)
            GD_DrawBossBar(v, nil, 0, "Example")
            v.drawString(160, page.y_pos + (#page.entries * 12), "Press Enter to reset to Default.", V_ALLOWLOWERCASE|V_YELLOWMAP, "thin-center")
        end
    },
}

local function IsIntermissionHUDEnabled()
    if hud.enabled("intermissiontally") then return true end
    if hud.enabled("intermissionmessages") then return true end
    if hud.enabled("intermissiontitletext") then return true end
    if hud.enabled("intermissionemeralds") then return true end
    return false
end

local function HandleIntermission()
    if MENU:IsActive() then
        if not IsIntermissionHUDEnabled() then return end
        hud.disable("intermissiontally")
        hud.disable("intermissionmessages")
        hud.disable("intermissiontitletext")
        hud.disable("intermissionemeralds")
    elseif not IsIntermissionHUDEnabled() then
        hud.enable("intermissiontally")
        hud.enable("intermissionmessages")
        hud.enable("intermissiontitletext")
        hud.enable("intermissionemeralds")
    end
end

addHook("IntermissionThinker", HandleIntermission)

COM_AddCommand("gd_menu", function(player)
    MENU:OpenMenu(GDMenu, 1)
end, COM_LOCAL)
