-- conf.lua
function love.conf(t)
    t.identity = "ChainGain"
    t.version = "11.5"
    t.console = false          -- never ship with the debug console window

    t.window.title = "Chain Gain"
    t.window.width = 1280
    t.window.height = 720
    t.window.minwidth = 960
    t.window.minheight = 540
    t.window.resizable = true
    t.window.vsync = 1
    t.window.msaa = 0

    -- Unused modules (keeps startup lean)
    t.modules.physics = false
    t.modules.video = false
end

-- Global Configs: Chalkboard Arcadia (CRT default OFF for maximum crispness)
_G.CONFIG_ENABLE_CRT = false
