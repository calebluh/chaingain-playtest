-- main.lua
package.path = package.path .. ";src/?.lua;src/?/init.lua;?.lua;?/init.lua"
math.clamp = math.clamp or function(val, min, max)
    return math.max(min, math.min(max, val))
end

_G.GAME_VERSION = "0.9.0-beta"
_G.DEV_MODE = false

local StateManager = require("src.states.state_manager")
local StateMenu = require("src.states.state_menu")
local AssetManager = require("src.engine.asset_manager")
local SoundManager = require("src.engine.sound_manager")
local FxManager = require("src.engine.fx_manager")
local SaveManager = require("src.engine.save_manager")
local SteamManager = require("src.engine.steam_manager")
local Loc = require("src.engine.loc_manager")
local BotRunner = require("src.engine.bot_runner")

-- ---- Virtual Resolution ---------------------------------------------------
-- Every state draws into a 960x540 logical space. The window can be any
-- size; we scale uniformly and letterbox, and rasterize fonts at the real
-- pixel scale so text stays crisp at 1080p / 1440p / 4K.
local BASE_W, BASE_H = 960, 540
local Screen = { scale = 1, offsetX = 0, offsetY = 0, canvas = nil, font = nil }
_G.Screen = Screen

local crtShader
local time = 0

local shakeIntensity = 0
local shakeDuration = 0
local shakeTimer = 0
local hitStopTimer = 0

local function rebuildScreen()
    local winW, winH = love.graphics.getDimensions()
    local s = math.max(0.25, math.min(winW / BASE_W, winH / BASE_H))
    Screen.scale = s
    Screen.offsetX = math.floor((winW - BASE_W * s) / 2 + 0.5)
    Screen.offsetY = math.floor((winH - BASE_H * s) / 2 + 0.5)
    _G.RENDER_SCALE = s

    local cw = math.max(1, math.floor(BASE_W * s + 0.5))
    local ch = math.max(1, math.floor(BASE_H * s + 0.5))
    if Screen.canvas then pcall(function() Screen.canvas:release() end) end
    local ok, c = pcall(love.graphics.newCanvas, cw, ch)
    Screen.canvas = (ok and c) or nil

    -- Default UI font rasterized at the current pixel scale (12 logical px).
    local okF, f = pcall(love.graphics.newFont, 12, "normal", s)
    if okF and f then
        Screen.font = f
        love.graphics.setFont(f)
    end
    if AssetManager.invalidateFonts then AssetManager.invalidateFonts() end
end

local function toLogical(x, y)
    return (x - Screen.offsetX) / Screen.scale, (y - Screen.offsetY) / Screen.scale
end

function _G.applyWindowMode(fullscreen)
    if not love.window then return end
    fullscreen = fullscreen and true or false
    local isFs = love.window.getFullscreen()
    if fullscreen and not isFs then
        pcall(love.window.setFullscreen, true, "desktop")
    elseif (not fullscreen) and isFs then
        pcall(love.window.setFullscreen, false)
    end
    pcall(love.window.setVSync, (_G.CONFIG_VSYNC ~= false) and 1 or 0)
    rebuildScreen()
end

local function pickInitialWindowSize()
    -- Largest 16:9 window that fits comfortably on the desktop.
    local ok, dw, dh = pcall(love.window.getDesktopDimensions)
    if not ok or not dw then return end
    local s = math.min((dw * 0.82) / BASE_W, (dh * 0.82) / BASE_H)
    local w = math.max(BASE_W, math.floor(BASE_W * s))
    local h = math.max(BASE_H, math.floor(BASE_H * s))
    local curW, curH = love.graphics.getDimensions()
    if math.abs(w - curW) > 8 or math.abs(h - curH) > 8 then
        pcall(love.window.setMode, w, h, {
            resizable = true, minwidth = BASE_W, minheight = BASE_H,
            vsync = (_G.CONFIG_VSYNC ~= false) and 1 or 0, centered = true
        })
    end
end

function love.load(arg)
    if arg then
        for i = 1, #arg do
            local a = tostring(arg[i])
            if a == "--dev" or a == "dev" then _G.DEV_MODE = true end
        end
    end

    love.window.setTitle("Chain Gain")
    if love.filesystem.getInfo("assets/icon.png") then
        local ok, iconData = pcall(love.image.newImageData, "assets/icon.png")
        if ok and iconData then pcall(love.window.setIcon, iconData) end
    end

    love.graphics.setDefaultFilter("linear", "linear")
    love.graphics.setBackgroundColor(0, 0, 0, 1)
    love.keyboard.setTextInput(false)
    love.keyboard.setKeyRepeat(true)
    math.randomseed(os.time())

    AssetManager.init()
    SoundManager.init()
    FxManager.init()
    SaveManager.init()
    Loc.init("en")

    -- Window mode from saved settings
    if _G.CONFIG_FULLSCREEN then
        _G.applyWindowMode(true)
    else
        pickInitialWindowSize()
        _G.applyWindowMode(false)
    end

    local isHeadless = false
    if arg then
        for i = 1, #arg do
            if tostring(arg[i]):find("headless") then isHeadless = true end
        end
    end
    if isHeadless then
        require("src.engine.headless_matrix").run()
        love.event.quit()
        return
    end

    if love.filesystem.getInfo("src/shaders/crt_shader.glsl") then
        local ok, shaderCode = pcall(love.filesystem.read, "src/shaders/crt_shader.glsl")
        if ok and shaderCode then
            local shaderOk, compiledShader = pcall(love.graphics.newShader, shaderCode)
            if shaderOk then crtShader = compiledShader end
        end
    end

    -- All hover/click code reads love.mouse.getPosition(); map it into logical space once here.
    local rawGetPosition = love.mouse.getPosition
    love.mouse.getPosition = function()
        local mx, my = rawGetPosition()
        return toLogical(mx, my)
    end

    StateManager.init(StateMenu)
end

function love.resize(w, h)
    rebuildScreen()
end

function _G.triggerScreenShake(intensity, duration)
    shakeIntensity = (intensity or 10) * (_G.CONFIG_SCREENSHAKE or 1.0)
    shakeDuration = duration or 0.4
    shakeTimer = duration or 0.4
end

function _G.triggerHitStop(duration)
    hitStopTimer = duration or 0.1
end

function love.update(dt)
    dt = math.min(dt, 1 / 15) -- never let a hitch teleport animations
    time = time + dt
    if crtShader then
        if crtShader:hasUniform("time") then crtShader:send("time", time) end
        if crtShader:hasUniform("screen_size") then
            local cw, ch = BASE_W, BASE_H
            if Screen.canvas then cw, ch = Screen.canvas:getDimensions() end
            crtShader:send("screen_size", { cw, ch })
        end
        if crtShader:hasUniform("shake_intensity") then
            local currentShake = 0
            if shakeTimer > 0 and shakeDuration > 0 then
                currentShake = shakeIntensity * (shakeTimer / shakeDuration)
            end
            crtShader:send("shake_intensity", currentShake)
        end
    end

    if shakeTimer > 0 then shakeTimer = shakeTimer - dt end

    if hitStopTimer > 0 then
        hitStopTimer = hitStopTimer - dt
        return -- freeze game logic for impact
    end

    SteamManager.update()
    FxManager.update(dt)
    if _G.DEV_MODE then BotRunner.updateVisualAutoPlay(dt) end
    StateManager.update(dt)
end

function love.draw()
    if Screen.font then love.graphics.setFont(Screen.font) end
    love.graphics.setColor(1, 1, 1, 1)

    if Screen.canvas then
        love.graphics.setCanvas(Screen.canvas)
        love.graphics.clear(0.06, 0.08, 0.12, 1)
    end

    love.graphics.push()
    if Screen.canvas then
        love.graphics.scale(Screen.scale, Screen.scale)
    else
        love.graphics.translate(Screen.offsetX, Screen.offsetY)
        love.graphics.scale(Screen.scale, Screen.scale)
    end

    if shakeTimer > 0 and shakeDuration > 0 then
        local currentShake = shakeIntensity * (shakeTimer / shakeDuration)
        love.graphics.translate((math.random() * 2 - 1) * currentShake, (math.random() * 2 - 1) * currentShake)
    end

    StateManager.draw()
    FxManager.draw()

    if _G.DEV_MODE and BotRunner.visualAutoPlay then
        love.graphics.setColor(1, 0.2, 0.2, 0.85)
        love.graphics.rectangle("fill", 300, 10, 360, 30, 6, 6)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf("[DEV] VISUAL AUTO-PLAYTEST MODE [F9]", 300, 18, 360, "center")
    end

    love.graphics.pop()

    if Screen.canvas then
        love.graphics.setCanvas()
        love.graphics.clear(0, 0, 0, 1) -- letterbox bars
        love.graphics.setColor(1, 1, 1, 1)
        if _G.CONFIG_ENABLE_CRT and crtShader then love.graphics.setShader(crtShader) end
        love.graphics.draw(Screen.canvas, Screen.offsetX, Screen.offsetY)
        love.graphics.setShader()
    end

    if _G.CONFIG_SHOW_FPS then
        love.graphics.setColor(0, 1, 0.4, 0.95)
        love.graphics.print("FPS: " .. love.timer.getFPS(), 10, 8)
    end
end

function love.focus(f)
    if _G.CONFIG_MUTE_ON_FOCUS_LOST then
        love.audio.setVolume(f and 1.0 or 0.0)
    end
end

local function toggleFullscreen()
    _G.CONFIG_FULLSCREEN = not _G.CONFIG_FULLSCREEN
    _G.applyWindowMode(_G.CONFIG_FULLSCREEN)
    if SaveManager.data and SaveManager.data.settings then
        SaveManager.data.settings.fullscreen = _G.CONFIG_FULLSCREEN
        SaveManager.save()
    end
end

function love.keypressed(key)
    if key == "f11" or (key == "return" and (love.keyboard.isDown("lalt") or love.keyboard.isDown("ralt"))) then
        toggleFullscreen()
        return
    end
    if _G.DEV_MODE and key == "f9" then
        BotRunner.visualAutoPlay = not BotRunner.visualAutoPlay
        SoundManager.playSFX("coin")
        return
    end
    StateManager.keypressed(key)
end

function love.textinput(t)
    StateManager.textinput(t)
end

function love.mousepressed(x, y, button, istouch, presses)
    local lx, ly = toLogical(x, y)
    StateManager.mousepressed(lx, ly, button, istouch, presses)
end

function love.mousereleased(x, y, button, istouch, presses)
    local lx, ly = toLogical(x, y)
    StateManager.mousereleased(lx, ly, button, istouch, presses)
end

function love.touchpressed(id, x, y, dx, dy, pressure)
    local lx, ly = toLogical(x, y)
    StateManager.mousepressed(lx, ly, 1, true, 1)
end

function love.touchreleased(id, x, y, dx, dy, pressure)
    local lx, ly = toLogical(x, y)
    StateManager.mousereleased(lx, ly, 1, true, 1)
end

function love.wheelmoved(x, y)
    StateManager.wheelmoved(x, y)
end

function love.gamepadpressed(joystick, button)
    if button == "dpleft" then StateManager.keypressed("left")
    elseif button == "dpright" then StateManager.keypressed("right")
    elseif button == "dpup" then StateManager.keypressed("up")
    elseif button == "dpdown" then StateManager.keypressed("down")
    elseif button == "a" then StateManager.keypressed("return")
    elseif button == "b" then StateManager.keypressed("escape")
    elseif button == "x" then StateManager.keypressed("1")
    elseif button == "y" then StateManager.keypressed("q")
    elseif button == "start" then StateManager.keypressed("escape")
    end
end

function love.quit()
    pcall(SaveManager.save)
    SteamManager.shutdown()
end

return love
