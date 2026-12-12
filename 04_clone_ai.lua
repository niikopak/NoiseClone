-- 04_clone_ai.lua: ИИ преследования, усиление Rage Mode при пинках, Black Mode и логика Глаза
local function get_model_y_offset(m)
    local modelId = obj_get_model_id_extended(m.marioObj)
    if VANILLA_MODELS[modelId] then
        return 50 * m.marioObj.header.gfx.scale.y
    end
    return 0
end

local function build_bridge_to_player(anchor, m, gfx, animInfo, yOffset, playerOnGround, playerInWater)
    local dx = m.pos.x - anchor.x
    local dy = m.pos.y - anchor.y
    local dz = m.pos.z - anchor.z
    local gapDist = math.sqrt(dx * dx + dy * dy + dz * dz)
    local bridgeSteps = math.max(cfg.delayFrames, math.floor(gapDist / 22.0))

    for s = 1, bridgeSteps do
        local t = s / bridgeSteps
        table.insert(history, {
            x = anchor.x + dx * t,
            y = anchor.y + dy * t,
            z = anchor.z + dz * t,
            yOffset = yOffset,
            onGround = playerOnGround,
            inWater = playerInWater,
            isSleeping = false,
            yaw = m.faceAngle.y,
            pitch = 0,
            roll = 0,
            curAnim = animInfo.curAnim,
            animFrame = animInfo.animFrame,
            animAccel = animInfo.animAccel,
            scaleX = gfx.scale.x,
            scaleY = gfx.scale.y,
            scaleZ = gfx.scale.z
        })
    end
end

function calculate_door_travel_frames()
    if not cfg.cloneEnabled or isBlackMode then
        return nil
    end

    -- 1. Сколько кадров истории (шагов) клону оставалось пройти до двери
    local remainingSteps = #history
    if cloneObj == nil then
        remainingSteps = remainingSteps + (spawnWaitTimer or 0)
    end

    if remainingSteps <= 0 then
        return 25 -- Минимальная задержка, если клон дышал прямо в спину
    end

    -- 2. Вычисляем реальную скорость клона (сколько шагов истории он съедает за 1 кадр игры)
    local effectiveStepsPerFrame = 1.0

    if isRage then
        local effectiveRageSpeed = cfg.rageExtraSpeed + (rageKickCount * cfg.rageKickSpeedBonus)
        effectiveStepsPerFrame = 1.0 + effectiveRageSpeed
    elseif isChasing then
        effectiveStepsPerFrame = 1.0 + cfg.chaseExtraSpeed
    else
        -- Обычный режим: учитываем базовое замедление (baseSlowdown)
        effectiveStepsPerFrame = math.max(0.25, 1.0 - (cfg.baseSlowdown or 0))
    end

    -- 3. Делим оставшиеся шаги на скорость и ограничиваем разумными рамками (от 0.5 сек до 12 сек)
    local travelFrames = math.floor(remainingSteps / effectiveStepsPerFrame)
    return math.max(15, math.min(360, travelFrames))
end

local function is_non_reset_cutscene(m)
    local act = m.action
    if act == ACT_PUTTING_ON_CAP or
       act == ACT_READING_NPC_DIALOG or act == ACT_READING_SIGN or act == ACT_READING_AUTOMATIC_DIALOG or
       act == ACT_WAITING_FOR_DIALOG or act == ACT_PULLING_DOOR or act == ACT_PUSHING_DOOR or
       act == ACT_UNLOCKING_KEY_DOOR or act == ACT_UNLOCKING_STAR_DOOR or
       act == ACT_ENTERING_STAR_DOOR or act == ACT_WARP_DOOR_SPAWN then
        return true
    end
    return false
end

local function is_player_in_safe_spot(m)
    local act = m.action

    -- Деревья и шесты
    if (act & ACT_FLAG_ON_POLE) ~= 0 then
        return true
    end
    if act == ACT_GRAB_POLE_SLOW or act == ACT_GRAB_POLE_FAST or act == ACT_CLIMBING_POLE or act == ACT_HOLDING_POLE or
        act == ACT_TOP_OF_POLE_TRANSITION or act == ACT_TOP_OF_POLE or act == ACT_TOP_OF_POLE_JUMP then
        return true
    end

    -- Висение на краю платформы (уступе)
    if act == ACT_LEDGE_GRAB or act == ACT_LEDGE_CLIMB_SLOW_1 or act == ACT_LEDGE_CLIMB_SLOW_2 or act ==
        ACT_LEDGE_CLIMB_DOWN or act == ACT_LEDGE_CLIMB_FAST then
        return true
    end

    return false
end

local function is_player_standing(m)
    if is_player_in_safe_spot(m) then
        return false
    end
    local onGround = (m.pos.y <= m.floorHeight + 5)
    local speedXZ = math.sqrt(m.vel.x * m.vel.x + m.vel.z * m.vel.z)
    -- Убрали проверку m.vel.y, так как на земле она всегда -4.0
    return onGround and speedXZ < 1.0 and math.abs(m.forwardVel) < 1.0
end

local function is_player_moving_for_eye(m)
    -- 1. Всегда проверяем ввод с контроллера (стик или кнопки действий)
    if m.controller ~= nil then
        if math.abs(m.controller.stickX) > 16 or math.abs(m.controller.stickY) > 16 then
            return true
        end
        local forbiddenButtons = (A_BUTTON | B_BUTTON | Z_TRIG | L_TRIG | R_TRIG)
        if (m.controller.buttonPressed & forbiddenButtons) ~= 0 or (m.controller.buttonDown & forbiddenButtons) ~= 0 then
            return true
        end
    end

    -- 2. Если нёрф защиты от толчков ВЫКЛЮЧЕН — проверяем физическую скорость (ветер, враги, скольжение)
    if not cfg.nerfEyePush then
        local onGround = (m.pos.y <= m.floorHeight + 10)
        local speedXZ = math.sqrt(m.vel.x * m.vel.x + m.vel.z * m.vel.z)
        local verticalMoving = (not onGround) and (math.abs(m.vel.y) > 2.5)
        if speedXZ > 2.2 or verticalMoving or math.abs(m.forwardVel) > 2.2 then
            return true
        end
    end

    return false
end

local function activate_black_mode(x, y, z, yaw, gfx)
    isBlackMode = true
    isRage = false
    isChasing = false
    kickStunTimer = 0
    eyeState = "hidden"
    eyeTimer = math.random(110, 170)
    blackSpawnGraceTimer = 75 -- 2.5 секунды паузы при появлении, чтобы игрок успел среагировать!
    blackLungeState = "idle"
    blackLungeTimer = math.max(60, cfg.blackLungeCooldown or 120)

    blackCloneX = x
    blackCloneY = y
    blackCloneZ = z
    blackCloneYaw = yaw
    blackCloneInitialized = true

    spawn_electric_pulse_ring(x, y, z)
    if gfx ~= nil then
        play_sound(SOUND_OBJ_BOWSER_LAUGH, gfx.cameraToObject)
    end
    if djui_popup_create ~= nil then
        djui_popup_create("BLACK MODE ACTIVATED! Watch the Eye... Get a Star to escape!", 3)
    end
end

local function try_kick_clone(m, past, gfx)
    local isGroundPound = (m.action == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND)
    if not isGroundPound then
        gpAttemptedThisAction = false
    end

    if isBlackMode or not cfg.canKickClone or kickStunTimer > 0 or past == nil or cloneObj == nil then
        return "none"
    end

    if KICK_ACTIONS[m.action] then
        local dx = past.x - m.pos.x
        local dy = past.y - m.pos.y
        local dz = past.z - m.pos.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

        local effectiveRadius = (isGroundPound and cfg.groundPoundBuff) and (KICK_RADIUS + 40) or KICK_RADIUS

        if dist < effectiveRadius then
            if isGroundPound and cfg.groundPoundBuff then
                if not gpAttemptedThisAction then
                    gpAttemptedThisAction = true
                    local roll = math.random()
                    local currentMissChance = groundPoundMissChance
                    groundPoundMissChance = math.min(0.90, groundPoundMissChance + 0.15)

                    if roll < currentMissChance then
                        play_sound(SOUND_ACTION_SPIN, cloneObj.header.gfx.cameraToObject)
                        return "gp_miss"
                    end
                else
                    return "gp_miss"
                end
            end

            -- Пинки в Rage Mode: счётчик до Black Mode + усиление характеристик ярости
            if isRage then
                rageKickCount = (rageKickCount or 0) + 1
                if cfg.blackModeEnabled and rageKickCount >= (blackModeKickThreshold or 5) then
                    activate_black_mode(past.x, past.y, past.z, past.yaw, gfx)
                    return "black_mode"
                end
            end

            local stunMult = (isGroundPound and cfg.groundPoundBuff) and 1.45 or 1.0
            if isRage and rageKickCount > 0 then
                stunMult = stunMult * math.max(0.40, 1.0 - rageKickCount * 0.10)
            end

            local baseKnockSpeed = (isGroundPound and cfg.groundPoundBuff) and 68.0 or 48.0

            -- Учитываем серверную настройку Knockback Strength
            local serverKbMult = 1.0
            if gServerSettings ~= nil then
                local ok, kbVal = pcall(function()
                    return gServerSettings.playerKnockbackStrength
                end)
                if ok and kbVal ~= nil then
                    local normalKb = KNOCKBACK_STRENGTH_NORMAL or 25
                    if normalKb > 0 then
                        serverKbMult = kbVal / normalKb
                    end
                end
            end

            local knockSpeed = baseKnockSpeed * serverKbMult

            -- Добавляем случайное смещение вбок (+-35°..75°), чтобы клона нельзя было зажать в одном месте!
            local sideSign = (math.random(0, 1) == 0) and -1 or 1
            local angleOffset = sideSign * math.random(6000, 13500) -- ~33°..74° в сторону
            local knockAngle = m.faceAngle.y + angleOffset

            kickStunTimer = math.max(12, math.floor(cfg.kickStunFrames * stunMult))
            kickVelX = sins(knockAngle) * knockSpeed
            kickVelZ = coss(knockAngle) * knockSpeed
            kickVelY = (isGroundPound and cfg.groundPoundBuff) and 34.0 or 26.0

            if m.action == ACT_DIVE or m.action == ACT_SLIDE_KICK then
                m.forwardVel = -12.0
            end

            history = {{
                x = past.x,
                y = past.y,
                z = past.z,
                yOffset = past.yOffset,
                onGround = past.onGround,
                inWater = past.inWater,
                isSleeping = false,
                yaw = past.yaw,
                pitch = 0,
                roll = 0,
                curAnim = past.curAnim,
                animFrame = past.animFrame,
                animAccel = 0,
                scaleX = past.scaleX,
                scaleY = past.scaleY,
                scaleZ = past.scaleZ
            }}

            play_sound(SOUND_ACTION_HIT, cloneObj.header.gfx.cameraToObject)
            spawn_electric_pulse_ring(past.x, past.y, past.z)

            if cfg.rageAllowed and not isRage and cfg.kickRagePenaltyFrames > 0 then
                chaseTimer = chaseTimer + cfg.kickRagePenaltyFrames
                if chaseTimer >= cfg.rageTimeFrames then
                    isRage = true
                    spawn_electric_pulse_ring(past.x, past.y, past.z)
                    if gfx ~= nil then
                        play_sound(SOUND_OBJ_BOWSER_LAUGH, gfx.cameraToObject)
                    end
                end
            end

            return "hit"
        end
    end

    return "none"
end

local shakeTickCounter = 0

local function update_proximity_camera_shake(m)
    if not cfg.cloneEnabled or not cfg.shakeEnabled or cloneObj == nil then
        return
    end
    if (is_game_paused ~= nil and is_game_paused()) or (emergeTimer or 0) > 0 then
        return
    end

    local dx = cloneObj.oPosX - m.pos.x
    local dy = cloneObj.oPosY - m.pos.y
    local dz = cloneObj.oPosZ - m.pos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

    local shakeStartDist = math.max(50.0, cfg.shakeRadius or 520.0)
    if dist < shakeStartDist then
        local factor = 1.0 - (dist / shakeStartDist)
        if isRage or isBlackMode then
            factor = math.min(1.0, factor * 1.15)
        end

        shakeTickCounter = shakeTickCounter + 1
        -- Более редкие и мягкие импульсы (раз в 18 кадров издалека -> раз в 7 кадров вплотную)
        local interval = math.max(7, math.floor(18 - factor * 11))

        if factor > 0.25 and (shakeTickCounter % interval == 0) then
            if set_camera_shake_from_point ~= nil then
                set_camera_shake_from_point(SHAKE_POS_SMALL, m.pos.x, m.pos.y, m.pos.z)
            end
        end
    else
        shakeTickCounter = 0
    end
end

duoIsChasing = false
local duoBaseSlowAccum = 0
local duoNerfSlowAccum = 0
local duoWaterSlowAccum = 0

local function update_duo_black_clone(m)
    if not cfg.duoProblemsEnabled or not isBlackMode then
        if duoCloneObj ~= nil then
            obj_mark_for_deletion(duoCloneObj)
            duoCloneObj = nil
        end
        duoHistory = {}
        duoIsChasing = false
        return
    end

    if (blackSpawnGraceTimer or 0) > 0 then
        return
    end

    local gfx = m.marioObj.header.gfx
    local animInfo = gfx.animInfo
    local standing = is_player_standing(m)
    local inSafeSpot = is_player_in_safe_spot(m)
    local inDialogOrDoor = is_non_reset_cutscene(m)
    local playerOnGround = (m.pos.y <= m.floorHeight + 5) and not inSafeSpot
    local playerInWater = ((m.action & ACT_FLAG_SWIMMING) ~= 0) or ((m.action & ACT_FLAG_METAL_WATER) ~= 0) or
                              (m.pos.y < m.waterLevel - 20)
    local isSleeping = (m.action == ACT_SLEEPING or m.action == ACT_START_SLEEPING or m.action == ACT_SHIVERING)
    local yOffset = get_model_y_offset(m)

    -- 1. Запись истории (как у оригинала)
    if #duoHistory == 0 or not standing then
        table.insert(duoHistory, {
            x = m.pos.x,
            y = m.pos.y,
            z = m.pos.z,
            yOffset = yOffset,
            onGround = playerOnGround,
            inWater = playerInWater,
            isSleeping = isSleeping,
            yaw = m.faceAngle.y,
            pitch = m.faceAngle.x,
            roll = m.faceAngle.z,
            curAnim = animInfo.curAnim,
            animFrame = animInfo.animFrame,
            animAccel = animInfo.animAccel,
            scaleX = gfx.scale.x,
            scaleY = gfx.scale.y,
            scaleZ = gfx.scale.z
        })
    end

    -- 2. Паузы в Rage Mode (точно как у оригинала, включая двойные остановки)
    local duoRageActive = cfg.duoProblemsRage
    if duoRageActive and cfg.ragePauses and not inSafeSpot and not inDialogOrDoor and (duoSpawnWaitTimer or 0) <= 0 then
        if (duoRagePauseTimer or 0) > 0 then
            duoRagePauseTimer = duoRagePauseTimer - 1
        else
            duoRageNextPauseCooldown = (duoRageNextPauseCooldown or 60) - 1
            if duoRageNextPauseCooldown <= 0 then
                local pMult = math.max(0.25, cfg.ragePauseMult or 1.0)
                local minPause = math.max(3, math.floor(16 * pMult))
                local maxPause = math.max(6, math.floor(30 * pMult))
                duoRagePauseTimer = math.random(minPause, maxPause)

                local cdMult = 1.0 / pMult
                if not duoDoublePauseActive and math.random() < (0.75 * pMult) then
                    duoDoublePauseActive = true
                    duoRageNextPauseCooldown = math.random(5, 14)
                else
                    duoDoublePauseActive = false
                    duoRageNextPauseCooldown = math.random(math.floor(75 * cdMult), math.floor(140 * cdMult))
                end
            end
        end
    else
        duoRagePauseTimer = 0
        duoDoublePauseActive = false
    end

    -- 3. Выбор кадра и расчёт шагов (полная копия оригинала)
    local past = nil
    local botOnGround = (duoHistory[1] ~= nil and duoHistory[1].onGround)
    local botInWater = (duoHistory[1] ~= nil and duoHistory[1].inWater)

    if (duoSpawnWaitTimer or 0) > 0 then
        if not standing and not inSafeSpot and not inDialogOrDoor then
            duoSpawnWaitTimer = duoSpawnWaitTimer - 1
        end
        return
    elseif duoRageActive and cfg.ragePauses and (duoRagePauseTimer or 0) > 0 then
        duoIsStopped = true
        past = duoHistory[1]
        if past ~= nil then
            past.animAccel = 0
        end
    elseif not duoRageActive and standing and botOnGround and not inSafeSpot and not inDialogOrDoor then
        duoIsStopped = true
        past = duoHistory[1]
        if past ~= nil then
            past.curAnim = animInfo.curAnim
            past.animFrame = animInfo.animFrame
            past.animAccel = animInfo.animAccel
            past.isSleeping = isSleeping
        end
    else
        duoIsStopped = false
        local steps = 1

        if duoRageActive then
            local effectiveMinHist = RAGE_MIN_HISTORY or 18
            local effectiveRageSpeed = cfg.rageExtraSpeed or 0.55
            if #duoHistory > effectiveMinHist then
                duoSpeedAccum = duoSpeedAccum + effectiveRageSpeed
                while duoSpeedAccum >= 1.0 do
                    steps = steps + 1
                    duoSpeedAccum = duoSpeedAccum - 1.0
                end
            else
                duoSpeedAccum = 0
            end
        elseif duoIsChasing and #duoHistory > 12 then
            duoSpeedAccum = duoSpeedAccum + (cfg.chaseExtraSpeed or 0.45)
            if duoSpeedAccum >= 1.0 then
                steps = 2
                duoSpeedAccum = duoSpeedAccum - 1.0
            end
        elseif not duoIsChasing and not standing and #duoHistory < cfg.delayFrames then
            duoSpeedAccum = duoSpeedAccum + 0.25
            if duoSpeedAccum >= 1.0 then
                steps = 0
                duoSpeedAccum = duoSpeedAccum - 1.0
            end
        else
            duoSpeedAccum = 0
        end

        if not duoRageActive and not duoIsChasing and steps > 0 and (cfg.baseSlowdown or 0) > 0 then
            duoBaseSlowAccum = duoBaseSlowAccum + cfg.baseSlowdown
            if duoBaseSlowAccum >= 1.0 then
                steps = steps - 1
                duoBaseSlowAccum = duoBaseSlowAccum - 1.0
            end
        else
            duoBaseSlowAccum = 0
        end

        if cfg.nerfWater and botInWater and steps > 0 and (cfg.waterSlowdown or 0) > 0 then
            duoWaterSlowAccum = duoWaterSlowAccum + cfg.waterSlowdown
            if duoWaterSlowAccum >= 1.0 then
                steps = steps - 1
                duoWaterSlowAccum = duoWaterSlowAccum - 1.0
            end
        else
            duoWaterSlowAccum = 0
        end

        if (inSafeSpot or inDialogOrDoor) and steps > 0 then
            local nerfFactor = cfg.nerfSlowdownFactor or 0.72
            duoNerfSlowAccum = duoNerfSlowAccum + (steps * nerfFactor)
            while duoNerfSlowAccum >= 1.0 and steps > 0 do
                steps = steps - 1
                duoNerfSlowAccum = duoNerfSlowAccum - 1.0
            end
        else
            duoNerfSlowAccum = 0
        end

        for i = 1, steps do
            if #duoHistory > 1 then
                past = table.remove(duoHistory, 1)
            end
        end
        if past == nil then
            past = duoHistory[1]
        end
    end

    if past == nil then return end

    -- 4. Отрисовка, кривая дефектная анимация и прозрачность второго клона
    local currentOffset = past.isSleeping and 0 or (past.yOffset or 0)
    local posY = past.y + currentOffset

    if duoCloneObj == nil or duoCloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        duoCloneObj = spawn_non_sync_object(id_bhvStaticObject, E_MODEL_MARIO, past.x, posY, past.z, nil)
    end

    if duoCloneObj ~= nil then
        duoCloneObj.hookRender = 1
        obj_set_model_extended(duoCloneObj, obj_get_model_id_extended(m.marioObj))
        duoCloneObj.globalPlayerIndex = gNetworkPlayers[0].globalIndex
        duoCloneObj.oPosX = past.x
        duoCloneObj.oPosY = posY
        duoCloneObj.oPosZ = past.z

        local glitchRoll = (past.roll or 0) + math.random(-2200, 2200)
        local glitchPitch = (past.pitch or 0) + math.random(-1400, 1400)

        duoCloneObj.oFaceAngleYaw = past.yaw
        duoCloneObj.oFaceAnglePitch = glitchPitch
        duoCloneObj.oFaceAngleRoll = glitchRoll

        local cGfx = duoCloneObj.header.gfx
        vec3f_set(cGfx.pos, past.x, posY, past.z)
        vec3s_set(cGfx.angle, glitchPitch, past.yaw, glitchRoll)
        vec3f_set(cGfx.scale, past.scaleX * 0.96, past.scaleY * 1.04, past.scaleZ * 0.96)

        if past.curAnim ~= nil then
            cGfx.animInfo.curAnim = past.curAnim
            local choppyFrame = math.floor((past.animFrame or 0) / 5) * 5
            if math.random(1, 6) == 1 then
                choppyFrame = 0
            end
            cGfx.animInfo.animFrame = choppyFrame
            cGfx.animInfo.animAccel = 0
        end

        duoCloneObj.oOpacity = math.random(55, 90)

        -- Частицы ауры в цвет текущей фазы
        local auraModel = E_MODEL_WHITE_PARTICLE
        if duoRageActive then
            auraModel = E_MODEL_RED_FLAME
        elseif duoIsChasing then
            auraModel = E_MODEL_BLUE_FLAME
        end
        spawn_non_sync_object(id_bhvWhiteFire, auraModel, past.x + math.random(-25, 25), past.y + math.random(10, 90), past.z + math.random(-25, 25), nil)

        -- Переключение синего ускорения и проверка касания
        local dx = m.pos.x - past.x
        local dy = m.pos.y - past.y
        local dz = m.pos.z - past.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

        if not duoRageActive then
            if dist > cfg.chaseRadius then
                duoIsChasing = true
            elseif dist < cfg.catchupRadius then
                duoIsChasing = false
            end
        end

        local inCannon = cfg.nerfCannons and ((m.action == ACT_IN_CANNON) or (m.action == ACT_SHOT_FROM_CANNON) or (m.action == ACT_DISAPPEARED))
        if not inCannon and not inDialogOrDoor and dist < cfg.killRadius then
            shockedByClone = true
            wasShockedByCloneInLife = true
            cloneHitCount = (cloneHitCount or 0) + 1
            m.hurtCounter = 32
            if m.health <= 0x500 then
                deathStaticTimer = 18
                noSignalTimer = 85
            end
            set_mario_action(m, ACT_SHOCKED, 0)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            reset_clone()
        end
    end
end

-- Поведение клона в Чёрном режиме (Black Mode)
local function update_black_mode_clone(m)
    local gfx = m.marioObj.header.gfx
    local animInfo = gfx.animInfo
    local yOffset = get_model_y_offset(m)

    if not blackCloneInitialized then
        local backYaw = m.faceAngle.y + 32768
        blackCloneX = m.pos.x + sins(backYaw) * 480.0
        blackCloneZ = m.pos.z + coss(backYaw) * 480.0
        local floorH = find_floor_height(blackCloneX, m.pos.y + 120, blackCloneZ)
        blackCloneY = (floorH ~= nil and floorH > -11000) and floorH or m.pos.y
        blackCloneYaw = m.faceAngle.y
        blackCloneInitialized = true
    end

    if (eyeGraceTimer or 0) > 0 then
        eyeGraceTimer = eyeGraceTimer - 1
    end

    eyeTimer = eyeTimer - 1

    if eyeState == "hidden" then
        if eyeTimer <= 0 then
            eyeState = "warning"
            eyeTimer = cfg.eyeWarningFrames
            -- Жуткий звук призрака при предупреждении
            play_sound(SOUND_OBJ_BOO_BOUNCE_TOP, gfx.cameraToObject)
        end
    elseif eyeState == "warning" then
        if eyeTimer <= 0 then
            eyeState = "open"
            eyeTimer = math.random(75, 135)
            eyeGraceTimer = 8
            -- Резкий пугающий удар при открытии глаза
            play_sound(SOUND_OBJ_MAD_PIANO_CHOMPING, gfx.cameraToObject)
        end
    elseif eyeState == "open" then
        if eyeTimer <= 0 then
            eyeState = "hidden"
            eyeTimer = math.random(120, 260)
            if randomize_eye_position ~= nil then
                randomize_eye_position() -- Глаз телепортируется в новое место экрана!
            end
        end
    end

    local dx = m.pos.x - blackCloneX
    local dy = m.pos.y - blackCloneY
    local dz = m.pos.z - blackCloneZ
    local distXZ = math.sqrt(dx * dx + dz * dz)
    local dist3D = math.sqrt(dx * dx + dy * dy + dz * dz)

     -- Стартовая пауза при появлении Тёмного режима (2.5 секунды стоит и не атакует)
    if (blackSpawnGraceTimer or 0) > 0 then
        blackSpawnGraceTimer = blackSpawnGraceTimer - 1
        if distXZ > 1.0 then
            blackCloneYaw = atan2s(dz, dx)
        end
    elseif eyeState == "open" then
        -- Глаз открыт: клон замирает и ждёт движения игрока
        blackLungeState = "idle"
        blackLungeTimer = math.max(35, math.floor((cfg.blackLungeCooldown or 120) * 0.5))
        if distXZ > 1.0 then
            blackCloneYaw = atan2s(dz, dx)
        end
        if (eyeGraceTimer or 0) <= 0 and is_player_moving_for_eye(m) then
            blackCloneX = m.pos.x - sins(m.faceAngle.y) * 40.0
            blackCloneZ = m.pos.z - coss(m.faceAngle.y) * 40.0
            blackCloneY = m.pos.y
            shockedByClone = true
            wasShockedByCloneInLife = true
            cloneHitCount = (cloneHitCount or 0) + 1
            m.hurtCounter = 32
            if m.health <= 0x500 then
                deathStaticTimer = 18
                noSignalTimer = 85
            end
            set_mario_action(m, ACT_SHOCKED, 0)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            reset_clone()
            return
        end
    else
        -- Глаз закрыт: клон постоянно крадётся к игроку со скоростью blackCloneSpeed и делает быстрые наскоки!
        if cfg.blackLungeEnabled then
            if blackLungeState == "idle" then
                if distXZ > 1.0 then
                    blackCloneYaw = atan2s(dz, dx)
                    -- Постоянно сокращает дистанцию, пока глаз закрыт!
                    local creepSpeed = (cfg.blackCloneSpeed or 45.0) * 0.32
                    if distXZ > 180.0 then
                        blackCloneX = blackCloneX + (dx / distXZ) * creepSpeed
                        blackCloneZ = blackCloneZ + (dz / distXZ) * creepSpeed
                    end
                end

                blackLungeTimer = (blackLungeTimer or 90) - 1
                if blackLungeTimer <= 0 and dist3D < 1300.0 then
                    blackLungeState = "windup"
                    blackLungeTimer = 18 -- Короткое предупреждение (0.6 сек)
                    if cloneObj ~= nil then
                        play_sound(SOUND_OBJ_BOO_LAUGH_SHORT, cloneObj.header.gfx.cameraToObject)
                        spawn_electric_pulse_ring(blackCloneX, blackCloneY, blackCloneZ)
                    end
                end

            elseif blackLungeState == "windup" then
                if distXZ > 1.0 then
                    blackCloneYaw = atan2s(dz, dx)
                end
                -- Слегка приподнимается перед рывком
                blackCloneY = blackCloneY + 2.5
                blackLungeTimer = blackLungeTimer - 1

                if blackLungeTimer <= 0 then
                    blackLungeState = "lunging"
                    blackLungeTimer = 42 -- Длительность полёта
                    local spd = cfg.blackLungeSpeed or 36.0
                    local totalDist = math.max(1.0, dist3D)
                    blackLungeVelX = (dx / totalDist) * spd
                    blackLungeVelY = (dy / totalDist) * spd
                    blackLungeVelZ = (dz / totalDist) * spd
                    if cloneObj ~= nil then
                        play_sound(SOUND_ACTION_FLYING_FAST, cloneObj.header.gfx.cameraToObject)
                    end
                end

            elseif blackLungeState == "lunging" then
                blackCloneX = blackCloneX + blackLungeVelX
                blackCloneY = blackCloneY + blackLungeVelY
                blackCloneZ = blackCloneZ + blackLungeVelZ
                blackLungeTimer = blackLungeTimer - 1

                -- Проверяем, оттолкнул ли игрок летящего на него клона ударом/пинком!
                if KICK_ACTIONS[m.action] and dist3D < (KICK_RADIUS + 45.0) then
                    blackLungeState = "recover"
                    blackLungeTimer = cfg.blackLungeStunFrames or 55
                    local pushAngle = m.faceAngle.y + ((math.random(0, 1) == 0) and -6500 or 6500)
                    blackLungeVelX = sins(pushAngle) * 42.0
                    blackLungeVelZ = coss(pushAngle) * 42.0
                    blackLungeVelY = 18.0
                    if cloneObj ~= nil then
                        play_sound(SOUND_ACTION_HIT, cloneObj.header.gfx.cameraToObject)
                        spawn_electric_pulse_ring(blackCloneX, blackCloneY, blackCloneZ)
                    end
                elseif blackLungeTimer <= 0 then
                    -- Промахнулся: небольшая пауза перед следующим циклом
                    blackLungeState = "recover"
                    blackLungeTimer = math.max(20, math.floor((cfg.blackLungeStunFrames or 55) * 0.6))
                    blackLungeVelX = blackLungeVelX * 0.3
                    blackLungeVelY = 0
                    blackLungeVelZ = blackLungeVelZ * 0.3
                end

            elseif blackLungeState == "recover" then
                -- Отлетает и остывает на паузе (длительность зависит от сложности)
                blackCloneX = blackCloneX + blackLungeVelX
                blackCloneY = blackCloneY + blackLungeVelY
                blackCloneZ = blackCloneZ + blackLungeVelZ
                blackLungeVelX = blackLungeVelX * 0.82
                blackLungeVelY = blackLungeVelY * 0.82
                blackLungeVelZ = blackLungeVelZ * 0.82

                blackLungeTimer = blackLungeTimer - 1
                if blackLungeTimer <= 0 then
                    blackLungeState = "idle"
                    blackLungeTimer = cfg.blackLungeCooldown or 140
                end
            end
        else
            if distXZ > 1.0 then
                blackCloneYaw = atan2s(dz, dx)
            end
            if distXZ > 900.0 then
                blackCloneX = blackCloneX + (dx / distXZ) * 18.0
                blackCloneZ = blackCloneZ + (dz / distXZ) * 18.0
            end
        end
        update_duo_black_clone(m)
    end

    -- ВСЕГДА подстраиваем высоту клона (вверх и вниз), даже если он стоит на месте
    local floorH = find_floor_height(blackCloneX, blackCloneY + 120.0, blackCloneZ)
    local targetY = m.pos.y
    -- Если под клоном есть пол недалеко от высоты игрока, ставим на пол; иначе левитирует на высоте игрока
    if floorH ~= nil and floorH > -11000 and math.abs(floorH - m.pos.y) < 150.0 then
        targetY = floorH
    end
    blackCloneY = blackCloneY + (targetY - blackCloneY) * 0.15

    local posY = blackCloneY + yOffset
    if cloneObj == nil or cloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        cloneObj = spawn_non_sync_object(id_bhvStaticObject, E_MODEL_LUIGI, blackCloneX, posY, blackCloneZ, nil)
    end
    if cloneObj ~= nil then
        cloneObj.hookRender = 1
        obj_set_model_extended(cloneObj, E_MODEL_LUIGI)
        cloneObj.globalPlayerIndex = gNetworkPlayers[0].globalIndex
        cloneObj.oPosX = blackCloneX
        cloneObj.oPosY = posY
        cloneObj.oPosZ = blackCloneZ
        cloneObj.oFaceAngleYaw = blackCloneYaw
        cloneObj.oFaceAnglePitch = 0
        cloneObj.oFaceAngleRoll = 0

        local cGfx = cloneObj.header.gfx
        vec3f_set(cGfx.pos, blackCloneX, posY, blackCloneZ)
        vec3s_set(cGfx.angle, 0, blackCloneYaw, 0)
        vec3f_set(cGfx.scale, 1.0, 1.0, 1.0)

        -- Берём базовую скелетную структуру анимации от игрока и замораживаем вертикальную позу
        if m.marioObj ~= nil and m.marioObj.header.gfx.animInfo.curAnim ~= nil then
            cGfx.animInfo.curAnim = m.marioObj.header.gfx.animInfo.curAnim
        end
        if MARIO_ANIM_WATER_IDLE ~= nil then
            cGfx.animInfo.animID = MARIO_ANIM_WATER_IDLE
        end
        cGfx.animInfo.animFrame = 0
        cGfx.animInfo.animAccel = 0

        cloneObj.oOpacity = 255

        local cGfx = cloneObj.header.gfx
        vec3f_set(cGfx.pos, blackCloneX, posY, blackCloneZ)
        vec3s_set(cGfx.angle, 0, blackCloneYaw, 0)
        vec3f_set(cGfx.scale, 1.0, 1.0, 1.0)
        cGfx.animInfo.animFrame = 0
        cGfx.animInfo.animAccel = 0

        cloneObj.oOpacity = 255
        spawn_white_fire_aura(blackCloneX, blackCloneY, blackCloneZ)
        if dist3D < cfg.killRadius then
            shockedByClone = true
            m.hurtCounter = 32
            set_mario_action(m, ACT_SHOCKED, 0)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            reset_clone()
        end
    end
    update_proximity_camera_shake(m)
end

function update_clone_ai(m)
    if m.playerIndex ~= 0 then
        return
    end

    -- Не обновляем таймер глаза и не атакуем игрока, пока открыта пауза или меню DJUI
    local inPauseMenu = (is_game_paused ~= nil and is_game_paused()) or
                            (djui_hud_is_pause_menu_created ~= nil and djui_hud_is_pause_menu_created()) or
                            (m.action == ACT_READING_AUTOMATIC_DIALOG or m.action == ACT_READING_NPC_DIALOG or m.action ==
                                ACT_READING_SIGN)

    if inPauseMenu then
        -- Даём небольшой буфер после выхода из паузы, чтобы нажатие кнопки закрытия меню не убило игрока
        eyeGraceTimer = math.max(eyeGraceTimer or 0, 12)
        return
    end

    restore_player_appearance()
    if not cfg.cloneEnabled then
        if cloneObj ~= nil then
            reset_clone()
        end
        return
    end

    m.marioObj.hookRender = 1

    -- 1. СНАЧАЛА проверяем смерть игрока (чтобы ACT_SHOCKED не прерывал запуск экрана NO SIGNAL!)
    if m.health <= 0x100 then
        if wasShockedByCloneInLife and (deathStaticTimer or 0) <= 0 and (noSignalTimer or 0) <= 0 then
            deathStaticTimer = 30 -- ~1 секунда нарастающих помех на весь экран
            noSignalTimer = 120 -- ~2.5 секунды синего экрана NO SIGNAL
            wasShockedByCloneInLife = false
            cloneHitCount = 0
        end
        reset_clone()
        return
    end

    -- 2. И только если игрок ещё жив — сбрасываем клона после удара током
    if shockedByClone or m.action == ACT_SHOCKED or m.action == ACT_WATER_SHOCKED or m.action == ACT_ELECTROCUTION then
        reset_clone()
        return
    end

    local inDialogOrDoor = is_non_reset_cutscene(m)
    local actionGroup = (m.action & ACT_GROUP_MASK)
    if actionGroup == ACT_GROUP_CUTSCENE and not inDialogOrDoor then
        reset_clone()
        return
    end
    -- Если активен Чёрный режим (не сбрасывается до выхода с сервера или получения звезды)
    if isBlackMode and cfg.blackModeEnabled then
        update_black_mode_clone(m)
        return
    end
    if not cfg.rageAllowed then
        isRage = false
        chaseTimer = 0
    elseif cfg.perpetualRage then
        isRage = true
    end
    local gfx = m.marioObj.header.gfx
    local animInfo = gfx.animInfo
    local standing = is_player_standing(m)
    local inSafeSpot = is_player_in_safe_spot(m)
    local playerOnGround = (m.pos.y <= m.floorHeight + 5) and not inSafeSpot
    local playerInWater = ((m.action & ACT_FLAG_SWIMMING) ~= 0) or ((m.action & ACT_FLAG_METAL_WATER) ~= 0) or
                              (m.pos.y < m.waterLevel - 20)
    local isSleeping = (m.action == ACT_SLEEPING or m.action == ACT_START_SLEEPING or m.action == ACT_SHIVERING)
    local yOffset = get_model_y_offset(m)

    -- Записываем наклон/крен ТОЛЬКО во время полёта на Wing Cap или плавания, в остальных случаях ставим 0
    local isFlyingOrSwimming = (m.action == ACT_FLYING) or playerInWater
    local recordPitch = isFlyingOrSwimming and m.faceAngle.x or 0
    local recordRoll = isFlyingOrSwimming and m.faceAngle.z or 0

    if kickStunTimer > 0 then
        while #history > 1 do
            table.remove(history)
        end
    else
        if wasStunned and #history > 0 then
            build_bridge_to_player(history[#history], m, gfx, animInfo, yOffset, playerOnGround, playerInWater)
        elseif #history == 0 or not standing then
            table.insert(history, {
                x = m.pos.x,
                y = m.pos.y,
                z = m.pos.z,
                yOffset = yOffset,
                onGround = playerOnGround,
                inWater = playerInWater,
                isSleeping = isSleeping,
                yaw = m.faceAngle.y,
                pitch = recordPitch, -- <-- Было m.faceAngle.x
                roll = recordRoll,   -- <-- Было m.faceAngle.z
                curAnim = animInfo.curAnim,
                animFrame = animInfo.animFrame,
                animAccel = animInfo.animAccel,
                scaleX = gfx.scale.x,
                scaleY = gfx.scale.y,
                scaleZ = gfx.scale.z
            })
        end
    end
    wasInSafeSpot = inSafeSpot
    wasStunned = (kickStunTimer > 0)
    local past = nil
    local canDamage = false
    local botOnGround = (history[1] ~= nil and history[1].onGround)
    local botInWater = (history[1] ~= nil and history[1].inWater)
    -- Паузы в Rage Mode: учитывают сложность пресета (ragePauseMult) и пинки
    if isRage and cfg.ragePauses and not inSafeSpot and not inDialogOrDoor and spawnWaitTimer <= 0 and kickStunTimer <=
        0 then
        if ragePauseTimer > 0 then
            ragePauseTimer = ragePauseTimer - 1
        else
            rageNextPauseCooldown = rageNextPauseCooldown - 1
            if rageNextPauseCooldown <= 0 then
                local pMult = math.max(0.25, cfg.ragePauseMult or 1.0)
                local minPause = math.max(3, math.floor((16 - rageKickCount * 2) * pMult))
                local maxPause = math.max(6, math.floor((30 - rageKickCount * 4) * pMult))
                ragePauseTimer = math.random(minPause, maxPause)

                -- На более сложных пресетах паузы реже и короче
                local cdMult = 1.0 / pMult
                if not rageDoublePauseActive and math.random() < (0.75 * pMult) then
                    rageDoublePauseActive = true
                    rageNextPauseCooldown = math.random(5, 14)
                else
                    rageDoublePauseActive = false
                    rageNextPauseCooldown = math.random(math.floor((75 + rageKickCount * 14) * cdMult),
                        math.floor((140 + rageKickCount * 20) * cdMult))
                end
            end
        end
    else
        ragePauseTimer = 0
        rageDoublePauseActive = false
    end

    if kickStunTimer > 0 then
        kickStunTimer = kickStunTimer - 1
        canDamage = false
        past = history[1]
        if past ~= nil then
            past.x = past.x + kickVelX
            past.y = past.y + kickVelY
            past.z = past.z + kickVelZ
            kickVelX = kickVelX * 0.85
            kickVelZ = kickVelZ * 0.85
            kickVelY = math.max(kickVelY - 2.5, -35.0)
            local floorH = find_floor_height(past.x, past.y + 60, past.z)
            if floorH ~= nil and floorH > -11000 and past.y <= floorH then
                past.y = floorH
                kickVelY = 0
                past.onGround = true
            else
                past.onGround = false
            end
            if kickStunTimer > 12 then
                past.yaw = past.yaw + 4096
            else
                past.pitch = 0
                past.roll = 0
            end
            past.animAccel = 0
        end
    elseif spawnWaitTimer > 0 then
        if not standing and not inSafeSpot and not inDialogOrDoor then
            spawnWaitTimer = spawnWaitTimer - 1
        end
        return
    elseif isRage and cfg.ragePauses and ragePauseTimer > 0 then
        canDamage = (not inDialogOrDoor) and (not inCannon)
        past = history[1]
        if past ~= nil then
            past.animAccel = 0
        end
    elseif not isRage and standing and botOnGround and not inSafeSpot and not inDialogOrDoor then
        canDamage = (not inDialogOrDoor) and (not inCannon)
        past = history[1]
        if past ~= nil then
            past.curAnim = animInfo.curAnim
            past.animFrame = animInfo.animFrame
            past.animAccel = animInfo.animAccel
            past.isSleeping = isSleeping
        end
    else
        -- В диалогах/дверях урон отключён, но клон продолжает медленно идти; на уступах/деревьях/пушках урон активен
        local isInsideOrShotCannon = (m.action == ACT_IN_CANNON) or (m.action == ACT_SHOT_FROM_CANNON) or
                                         (m.action == ACT_DISAPPEARED) or
                                         (m.marioObj ~= nil and m.marioObj.oIntangibleTimer ~= 0) or
                                         (m.usedObj ~= nil and obj_has_behavior_id ~= nil and
                                             obj_has_behavior_id(m.usedObj, id_bhvCannon) == 1)

        local inCannon = cfg.nerfCannons and isInsideOrShotCannon
        canDamage = (not inDialogOrDoor) and (not inCannon)
        local steps = 1

        if isRage then
            local effectiveMinHist = math.max(8, RAGE_MIN_HISTORY - rageKickCount * 2)
            local effectiveRageSpeed = cfg.rageExtraSpeed + (rageKickCount * cfg.rageKickSpeedBonus)
            if #history > effectiveMinHist then
                speedAccum = speedAccum + effectiveRageSpeed
                while speedAccum >= 1.0 do
                    steps = steps + 1
                    speedAccum = speedAccum - 1.0
                end
            else
                speedAccum = 0
            end
        elseif isChasing and #history > 12 then
            speedAccum = speedAccum + cfg.chaseExtraSpeed
            if speedAccum >= 1.0 then
                steps = 2
                speedAccum = speedAccum - 1.0
            end
        elseif not isChasing and not standing and #history < cfg.delayFrames then
            speedAccum = speedAccum + 0.25
            if speedAccum >= 1.0 then
                steps = 0
                speedAccum = speedAccum - 1.0
            end
        else
            speedAccum = 0
        end

        if not isRage and not isChasing and steps > 0 and cfg.baseSlowdown > 0 then
            baseSlowAccum = baseSlowAccum + cfg.baseSlowdown
            if baseSlowAccum >= 1.0 then
                steps = steps - 1
                baseSlowAccum = baseSlowAccum - 1.0
            end
        else
            baseSlowAccum = 0
        end

        -- Водяной нёрф
        if cfg.nerfWater and botInWater and steps > 0 and cfg.waterSlowdown > 0 then
            slowAccum = slowAccum + cfg.waterSlowdown
            if slowAccum >= 1.0 then
                steps = steps - 1
                slowAccum = slowAccum - 1.0
            end
        else
            slowAccum = 0
        end

        -- Единый нёрф замедления для уступов (края платформы), деревьев, пушек и диалогов/дверей
        -- Работает во ВСЕХ режимах (включая Rage Mode и паузу игрока) вместо полной остановки!
        if (inSafeSpot or inDialogOrDoor) and steps > 0 then
            local nerfFactor = cfg.nerfSlowdownFactor or 0.72
            nerfSlowAccum = (nerfSlowAccum or 0) + (steps * nerfFactor)
            while nerfSlowAccum >= 1.0 and steps > 0 do
                steps = steps - 1
                nerfSlowAccum = nerfSlowAccum - 1.0
            end
        else
            nerfSlowAccum = 0
        end

        for i = 1, steps do
            if #history > 1 then
                past = table.remove(history, 1)
            end
        end
        if past == nil then
            past = history[1]
        end
    end

    local currentOffset = past.isSleeping and 0 or (past.yOffset or 0)
    local groundPosY = past.y + currentOffset

    -- Теперь cloneObj создаётся РОВНО в тот момент, когда spawnWaitTimer дошёл до 0!
    if cloneObj == nil or cloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        emergeTimer = 60 -- 2 секунды подъёма из-под земли
        cloneObj = spawn_non_sync_object(id_bhvStaticObject, E_MODEL_MARIO, past.x, groundPosY - 180.0, past.z, nil)
        if cloneObj ~= nil and play_sound ~= nil then
            play_sound(SOUND_GENERAL_BREAK_BOX, gfx.cameraToObject)
        end
    end

    local isEmerging = false
    local posY = groundPosY
    local emergePitch = 0

    if (emergeTimer or 0) > 0 then
        isEmerging = true
        emergeTimer = emergeTimer - 1
        local progress = 1.0 - (emergeTimer / 60.0)
        posY = groundPosY - 180.0 * (1.0 - progress)
        emergePitch = math.floor(-0x2200 * (1.0 - progress))
        canDamage = false

        if emergeTimer % 2 == 0 and spawn_non_sync_object ~= nil then
            spawn_non_sync_object(id_bhvMistCircParticleSpawner, E_MODEL_MIST, past.x, past.y + 8.0, past.z, nil)
        end
        if emergeTimer % 6 == 0 and set_camera_shake_from_point ~= nil then
            set_camera_shake_from_point(SHAKE_POS_SMALL, past.x, past.y, past.z)
        end
    end

    if cloneObj == nil or cloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        cloneObj = spawn_non_sync_object(id_bhvStaticObject, E_MODEL_MARIO, past.x, posY, past.z, nil)
    end
    if cloneObj ~= nil then
        cloneObj.hookRender = 1
        obj_set_model_extended(cloneObj, obj_get_model_id_extended(m.marioObj))
        cloneObj.globalPlayerIndex = gNetworkPlayers[0].globalIndex
        cloneObj.oPosX = past.x
        cloneObj.oPosY = posY
        cloneObj.oPosZ = past.z
        -- Отслеживание VHS-статусов (PAUSE / PLAY / FF>>) без мигания
        if cloneVhsPlayTimer > 0 then
            cloneVhsPlayTimer = cloneVhsPlayTimer - 1
        end

        if cloneObj ~= nil then
            local movedDist = math.sqrt((cloneObj.oPosX - (prevCloneX or cloneObj.oPosX)) ^ 2 +
                                            (cloneObj.oPosZ - (prevCloneZ or cloneObj.oPosZ)) ^ 2)
            prevCloneX = cloneObj.oPosX
            prevCloneZ = cloneObj.oPosZ

            local forcedPause = isEmerging or (spawnWaitTimer > 0) or (kickStunTimer > 0) or (ragePauseTimer > 0) or
                                    wasInSafeSpot
            if movedDist < 0.5 or forcedPause then
                stoppedFramesCounter = (stoppedFramesCounter or 0) + 1
            else
                stoppedFramesCounter = 0
            end

            -- Настоящая пауза срабатывает только после 5 кадров стояния (или принудительной паузы)
            local currentlyStopped = forcedPause or ((stoppedFramesCounter or 0) >= 5)

            -- Если вышел из паузы и пошёл -> запускаем надпись PLAY на 55 кадров
            if isCloneStopped and not currentlyStopped then
                cloneVhsPlayTimer = 55
            end
            isCloneStopped = currentlyStopped

            if isRage then
                cloneVhsState = "none"
            elseif currentlyStopped then
                cloneVhsState = "pause"
            elseif cloneVhsPlayTimer > 0 then
                -- PLAY показывается чётко и не перекрывается сразу после старта
                cloneVhsState = "play"
            elseif isChasing then
                cloneVhsState = "ff"
            else
                cloneVhsState = "none"
            end
        else
            stoppedFramesCounter = 0
            isCloneStopped = false
            cloneVhsState = "none"
        end

        -- Выравниваем клона при приземлении после полёта, чтобы модель не оставалась перекошенной
        if past.onGround and not past.inWater then
            past.pitch = 0
            past.roll = 0
        end

        local finalPitch = isEmerging and emergePitch or past.pitch
        local finalRoll = past.roll or 0

        -- Добавляем лёгкий аналоговый глитч-перекос при обычном беге (чуть мягче, чем у второго клона)
        if not isEmerging and not isCloneStopped and math.random(1, 4) == 1 then
            finalRoll = finalRoll + math.random(-1100, 1100)
            finalPitch = finalPitch + math.random(-700, 700)
        end

        cloneObj.oFaceAngleYaw = past.yaw
        cloneObj.oFaceAnglePitch = finalPitch
        cloneObj.oFaceAngleRoll = finalRoll
        local cGfx = cloneObj.header.gfx
        vec3f_set(cGfx.pos, past.x, posY, past.z)
        vec3s_set(cGfx.angle, finalPitch, past.yaw, finalRoll)
        vec3f_set(cGfx.scale, past.scaleX, past.scaleY, past.scaleZ)

        if isEmerging then
            cGfx.animInfo.curAnim = animInfo.curAnim
            cGfx.animInfo.animFrame = 0
            cGfx.animInfo.animAccel = 0
        elseif past.curAnim ~= nil then
            cGfx.animInfo.curAnim = past.curAnim
            -- Рваная покадровая анимация с пропуском кадров и отключённой интерполяцией
            local choppyFrame = math.floor((past.animFrame or 0) / 4) * 4
            if math.random(1, 9) == 1 then
                choppyFrame = 0 -- Периодический срыв в начальную позу
            end
            cGfx.animInfo.animFrame = choppyFrame
            cGfx.animInfo.animAccel = 0
        end

        cloneObj.oOpacity = (kickStunTimer > 0) and math.random(70, 110) or math.random(120, 165)
        spawn_white_fire_aura(past.x, past.y, past.z)
        if spawnWaitTimer <= 0 then
            local kickResult = try_kick_clone(m, past, gfx)
            if kickResult == "black_mode" then
                return
            elseif kickResult == "hit" then
                canDamage = false
                wasStunned = true
            end
        end
        local dx = m.pos.x - past.x
        local dy = m.pos.y - past.y
        local dz = m.pos.z - past.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
        if canDamage and kickStunTimer <= 0 then
            if cfg.rageAllowed and not standing and not inSafeSpot and not inDialogOrDoor then
                chaseTimer = chaseTimer + 1
            end
            if isRage and cfg.blackModeEnabled and (cfg.randomBlackModeChance or 0) > 0 then
                if (chaseTimer % 30 == 0) and math.random() < cfg.randomBlackModeChance then
                    activate_black_mode(past.x, past.y, past.z, past.yaw, gfx)
                    return
                end
            end
            if cfg.rageAllowed and not isRage and (cfg.perpetualRage or chaseTimer >= cfg.rageTimeFrames) then
                isRage = true
                spawn_electric_pulse_ring(past.x, past.y, past.z)
                play_sound(SOUND_OBJ_BOWSER_LAUGH, gfx.cameraToObject)
            end
            if not isRage then
                if dist > cfg.chaseRadius then
                    isChasing = true
                elseif dist < cfg.catchupRadius then
                    isChasing = false
                end
            end
            if isRage or dist < SOUND_RADIUS then
                play_sound(SOUND_MOVING_SHOCKED, cGfx.cameraToObject)
            end
            local effectiveKillRadius = cfg.killRadius + (isRage and (rageKickCount * 4) or 0)
            if not inCannon and dist < effectiveKillRadius then
                if isInsideOrShotCannon then
                    -- 1. Сбрасываем все активные пушки поблизости, чтобы ни одна не удерживала камеру
                    if obj_get_first_with_behavior_id ~= nil and id_bhvCannon ~= nil then
                        local cObj = obj_get_first_with_behavior_id(id_bhvCannon)
                        while cObj ~= nil do
                            if cObj.oAction ~= 0 then
                                cObj.oAction = 0
                                cObj.oTimer = 0
                            end
                            cObj = obj_get_next_with_same_behavior_id(cObj)
                        end
                    end
                    m.usedObj = nil

                    -- 2. Поднимаем Марио выше триггера пушки и возвращаем осязаемость
                    m.pos.y = m.pos.y + 120.0
                    if m.marioObj ~= nil then
                        m.marioObj.oIntangibleTimer = 0
                        m.marioObj.header.gfx.node.flags = (m.marioObj.header.gfx.node.flags | GRAPH_RENDER_ACTIVE)
                    end

                    -- 3. Жёстко сбрасываем режим камеры пушки в gLakituState и m.area.camera
                    local defaultCamMode = (m.area ~= nil and m.area.camera ~= nil and m.area.camera.defMode) or
                                               CAMERA_MODE_8_DIRECTIONS
                    if m.area ~= nil and m.area.camera ~= nil and set_camera_mode ~= nil then
                        set_camera_mode(m.area.camera, defaultCamMode, 1)
                    end
                    if gLakituState ~= nil then
                        gLakituState.mode = defaultCamMode
                        gLakituState.defMode = defaultCamMode
                    end

                    -- 4. Запускаем смерть (или ресет) без застревания
                    shockedByClone = true
                    wasShockedByCloneInLife = true
                    m.health = 0x100
                    m.hurtCounter = 32
                    deathStaticTimer = 18
                    noSignalTimer = 85
                    set_mario_action(m, ACT_HARD_BACKWARD_AIR_KB, 0)
                    play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                    reset_clone()
                else
                    -- Обычный удар током вне пушки
                    shockedByClone = true
                    wasShockedByCloneInLife = true
                    cloneHitCount = (cloneHitCount or 0) + 1
                    m.hurtCounter = 32
                    if m.health <= 0x500 then
                        deathStaticTimer = 18
                        noSignalTimer = 85
                    end
                    set_mario_action(m, ACT_SHOCKED, 0)
                    play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                    reset_clone()
                end
            end
        end
    end
    update_proximity_camera_shake(m)
end
