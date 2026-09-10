-- src/engine/asset_manager.lua
local AssetManager = {}

local images = {}
local fontCache = {}

local function buildAssetCandidates(relativePath)
    local normalized = (relativePath or ""):gsub("\\", "/")
    normalized = normalized:gsub("^%./+", "")
    normalized = normalized:gsub("^/+", "")

    if normalized == "" then
        return {}
    end

    local candidates = {}
    local seen = {}

    local function addCandidate(path)
        if not path or seen[path] then
            return
        end
        seen[path] = true
        table.insert(candidates, path)
    end

    local normalizedNoExt = normalized:gsub("%.png$", "")

    addCandidate(normalized)
    addCandidate("assets/2x/" .. normalized)
    addCandidate("assets/1x/" .. normalized)
    addCandidate("assets/images/" .. normalized)
    addCandidate("assets/images/2x/" .. normalized)
    addCandidate("assets/" .. normalized)

    if normalizedNoExt:match("^ui/") then
        addCandidate("assets/images/" .. normalizedNoExt:gsub("^ui/", ""))
        addCandidate("assets/images/ui/" .. normalizedNoExt:gsub("^ui/", "") .. ".png")
    end

    if normalized:match("^cards/") or normalizedNoExt:match("^cards/") then
        addCandidate("assets/images/cards/" .. normalized:gsub("^cards/", ""))
        addCandidate("assets/images/cards/" .. normalizedNoExt:gsub("^cards/", "") .. ".png")
    end

    if normalized:match("^players/") or normalizedNoExt:match("^players/") then
        addCandidate("assets/images/players/" .. normalized:gsub("^players/", ""))
        addCandidate("assets/images/players/" .. normalizedNoExt:gsub("^players/", "") .. ".png")
    end

    if normalized:match("^blinds/") or normalizedNoExt:match("^blinds/") then
        addCandidate("assets/images/blinds/" .. normalized:gsub("^blinds/", ""))
        addCandidate("assets/images/blinds/" .. normalizedNoExt:gsub("^blinds/", "") .. ".png")
    end

    if normalized:match("^ui/") or normalizedNoExt:match("^ui/") then
        addCandidate("assets/images/ui/" .. normalized:gsub("^ui/", ""))
        addCandidate("assets/images/ui/" .. normalizedNoExt:gsub("^ui/", "") .. ".png")
    end

    if normalized:match("^sprites/") or normalizedNoExt:match("^sprites/") then
        addCandidate("assets/sprites/" .. normalized:gsub("^sprites/", ""))
        addCandidate("assets/sprites/" .. normalizedNoExt:gsub("^sprites/", "") .. ".png")
    end

    if not normalized:match("^images/") and not normalized:match("^cards/") and not normalized:match("^blinds/") and not normalized:match("^players/") and not normalized:match("^ui/") and not normalized:match("^sprites/") then
        addCandidate("assets/sprites/" .. normalized)
        addCandidate("assets/images/" .. normalized)
        addCandidate("assets/" .. normalized)
        addCandidate("assets/images/cards/" .. normalized)
        addCandidate("assets/images/players/" .. normalized)
        addCandidate("assets/images/blinds/" .. normalized)
        addCandidate("assets/images/ui/" .. normalized)
    end

    return candidates
end

function AssetManager.init()
    images = {}
    fontCache = {}
    
    -- Dynamically generate modular player layers at runtime
    AssetManager.initModularPlayer()
end

function AssetManager.initModularPlayer()
    -- Replaced by dynamic shader rendering in drawModularPlayer to prevent massive game freeze on start
end

function AssetManager.getImage(relativePath, filterMode)
    -- Cache key includes filter mode so "linear" and "nearest" versions don't collide
    local cacheKey = relativePath .. (filterMode and (":" .. filterMode) or "")
    if images[cacheKey] ~= nil then
        return images[cacheKey]
    end

    local candidatePaths = buildAssetCandidates(relativePath)
    for _, fullPath in ipairs(candidatePaths) do
        if love.filesystem and love.filesystem.getInfo and love.filesystem.getInfo(fullPath) then
            local ok, img = pcall(love.graphics.newImage, fullPath)
            if ok and img then
                local f = filterMode or "nearest"
                img:setFilter(f, f)
                images[cacheKey] = img
                return img
            end
        end
    end

    images[cacheKey] = false
    return false
end

-- Fonts are rasterized at the window's render scale so they stay crisp when the
-- 960x540 logical canvas is upscaled. main.lua calls invalidateFonts() on resize.
function AssetManager.getFont(size)
    size = size or 14
    local scale = _G.RENDER_SCALE or 1
    local key = size .. ":" .. tostring(scale)
    if fontCache[key] then
        return fontCache[key]
    end
    local ok, font = pcall(love.graphics.newFont, size, "normal", scale)
    if not ok or not font then font = love.graphics.newFont(size) end
    fontCache[key] = font
    return font
end

function AssetManager.invalidateFonts()
    fontCache = {}
end

function AssetManager.drawPlayCardArt(x, y, w, h, playName, playType)
    love.graphics.push()
    love.graphics.translate(x, y)
    
    local relPath = "cards/card_" .. string.lower(string.gsub(playName, "%s+", "_")) .. ".png"
    local img = AssetManager.getImage(relPath)
    
    if img then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, 0, 0, 0, w / img:getWidth(), h / img:getHeight())
    else
        -- HD Balatro-Style Chalkboard Grid Base
        love.graphics.setColor(0.05, 0.12, 0.08, 0.95)
        love.graphics.rectangle("fill", 0, 0, w, h, 6, 6)
        
        -- Chalkboard Grid Lines
        love.graphics.setColor(0.18, 0.35, 0.22, 0.4)
        love.graphics.setLineWidth(1)
        for lx = 15, w - 15, 18 do
            love.graphics.line(lx, 6, lx, h - 6)
        end
        for ly = 15, h - 15, 18 do
            love.graphics.line(6, ly, w - 6, ly)
        end
        
        -- Line of Scrimmage Hash
        love.graphics.setColor(0.1, 0.45, 0.8, 0.6)
        love.graphics.rectangle("fill", 8, h - 22, w - 16, 2)
        
        -- Vector Play Diagram with Neon Halos
        if playType == "Run" then
            -- Outer Glow
            love.graphics.setColor(0.18, 0.72, 0.45, 0.3)
            love.graphics.setLineWidth(5)
            love.graphics.line(w/2, h - 20, w/2, h/2 + 5, w/2 + 25, h/2 - 25)
            -- Main Route Line
            love.graphics.setColor(0.18, 0.72, 0.45, 1.0)
            love.graphics.setLineWidth(3)
            love.graphics.line(w/2, h - 20, w/2, h/2 + 5, w/2 + 25, h/2 - 25)
            love.graphics.polygon("fill", w/2 + 25, h/2 - 25, w/2 + 16, h/2 - 23, w/2 + 22, h/2 - 16)
        elseif playType == "Short Pass" or playType == "Medium Pass" then
            local mainColor = (playType == "Short Pass") and {0.0, 0.76, 1.0} or {1.0, 0.84, 0.0}
            love.graphics.setColor(mainColor[1], mainColor[2], mainColor[3], 0.3)
            love.graphics.setLineWidth(5)
            love.graphics.line(w/4, h - 20, w/4, h/2, w/2 + 25, h/2)
            love.graphics.line(3*w/4, h - 20, 3*w/4, h/2 + 10, w/2 - 25, h/2 + 10)
            
            love.graphics.setColor(mainColor[1], mainColor[2], mainColor[3], 1.0)
            love.graphics.setLineWidth(3)
            love.graphics.line(w/4, h - 20, w/4, h/2, w/2 + 25, h/2)
            love.graphics.polygon("fill", w/2 + 25, h/2, w/2 + 18, h/2 - 4, w/2 + 18, h/2 + 4)
            love.graphics.line(3*w/4, h - 20, 3*w/4, h/2 + 10, w/2 - 25, h/2 + 10)
            love.graphics.polygon("fill", w/2 - 25, h/2 + 10, w/2 - 18, h/2 + 6, w/2 - 18, h/2 + 14)
        elseif playType == "Deep Pass" then
            love.graphics.setColor(1.0, 0.84, 0.0, 0.3)
            love.graphics.setLineWidth(5)
            love.graphics.line(w/4, h - 20, w/4, 18)
            love.graphics.line(3*w/4, h - 20, 3*w/4, 18)
            
            love.graphics.setColor(1.0, 0.84, 0.0, 1.0)
            love.graphics.setLineWidth(3)
            love.graphics.line(w/4, h - 20, w/4, 18)
            love.graphics.line(3*w/4, h - 20, 3*w/4, 18)
            love.graphics.polygon("fill", w/4, 12, w/4 - 5, 22, w/4 + 5, 22)
            love.graphics.polygon("fill", 3*w/4, 12, 3*w/4 - 5, 22, 3*w/4 + 5, 22)
        else
            love.graphics.setColor(0.7, 0.3, 1.0, 0.3)
            love.graphics.setLineWidth(5)
            love.graphics.line(w/2, h - 20, w/2 - 22, h/2 + 8, w/2 + 30, 20)
            
            love.graphics.setColor(0.7, 0.3, 1.0, 1.0)
            love.graphics.setLineWidth(3)
            love.graphics.line(w/2, h - 20, w/2 - 22, h/2 + 8, w/2 + 30, 20)
            love.graphics.polygon("fill", w/2 + 30, 20, w/2 + 20, 20, w/2 + 27, 28)
        end
        love.graphics.setLineWidth(1)
        
        -- Sleek Playbook Monogram Tag
        love.graphics.setColor(1, 1, 1, 0.25)
        local prevFont = love.graphics.getFont()
        love.graphics.setFont(AssetManager.getFont(9))
        love.graphics.printf(playName:upper(), 4, h - 14, w - 8, "center")
        love.graphics.setFont(prevFont)
    end
    
    love.graphics.pop()
end

function AssetManager.drawPlayerPortrait(x, y, w, h, playerName, position, isStar, isMyPlayer)
    love.graphics.push()
    love.graphics.translate(x, y)
    
    local relPath = "players/player_" .. string.lower(string.gsub(playerName, "%s+", "_")) .. ".png"
    local img = AssetManager.getImage(relPath)
    
    if img and not isMyPlayer then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, 0, 0, 0, w / img:getWidth(), h / img:getHeight())
    else
        if isMyPlayer then
            local PlayerVisualProfile = require("src.data.player_visual_profile")
            local skinColor = PlayerVisualProfile.getSkinColor()
            local visorColor = PlayerVisualProfile.getVisorColor()
            
            love.graphics.setColor(0.08, 0.15, 0.25, 1)
            love.graphics.rectangle("fill", 0, 0, w, h, 6, 6)
            
            -- Jersey shoulders
            love.graphics.setColor(PlayerVisualProfile.primaryColor or {0.13, 0.34, 0.13})
            love.graphics.rectangle("fill", w/2 - 22, h/2 + 10, 44, 25, 6, 6)
            
            -- Neck
            love.graphics.setColor(skinColor)
            love.graphics.rectangle("fill", w/2 - 7, h/2 - 2, 14, 15)
            
            -- Helmet Shell
            love.graphics.setColor(PlayerVisualProfile.shellColor or {0.07, 0.13, 0.27})
            love.graphics.circle("fill", w/2, h/2 - 10, 18)
            
            -- Helmet Stripe
            if PlayerVisualProfile.stripeColor then
                love.graphics.setColor(PlayerVisualProfile.stripeColor)
                love.graphics.rectangle("fill", w/2 - 2, h/2 - 28, 4, 18)
            end
            
            -- Facemask
            love.graphics.setColor(PlayerVisualProfile.maskColor or {0.75, 0.75, 0.75})
            love.graphics.rectangle("fill", w/2 + 2, h/2 - 5, 15, 10, 2, 2)
            
            -- Visor Tint
            love.graphics.setColor(visorColor)
            love.graphics.rectangle("fill", w/2 + 1, h/2 - 13, 14, 7, 2, 2)
            
            love.graphics.setColor(0, 0, 0, 0.5)
            love.graphics.rectangle("fill", 4, h - 22, w - 8, 18, 3, 3)
            love.graphics.setColor(0.0, 0.76, 1.0)
            local prevFont = love.graphics.getFont()
            love.graphics.setFont(AssetManager.getFont(10))
            love.graphics.printf(playerName:upper(), 4, h - 19, w - 8, "center")
            love.graphics.setFont(prevFont)
        else
            -- Balatro HD Roster Vector Silhouette
            if isStar then
                love.graphics.setColor(0.2, 0.16, 0.04, 1)
            else
                love.graphics.setColor(0.08, 0.12, 0.18, 1)
            end
            love.graphics.rectangle("fill", 0, 0, w, h, 6, 6)
            
            -- Glowing Star Aura Frame
            if isStar then
                love.graphics.setColor(1.0, 0.84, 0.0, 0.35)
                love.graphics.setLineWidth(2)
                love.graphics.rectangle("line", 2, 2, w - 4, h - 4, 5, 5)
                love.graphics.setLineWidth(1)
            end
            
            -- Vector Player Silhouette
            love.graphics.setColor(0.2, 0.28, 0.38, 0.7)
            love.graphics.rectangle("fill", w/2 - 20, h/2 + 6, 40, 26, 6, 6) -- Shoulders
            love.graphics.circle("fill", w/2, h/2 - 10, 16) -- Helmet
            love.graphics.setColor(0.0, 0.76, 1.0, 0.6)
            love.graphics.rectangle("fill", w/2 + 1, h/2 - 13, 12, 6, 2, 2) -- Visor Highlight
            
            -- Top Position Badge
            love.graphics.setColor(0, 0, 0, 0.7)
            love.graphics.rectangle("fill", 4, 4, 34, 18, 4, 4)
            love.graphics.setColor(isStar and {1.0, 0.84, 0.0} or {0.0, 0.76, 1.0})
            local prevFont = love.graphics.getFont()
            love.graphics.setFont(AssetManager.getFont(10))
            love.graphics.printf(position, 4, 7, 34, "center")
            love.graphics.setFont(prevFont)
        end
    end
    
    love.graphics.pop()
end

function AssetManager.drawBlindIcon(x, y, radius, blindName, isBoss)
    love.graphics.push()
    love.graphics.translate(x, y)
    
    local relPath = "blinds/blind_" .. string.lower(string.gsub(blindName, "%s+", "_")) .. ".png"
    local img = AssetManager.getImage(relPath)
    
    if img then
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, -radius, -radius, 0, (radius * 2) / img:getWidth(), (radius * 2) / img:getHeight())
    else
        if isBoss then
            love.graphics.setColor(0.8, 0.1, 0.1, 1)
        else
            love.graphics.setColor(0.2, 0.4, 0.7, 1)
        end
        love.graphics.circle("fill", 0, 0, radius)
        
        love.graphics.setColor(1, 1, 1, 0.8)
        love.graphics.circle("line", 0, 0, radius - 2)
        
        love.graphics.setLineWidth(2)
        love.graphics.line(-radius*0.4, 0, radius*0.4, 0)
        love.graphics.line(0, -radius*0.4, 0, radius*0.4)
        love.graphics.setLineWidth(1)
    end
    
    love.graphics.pop()
end


-- ─── Retro Pixel Player Renderer ────────────────────────────────
-- Retro Bowl-style figure: square helmet, boxy shoulder pads, short legs, flat colors,
-- drawn on a 1-unit pixel grid (1 unit = scaleOverride * 1.7 logical px).
-- Origin is the waist. Helmet crown is at -16, cleats end at +8.

local function resolveSkin(profile, PVP)
    local skinColor = {0.85, 0.65, 0.45}
    if profile then
        if profile.skinTone then skinColor = PVP.skinTones[profile.skinTone] or skinColor
        elseif profile.getSkinColor then skinColor = profile.getSkinColor() end
    end
    return skinColor
end

local function resolveVisor(profile, time)
    if not profile then return nil end
    if profile.visor == "dark" then return {0.08, 0.08, 0.1, 0.95}
    elseif profile.visor == "gold_mirror" then return {1.0, 0.8, 0.0, 0.85}
    elseif profile.visor == "iridescent" then
        local t = time or 0
        return {0.5 + 0.5 * math.sin(t * 2), 0.5 + 0.5 * math.sin(t * 2 + 2.1), 0.5 + 0.5 * math.sin(t * 2 + 4.2), 0.8}
    end
    return nil -- clear
end

-- Draw a list of {x, y, w, h, color} rects with a 1-unit dark silhouette outline.
local function drawPixelRects(rects, outlineAlpha)
    if outlineAlpha and outlineAlpha > 0 then
        love.graphics.setColor(0.04, 0.05, 0.08, outlineAlpha)
        for _, r in ipairs(rects) do
            if not r.noOutline then
                love.graphics.rectangle("fill", r[1] - 1, r[2] - 1, r[3] + 2, r[4] + 2)
            end
        end
    end
    for _, r in ipairs(rects) do
        local c = r[5]
        love.graphics.setColor(c[1], c[2], c[3], c[4] or 1)
        love.graphics.rectangle("fill", r[1], r[2], r[3], r[4])
    end
end

-- Helmet + face (front) or helmet back. ox/oy offset the head in grid units.
local function emitHead(px, ox, oy, facingDown, helmetColor, stripeColor, skinColor, visorColor, profile)
    local fm = (profile and profile.facemask) or 2
    local maskColor = (profile and profile.maskColor) or {0.82, 0.82, 0.86}
    local dark = {0.08, 0.08, 0.1}

    -- Hair peeking out from under the helmet
    if profile and profile.hairStyle and profile.hairStyle ~= "none" then
        local hc = profile.hairColor or {0.1, 0.1, 0.1}
        if profile.hairStyle == "afro" then
            -- rim of hair around the helmet edge
            px(ox - 4, oy - 17, 8, 1, hc)
            px(ox - 5, oy - 16, 1, 8, hc); px(ox + 4, oy - 16, 1, 8, hc)
            px(ox - 6, oy - 14, 1, 5, hc); px(ox + 5, oy - 14, 1, 5, hc)
            px(ox - 5, oy - 9, 3, 2, hc); px(ox + 2, oy - 9, 3, 2, hc)
        elseif profile.hairStyle == "dreads" or profile.hairStyle == "braids" then
            px(ox - 5, oy - 11, 1, 5, hc); px(ox + 4, oy - 11, 1, 5, hc)
            px(ox - 4, oy - 9, 1, 3, hc); px(ox + 3, oy - 9, 1, 3, hc)
        elseif profile.hairStyle == "mullet" then
            px(ox - 4, oy - 9, 8, 3, hc)
        elseif profile.hairStyle == "short" then
            px(ox - 4, oy - 9, 8, 1, hc)
        end
    end

    -- Helmet shell (rounded crown)
    px(ox - 3, oy - 16, 6, 1, helmetColor)
    px(ox - 4, oy - 15, 8, 7, helmetColor)
    -- shell shading on the right side
    px(ox + 3, oy - 14, 1, 5, {helmetColor[1] * 0.75, helmetColor[2] * 0.75, helmetColor[3] * 0.75})
    -- center stripe
    px(ox - 1, oy - 16, 2, 6, stripeColor)

    if facingDown then
        -- Face opening
        px(ox - 3, oy - 12, 6, 4, skinColor)
        -- Eyes
        px(ox - 2, oy - 11, 1, 1, dark)
        px(ox + 1, oy - 11, 1, 1, dark)
        -- Eye black
        if profile and profile.eyeBlack and profile.eyeBlack ~= "clean" then
            px(ox - 3, oy - 10, 2, 1, dark); px(ox + 1, oy - 10, 2, 1, dark)
        end
        -- Visor band over the eyes
        if visorColor then px(ox - 3, oy - 12, 6, 2, visorColor) end
        -- Facemask
        if fm == 1 then
            px(ox - 4, oy - 9, 8, 1, maskColor)
        elseif fm == 2 then
            px(ox - 4, oy - 10, 8, 1, maskColor); px(ox - 4, oy - 8, 8, 1, maskColor)
        elseif fm == 3 then
            px(ox - 4, oy - 10, 8, 1, maskColor); px(ox - 4, oy - 9, 8, 1, maskColor); px(ox - 4, oy - 8, 8, 1, maskColor)
        elseif fm == 4 then
            px(ox - 4, oy - 10, 8, 1, maskColor); px(ox - 4, oy - 8, 8, 1, maskColor)
            px(ox - 2, oy - 12, 1, 5, maskColor); px(ox + 1, oy - 12, 1, 5, maskColor)
        elseif fm == 5 then
            px(ox - 4, oy - 9, 8, 1, maskColor); px(ox - 1, oy - 12, 2, 4, maskColor)
        else
            px(ox - 4, oy - 10, 8, 3, {0.14, 0.14, 0.18}); px(ox - 3, oy - 9, 6, 1, maskColor)
        end
        -- Earrings
        local earCount = (profile and profile.earrings) or 0
        if earCount > 0 then
            px(ox - 5, oy - 10, 1, 1, {1.0, 0.84, 0.0})
            if earCount > 1 then px(ox + 4, oy - 10, 1, 1, {1.0, 0.84, 0.0}) end
        end
    else
        -- Back of the helmet: stripe runs all the way down
        px(ox - 1, oy - 10, 2, 2, stripeColor)
    end
end

function AssetManager.drawRetroPlayer(x, y, jerseyColor, pantsColor, helmetColor, vx, vy, isOffense, time, isTackled, profileData, scaleOverride)
    vx = vx or 0
    vy = vy or 0
    time = time or 0
    local speed = math.sqrt(vx * vx + vy * vy)
    local state = "idle"
    if isTackled then state = "tackled"
    elseif speed > 10 then state = "run"
    elseif speed > 2 then state = "walk" end

    local PlayerVisualProfile = require("src.data.player_visual_profile")
    local profile = nil
    if type(profileData) == "table" then
        profile = profileData
    elseif profileData == true then
        profile = PlayerVisualProfile
    end

    jerseyColor = jerseyColor or {0.18, 0.72, 0.45}
    pantsColor = pantsColor or {0.92, 0.92, 0.92}
    helmetColor = helmetColor or jerseyColor
    if profile then
        if profile.primaryColor then jerseyColor = profile.primaryColor end
        if profile.shellColor then helmetColor = profile.shellColor end
    end
    local skinColor = resolveSkin(profile, PlayerVisualProfile)
    local visorColor = resolveVisor(profile, time)
    local stripeColor = (profile and profile.stripeColor) or {0.96, 0.96, 0.96}
    local isFacingDown = (isOffense == nil or isOffense == true)

    -- Animation (whole units so the pixel grid stays crisp)
    local legOffset, armOffset, bobY = 0, 0, 0
    if state == "run" then
        legOffset = math.floor(math.sin(time * 15) * 1.5 + 0.5)
        armOffset = math.floor(math.cos(time * 15) * 1.5 + 0.5)
        bobY = (math.sin(time * 30) > 0) and -1 or 0
    elseif state == "walk" then
        legOffset = math.floor(math.sin(time * 8) + 0.5)
        armOffset = math.floor(math.cos(time * 8) + 0.5)
    elseif state == "idle" then
        bobY = (math.sin(time * 3) > 0.6) and -1 or 0
    end

    local scale = (scaleOverride or 1.0) * 1.7

    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale, scale)

    -- Ground shadow
    love.graphics.setColor(0, 0, 0, 0.35)
    love.graphics.ellipse("fill", 0, 8, 7, 2.5)

    if state == "tackled" then
        love.graphics.rotate(math.pi / 2)
        love.graphics.translate(2, -4)
    end
    love.graphics.translate(0, bobY)

    local rects = {}
    local function px(rx, ry, rw, rh, col) rects[#rects + 1] = { rx, ry, rw, rh, col } end

    -- Gear colors
    local sleeveColor = nil
    if profile and profile.armGear and profile.armGear ~= "none" then
        sleeveColor = (profile.armGear == "black") and {0.1, 0.1, 0.1} or ((profile.armGear == "white" or profile.armGear == "turf_tape") and {0.95, 0.95, 0.95} or jerseyColor)
    end
    local gloveColor = nil
    if profile and profile.handGear and profile.handGear ~= "none" then
        gloveColor = {0.95, 0.95, 0.95}
        if profile.handGearColor == "black" then gloveColor = {0.1, 0.1, 0.1}
        elseif profile.handGearColor == "team" or profile.handGearColor == "team_primary" then gloveColor = jerseyColor
        elseif profile.handGearColor == "team_secondary" then gloveColor = helmetColor
        elseif profile.handGearColor == "gold" then gloveColor = {1.0, 0.84, 0.0} end
    end
    local sockColor = {0.95, 0.95, 0.95}
    if profile and profile.calfSleeves and profile.calfSleeves ~= "none" then
        if profile.calfSleeves == "black" then sockColor = {0.1, 0.1, 0.1}
        elseif profile.calfSleeves == "team" or profile.calfSleeves == "team_primary" then sockColor = jerseyColor end
    end
    local cleatColor = {0.12, 0.12, 0.14}
    if profile and profile.cleats then
        if profile.cleats == "white" then cleatColor = {0.95, 0.95, 0.95}
        elseif profile.cleats == "gold" then cleatColor = {1.0, 0.84, 0.0}
        elseif profile.cleats == "team" then cleatColor = jerseyColor end
    end
    local jerseyShade = {jerseyColor[1] * 0.75, jerseyColor[2] * 0.75, jerseyColor[3] * 0.75}

    -- Legs (thigh in pants color, sock, cleat) - left leg swings opposite to the right
    local function leg(lx, off)
        px(lx, 3 + off, 3, 2, pantsColor)
        px(lx, 5 + off, 3, 2, sockColor)
        px(lx, 7 + off, 3, 1, cleatColor)
    end
    leg(-4, legOffset)
    leg(1, -legOffset)

    -- Pants / hips
    px(-5, 0, 10, 3, pantsColor)
    px(-5, 0, 1, 3, {pantsColor[1] * 0.8, pantsColor[2] * 0.8, pantsColor[3] * 0.8})

    -- Arms (upper sleeve in jersey color, forearm skin or sleeve gear, hand/glove)
    local function arm(ax, off)
        px(ax, -6 + off, 2, 2, jerseyColor)
        px(ax, -4 + off, 2, 3, sleeveColor or skinColor)
        px(ax, -1 + off, 2, 2, gloveColor or skinColor)
    end
    if not isFacingDown then
        arm(-7, -armOffset); arm(5, armOffset)
    end

    -- Torso + shoulder pads
    px(-6, -7, 12, 3, jerseyColor)    -- pads
    px(-5, -4, 10, 4, jerseyColor)    -- chest / back
    px(4, -7, 1, 7, jerseyShade)      -- side shading
    if isFacingDown then
        px(-2, -7, 4, 1, stripeColor) -- collar
    end

    if isFacingDown then
        arm(-7, armOffset); arm(5, -armOffset)
    end

    -- Neck
    px(-1, -8, 2, 1, skinColor)

    -- Head
    emitHead(px, 0, 0, isFacingDown, helmetColor, stripeColor, skinColor, visorColor, profile)

    drawPixelRects(rects, 0.45)

    -- Jersey number (front and back)
    local jNum = profile and profile.jerseyNumber
    if jNum and jNum > 0 then
        local prevFont = love.graphics.getFont()
        love.graphics.setFont(AssetManager.getFont(9))
        love.graphics.setColor(0.98, 0.98, 0.98, 1)
        love.graphics.printf(tostring(jNum), -10, -6, 20 / 0.6, "center", 0, 0.6, 0.6)
        love.graphics.setFont(prevFont)
    end

    love.graphics.pop()
end

-- ─── Modular Player Renderer ────────────────────────────────────
function AssetManager.drawModularPlayer(x, y, scaleOverride, profile, teamColors, isOffense, time, isTackled, vx, vy)
    local scale = scaleOverride or 1.0

    -- Only a real sprite sheet (small, transparent PNG) goes through the recolor shader.
    -- Anything else (missing file, or a large portrait image) uses the procedural player.
    local sprite = AssetManager.getImage("sprites/player_home.png", "nearest")
    if not sprite or sprite:getWidth() > 128 or sprite:getHeight() > 128 then
        local jColor = (teamColors and teamColors.primary) or {0.06, 0.24, 0.15}
        local hColor = (teamColors and teamColors.secondary) or {1, 1, 1}
        local profileData = profile
        if profileData ~= nil and type(profileData) ~= "table" then profileData = true end
        AssetManager.drawRetroPlayer(x, y, jColor, {0.92, 0.92, 0.92}, hColor, vx or 0, vy or 0, isOffense, time or 0, isTackled, profileData, scale * 0.42)
        return
    end

    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale, scale)
    
    if isTackled then
        love.graphics.rotate(math.pi / 2)
        love.graphics.translate(0, -6)
    end
    
    local bobY = 0
    if time then
        bobY = math.sin(time * 4) * 0.5
    end
    love.graphics.translate(0, bobY)
    
    local img = AssetManager.getImage("sprites/player_home.png", "nearest")
    if img then
        if not AssetManager._modularShader then
            AssetManager._modularShader = love.graphics.newShader[[
                extern vec3 primaryColor;
                extern vec3 secondaryColor;
                extern vec3 pantsColor;
                extern vec3 skinColor;
                extern vec4 visorColor;
                
                vec3 RGBtoHSL(vec3 c) {
                    float cMax = max(max(c.r, c.g), c.b);
                    float cMin = min(min(c.r, c.g), c.b);
                    float delta = cMax - cMin;
                    vec3 hsl = vec3(0.0, 0.0, (cMax + cMin) / 2.0);
                    if (delta != 0.0) {
                        hsl.y = hsl.z < 0.5 ? delta / (cMax + cMin) : delta / (2.0 - cMax - cMin);
                        if (cMax == c.r) {
                            hsl.x = (c.g - c.b) / delta + (c.g < c.b ? 6.0 : 0.0);
                        } else if (cMax == c.g) {
                            hsl.x = (c.b - c.r) / delta + 2.0;
                        } else {
                            hsl.x = (c.r - c.g) / delta + 4.0;
                        }
                        hsl.x /= 6.0;
                    }
                    return hsl;
                }

                vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
                    vec4 pix = Texel(tex, tc);
                    if (pix.a == 0.0) return pix;
                    
                    vec3 hsl = RGBtoHSL(pix.rgb);
                    bool isHelmetArea = tc.y < 0.4;
                    
                    vec4 outColor = pix;
                    
                    if (hsl.z < 0.15 && hsl.y < 0.2) {
                        if (isHelmetArea && tc.y > 0.15 && tc.x > 0.25) {
                            // Visor
                            if (visorColor.a > 0.0) {
                                outColor = vec4(visorColor.rgb, visorColor.a * pix.a);
                            } else {
                                outColor = vec4(0.0);
                            }
                        } else {
                            // Outline
                            outColor = pix;
                        }
                    } else if (hsl.y < 0.15 && hsl.z > 0.5) {
                        // White parts
                        float intensity = min(1.0, hsl.z * 2.5);
                        if (isHelmetArea) {
                            outColor = vec4(secondaryColor * intensity, pix.a);
                        } else {
                            outColor = vec4(pantsColor * intensity, pix.a);
                        }
                    } else if (hsl.x > 0.02 && hsl.x < 0.15 && hsl.y > 0.3) {
                        // Skin
                        float intensity = hsl.z / 0.3;
                        outColor = vec4(skinColor * intensity, pix.a);
                    } else if (hsl.x > 0.4 && hsl.x < 0.6) {
                        // Midnight green (original team color)
                        float intensity = min(1.0, hsl.z * 2.5);
                        if (isHelmetArea) {
                            outColor = vec4(secondaryColor * intensity, pix.a);
                        } else {
                            outColor = vec4(primaryColor * intensity, pix.a);
                        }
                    } else {
                        // Default to jersey
                        float intensity = min(1.0, hsl.z * 2.5);
                        outColor = vec4(primaryColor * intensity, pix.a);
                    }
                    
                    return outColor * color;
                }
            ]]
        end

        local jColor = (teamColors and teamColors.primary) or {0.06, 0.24, 0.15}
        local hColor = (teamColors and teamColors.secondary) or {0.06, 0.24, 0.15}
        local skinColor = {0.85, 0.65, 0.45}
        local visorColor = {0.1, 0.1, 0.1, 0.85}
        local pColor = {0.9, 0.9, 0.9, 1}
        
        if profile then
            local PlayerVisualProfile = require("src.data.player_visual_profile")
            if type(profile) ~= "table" then profile = PlayerVisualProfile end
            
            if profile.skinTone then skinColor = PlayerVisualProfile.skinTones[profile.skinTone] or skinColor
            elseif profile.getSkinColor then skinColor = profile.getSkinColor() end
            
            if profile.visor == "dark" then visorColor = {0.08, 0.08, 0.08, 0.95}
            elseif profile.visor == "gold_mirror" then visorColor = {1.0, 0.8, 0.0, 0.85}
            elseif profile.visor == "clear" then visorColor = {0,0,0,0}
            elseif profile.visor == "iridescent" then
                local t = love.timer.getTime()
                visorColor = {0.5 + 0.5*math.sin(t*2), 0.5 + 0.5*math.sin(t*2+2.1), 0.5 + 0.5*math.sin(t*2+4.2), 0.8}
            end
            
            if profile.primaryColor then jColor = profile.primaryColor end
            if profile.shellColor then hColor = profile.shellColor end
        end
        
        local cx = -img:getWidth() / 2
        local cy = -img:getHeight() + 4
        
        love.graphics.setShader(AssetManager._modularShader)
        AssetManager._modularShader:send("primaryColor", {jColor[1], jColor[2], jColor[3]})
        AssetManager._modularShader:send("secondaryColor", {hColor[1], hColor[2], hColor[3]})
        AssetManager._modularShader:send("pantsColor", {pColor[1], pColor[2], pColor[3]})
        AssetManager._modularShader:send("skinColor", {skinColor[1], skinColor[2], skinColor[3]})
        AssetManager._modularShader:send("visorColor", visorColor)
        
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.draw(img, cx, cy)
        love.graphics.setShader()
    end
    
    love.graphics.setLineWidth(1)
    love.graphics.pop()
end


-- ─── Bust Portrait Renderer ─────────────────────────────────────
-- Head + shoulders close-up in the same pixel style (Player Editor / Lineup Editor).
-- `scale` is pixels per grid unit. The bust spans roughly -9..+9 units vertically.
function AssetManager.drawRetroPlayerBust(x, y, jerseyColor, helmetColor, profile, scale)
    local PlayerVisualProfile = require("src.data.player_visual_profile")
    scale = scale or 6
    jerseyColor = jerseyColor or {0.13, 0.34, 0.13}
    helmetColor = helmetColor or {0.07, 0.13, 0.27}
    local skinColor = resolveSkin(profile, PlayerVisualProfile)
    local visorColor = resolveVisor(profile, love.timer and love.timer.getTime() or 0)
    local stripeColor = (profile and profile.stripeColor) or {0.96, 0.96, 0.96}

    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.scale(scale, scale)

    local rects = {}
    local function px(rx, ry, rw, rh, col) rects[#rects + 1] = { rx, ry, rw, rh, col } end

    -- Shoulder pads / jersey collar
    px(-9, 2, 18, 7, jerseyColor)
    px(-9, 2, 18, 1, {jerseyColor[1] * 0.7, jerseyColor[2] * 0.7, jerseyColor[3] * 0.7})
    px(-3, 2, 6, 1, stripeColor)
    px(7, 3, 2, 6, {jerseyColor[1] * 0.75, jerseyColor[2] * 0.75, jerseyColor[3] * 0.75})
    -- Neck
    px(-1, 0, 2, 2, skinColor)
    -- Head (helmet top at -8)
    emitHead(px, 0, 8, true, helmetColor, stripeColor, skinColor, visorColor, profile)

    drawPixelRects(rects, 0.45)
    love.graphics.pop()
end

return AssetManager

