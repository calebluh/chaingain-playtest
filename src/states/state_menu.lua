-- src/states/state_menu.lua
local StateManager = require("src.states.state_manager")
local SoundManager = require("src.engine.sound_manager")
local SaveManager = require("src.engine.save_manager")
local GameStateData = require("src.engine.game_state")
local DeckManager = require("src.engine.deck_manager")
local Loc = require("src.engine.loc_manager")
local AssetManager = require("src.engine.asset_manager")

local StateMenu = {}

local C_SLATE_CONTAINER = {0.129, 0.149, 0.192} -- #212631
local C_NEON_BORDER = {0.0, 0.76, 1.0} -- #00C3FF
local C_BLUE = {0.0, 0.58, 1.0} -- #0094FF
local C_AMBER = {1.0, 0.6, 0.0} -- #FF9900
local C_RED = {1.0, 0.3, 0.3} -- #FF4D4D
local C_GREEN = {0.18, 0.72, 0.45} -- #2EB872
local C_CYAN = {0.0, 0.76, 1.0} -- #00C3FF
local C_GOLD = {1.0, 0.84, 0.0}

local function checkHover(x, y, w, h)
    local mx, my = love.mouse.getPosition()
    return mx >= x and mx <= (x + w) and my >= y and my <= (y + h)
end

local function drawShadowText(text, x, y, r, g, b, scale, align, limit)
    scale = scale or 1
    love.graphics.setColor(0, 0, 0, 0.95)
    if align and limit then
        love.graphics.printf(text, x + 1, y + 1, limit / scale, align, 0, scale, scale)
    else
        love.graphics.print(text, x + 1, y + 1, 0, scale, scale)
    end
    
    love.graphics.setColor(r or 1, g or 1, b or 1, 1)
    if align and limit then
        love.graphics.printf(text, x, y, limit / scale, align, 0, scale, scale)
    else
        love.graphics.print(text, x, y, 0, scale, scale)
    end
end

local function drawChunkyPillButton(btn, isSelected)
    local hover = checkHover(btn.x, btn.y, btn.w, btn.h) or isSelected

    if hover and not btn.wasHovered then
        SoundManager.playSFX("click", 1.1)
    end
    btn.wasHovered = hover

    local drawX, drawY, drawW, drawH = btn.x, btn.y, btn.w, btn.h
    local txtScale = 1.05

    if hover then
        drawX = drawX - math.floor(btn.w * 0.025)
        drawY = drawY - math.floor(btn.h * 0.025)
        drawW = math.floor(drawW * 1.05)
        drawH = math.floor(drawH * 1.05)
        txtScale = 1.1
    end

    -- Auto-fit long labels
    local font = love.graphics.getFont()
    local textW = font:getWidth(btn.name) * txtScale
    if textW > drawW - 10 then
        txtScale = txtScale * ((drawW - 10) / textW)
    end

    love.graphics.setColor(0.06, 0.08, 0.12, 1)
    love.graphics.rectangle("fill", drawX, drawY + 4, drawW, drawH, 8, 8)

    love.graphics.setColor(btn.color)
    love.graphics.rectangle("fill", drawX, drawY, drawW, drawH, 8, 8)

    love.graphics.setColor(1, 1, 1, 0.15)
    love.graphics.rectangle("fill", drawX, drawY, drawW, drawH * 0.4, 8, 8)

    if isSelected then
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.setLineWidth(2)
        love.graphics.rectangle("line", drawX - 2, drawY - 2, drawW + 4, drawH + 4, 9, 9)
        love.graphics.setLineWidth(1)
    end

    drawShadowText(btn.name, drawX, drawY + (drawH/2) - 8, 1, 1, 1, txtScale, "center", drawW)
end

function StateMenu:enter()
    self.time = 0
    self.activeModal = nil
    self.hasSaveRun = SaveManager.hasActiveRun()
    self.modalBackBtn = {id="MODAL_BACK", name="BACK", color=C_RED, x=420, y=430, w=120, h=38, wasHovered = false}
    
    self:rebuildButtons()
    SoundManager.playMusic("menu_theme")
end

function StateMenu:rebuildButtons()
    local defs = {}
    if self.hasSaveRun then
        table.insert(defs, { id = "CONTINUE", name = "CONTINUE", color = C_GOLD })
    end
    table.insert(defs, { id = "PLAY", name = Loc.get("PLAY_NOW"), color = C_BLUE })
    table.insert(defs, { id = "CAREER", name = Loc.get("MYPLAYER"), color = C_BLUE })
    table.insert(defs, { id = "COLLECTION", name = "GALLERY", color = C_GREEN })
    table.insert(defs, { id = "HOF", name = "TROPHIES", color = C_GOLD })
    table.insert(defs, { id = "OPTIONS", name = Loc.get("OPTIONS"), color = C_CYAN })
    table.insert(defs, { id = "QUIT", name = "QUIT", color = C_RED })

    local n = #defs
    local gap = 10
    local totalW = 920
    local w = math.floor((totalW - gap * (n - 1)) / n)
    self.buttons = {}
    for i, d in ipairs(defs) do
        d.x = 20 + (i - 1) * (w + gap)
        d.y = 440
        d.w = w
        d.h = 50
        d.wasHovered = false
        table.insert(self.buttons, d)
    end
    self.selectedBtn = math.min(self.selectedBtn or 1, #self.buttons)
end

function StateMenu:exit()
end

function StateMenu:update(dt)
    self.time = self.time + dt
end

function StateMenu:draw()
    love.graphics.setColor(0.06, 0.08, 0.12)
    love.graphics.rectangle("fill", 0, 0, 960, 540)
    
    local glowPulse = (math.sin(self.time * 2.0) + 1) * 0.05 + 0.12
    love.graphics.setColor(0.0, 0.58, 1.0, glowPulse)
    love.graphics.circle("fill", 150, 100, 180)
    love.graphics.setColor(1.0, 0.84, 0.0, glowPulse * 0.8)
    love.graphics.circle("fill", 810, 100, 180)
    
    love.graphics.push()
    love.graphics.translate(480, 270)
    love.graphics.rotate(math.sin(self.time * 0.15) * 0.03)
    love.graphics.translate(-480, -270)
    
    love.graphics.setColor(0.12, 0.18, 0.25, 0.3)
    for i=0, 20 do
        local yPos = (i * 40 + self.time * 15) % 600
        love.graphics.line(0, yPos, 960, yPos)
    end
    love.graphics.pop()

    local logoImage = AssetManager.getImage("ui/ui_logo.png") or AssetManager.getImage("ui_logo.png") or AssetManager.getImage("assets/ui_logo.png")
    if logoImage then
        local logoW = 560
        local scale = logoW / logoImage:getWidth()
        local logoH = logoImage:getHeight() * scale
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(logoImage, 480 - logoW / 2, 38, 0, scale, scale)
    else
        drawShadowText("CHAIN GAIN", 480 - 260, 82, 1, 1, 1, 4.0, "center", 520)
        drawShadowText("CHAIN GAIN", 480 - 258, 80, 0.0, 0.76, 1.0, 4.0, "center", 520)
    end

    local hs = SaveManager.data.highScoreYards or 0
    local td = SaveManager.data.totalTouchdowns or 0
    local rings = SaveManager.data.superBowlRings or 0
    drawShadowText(string.format("BEST DRIVE: %d YDS   |   CAREER TDS: %d   |   RINGS: %d", hs, td, rings), 480 - 300, 340, 0.8, 0.8, 0.8, 1.0, "center", 600)
    if self.hasSaveRun then
        drawShadowText("A run is in progress - press CONTINUE to pick it up where you left off.", 480 - 300, 365, 1.0, 0.84, 0.0, 0.85, "center", 600)
    end

    -- Keyboard / gamepad hint + version tag
    drawShadowText("Arrow keys + ENTER to navigate   |   F11 toggles fullscreen", 20, 512, 0.5, 0.55, 0.65, 0.75)
    drawShadowText("v" .. tostring(_G.GAME_VERSION or "dev"), 0, 512, 0.5, 0.55, 0.65, 0.75, "right", 940)

    local mx, my = love.mouse.getPosition()
    for i, btn in ipairs(self.buttons) do
        if checkHover(btn.x, btn.y, btn.w, btn.h) then self.selectedBtn = i end
    end
    for i, btn in ipairs(self.buttons) do
        drawChunkyPillButton(btn, i == self.selectedBtn and not checkHover(btn.x, btn.y, btn.w, btn.h))
    end
end

function StateMenu:activate(id)
    SoundManager.playSFX("click")
    if id == "PROFILE" then
        local nextIdx = (SaveManager.activeProfileIndex % 5) + 1
        SaveManager.switchProfile(nextIdx)
        self.hasSaveRun = SaveManager.hasActiveRun()
        self:rebuildButtons()
    elseif id == "CONTINUE" then
        local ok = SaveManager.loadActiveRunIntoState(GameStateData)
        if ok then
            if GameStateData.inShop then
                local StateShop = require("src.states.state_shop")
                StateManager.switch(StateShop)
            else
                DeckManager.drawHand()
                local StateGame = require("src.states.state_game")
                StateManager.switch(StateGame)
            end
        else
            SaveManager.clearActiveRun()
            self.hasSaveRun = false
            self:rebuildButtons()
        end
    elseif id == "OPTIONS" then
        local PauseOverlay = require("src.ui.pause_overlay")
        StateManager.openOverlay(PauseOverlay)
    elseif id == "COLLECTION" then
        local StateCollections = require("src.states.state_collections")
        StateManager.switch(StateCollections)
    elseif id == "HOF" then
        local StateHallOfFame = require("src.states.state_hall_of_fame")
        StateManager.switch(StateHallOfFame)
    elseif id == "PLAY" then
        local StateModeSelect = require("src.states.state_mode_select")
        StateManager.switch(StateModeSelect)
    elseif id == "CAREER" then
        local StateMyPlayer = require("src.states.state_myplayer")
        StateManager.switch(StateMyPlayer)
    elseif id == "QUIT" then
        love.event.quit()
    end
end

function StateMenu:mousepressed(x, y, button, istouch, presses)
    if button == 1 then
        for _, btn in ipairs(self.buttons) do
            if checkHover(btn.x, btn.y, btn.w, btn.h) then
                self:activate(btn.id)
                return
            end
        end
    end
end

function StateMenu:keypressed(key)
    if key == "escape" then
        local PauseOverlay = require("src.ui.pause_overlay")
        StateManager.openOverlay(PauseOverlay)
    elseif key == "left" or key == "a" then
        self.selectedBtn = ((self.selectedBtn or 1) - 2) % #self.buttons + 1
        SoundManager.playSFX("click", 1.1)
    elseif key == "right" or key == "d" or key == "tab" then
        self.selectedBtn = (self.selectedBtn or 1) % #self.buttons + 1
        SoundManager.playSFX("click", 1.1)
    elseif key == "return" or key == "space" or key == "kpenter" then
        local btn = self.buttons[self.selectedBtn or 1]
        if btn then self:activate(btn.id) end
    end
end

return StateMenu
