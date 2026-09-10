-- src/ui/commentary_ticker.lua
local CommentaryTicker = {}

CommentaryTicker.messages = {
    "WELCOME TO CHAIN GAIN FOOTBALL - ALL EYES ON THE GRIDIRON TODAY!",
    "TIP: READ THE DEFENSIVE TELL BEFORE YOU CALL A PLAY - THE COUNTER PLAY GETS +50% MOMENTUM!",
    "TIP: STRING TOGETHER POSITIVE PLAYS TO BUILD A CHAIN - LONG CHAINS ADD BONUS MOMENTUM!",
    "TIP: PRESS Q TO AUDIBLE A CARD YOU DON'T LIKE - AUDIBLES REFILL EVERY GAME!",
    "TIP: FIELD GOALS ARE AVAILABLE ON 4TH DOWN ONCE YOU REACH THE OPPONENT'S 35!",
    "TIP: RIGHT-CLICK A ROSTER CARD TO FLIP IT AND READ ITS SYNERGY ABILITY!"
}
CommentaryTicker.currentText = CommentaryTicker.messages[1]
CommentaryTicker.scrollX = 960

function CommentaryTicker.setPlayCallout(callerName, playName, yardsGained)
    callerName = (callerName or "CHAIN GAIN"):upper()
    playName = (playName or "PLAY"):upper()
    if yardsGained >= 40 then
        CommentaryTicker.currentText = string.format("UNBELIEVABLE BREAKAWAY! %s RIPS OFF %d YARDS ON %s!", callerName, yardsGained, playName)
    elseif yardsGained >= 20 then
        CommentaryTicker.currentText = string.format("HUGE PLAY! %s GOES FOR %d YARDS ON %s!", callerName, yardsGained, playName)
    elseif yardsGained < 0 then
        CommentaryTicker.currentText = string.format("DEFENSE BLOWS IT UP! %s STOPPED FOR A LOSS OF %d!", playName, math.abs(yardsGained))
    elseif yardsGained == 0 then
        CommentaryTicker.currentText = string.format("NO GAIN ON %s. THE DEFENSE WAS READY FOR IT.", playName)
    else
        CommentaryTicker.currentText = string.format("%s PICKS UP %d YARDS ON %s.", callerName, yardsGained, playName)
    end
    CommentaryTicker.scrollX = 960
end

function CommentaryTicker.update(dt)
    CommentaryTicker.scrollX = CommentaryTicker.scrollX - 90 * dt
    if CommentaryTicker.scrollX < -800 then
        CommentaryTicker.scrollX = 960
        local idx = math.random(#CommentaryTicker.messages)
        CommentaryTicker.currentText = CommentaryTicker.messages[idx]
    end
end

function CommentaryTicker.draw()
    -- Bottom Commentary Ticker Bar
    love.graphics.setColor(0.06, 0.08, 0.12, 0.9)
    love.graphics.rectangle("fill", 0, 520, 960, 20)

    love.graphics.setColor(0.0, 0.76, 1.0, 1)
    love.graphics.print(CommentaryTicker.currentText, math.max(CommentaryTicker.scrollX, 64 - 2000), 523, 0, 0.85, 0.85)

    -- Label drawn last so the scrolling text passes underneath it
    love.graphics.setColor(1.0, 0.84, 0.0, 0.95)
    love.graphics.rectangle("fill", 0, 520, 60, 20)
    love.graphics.setColor(0, 0, 0, 1)
    love.graphics.print("TICKER", 6, 523, 0, 0.8, 0.8)
end

return CommentaryTicker
