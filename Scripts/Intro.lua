---@type Text
local textComp

local messages
local index = 0

function start()
    textComp = owner:getComponent("text")
    nextText()
end

function update()
    if Input.keyPressed(Key.SPACE) then
        nextText()
    elseif Input.keyPressed(Key.ESCAPE) then
        Scene.load("game")
    end
end

function nextText()
    if index > #messages - 1 then
        Scene.load("game")
        return
    end
    index = index + 1
    textComp.text = messages[index] .. " (Press SPACE)"
end

function init(data)
    messages = data.scripts
end