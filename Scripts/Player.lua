local JumpingForce = Vector2.new(0, 11)

local samadiObject = nil
local samadiSprite = nil
local samadiAudio = nil

local samadiTimer = 0
local SAMADI_DELAY = 3.5
local SAMADI_TARGET_SCALE = Vector2.new(30, 30)
local SAMADI_TARGET_POSITION = Vector2.new(0, -50)

-- Linear growth settings
local SAMADI_GROW_DURATION = 1.0
local samadiGrowTimer = 0
local samadiStartPos = nil
local samadiStartScale = nil

-- Broken glass effect
local brokenGlassObject = nil
local brokenGlassSprite = nil
local brokenGlassAudio = nil
local brokenGlassCreated = false

-- Gameover after growth
local GAMEOVER_DELAY = 1.0
local gameOverTimer = 0
local gameOverTriggered = false

---@type Rigidbody
local rigidbody

---@type Audio
local audio

---@type GameObject
local GroundGameObject

local isGrounded = false
local isBedrocked = false

local timer = 0
local ran = false

local STRETCH = Vector2.new(0.75, 1.50)
local NORMAL  = Vector2.new(1.0, 1.0)

local SQUASH_SPEED = 12.0

local scaleTarget = NORMAL
local baseScale   = Vector2.new(1, 1)

function start()
    
    local t = owner.transform.scale
    baseScale = Vector2.new(t.x, t.y)
    scaleTarget = baseScale

    AudioSystem.load("jump", "Assets/yipee.mp3", false)
    AudioSystem.load("engine-start", "Assets/engine-start.wav", true)
    AudioSystem.load("engine-idle", "Assets/engine-idle.wav", false)
    AudioSystem.load("jump-scare", "Assets/roar.mp3", false)
    AudioSystem.load("samadiSound", "Assets/samadi_sound.mp3", true)
    AudioSystem.load("breakingGlass", "Assets/breaking_glass.wav", false)

    audio = owner:addComponent("audio")

    rigidbody = owner:getComponent("rigidbody")
    if not rigidbody then
        Log.error("Player.lua: rigidbody not found")
        return
    end

    GroundGameObject = Objects.find("Ground")
    if not GroundGameObject then
        Log.error("Player.lua: ground not found")
        return
    end

    owner.onCollisionEnter = function(other)
        if other.name == "BottomCollider" and not isBedrocked then
            Log.clear()
            isBedrocked = true
        end

        isGrounded = true
        setJumpSquash(false)
    end

    owner.onCollisionExit = function(other)
        isGrounded = false
    end

    audio:Play("engine-start", 0)
end

function update(dt)
    if timer > 1 and not ran then
        audio:Play("engine-idle", -1)
        ran = true
    else
        timer = timer + dt
    end
    if isGrounded and Input.keyPressed(Key.UP) then
        rigidbody:applyImpulse(JumpingForce)
        audio:Play("jump", 0)
        isGrounded = false
        setJumpSquash(true)
    end

    local s = owner.transform.scale
    local k = math.min(1.0, SQUASH_SPEED * dt)
    s.x = s.x + (scaleTarget.x - s.x) * k
    s.y = s.y + (scaleTarget.y - s.y) * k

    showSamadi(dt)
end

function setJumpSquash(active)
    if active then
        scaleTarget = Vector2.new(baseScale.x * STRETCH.x,
                                  baseScale.y * STRETCH.y)
    else
        scaleTarget = baseScale
    end
end

function spawnBrokenGlass()
    if brokenGlassCreated then
        return
    end
    brokenGlassCreated = true

    brokenGlassObject = Objects.create("brokenGlass")
    brokenGlassObject.transform.position:set(0, -2)
    brokenGlassObject.transform.scale:set(2, 2)

    ---@type Sprite
    brokenGlassSprite = brokenGlassObject:addComponent("sprite")
    brokenGlassSprite.zIndex = -50  -- in front of Samadi (-100), behind player (0)
    brokenGlassSprite.path = "Assets/broken_glass.png"

    ---@type Audio
    brokenGlassAudio = brokenGlassObject:addComponent("audio")
    brokenGlassAudio.volume = 128
    brokenGlassAudio:Play("breakingGlass", 0)
end

function showSamadi(dt)
    -- Don't show Samadi before hitting the bedrock
    if not isBedrocked then
        return
    end

    -- Create Samadi exactly once
    if not samadiObject then
        samadiObject = Objects.create("samadi")

        samadiObject.transform.position:set(5, -2)
        samadiObject.transform.scale:set(0.5, 0.5)
        samadiObject.transform.rotation = -30

        ---@type Sprite
        samadiSprite = samadiObject:addComponent("sprite")
        samadiSprite.zIndex = -100
        samadiSprite.path = "Assets/samadi.jpg"

        ---@type Audio
        samadiAudio = samadiObject:addComponent("audio")
        samadiAudio.volume = 128

        -- Ambient samadi sound starts immediately (looping, per load config)
        samadiAudio:Play("samadiSound", 0)

        samadiTimer = 0
        return
    end

    -- Wait 3 seconds
    if samadiTimer < SAMADI_DELAY then
        samadiTimer = samadiTimer + dt
        return
    end

    -- Become angry / Hulk (once)
    if samadiSprite.path ~= "Assets/Angry_Samadi1.png" then
        samadiSprite.path = "Assets/Angry_Samadi1.png"

        -- Capture starting state for a clean eased interpolation
        local tr = samadiObject.transform
        samadiStartPos   = Vector2.new(tr.position.x, tr.position.y)
        samadiStartScale = Vector2.new(tr.scale.x, tr.scale.y)
        samadiGrowTimer  = 0

        samadiObject.transform.rotation = 0

        -- Roar plays exactly when the Hulk transformation happens.
        -- Channel 1 so it doesn't interrupt the looping samadiSound on channel 0.
        samadiAudio:Play("jump-scare", 1)
    end

    -- Ease-in growth: t² makes speed increase over time (accelerating)
    samadiGrowTimer = samadiGrowTimer + dt
    local t = math.min(1.0, samadiGrowTimer / SAMADI_GROW_DURATION)
    local easedT = t * t

    -- Broken glass shatters shortly after growth begins (dramatic beat)
    if t >= 0.25 then
        spawnBrokenGlass()
    end

    local transform = samadiObject.transform

    transform.position.x = samadiStartPos.x + (SAMADI_TARGET_POSITION.x - samadiStartPos.x) * easedT
    transform.position.y = samadiStartPos.y + (SAMADI_TARGET_POSITION.y - samadiStartPos.y) * easedT

    transform.scale.x = samadiStartScale.x + (SAMADI_TARGET_SCALE.x - samadiStartScale.x) * easedT
    transform.scale.y = samadiStartScale.y + (SAMADI_TARGET_SCALE.y - samadiStartScale.y) * easedT

    -- Once growth has finished, wait GAMEOVER_DELAY seconds then load gameover
    if t >= 1.0 and not gameOverTriggered then
        gameOverTimer = gameOverTimer + dt
        if gameOverTimer >= GAMEOVER_DELAY then
            gameOverTriggered = true
            Scene.load("gameover")
        end
    end
end