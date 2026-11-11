-- Window rules wiki https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- Generic floating position
hl.window_rule({ match = { float = true }, center = true, persistent_size = true })

-- Picture-in-Picture
hl.window_rule({
    match             = { title = "^([Pp]icture[-\\s]?[Ii]n[-\\s]?[Pp]icture)(.*)$" },
    float             = true,
    keep_aspect_ratio = true,
    size              = { "max(monitor_w, monitor_h)*0.25", "min(monitor_w, monitor_h)*0.25" },
    pin               = true,
})

-- Gaming
local gamingApps = "^(steam_app.*|gamescope)$"
local gamingWorkspace = "name:gaming"

-- VoiceAttack (Steam appid 583010; VoiceAttack 2 is 3046550) is a desktop app
-- rather than a game, so it is excluded from the gaming rules below and given its
-- own rules instead.
local voiceAttackApp    = "^(steam_app_(583010|3046550))$"
local notVoiceAttackApp = "negative:" .. voiceAttackApp

-- VoiceAttack: floating on workspace 5, including its dialogs and tooltips.
-- Declared before the gaming rules so it wins the workspace assignment.
hl.window_rule({
    match            = { class = voiceAttackApp },
    workspace        = "5",
    float            = true,
    decorate         = true,
    fullscreen       = false,
    fullscreen_state = 0,
    content          = "none",
})

hl.window_rule({ match = { content = "game" }, workspace = gamingWorkspace, idle_inhibit = "focus" })
hl.window_rule({ match = { xdg_tag = "^(.*game.*)$" }, workspace = gamingWorkspace, fullscreen_state = 2, content = "game", sync_fullscreen = true })
hl.window_rule({ match = { class = gamingApps, initial_class = notVoiceAttackApp }, workspace = gamingWorkspace })
hl.window_rule({ match = { class = "^(steam)$", title = "^(Friends List)$" }, float = true })
hl.window_rule({ match = { class = "^(steam)$", title = "^(Launching\\.{3})$" }, float = true, center = true, workspace = gamingWorkspace })
hl.window_rule({
    match = {
        class         = gamingApps,
        title         = "^(.+)$",
        initial_title = "negative:^(.*\\\\home\\\\.*)$",
        initial_class = notVoiceAttackApp,
    },
    content          = "game",
    decorate         = false,
    fullscreen_state = 2,
    size             = { "monitor_w", "monitor_h" },
    sync_fullscreen  = true,
    confine_pointer = true
})
hl.window_rule({
    match = {
        class         = "^(steam_app.*)$",
        initial_class = notVoiceAttackApp,
        initial_title = "^$",
    },
    center           = true,
    float            = true,
    fullscreen       = false,
    fullscreen_state = 0,
    workspace        = gamingWorkspace,
    idle_inhibit     = "always"
})

-- Hold notifications while a game has focus. Keeping top layers under fullscreen
-- windows (misc.lua) only covers fullscreen games; a windowed one still gets
-- toasts mapped over it. The marker file records that this handler was the one
-- to enable Do Not Disturb, so a DND that was already on is left alone, and it
-- lives outside Lua so a config reload mid-game cannot strand DND on.
local dndMarker  = '"$XDG_RUNTIME_DIR/hypr-game-dnd"'
local dndAcquire = 'test "$(noctalia msg notification-dnd-status)" = off && noctalia msg notification-dnd-set on && touch ' .. dndMarker
local dndRelease = 'test -e ' .. dndMarker .. ' && rm ' .. dndMarker .. ' && noctalia msg notification-dnd-set off'
local gameFocused = nil
local function holdNotifications(gaming)
    if gaming == gameFocused then return end
    gameFocused = gaming
    hl.exec_cmd(gaming and dndAcquire or dndRelease)
end
-- The focused window is queried rather than taken from the event: when a window
-- closes onto an empty workspace, window.active still reports the closed one.
-- `closing` is the window on its way out, which is still focused at that point.
local function syncNotificationHold(closing)
    local active = hl.get_active_window()
    local gaming = active ~= nil and active.content_type == "game"
    holdNotifications(gaming and (closing == nil or active.address ~= closing.address))
end
hl.on("window.active", function() syncNotificationHold() end)
hl.on("window.close", function(window) syncNotificationHold(window) end)
hl.on("workspace.active", function() syncNotificationHold() end)

-- Apps
hl.window_rule({ match = { class = "^(.*\\.exe)$", float = true }, monitor = PRIMARY_MONITOR, center = true, fullscreen_state = 0 })
hl.window_rule({ match = { class = "^(.*[Ll]auncher.*)$" }, float = true, monitor = PRIMARY_MONITOR })
hl.window_rule({ match = { class = "^(vesktop|discord)$" }, monitor = PRIMARY_MONITOR })
hl.window_rule({ match = { class = "^(.*[Cc]alc.*)$" }, float = true, size = { "max(monitor_w, monitor_h)*0.17", "min(monitor_w, monitor_h)*0.43" } })
hl.window_rule({ match = { class = "^(org\\.kde\\.keditfiletype)$" }, float = true })
hl.window_rule({ match = { class = "^(org\\.kde\\.ark)$" }, size = { "max(monitor_w, monitor_h)*0.40", "min(monitor_w, monitor_h)*0.40" } })
hl.window_rule({ match = { class = "^(.*satty.*)$", title = "^(Satty)$" }, min_size = { "max(monitor_w, monitor_h)*0.35", "min(monitor_w, monitor_h)*0.35" }, float = true })
hl.window_rule({ match = { class = "^(dev\\.)?(noctalia\\.Noctalia(\\.Settings)?)$" }, float = true, size = { "monitor_w*0.70", "monitor_h*0.70" } })
hl.window_rule({
    match = {
        class = "^(org\\.kde\\.dolphin)$",
        title = "negative:^(Moving.*|Create New.*|Extract.*|Compress.*|Copying.*|Progress.*|Configure.*|Properties.*|Choose\\sApplication.*)$",
    },
    float = true,
    size = { "max(monitor_w, monitor_h)*0.50", "min(monitor_w, monitor_h)*0.55" },
    move = {
        "max(20, min(cursor_x - (window_w*0.50), monitor_w - window_w + 20))", -- X axis clamping
        "max(20, min(cursor_y - 50, monitor_h - window_h + 20))" -- Y axis clamping
    },
})

-- Opacity Overrides
local terminals = "^(kitty|ghostty|[Kk]onsole|Alacritty|gnome-terminal|xfce[0-9]?-terminal)$"

hl.window_rule({ match = { class = "^(firefox|zen)$" }, opacity = "1.0 override", idle_inhibit = "fullscreen", scrolling_width = 0.8 })
hl.window_rule({ match = { class = terminals }, opacity = "1.0 override", scrolling_width = 0.333 }) -- Override opacity in favor of terminal settings for opacity. If your terminal doesn't support transparency, you can remove this rule.
hl.window_rule({ match = { class = "^(mpv|org.kde.haruna|.*plex.*|org\\.kde\\.gwenview|.*vlc.*)$" }, opacity = "1.0 override" })

-- Float Utility Windows
local floatApps = {
    { class = "^(kvantummanager|qt[56]ct|nwg-look)$" },
    { class = "^(org.pulseaudio.pavucontrol|blueman-manager|nm-applet|nm-connection-editor)$" },
    { title = "^(Winetricks.*|Protontricks.*)$" },
}
for _, m in ipairs(floatApps) do hl.window_rule({ match = m, float = true }) end

-- Float Common Modals
local modalMatches = {
    { title = "^(Open|Authentication Required|Add Folder to Workspace|Choose Files|Save As|Confirm to replace files|File Operation Progress)$" },
    { initial_title = "^(Open File)$" },
    { class = "^([Xx]dg-desktop-portal-gtk)$" },
    { title = "^(File Upload|Choose wallpaper|Library)(.*)$" },
    { class = "^(.*dialog.*)$" },
    { title = "^(.*dialog.*)$" },
    { class = "^(hyprland-share-picker)$"},
}
for _, m in ipairs(modalMatches) do hl.window_rule({ match = m, float = true }) end

-- Ignore maximize requests from all apps. You'll probably like this.
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Todoist belongs to the coding-reference workspace; its width is set from an
-- event handler in workspaces.lua.
hl.window_rule({ match = { class = "^(todoist)$" }, workspace = "4", scrolling_width = 0.2 })

-- Communication scratchpad: four tiled windows on MONITOR2, toggled with SUPER + comma.
local commsApps = {
    "^(com\\.rtosta\\.zapzap)$",
    "^(org\\.telegram\\.desktop)$",
    "^(com\\.fastmail\\.Fastmail)$",
    "^(signal.*)$",
}
for _, class in ipairs(commsApps) do
    hl.window_rule({
        match            = { class = class },
        workspace        = "special:communication silent",
        no_initial_focus = true,
    })
end
