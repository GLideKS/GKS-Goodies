-- Key constants
rawset(_G, "KEY_UP", 230)
rawset(_G, "KEY_DOWN", 238)
rawset(_G, "KEY_LEFT", 233)
rawset(_G, "KEY_RIGHT", 235)
rawset(_G, "KEY_ESC", 27)
rawset(_G, "KEY_ENTER", 13)
rawset(_G, "KEY_CONSOLE", 96)

--- Known bugs:
--- Using `y_pos` doesnt works on scroll relative menus
--- The menu gets behind the intermission screen due to vanilla's intermission renders after custom ones

--- Credits to:
--- bitten2up for relative menus
--- StarManiaKG for helping on scroll relative menus

rawset(_G, "LugentMenu", {
	Version = "v3-rc4", -- version, just to display on load
	Active = false, -- if active
	Current = nil, -- current menu table
	Cursor = -1, -- the actual cursor item position
	Page = -1, -- the actual page on the menu
	TextInput = "", -- the current text input
	InputActive = false, -- if the menu is on input mode
	ShiftOn = false -- if SHIFT is active on input mode
})

---@class menu.entry_t Represents a menu's entry
---@field header? boolean If true, it will be represented as a header and not selectable
---@field disabled? boolean If true, it will not be selectable and skipped over
---@field invisible? boolean If true, it will only show when is being selected
---@field space? boolean If true, it will only act as a spacer and is not selectable
---
---@field text? string The text to show
---@field thintext? boolean If true, the text will use the thin font
---
---@field cvar? consvar_t If defined, it will be allow the variable to be changed via left and right
---@field input? string If defined, it will act as a text input field
---@field color? skincolor_t If defined, it will display the color selector as like the Player Setup color does
---@field amount? string If defined, it will change the value of the variable by said amount, defaults to 1
---@field range? number[] A 2 field table where it defines a minimum and maximum value
---@field value? number Used for the `range` and `options` to determine the position of the option
---@field options? table<integer, string> A table of options to pick from, not to be confused with `cvar`
---@field player? number If defined, the options will be picked from available players
---
---@field y_offset? number If defined, it will shift the position of the upcoming entries (the current one is unchanged)
---@field y_pos? number If defined, it will set the position of this entry and upcoming ones
---
---@field press_action? fun(menu: menu_t, entry: menu.entry_t) Callback when ENTER is pressed on this entry
---@field change_action? fun(menu: menu_t, entry: menu.entry_t) Callback when this entry changed it's options
---@field drawer? fun(v: videolib, menu: menu_t, entry: menu.entry_t, x: number, y: number): number Callback when this entry is being drawn, requires to return a number for the offset

---@class menu_t Represents a menu
---@field x_pos number The horizontal position of the menu
---@field y_pos number The vertical position of the menu
---
---@field intermission? boolean If enabled, this menu can be used on intermission
---
---@field header_text? string The text to display on the menu's header
---@field header_color? number The color of the menu's header if available
---
---@field start_item? number The element to start the cursor from
---
---@field previous_page? number The page to go back when exiting this menu, -1 = close the menu
---@field previous_item? number The element to put the cursor when exiting this menu back to the previous page
---
---@field no_background? boolean If true, it will not draw the default transparent background
---@field scroll? boolean If true, this menu uses a scroll type instead of a standard one
---
---@field entries menu.entry_t[] The list of items for this menu
---
---@field thinker? fun(menu: menu_t) Callback when this menu thinks
---@field on_open? fun(menu: menu_t, page: number) Callback when this menu opens
---@field on_close? fun(menu: menu_t): boolean? Callback when this menu closes, return true to avoid the menu from being closed
---@field on_page_change? fun(menu: menu_t, page: number, previous_page: number) Callback when this menu changes pages
---@field on_keypress? fun(menu: menu_t, keyevent: keyevent_t, entry: menu.entry_t) Callback when a keyevent on this menu is detected, return true to override the default behaviour
---@field drawer? fun(v: videolib, menu: menu_t) Callback when the menu is going to be drawn

local MENU = LugentMenu

--- Returns whenever the menu system is opened or not
---@return boolean
function MENU:IsActive()
	local active = self.Active and (self.Current ~= -1)
	if active and (gamestate == GS_INTERMISSION) then
		if not self.Current[self.Page].intermission then
			return false
		end
	elseif (gamestate ~= GS_LEVEL) then
		return false
	end
	return active
end

-- Resets the whole menu system to it's default state
function MENU:Reset()
	self.Active = false
	self.Current = nil
	self.Cursor = -1
	self.Page = -1
	self.TextInput = ""
	self.InputActive = false
	self.ShiftOn = false
end

--- Returns the current menu the menu system is on, doesnt return anything if the menu isn't active
---@return menu_t[]?
function MENU:GetCurrentMenu()
	if not self:IsActive() then return end

	return self.Current
end

--- Returns the current page the menu system is on, doesnt return anything if the menu isn't active
---@return menu_t?
function MENU:GetCurrentPage()
	if not self:IsActive() then return end

	return self.Current[self.Page]
end

---Called each tick to update stuff like colors or inputs
function MENU:Update()
	if not self:IsActive() then return end

	local entries = self.Current[MENU.Page].entries
	for index, entry in ipairs(entries) do
		if (entry.input ~= nil) and entry.cvar then
			entry.input = entry.cvar.string
		end

		if (entry.color ~= nil) and entry.cvar then
			local fallback = entry.color
			entry.color = R_GetColorByName(entry.cvar.string) or fallback
		end
	end
end

--- Closes the menu system if a menu is active, fails if it tries to open a non-existant menu or go to a page that is out of bounds, does nothing if no menu is opened
function MENU:CloseMenu()
	if not self:IsActive() then return end
	input.setMouseGrab(true)
	input.ignoregameinputs = false
	self:Reset()
end

--- Opens a menu on a specified page
---@param menu menu_t[]
---@param page number
function MENU:OpenMenu(menu, page)
	if (menu == nil) then
		CONS_Printf(consoleplayer, "MENU.OpenMenu(): Tried to open an non-existant menu.")
		return
	end

	if (page < 1) or (page > #menu) then
		CONS_Printf(consoleplayer, "MENU.OpenMenu(): Tried to open a menu with specified page out of bounds.")
		return
	end

	self.Active = true
	self.Page = page
	self.Current = menu
	self.Cursor = self.Current[self.Page].start_item
	if self.Current[self.Page].on_open then
		self.Current[self.Page].on_open(MENU:GetCurrentPage() --[[@as menu_t]], page)
	end
	self:Update()
end

--- Makes the menu to go to the previus page if any, does nothing if the menu system is not active
function MENU:PrevPage()
	if not self:IsActive() then return end

	if (self.Current[self.Page].previous_page < 1) then
		if self.Current[self.Page].on_close and self.Current[self.Page].on_close(MENU:GetCurrentPage() --[[@as menu_t]]) then
			return
		end
		self:CloseMenu()
		return
	end

	local previous = self.Page
	self.Cursor = self.Current[self.Page].previous_item
	self.Page = self.Current[self.Page].previous_page
	if self.Current[self.Page].on_page_change then
		self.Current[self.Page].on_page_change(MENU:GetCurrentPage() --[[@as menu_t]], self.Page, previous)
	end
	self:Update()
end

--- Changes the menu to go to another page, fails if the page is out of bounds, does nothing if the menu system is not active.
---@param page number
function MENU:GoToPage(page)
	if not self:IsActive() then return end

	if (page < 1) or (page > #self.Current) then
		CONS_Printf(consoleplayer, "MENU.GoToPage(): Tried to go out of bounds.")
		return
	end

	local previous = self.Page
	self.Page = page
	self.Cursor = self.Current[self.Page].start_item
	if self.Current[self.Page].on_page_change then
		self.Current[self.Page].on_page_change(MENU:GetCurrentPage() --[[@as menu_t]], self.Page, previous)
	end
	self:Update()
end

--- Runs the menu thinker
function MENU:ExecuteThinker()
	if not self:IsActive() then return end
	if not self.Current[self.Page] then return end

	local page = self.Current[self.Page]
	for index, entry in ipairs(page.entries) do
		if (entry.player ~= nil) then
			if not players[entry.player] then
				entry.player = entry.player - 1
				if (entry.player < 0) then
					entry.player = #players - 1
				end

				while not players[entry.player] do
					entry.player = entry.player - 1
					if (entry.player < 0) then
						entry.player = #players - 1
					end
				end

				if entry.change_action then
					entry.change_action(page, entry)
				end
			end
		end
	end

	if page.thinker then
		page.thinker(MENU:GetCurrentPage() --[[@as menu_t]])
	end
end

--- Checks if a key is pressed
---@param keyevent keyevent_t
---@param code number
---@return boolean
function MENU:PressedKey(keyevent, code)
	return (keyevent.num == code)
end

local ShiftedKeys = {
    ["`"] = "~",
    ["1"] = "!",
    ["2"] = "@",
    ["3"] = "#",
    ["4"] = "$",
    ["5"] = "%",
    ["6"] = "^",
    ["7"] = "&",
    ["8"] = "*",
    ["9"] = "(",
    ["0"] = ")",
    ["-"] = "_",
    ["="] = "+",
    ["["] = "{",
    ["]"] = "}",
    ["'"] = "\"",
    ["\\"] = "|",
    [","] = "<",
    ["."] = ">",
    ["/"] = "?",
}

--- Converts a key to a character
---@param key keyevent_t
---@param shifted boolean
---@return string?
function MENU:KeyToCharacter(key, shifted)
    if (key.num >= input.keyNameToNum("a")) and (key.num <= input.keyNameToNum("z")) then
        return shifted and key.name:upper() or key.name
    elseif ShiftedKeys[key.name] then
        return shifted and ShiftedKeys[key.name] or key.name
    elseif (key.name == "space") then
        return " "
    else
        return nil
    end
end

local function DoMenuThink()
	if not MENU:IsActive() then return end

	input.setMouseGrab(false)
	input.ignoregameinputs = true
	MENU:ExecuteThinker()
end

addHook("PreThinkFrame", function() DoMenuThink() end)
addHook("IntermissionThinker", function() DoMenuThink() end)

addHook("KeyUp", function(keyevent)
	if not MENU:IsActive() then return end
	if MENU:PressedKey(keyevent, KEY_CONSOLE) then return end

	local page = MENU.Current[MENU.Page]
	local entry = page.entries[MENU.Cursor]
	if (entry.input ~= nil) then
		if MENU.InputActive then
			if (keyevent.name == "lshift") or (keyevent.name == "rshift") then
				MENU.ShiftOn = false
			end
		end
	end
end)

---@param keyevent keyevent_t
---@param page menu_t
---@param entry menu.entry_t
---@return boolean?
local function HandleInput(keyevent, page, entry)
	if (entry.input == nil) then return end

	if MENU:PressedKey(keyevent, KEY_ENTER) and not MENU.InputActive then
		if entry.cvar then
			entry.input = entry.cvar.string
		end

		MENU.TextInput = entry.input
		MENU.InputActive = true
		S_StartSound(nil, sfx_menu1, consoleplayer)
		return true
	elseif MENU.InputActive then
		if MENU:PressedKey(keyevent, KEY_ENTER) then
			entry.input = MENU.TextInput
			MENU.InputActive = false
			if entry.cvar then
				COM_BufInsertText(consoleplayer, entry.cvar.name .. " " .. '"' .. entry.input ..  '"')
			end

			if entry.press_action then
				entry.press_action(MENU:GetCurrentPage() --[[@as menu_t]], entry)
			end

			S_StartSound(nil, sfx_menu1, consoleplayer)
			return true
		end

		local keyName = keyevent.name
		local char = MENU:KeyToCharacter(keyevent, MENU.ShiftOn)
		if char then
			MENU.TextInput = MENU.TextInput .. char
		elseif (keyName == "lshift") or (keyName == "rshift") then
			MENU.ShiftOn = true
		elseif (keyName == "backspace") then
			MENU.TextInput = MENU.TextInput:sub(1, -2)
		end
		return true
	end
end

---@param keyevent keyevent_t
---@param page menu_t
---@param entry menu.entry_t
---@return boolean?
local function HandleUpAndDown(keyevent, page, entry)
	local direction = 0
	if MENU:PressedKey(keyevent, KEY_UP) then
		direction = -1
	elseif MENU:PressedKey(keyevent, KEY_DOWN) then
		direction = 1
	end

	if (direction == 0) then return end

	local next_entry = page.entries[MENU.Cursor]
	repeat
		MENU.Cursor = MENU.Cursor + direction
		if not MENU.Cursor then
			MENU.Cursor = #page.entries
		end

		if (MENU.Cursor > #page.entries) then
			MENU.Cursor = 1
		end
		next_entry = page.entries[MENU.Cursor]
	until not next_entry.header and not next_entry.disabled and not next_entry.space
	S_StartSound(nil, sfx_menu1, consoleplayer)
	return true
end

---@param keyevent keyevent_t
---@param page menu_t
---@param entry menu.entry_t
---@return boolean?
local function HandleLeftOrRight(keyevent, page, entry)
	local direction = 0
	if MENU:PressedKey(keyevent, KEY_LEFT) then
		direction = -1
	elseif MENU:PressedKey(keyevent, KEY_RIGHT) then
		direction = 1
	end

	if (direction == 0) then return end

	if (entry.color ~= nil) then
		if (direction > 0) then
			entry.color = M_GetColorAfter(entry.color)
			if (entry.color < 1) then
				entry.color = 1
			end

			while not skincolors[entry.color].accessible do
				entry.color = M_GetColorAfter(entry.color)
				if (entry.color < 1) then
					entry.color = 1
				end
			end

			if entry.change_action then
				entry.change_action(page, entry)
			end
		else
			entry.color = M_GetColorBefore(entry.color)
			if (entry.color < 1) then
				entry.color = M_GetColorBefore(#skincolors - 1)
			end

			while not skincolors[entry.color].accessible do
				entry.color = M_GetColorBefore(entry.color)
				if (entry.color < 1) then
					entry.color = M_GetColorBefore(#skincolors - 1)
				end
			end

			if entry.change_action then
				entry.change_action(page, entry)
			end
		end

		if (entry.cvar ~= nil) then
			COM_BufInsertText(consoleplayer, entry.cvar.name .. ' "' .. skincolors[entry.color].name .. '"')
		end
		S_StartSound(nil, sfx_menu1, consoleplayer)
	elseif (entry.cvar ~= nil) and (entry.input == nil) then
		local amount = (entry.amount == nil) and "1" or entry.amount
		if (direction > 0) then
			COM_BufInsertText(consoleplayer, "add " .. entry.cvar.name .. " " .. amount)
		else
			COM_BufInsertText(consoleplayer, "add " .. entry.cvar.name .. " -" .. amount)
		end

		if entry.change_action then
			entry.change_action(page, entry)
		end
		S_StartSound(nil, sfx_menu1, consoleplayer)
	elseif (entry.range ~= nil) then
		local amount = (entry.amount == nil) and 1 or entry.amount
		entry.value  = entry.value + (amount * direction)
		if (entry.value < entry.range[1]) then
			entry.value = entry.range[2]
		end

		if (entry.value > entry.range[2]) then
			entry.value = entry.range[1]
		end

		if entry.change_action then
			entry.change_action(page, entry)
		end
		S_StartSound(nil, sfx_menu1, consoleplayer)
	elseif (entry.options ~= nil) then
		entry.value  = entry.value + direction
		if (entry.value > #entry.options) then
			entry.value = 1
		end

		if (entry.value <= 0) then
			entry.value = #entry.options
		end

		if entry.change_action then
			entry.change_action(page, entry)
		end
		S_StartSound(nil, sfx_menu1, consoleplayer)
	elseif (entry.player ~= nil) then
		entry.player = entry.player + direction
		if (entry.player >= #players) then
			entry.player = 0
		end

		if (entry.player < 0) then
			entry.player = #players - 1
		end

		while not players[entry.player] do
			entry.player = entry.player + direction
			if (entry.player >= #players) then
				entry.player = 0
			end

			if (entry.player < 0) then
				entry.player = #players - 1
			end
		end

		if entry.change_action then
			entry.change_action(page, entry)
		end
		S_StartSound(nil, sfx_menu1, consoleplayer)
	end
	return true
end

addHook("KeyDown", function(keyevent)
	if not MENU:IsActive() then return end
	if MENU:PressedKey(keyevent, KEY_CONSOLE) then return end

	if MENU:PressedKey(keyevent, KEY_ESC) then
		if MENU.InputActive then
			MENU.InputActive = false
			return true
		end
		MENU:PrevPage()
		return true
	end

	local page = MENU.Current[MENU.Page] --[[@as menu_t]]
	local entry = page.entries[MENU.Cursor]
	if HandleInput(keyevent, page, entry) then return true end
	if page.on_keypress and page.on_keypress(page, keyevent, entry) then return true end
	if HandleUpAndDown(keyevent, page, entry) then return true end
	if HandleLeftOrRight(keyevent, page, entry) then return true end

	if MENU:PressedKey(keyevent, KEY_ENTER) then
		if entry.press_action and entry.press_action(page, entry) then
			S_StartSound(nil, sfx_menu1, consoleplayer)
		end
		return true
	end
	return true
end)

local ITEM_HEIGHT = 8
local HEADER_HEIGHT = 12
local INPUT_HEIGHT = 24
local COLOR_HEIGHT = 28

---@param entry menu.entry_t
local function Spacing(entry)
	if entry.header then return HEADER_HEIGHT end
	if entry.input then return INPUT_HEIGHT end
	if entry.color then return COLOR_HEIGHT end
	return ITEM_HEIGHT
end

---@param entry menu.entry_t
local function Spacing_Offset(entry)
	if entry.y_offset then
		return entry.y_offset
	end
	return 0
end

--- Returns the spacing of the specific item at the given position.
---@param menu menu_t
---@param position number
local function GetSpacingOf(menu, position)
	local item_y = 0
	local item = menu.entries[position]
	if (item ~= nil) then
		item_y = item_y + Spacing(item) + Spacing_Offset(item)
	end
	return item_y
end

--- Returns the spacing of the given item and the ones before the given position.
---@param menu menu_t
---@param position number
local function GetSpacingAt(menu, position)
	local item_y = 0
	for index, item in ipairs(menu.entries) do
		if (index > position) then break end
		item_y = item_y + GetSpacingOf(menu, index);
	end
	return item_y
end

function MENU:DrawColorRamp(v, menu, x, y, w, h, skincolor)
	local color = skincolors[skincolor]
	for index = 0, 15, 1 do
		v.drawFill(x, y + (index * h), w, h, color.ramp[index]);
	end
end

--- Renders the menu as the default SRB2 does
---@param v videolib
---@param menu menu_t
function MENU:DrawStandard(v, menu)
	if not menu.no_background then
		v.fadeScreen(31, 5)
	end

	if menu.header_text then
		local color_flag = menu.header_color or 0
		v.drawString(160, 10, menu.header_text, V_ALLOWLOWERCASE|color_flag, "center")
	end

	local item_y = 0
	local cursor_y = 0
	for index, item in ipairs(menu.entries) do
		local selected = (index == MENU.Cursor)

		if item.y_pos then
			item_y = item.y_pos
		end

		if selected then
			cursor_y = item_y
		end

		if item.drawer then
			item_y = item_y + item.drawer(v, menu, item, menu.x_pos, item_y)
			continue
		end

		if (item.invisible and not selected) or item.space then
			item_y = item_y + Spacing(item) + Spacing_Offset(item)
			continue
		end

		local left_style = item.thintext and "thin" or "left"
		if item.header then
			local color_flag = V_YELLOWMAP
			v.drawString(19, menu.y_pos + item_y, item.text, V_ALLOWLOWERCASE|color_flag, left_style)
			v.drawFill(19, (menu.y_pos + item_y) + 9, 281, 1, 73)
			v.drawFill(300, (menu.y_pos + item_y) + 9, 1, 1, 26)
			v.drawFill(19, (menu.y_pos + item_y) + 10, 281, 1, 26)
			item_y = item_y + HEADER_HEIGHT
			continue
		end

		local width_type = item.thintext and "thin" or "normal"
		local right_style = item.thintext and "thin-right" or "right"
		local selected_flag = selected and V_YELLOWMAP or 0
		local disabled_flag = item.disabled and V_TRANSLUCENT or 0
		local string_flags = disabled_flag|selected_flag
		if (item.text ~= nil) then
			v.drawString(menu.x_pos, menu.y_pos + item_y, item.text, V_ALLOWLOWERCASE|string_flags, left_style)
		end

		if (item.input ~= nil) then
			local boxwidth = 320 - 2 * (menu.x_pos + 5)
			v.drawFill(menu.x_pos, (menu.y_pos + item_y) + 9, boxwidth, 14, 159)

			local text = (MENU.InputActive and selected) and MENU.TextInput or item.input --[[@as string]]
			v.drawString(menu.x_pos + 8, (menu.y_pos + item_y) + 12, text, V_ALLOWLOWERCASE, "left")

			local textWidth = v.stringWidth(text, V_ALLOWLOWERCASE)
			local blinkSpeed = TICRATE / 8
			if MENU.InputActive and selected and (((leveltime / blinkSpeed) % 2) == 0) then -- !!!
				v.drawString(menu.x_pos + 8 + textWidth, (menu.y_pos + item_y) + 12, "_", V_ALLOWLOWERCASE, "left")
			end

			if (item.options ~= nil) then
				local option = item.options[item.value]
				v.drawString(320 - menu.x_pos, (menu.y_pos + item_y), option, V_ALLOWLOWERCASE|string_flags, right_style)

				if selected and not MENU.InputActive then
					v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
					v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				end
			end
		elseif (item.color ~= nil) then
			local charw = 74
			local indexwidth = 8
			local boxwidth = 320 - 2 * (menu.x_pos + 5)
			local numcolors = (282 - charw) / (2 * indexwidth)
			local x = menu.x_pos + (numcolors * indexwidth) + indexwidth
			local basecolor = item.color
			if (item.cvar ~= nil) then
				basecolor = R_GetColorByName(item.cvar.string) or item.color
			end
			self:DrawColorRamp(v, menu, x, (menu.y_pos + item_y) + 10, 36, 1, basecolor)

			local displaycolor = M_GetColorBefore(basecolor)
			if (displaycolor < 1) then
				displaycolor = M_GetColorBefore(#skincolors - 1)
			end

			for index = 0, numcolors, 1 do
				x = x - indexwidth
				while not skincolors[displaycolor].accessible do
					displaycolor = M_GetColorBefore(displaycolor)
					if (displaycolor < 1) then
						displaycolor = M_GetColorBefore(#skincolors - 1)
					end
				end
				self:DrawColorRamp(v, menu, x, (menu.y_pos + item_y) + 10, indexwidth, 1, displaycolor)
				displaycolor = M_GetColorBefore(displaycolor)
				if (displaycolor < 1) then
					displaycolor = M_GetColorBefore(#skincolors - 1)
				end
			end

			x = (numcolors * indexwidth) + charw
			displaycolor = M_GetColorAfter(basecolor)
			if (displaycolor < 1) then
				displaycolor = 1
			end

			for index = 0, numcolors, 1 do
				while not skincolors[displaycolor].accessible do
					displaycolor = M_GetColorAfter(displaycolor)
					if (displaycolor < 1) then
						displaycolor = 1
					end
				end
				self:DrawColorRamp(v, menu, x, (menu.y_pos + item_y) + 10, indexwidth, 1, displaycolor)
				x = x + indexwidth
				displaycolor = M_GetColorAfter(displaycolor)
				if (displaycolor < 1) then
					displaycolor = 1
				end
			end

			local colorname = skincolors[basecolor].name
			v.drawString(320 - menu.x_pos, (menu.y_pos + item_y), colorname, V_ALLOWLOWERCASE|string_flags, right_style)
			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(colorname, 0, width_type)) - ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.cvar ~= nil) then
			v.drawString(320 - menu.x_pos, (menu.y_pos + item_y), item.cvar.string, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(item.cvar.string, 0, width_type)) - ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.range ~= nil) then
			local option = item.value  --[[@as number]]
			v.drawString(320 - menu.x_pos, (menu.y_pos + item_y), option, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.options ~= nil) then
			local option = item.options[item.value]
			v.drawString(320 - menu.x_pos, (menu.y_pos + item_y), option, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), (menu.y_pos + item_y), "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.player ~= nil) then
			local text = players[item.player] and players[item.player].name or "Unknown"
			v.drawString(320 - menu.x_pos, menu.y_pos + item_y, text, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(text, 0, width_type)) - ((leveltime % 9) / 5), menu.y_pos + item_y, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), menu.y_pos + item_y, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		end

		item_y = item_y + Spacing(item) + Spacing_Offset(item)
	end
	v.drawScaled((menu.x_pos - 24) * FU, (menu.y_pos + cursor_y) * FU, FU, v.cachePatch("M_CURSOR"))
end

local scrollareaheight = 88
local scrollareamultiplier = 2
local itemscrollareamultiplier = 1

--- Renders the menu as the default SRB2 with scrolling allowed
---@param v videolib
---@param menu menu_t
function MENU:DrawScroll(v, menu)
	local item_y = 0
	local offset_y = 0
	local cursor_y = 0

	if not menu.no_background then
		v.fadeScreen(31, 5)
	end

	if menu.header_text then
		local color_flag = menu.header_color or 0
		v.drawString(160, 10, menu.header_text, V_ALLOWLOWERCASE|color_flag, "center")
	end

	local bottom_item = #menu.entries
	local arrow_up, arrow_down = false, false
	if ((GetSpacingAt(menu, bottom_item) + menu.y_pos) <= (scrollareaheight * scrollareamultiplier)) then
		arrow_up, arrow_down = true, false
		offset_y = (GetSpacingAt(menu, bottom_item) + menu.y_pos) - (scrollareaheight * scrollareamultiplier)
	elseif (GetSpacingAt(menu, MENU.Cursor) >= scrollareaheight) then
		arrow_up, arrow_down = true, true
		offset_y = GetSpacingAt(menu, MENU.Cursor) - scrollareaheight
	elseif (GetSpacingAt(menu, bottom_item) > scrollareaheight) then
		arrow_up, arrow_down = false, true
		offset_y = 0
	end

	local bottom_item_y_pos = 0
	for index, item in ipairs(menu.entries) do
		if item.y_pos then
			bottom_item_y_pos = item.y_pos * itemscrollareamultiplier
		end

		local item_spacing = 0
		if item.header then
			item_spacing = HEADER_HEIGHT
		else
			item_spacing = (Spacing(item) * itemscrollareamultiplier) + (Spacing_Offset(item) * itemscrollareamultiplier)
		end

		if ((((menu.y_pos + bottom_item_y_pos) - offset_y) + item_spacing) <= (scrollareaheight * scrollareamultiplier)) then
			bottom_item_y_pos = bottom_item_y_pos + item_spacing
			bottom_item = index
		else
			break
		end
	end

	if (bottom_item >= #menu.entries) then
		arrow_up, arrow_down = true, false
		offset_y = (GetSpacingAt(menu, bottom_item) + menu.y_pos) - (scrollareaheight * scrollareamultiplier)
	end

	if arrow_up then
		v.drawString(menu.x_pos - 20, menu.y_pos - ((leveltime % 9) / 5), "\x1A", V_YELLOWMAP)
	end
	if arrow_down then
		v.drawString(menu.x_pos - 20, ((scrollareaheight * scrollareamultiplier)) + ((leveltime % 9) / 5), "\x1B", V_YELLOWMAP)
	end

	for index, item in ipairs(menu.entries) do
		local selected = (index == MENU.Cursor)

		local item_spacing = 0
		if item.header then
			item_spacing = HEADER_HEIGHT
		else
			item_spacing = (Spacing(item) * itemscrollareamultiplier) + (Spacing_Offset(item) * itemscrollareamultiplier)
		end

		if item.y_pos then
			item_y = item.y_pos * itemscrollareamultiplier
		end

		if selected then
			cursor_y = item_y - offset_y
		end

		local string_position = (menu.y_pos + item_y) - offset_y

		local top_position_met = (string_position < menu.y_pos)
		local bottom_position_met = ((string_position + item_spacing) > (scrollareaheight * scrollareamultiplier))
		if (top_position_met or bottom_position_met) then
			item_y = item_y + item_spacing
			continue
		end

		--[[
		if (false) then
			v.drawString(menu.x_pos + 272, 2,               "("..bottom_item..")",                              V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos + 272, 10,               "("..menu.y_pos..")",                               V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos + 272, 18,               "("..(scrollareaheight*scrollareamultiplier)..")",  V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos + 272, 26,               "("..offset_y..")",                                 V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos + 272, 58,              "("..item_y..")",                                   V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos + 272, 70,              "("..offset_y+menu.y_pos..")",                      V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos - 88,  string_position, "["..index.."]",                                    V_ALLOWLOWERCASE, "thin")
			v.drawString(menu.x_pos - 64,  string_position, "("..string_position..")",                          V_ALLOWLOWERCASE, "thin")
		end
		--]]

		if item.drawer then
			item_y = item_y + item.drawer(v, menu, item, menu.x_pos, item_y)
			continue
		end

		if (item.invisible and not selected) or item.space then
			item_y = item_y + item_spacing
			continue
		end

		local left_style = item.thintext and "thin" or "left"
		if item.header then
			local color_flag = V_YELLOWMAP
			v.drawString(19, string_position, item.text, V_ALLOWLOWERCASE|color_flag, left_style)
			v.drawFill(19, string_position + 9, 281, 1, 73);
			v.drawFill(300, string_position + 9, 1, 1, 26);
			v.drawFill(19, string_position + 10, 281, 1, 26);
			item_y = item_y + item_spacing
			continue
		end

		local width_type = item.thintext and "thin" or "normal"
		local right_style = item.thintext and "thin-right" or "right"
		local selected_flag = selected and V_YELLOWMAP or 0
		local disabled_flag = item.disabled and V_TRANSLUCENT or 0
		local string_flags = disabled_flag|selected_flag
		if (item.text ~= nil) then
			v.drawString(menu.x_pos, string_position, item.text, V_ALLOWLOWERCASE|string_flags, left_style)
		end

		if (item.input ~= nil) then
			local boxwidth = 320 - scrollareamultiplier * (menu.x_pos + 5)
			v.drawFill(menu.x_pos, string_position + 9, boxwidth, 14, 159)

			local text = (MENU.InputActive and selected) and MENU.TextInput or item.input  --[[@as string]]
			v.drawString(menu.x_pos + 8, string_position + 12, text, V_ALLOWLOWERCASE, "left")

			local textWidth = v.stringWidth(text, V_ALLOWLOWERCASE)
			local blinkSpeed = TICRATE / 8
			if MENU.InputActive and selected and (((leveltime / blinkSpeed) % 2) == 0) then -- !!!
				v.drawString(menu.x_pos + 8 + textWidth, string_position + 12, "_", V_ALLOWLOWERCASE, "left")
			end

			if (item.options ~= nil) then
				local option = item.options[item.value]
				v.drawString(320 - menu.x_pos, string_position, option, V_ALLOWLOWERCASE|string_flags, right_style)

				if selected and not MENU.InputActive then
					v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
					v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				end
			end
		elseif (item.color ~= nil) then
			local charw = 74
			local indexwidth = 8
			local boxwidth = 320 - scrollareamultiplier * (menu.x_pos + 5)
			local numcolors = (282 - charw) / (scrollareamultiplier * indexwidth)
			local x = menu.x_pos + (numcolors * indexwidth) + indexwidth
			local basecolor = item.color
			if (item.cvar ~= nil) then
				basecolor = R_GetColorByName(item.cvar.string) or item.color
			end
			self:DrawColorRamp(v, menu, x, string_position + 10, 36, 1, basecolor)

			local displaycolor = M_GetColorBefore(basecolor)
			if (displaycolor < 1) then
				displaycolor = M_GetColorBefore(#skincolors - 1)
			end

			for index = 0, numcolors, 1 do
				x = x - indexwidth
				while not skincolors[displaycolor].accessible do
					displaycolor = M_GetColorBefore(displaycolor)
					if (displaycolor < 1) then
						displaycolor = M_GetColorBefore(#skincolors - 1)
					end
				end
				self:DrawColorRamp(v, menu, x, string_position + 10, indexwidth, 1, displaycolor)
				displaycolor = M_GetColorBefore(displaycolor)
				if (displaycolor < 1) then
					displaycolor = M_GetColorBefore(#skincolors - 1)
				end
			end

			x = (numcolors * indexwidth) + charw
			displaycolor = M_GetColorAfter(basecolor)
			if (displaycolor < 1) then
				displaycolor = 1
			end

			for index = 0, numcolors, 1 do
				while not skincolors[displaycolor].accessible do
					displaycolor = M_GetColorAfter(displaycolor)
					if (displaycolor < 1) then
						displaycolor = 1
					end
				end
				self:DrawColorRamp(v, menu, x, string_position + 10, indexwidth, 1, displaycolor)
				x = x + indexwidth
				displaycolor = M_GetColorAfter(displaycolor)
				if (displaycolor < 1) then
					displaycolor = 1
				end
			end

			local colorname = skincolors[basecolor].name
			v.drawString(320 - menu.x_pos, string_position, colorname, V_ALLOWLOWERCASE|string_flags, right_style)
			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(colorname, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.cvar ~= nil) then
			v.drawString(320 - menu.x_pos, string_position, item.cvar.string, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(item.cvar.string, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.range ~= nil) then
			local option = item.value  --[[@as number]]
			v.drawString(320 - menu.x_pos, string_position, option, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.options ~= nil) then
			local option = item.options[item.value]
			v.drawString(320 - menu.x_pos, string_position, option, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(option, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		elseif (item.player ~= nil) then
			local text = players[item.player] and players[item.player].name or "Unknown"
			v.drawString(320 - menu.x_pos, string_position, text, V_ALLOWLOWERCASE|string_flags, right_style)

			if selected then
				v.drawString((((320 - menu.x_pos) - 10) - v.stringWidth(text, 0, width_type)) - ((leveltime % 9) / 5), string_position, "\x1C", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
				v.drawString(((320 - menu.x_pos) + 2) + ((leveltime % 9) / 5), string_position, "\x1D", V_YELLOWMAP|V_ALLOWLOWERCASE|string_flags)
			end
		end

		item_y = item_y + item_spacing
	end
	v.drawScaled((menu.x_pos - 24) * FU, (menu.y_pos + cursor_y) * FU, FU, v.cachePatch("M_CURSOR"))
end

---@param v videolib
local function RenderMenu(v)
	if not MENU:IsActive() then return end

	local page = MENU:GetCurrentPage()
	if not page then return end

	if page.drawer then
		page.drawer(v, page)
		return
	end

	if page.scroll then
		MENU:DrawScroll(v, page)
		return
	end
	MENU:DrawStandard(v, page)
end

---@param v videolib
addHook("HUD", function (v) RenderMenu(v) end, "game")
addHook("HUD", function (v) RenderMenu(v) end, "intermission")