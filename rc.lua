-- If LuaRocks is installed, make sure that packages installed through it are
-- found (e.g. lgi). If LuaRocks is not installed, do nothing.
os.execute("export QT_QPA_PLATFORMTHEME=qt5ct")
pcall(require, "luarocks.loader")

-- Standard awesome library
local gears = require("gears")
local awful = require("awful")
require("awful.autofocus")
-- Widget and layout library
local wibox = require("wibox")
-- Theme handling library
local beautiful = require("beautiful")
-- Notification library
local naughty = require("naughty")
local menubar = require("menubar")
local hotkeys_popup = require("awful.hotkeys_popup")
-- Enable hotkeys help widget for VIM and other apps
-- when client with a matching name is opened:
require("awful.hotkeys_popup.keys")

-- {{{ Error handling
-- Check if awesome encountered an error during startup and fell back to
-- another config (This code will only ever execute for the fallback config)
if awesome.startup_errors then
    naughty.notify({ preset = naughty.config.presets.critical,
                     title = "Oops, there were errors during startup!",
                     text = awesome.startup_errors })
end

-- Handle runtime errors after startup
do
    local in_error = false
    awesome.connect_signal("debug::error", function (err)
        -- Make sure we don't go into an endless error loop
        if in_error then return end
        in_error = true

        naughty.notify({ preset = naughty.config.presets.critical,
                         title = "Oops, an error happened!",
                         text = tostring(err) })
        in_error = false
    end)
end
-- }}}

-- {{{ Variable definitions
-- Themes define colours, icons, font and wallpapers.
beautiful.init(gears.filesystem.get_configuration_dir() .. "themes/default/theme.lua")

-- This is used later as the default terminal and editor to run.
terminal = "st -f 'Dejavu Sans Mono:pixelsize=15'"
editor = os.getenv("EDITOR") or "micro"
editor_cmd = terminal .. " -e " .. editor

-- Startup Sound
awful.spawn.with_shell("mpv --no-video --really-quiet ~/.config/awesome/sounds/startup.mp3")

-- USB Sound
awful.spawn.with_shell("~/.config/awesome/usb-sounds.sh")



-- Default modkey.
-- Usually, Mod4 is the key with a logo between Control and Alt.
-- If you do not like this or do not have such a key,
-- I suggest you to remap Mod4 to another key using xmodmap or other tools.
-- However, you can use another modifier like Mod1, but it may interact with others.
modkey = "Mod4"
altkey = "Mod1"


-- Window list by workspace

local app_order = {}

local function add_client(c)
    if c.type ~= "normal" or c.skip_taskbar then
        return
    end

    for _, tag in ipairs(c:tags()) do
        app_order[tag] = app_order[tag] or {}

        local exists = false

        for _, existing in ipairs(app_order[tag]) do
            if existing == c then
                exists = true
                break
            end
        end

        if not exists then
            table.insert(app_order[tag], c)
        end
    end
end

local function remove_client(c)
    for _, list in pairs(app_order) do
        for i = #list, 1, -1 do
            if list[i] == c then
                table.remove(list, i)
            end
        end
    end
end

-- Opened windows
for _, c in ipairs(client.get()) do
    add_client(c)
end

-- New windows
client.connect_signal("manage", add_client)

-- Closing of windows
client.connect_signal("unmanage", remove_client)

-- Changing of workspace
client.connect_signal("property::tags", function(c)
    remove_client(c)
    add_client(c)
end)

-- Focus on current windows
local function focus_app(index)
    local tag = awful.screen.focused().selected_tag

    if not tag then
        return
    end

    local list = app_order[tag]
    local c = list and list[index]

    if c and c.valid then
        c.minimized = false
        c:jump_to()
    end
end

-- Table of layouts to cover with awful.layout.inc, order matters.
awful.layout.layouts = {
    awful.layout.suit.floating,
   -- awful.layout.suit.tile,
   -- awful.layout.suit.tile.left,
   -- awful.layout.suit.tile.bottom,
   -- awful.layout.suit.tile.top,
   -- awful.layout.suit.fair,
   -- awful.layout.suit.fair.horizontal,
   -- awful.layout.suit.spiral,
   -- awful.layout.suit.spiral.dwindle,
   -- awful.layout.suit.max,
   -- awful.layout.suit.max.fullscreen,
   -- awful.layout.suit.magnifier,
   -- awful.layout.suit.corner.nw,
    -- awful.layout.suit.corner.ne,
    -- awful.layout.suit.corner.sw,
    -- awful.layout.suit.corner.se,
}
-- }}}

-- {{{ Menu
-- Create a launcher widget and a main menu
myawesomemenu = {
   { "hotkeys", function() hotkeys_popup.show_help(nil, awful.screen.focused()) end },
   { "manual", terminal .. " -e man awesome" },
   { "restart", awesome.restart },
   { "quit", function() awesome.quit() end },
}

mysecondmenu = {

 { "config", editor_cmd .. " " .. awesome.conffile },
 { "xinitrc", editor_cmd .. " " .. os.getenv("HOME") .. "/.xinitrc" },
 { "zshrc", editor_cmd .. " " .. os.getenv("HOME") .. "/.zshrc" },
	
}

mythirdmenu = {

 {"terminal", terminal },
 {"pcmanfm", "pcmanfm"},
 {"firefox" , "firefox"}

}

mymainmenu = awful.menu({ items = { 
                                    { "awesome", myawesomemenu, "/home/chris/Cofre/Desktop/LStuff/Sigils/StarUpsideDown-19.jpg" },
                                    { "edit", mysecondmenu },
                                    { "apps", mythirdmenu }
                                  }
                        })

mylauncher = awful.widget.launcher({ image = "/home/chris/Cofre/Desktop/LStuff/Sigils/Star-19.jpg",
                                     menu = mymainmenu })

-- Menubar configuration
menubar.utils.terminal = terminal -- Set the terminal for applications that require it
-- }}}

-- Keyboard map indicator and switcher
mykeyboardlayout = awful.widget.keyboardlayout()

-- Status popup

local popup_volume = wibox.widget.textbox("Carregando...")
local popup_clock = wibox.widget.textclock("%H:%M:%S")
local popup_clock_nosecond = wibox.widget.textclock("%H:%M")
local popup_date = wibox.widget.textclock("%A, %d/%m/%Y")
local popup_keyboard = awful.widget.keyboardlayout()
local popup_workspaces = wibox.widget.textbox()


-- Volume in real time
gears.timer {
    timeout = 1,
    autostart = true,
    call_now = true,
    callback = function()
        awful.spawn.easy_async_with_shell(
            "wpctl get-volume @DEFAULT_AUDIO_SINK@",
            function(stdout)
                local volume = stdout:match("Volume: ([%d%.]+)")
                local muted = stdout:match("%[MUTED%]")

                if volume then
                    local percentage = math.floor(tonumber(volume) * 100)
                    popup_volume.text = muted
                        and percentage .. "% (Mudo)"
                        or percentage .. "%"
                end
            end
        )
    end
}

-- Popup
local status_popup = awful.popup {
    visible = false,
    ontop = true,
    width = 410,
    height = 190,

    bg = "black",
    fg = "#eeeeee",
    border_width = 1,
    border_color = "#000000",

    placement = function(c)
        awful.placement.top_right(c, {
            margins = {
                top = 35,
                right = 20
            }
        })
    end,

    widget = {
        {
            {
                markup = "<span foreground='#FF0000' font='DejaVu Sans Mono 10'>SYSTEM</span>",
                widget = wibox.widget.textbox
            },

            {
                {
                    {
                        text = "HOUR:",
                        widget = wibox.widget.textbox
                    },
                    popup_clock_nosecond,
                    layout = wibox.layout.fixed.horizontal,
                    spacing = 12
                },

                {
                    {
                        text = "DATA:",
                        widget = wibox.widget.textbox
                    },
                    popup_date,
                    layout = wibox.layout.fixed.horizontal,
                    spacing = 12
                },

                {
                    {
                        text = "VOLUME:",
                        widget = wibox.widget.textbox
                    },
                    popup_volume,
                    layout = wibox.layout.fixed.horizontal,
                    spacing = 12
                },

                {
                    {
                        text = "LAYOUT:",
                        widget = wibox.widget.textbox
                    },
                    popup_keyboard,
                    layout = wibox.layout.fixed.horizontal,
                    spacing = 12
                },

                {
                    {
                        text = "AREAS:",
                        widget = wibox.widget.textbox
                    },
                    popup_workspaces,
                    layout = wibox.layout.fixed.horizontal,
                    spacing = 12
                },

                layout = wibox.layout.fixed.vertical,
                spacing = 10
            },

            layout = wibox.layout.fixed.vertical,
            spacing = 16
        },

        margins = 16,
        widget = wibox.container.margin
    }
}

-- Close by LMB
status_popup:buttons(gears.table.join(
    awful.button({}, 1, function()
        status_popup.visible = false
    end)
))

-- Dinamic list 
local function update_popup_workspaces()
    local s = awful.screen.focused()

    if not s then
        return
    end

    local workspaces = {}

    for _, tag in ipairs(s.tags) do
        local apps = app_order[tag] or {}
        local count = 0

        for _, c in ipairs(apps) do
            if c.valid and c.type == "normal" and not c.skip_taskbar then
                count = count + 1
            end
        end

        local marker = tag.selected and ">" or " "
        table.insert(workspaces, tag.name .. marker .. " " .. count)
    end

    popup_workspaces.text = table.concat(workspaces, "\n")
end

-- Update periodically to keep track of selection, tag creation/removal, and windows.
gears.timer {
    timeout = 0.5,
    autostart = true,
    call_now = true,
    callback = update_popup_workspaces
}


-- {{{ Wibar
-- Create a textclock widget
mytextclock = wibox.widget.textclock("| " .. "%H:%M" .. " ")

-- Create a wibox for each screen and add it
local taglist_buttons = gears.table.join(
                    awful.button({ }, 1, function(t) t:view_only() end),
                    awful.button({ modkey }, 1, function(t)
                                              if client.focus then
                                                  client.focus:move_to_tag(t)
                                              end
                                          end),
                    awful.button({ }, 3, awful.tag.viewtoggle),
                    awful.button({ modkey }, 3, function(t)
                                              if client.focus then
                                                  client.focus:toggle_tag(t)
                                              end
                                          end),
                    awful.button({ }, 4, function(t) awful.tag.viewnext(t.screen) end),
                    awful.button({ }, 5, function(t) awful.tag.viewprev(t.screen) end)
                )

local tasklist_buttons = gears.table.join(
                     awful.button({ }, 1, function (c)
                                              if c == client.focus then
                                                  c.minimized = true
                                              else
                                                  c:emit_signal(
                                                      "request::activate",
                                                      "tasklist",
                                                      {raise = true}
                                                  )
                                              end
                                          end),
                     awful.button({ }, 3, function()
                                              awful.menu.client_list({ theme = { width = 250 } })
                                          end),
                     awful.button({ }, 4, function ()
                                              awful.client.focus.byidx(1)
                                          end),
                     awful.button({ }, 5, function ()
                                              awful.client.focus.byidx(-1)
                                          end))

local function set_wallpaper(s)
    -- Wallpaper
    -- if beautiful.wallpaper then
    --    local wallpaper = beautiful.wallpaper
    --    -- If wallpaper is a function, call it with the screen
    --    if type(wallpaper) == "function" then
    --        wallpaper = wallpaper(s)
    --    end
    --    gears.wallpaper.maximized(wallpaper, s, true)
    -- end
end

-- Re-set wallpaper when a screen's geometry changes (e.g. different resolution)
screen.connect_signal("property::geometry", set_wallpaper)

awful.screen.connect_for_each_screen(function(s)
    -- Wallpaper
    set_wallpaper(s)

    -- Volume
    s.myvolume = wibox.widget.textbox()
    
        gears.timer {
            timeout = 1,
            autostart = true,
            call_now = true,
            callback = function()
                awful.spawn.easy_async_with_shell(
                    "wpctl get-volume @DEFAULT_AUDIO_SINK@",
                    function(stdout)
                        local volume = stdout:match("Volume: ([%d%.]+)")
                        if volume then
                            s.myvolume.text =
                                math.floor(tonumber(volume) * 100) .. "%"
                        end
                    end
                )
            end
        }
    

    -- Each screen has its own tag table.
--    awful.tag({ "ל","ו","ש","י","פ","י","ר"}, s, awful.layout.layouts[1])
    awful.tag({ "ל", "ו", "ש", "י" }, s, awful.layout.layouts[1])

    -- Create a promptbox for each screen
    s.mypromptbox = awful.widget.prompt()
    -- Create an imagebox widget which will contain an icon indicating which layout we're using.
    -- We need one layoutbox per screen.
    s.mylayoutbox = awful.widget.layoutbox(s)
    s.mylayoutbox:buttons(gears.table.join(
                           awful.button({ }, 1, function () awful.layout.inc( 1) end),
                           awful.button({ }, 3, function () awful.layout.inc(-1) end),
                           awful.button({ }, 4, function () awful.layout.inc( 1) end),
                           awful.button({ }, 5, function () awful.layout.inc(-1) end)))
    -- Create a taglist widget
    s.mytaglist = awful.widget.taglist {
        screen  = s,
        filter  = awful.widget.taglist.filter.all,
        buttons = taglist_buttons
    }

    -- Create a tasklist widget
    s.mytasklist = awful.widget.tasklist {
        screen  = s,
        filter  = awful.widget.tasklist.filter.currenttags,
        buttons = tasklist_buttons
    }

    -- Create the wibox
    s.mywibox = awful.wibar({ 

     position = "top", 
     height = 20,
     bg = "#000000",
     fg = "#FFFFFF", 

    })

    -- Add widgets to the wibox
    s.mywibox:setup {
        layout = wibox.layout.align.horizontal,
        { -- Left widgets
            layout = wibox.layout.fixed.horizontal,
            wibox.widget.textbox(" "),
            mylauncher,
            wibox.widget.textbox(" | "),
            s.mytaglist,
            wibox.widget.textbox(" | "),
            s.mypromptbox,
        },
        s.mytasklist, -- Middle widget
        { -- Right widgets
            layout = wibox.layout.fixed.horizontal,
            wibox.widget.textbox(" |"),
            mykeyboardlayout,
            wibox.widget.textbox("| "),
            s.myvolume,
            wibox.widget.textbox(" "),
            wibox.widget.systray(),
            mytextclock,
        },
    }
 s.mywibox.visible = false
end)
-- }}}


-- {{{ Mouse bindings
root.buttons(gears.table.join(
    awful.button({ }, 3, function () mymainmenu:toggle() end),
    awful.button({ }, 4, awful.tag.viewnext),
    awful.button({ }, 5, awful.tag.viewprev)
))
-- }}}

-- Move mouse between monitors
local function move_mouse_to_monitor(direction)
    local current = mouse.screen

    if not current then return end

    local current_geo = current.geometry
    local current_x = current_geo.x + current_geo.width / 2

    local target = nil
    local closest_distance = math.huge

    for s in screen do
        if s ~= current then
            local geo = s.geometry
            local center_x = geo.x + geo.width / 2

            local valid_direction =
                (direction == "right" and center_x > current_x) or
                (direction == "left" and center_x < current_x)

            if valid_direction then
                local distance = math.abs(center_x - current_x)

                if distance < closest_distance then
                    closest_distance = distance
                    target = s
                end
            end
        end
    end

    if target then
        local geo = target.geometry

        mouse.coords({
            x = geo.x + geo.width / 2,
            y = geo.y + geo.height / 2
        })
    end
end

-- {{{ Key bindings
globalkeys = gears.table.join(

    -- Move mouse between monitors
    awful.key({ "Shift", altkey }, "Right", function()
     move_mouse_to_monitor("right")
    end, {description = "mouse to right monitor", group = "mouse"}),

    awful.key({ "Shift", altkey }, "Left", function()
     move_mouse_to_monitor("left")
    end, {description = "mouse to left monitor", group = "mouse"}),

    -- Mouse buttons
   
    awful.key({ "Mod5" }, "Up", 
     function()
      awful.spawn("xdotool mousemove_relative -- 0 -10")
     end),

    awful.key({ "Mod5" }, "Down", 
     function()
      awful.spawn("xdotool mousemove_relative -- 0 10")
     end),

    awful.key({ "Mod5" }, "Left", 
     function()
      awful.spawn("xdotool mousemove_relative -- -10 0")
     end),

    awful.key({ "Mod5" }, "Right", 
     function()
      awful.spawn("xdotool mousemove_relative -- 10 0")
     end),

    -- Left MButton
    awful.key({ "Mod5" }, "Return",
     function()
      awful.spawn("xdotool click 1")
     end),
     
    awful.key({ "Mod4", "Shift" }, "F5", function()
     awful.spawn.with_shell("wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%-")
    end, {description = "lower the volume in 1%", group = "volume"}),

    awful.key({ "Mod4", "Shift" }, "F8", function()
     awful.spawn.with_shell("wpctl set-volume @DEFAULT_AUDIO_SINK@ 1%+")
    end, {description = "increase the volume in 1%", group = "volume"}),

    awful.key({}, "Print", function()
     awful.spawn("sh -c 'maim ~/Imagens/Screenshots/-$(date '+%Y-%m-%d-%H-%M-%S').png'")   
    end),

    awful.key({ "Mod4" }, "a", function()
     awful.spawn("rofi -show drun")
    end),
   
    awful.key({ modkey,           }, "s",      hotkeys_popup.show_help,
              {description="show help", group="awesome"}),
    awful.key({ modkey }, "BackSpace", function()
     status_popup.visible = not status_popup.visible
    end, {description = "toggle status popup", group = "awesome"}),

    awful.key({ modkey }, "F1", function()
     for s in screen do
        s.mywibox.visible = not s.mywibox.visible
     end
    end, {description = "toggle wibar", group = "awesome"}),

    awful.key({ modkey,           }, "Left",   awful.tag.viewprev,
              {description = "view previous", group = "tag"}),
    awful.key({ modkey,           }, "Right",  awful.tag.viewnext,
              {description = "view next", group = "tag"}),
    awful.key({ modkey,           }, "Escape", awful.tag.history.restore,
              {description = "go back", group = "tag"}),

    awful.key({ modkey,           }, "j",
        function ()
            awful.client.focus.byidx( 1)
        end,
        {description = "focus next by index", group = "client"}
    ),
    awful.key({ modkey,           }, "k",
        function ()
            awful.client.focus.byidx(-1)
        end,
        {description = "focus previous by index", group = "client"}
    ),
    awful.key({ modkey,           }, "w", function () mymainmenu:show() end,
              {description = "show main menu", group = "awesome"}),

    -- Layout manipulation
    awful.key({ modkey, "Shift"   }, "j", function () awful.client.swap.byidx(  1)    end,
              {description = "swap with next client by index", group = "client"}),
    awful.key({ modkey, "Shift"   }, "k", function () awful.client.swap.byidx( -1)    end,
              {description = "swap with previous client by index", group = "client"}),
    awful.key({ modkey, "Control" }, "j", function () awful.screen.focus_relative( 1) end,
              {description = "focus the next screen", group = "screen"}),
    awful.key({ modkey, "Control" }, "k", function () awful.screen.focus_relative(-1) end,
              {description = "focus the previous screen", group = "screen"}),
    awful.key({ modkey,           }, "u", awful.client.urgent.jumpto,
              {description = "jump to urgent client", group = "client"}),
    awful.key({ modkey,           }, "Tab",
        function ()
            awful.client.focus.history.previous()
            if client.focus then
                client.focus:raise()
            end
        end,
        {description = "go back", group = "client"}),

    -- Standard program
    awful.key({ modkey,           }, "Return", function () awful.spawn(terminal) end,
              {description = "open a terminal", group = "launcher"}),
    awful.key({ modkey, "Control" }, "r", awesome.restart,
              {description = "reload awesome", group = "awesome"}),
    awful.key({ modkey, "Shift"   }, "q", awesome.quit,
              {description = "quit awesome", group = "awesome"}),

    awful.key({ modkey,           }, "l",     function () awful.tag.incmwfact( 0.05)          end,
              {description = "increase master width factor", group = "layout"}),
    awful.key({ modkey,           }, "h",     function () awful.tag.incmwfact(-0.05)          end,
              {description = "decrease master width factor", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "h",     function () awful.tag.incnmaster( 1, nil, true) end,
              {description = "increase the number of master clients", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "l",     function () awful.tag.incnmaster(-1, nil, true) end,
              {description = "decrease the number of master clients", group = "layout"}),
    awful.key({ modkey, "Control" }, "h",     function () awful.tag.incncol( 1, nil, true)    end,
              {description = "increase the number of columns", group = "layout"}),
    awful.key({ modkey, "Control" }, "l",     function () awful.tag.incncol(-1, nil, true)    end,
              {description = "decrease the number of columns", group = "layout"}),
    awful.key({ modkey,           }, "space", function () awful.layout.inc( 1)                end,
              {description = "select next", group = "layout"}),
    awful.key({ modkey, "Shift"   }, "space", function () awful.layout.inc(-1)                end,
              {description = "select previous", group = "layout"}),

    awful.key({ modkey, "Shift" }, "n",
              function ()
                  local c = awful.client.restore()
                  -- Focus restored client
                  if c then
                    c:emit_signal(
                        "request::activate", "key.unminimize", {raise = true}
                    )
                  end
              end,
              {description = "restore minimized", group = "client"}),

    -- Prompt
    awful.key({ modkey },            "r",     function () awful.screen.focused().mypromptbox:run() end,
              {description = "run prompt", group = "launcher"}),

    awful.key({ modkey }, "x",
              function ()
                  awful.prompt.run {
                    prompt       = "Run Lua code: ",
                    textbox      = awful.screen.focused().mypromptbox.widget,
                    exe_callback = awful.util.eval,
                    history_path = awful.util.get_cache_dir() .. "/history_eval"
                  }
              end,
              {description = "lua execute prompt", group = "awesome"}),
    -- Menubar
    awful.key({ modkey }, "p", function() menubar.show() end,
              {description = "show the menubar", group = "launcher"})
)

clientkeys = gears.table.join(
    awful.key({ modkey,           }, "f",
        function (c)
            c.fullscreen = not c.fullscreen
            c:raise()
        end,
        {description = "toggle fullscreen", group = "client"}),

    awful.key({ modkey, "Shift" }, "Up",
     function(c) c:relative_move(0, -20, 0, 0)
    end),

    awful.key({ modkey, "Shift" }, "Down",
     function(c) c:relative_move(0, 20, 0, 0)
    end),

    awful.key({ modkey, "Shift" }, "Left",
     function(c) c:relative_move(-20, 0, 0, 0)
    end), 

    awful.key({ modkey, "Shift" }, "Right",
     function(c) c:relative_move(20, 0, 0, 0)
    end),

    awful.key({ modkey, "Control" }, "Up",
     function(c) c:relative_move(0, 0, 0, -20)
    end),

    awful.key({ modkey, "Control" }, "Down",
     function(c) c:relative_move(0, 0, 0, 20)
    end),

    awful.key({ modkey, "Control" }, "Left",
     function(c) c:relative_move(0, 0, -20, 0)
    end),

    awful.key({ modkey, "Control" }, "Right",
     function(c) c:relative_move(0, 0, 20, 0)
    end),


    awful.key({ modkey, "Shift" }, "c",      function (c) c:kill()                         end,
              {description = "close", group = "client"}),
    awful.key({ modkey, "Control" }, "space",  awful.client.floating.toggle                     ,
              {description = "toggle floating", group = "client"}),
    awful.key({ modkey, "Control" }, "Return", function (c) c:swap(awful.client.getmaster()) end,
              {description = "move to master", group = "client"}),
    awful.key({ modkey,           }, "o",      function (c) c:move_to_screen()               end,
              {description = "move to screen", group = "client"}),
    awful.key({ modkey,           }, "t",      function (c) c.ontop = not c.ontop            end,
              {description = "toggle keep on top", group = "client"}),
    awful.key({ modkey,           }, "n",
        function (c)
            -- The client currently has the input focus, so it cannot be
            -- minimized, since minimized clients can't have the focus.
            c.minimized = true
        end ,
        {description = "minimize", group = "client"}),
    awful.key({ modkey,           }, "m",
        function (c)
            c.maximized = not c.maximized
            c:raise()
        end ,
        {description = "(un)maximize", group = "client"}),
    awful.key({ modkey, "Control" }, "m",
        function (c)
            c.maximized_vertical = not c.maximized_vertical
            c:raise()
        end ,
        {description = "(un)maximize vertically", group = "client"}),
    awful.key({ modkey, "Shift"   }, "m",
        function (c)
            c.maximized_horizontal = not c.maximized_horizontal
            c:raise()
        end ,
        {description = "(un)maximize horizontally", group = "client"})
)

-- Bind all key numbers to tags.
-- Be careful: we use keycodes to make it work on any keyboard layout.
-- This should map on the top row of your keyboard, usually 1 to 9.
for i = 1, 9 do
    globalkeys = gears.table.join(globalkeys,
        -- View tag only.
        awful.key({ modkey }, "#" .. i + 9,
                  function ()
                        local screen = awful.screen.focused()
                        local tag = screen.tags[i]
                        if tag then
                           tag:view_only()
                        end
                  end,
                  {description = "view tag #"..i, group = "tag"}),
        -- Toggle tag display.
        awful.key({ modkey, "Control" }, "#" .. i + 9,
                  function ()
                      local screen = awful.screen.focused()
                      local tag = screen.tags[i]
                      if tag then
                         awful.tag.viewtoggle(tag)
                      end
                  end,
                  {description = "toggle tag #" .. i, group = "tag"}),
        -- Move client to tag.
        awful.key({ modkey, "Shift" }, "#" .. i + 9,
                  function ()
                      if client.focus then
                          local tag = client.focus.screen.tags[i]
                          if tag then
                              client.focus:move_to_tag(tag)
                          end
                     end
                  end,
                  {description = "move focused client to tag #"..i, group = "tag"}),
        -- Toggle tag on focused client.
        awful.key({ modkey, "Control", "Shift" }, "#" .. i + 9,
                  function ()
                      if client.focus then
                          local tag = client.focus.screen.tags[i]
                          if tag then
                              client.focus:toggle_tag(tag)
                          end
                      end
                  end,
                  {description = "toggle focused client on tag #" .. i, group = "tag"})
    )
end

clientbuttons = gears.table.join(
    awful.button({ }, 1, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
    end),
    awful.button({ modkey }, 1, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
        awful.mouse.client.move(c)
    end),
    awful.button({ modkey }, 3, function (c)
        c:emit_signal("request::activate", "mouse_click", {raise = true})
        awful.mouse.client.resize(c)
    end)
)

-- ATALHOS DINÂMICOS

for i = 1, 9 do
    local index = i

    globalkeys = gears.table.join(
        globalkeys,

        awful.key({ "Shift", altkey }, "#" .. (index + 9),
            function()
                focus_app(index)
            end,
            {
                description = "focus window " .. index,
                group = "client"
            }
        )
    )
end


-- Set keys
root.keys(globalkeys)
-- }}}

-- {{{ Rules
-- Rules to apply to new clients (through the "manage" signal).
awful.rules.rules = {
    -- All clients will match this rule.
    { rule = { },
      properties = { border_width = beautiful.border_width,
                     border_color = beautiful.border_normal,
                     focus = awful.client.focus.filter,
                     raise = true,
                     keys = clientkeys,
                     buttons = clientbuttons,
                     screen = awful.screen.preferred,
                     placement = awful.placement.no_overlap+awful.placement.no_offscreen
     }
    },

    -- Floating clients.
    { rule_any = {
        instance = {
          "DTA",  -- Firefox addon DownThemAll.
          "copyq",  -- Includes session name in class.
          "pinentry",
        },
        class = {
          "Arandr",
          "Blueman-manager",
          "Gpick",
          "Kruler",
          "MessageWin",  -- kalarm.
          "Sxiv",
          "Tor Browser", -- Needs a fixed window size to avoid fingerprinting by screen size.
          "Wpa_gui",
          "veromix",
          "xtightvncviewer"},

        -- Note that the name property shown in xprop might be set slightly after creation of the client
        -- and the name shown there might not match defined rules here.
        name = {
          "Event Tester",  -- xev.
        },
        role = {
          "AlarmWindow",  -- Thunderbird's calendar.
          "ConfigManager",  -- Thunderbird's about:config.
          "pop-up",       -- e.g. Google Chrome's (detached) Developer Tools.
        }
      }, properties = { floating = true }},

    -- Add titlebars to normal clients and dialogs
    --{ rule_any = {type = { "normal", "dialog" }
      --}, properties = { titlebars_enabled = true }
    --},

    -- Set Firefox to always map on the tag named "2" on screen 1.
    -- { rule = { class = "Firefox" },
    --   properties = { screen = 1, tag = "2" } },
}
-- }}}

-- {{{ Signals
-- Signal function to execute when a new client appears.
client.connect_signal("manage", function (c)
    -- Set the windows at the slave,
    -- i.e. put it at the end of others instead of setting it master.
    -- if not awesome.startup then awful.client.setslave(c) end

    if awesome.startup
      and not c.size_hints.user_position
      and not c.size_hints.program_position then
        -- Prevent clients from being unreachable after screen count changes.
        awful.placement.no_offscreen(c)
    end
end)

-- Add a titlebar if titlebars_enabled is set to true in the rules.
client.connect_signal("request::titlebars", function(c)
    -- buttons for the titlebar
    local buttons = gears.table.join(
        awful.button({ }, 1, function()
            c:emit_signal("request::activate", "titlebar", {raise = true})
            awful.mouse.client.move(c)
        end),
        awful.button({ }, 3, function()
            c:emit_signal("request::activate", "titlebar", {raise = true})
            awful.mouse.client.resize(c)
        end)
    )

    awful.titlebar(c) : setup {
        { -- Left
            awful.titlebar.widget.iconwidget(c),
            buttons = buttons,
            layout  = wibox.layout.fixed.horizontal
        },
        { -- Middle
            { -- Title
                align  = "center",
                widget = awful.titlebar.widget.titlewidget(c)
            },
            buttons = buttons,
            layout  = wibox.layout.flex.horizontal
        },
        { -- Right
--            awful.titlebar.widget.floatingbutton (c),
--            awful.titlebar.widget.maximizedbutton(c),
    --        awful.titlebar.widget.stickybutton   (c),
      --      awful.titlebar.widget.ontopbutton    (c),
            awful.titlebar.widget.closebutton    (c),
            layout = wibox.layout.fixed.horizontal()
        },
        layout = wibox.layout.align.horizontal
    }
end)

-- Enable sloppy focus, so that focus follows mouse.
client.connect_signal("mouse::enter", function(c)
    c:emit_signal("request::activate", "mouse_enter", {raise = false})
end)

client.connect_signal("focus", function(c) c.border_color = beautiful.border_focus end)
client.connect_signal("unfocus", function(c) c.border_color = beautiful.border_normal end)
-- }}}

