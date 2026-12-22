-- 04_clone_ai.lua: ИИ преследования, усиление Rage Mode при пинках, Black Mode и логика Глаза
local CROUCH_ACTIONS = {
    [ACT_CROUCHING] = true,
    [ACT_CROUCH_SLIDE] = true,
    [ACT_START_CROUCHING] = true,
    [ACT_STOP_CROUCHING] = true,
    [ACT_CRAWLING] = true,
    [ACT_START_CRAWLING] = true,
    [ACT_STOP_CRAWLING] = true
}

local function get_model_y_offset(m)
    if m == nil or m.marioObj == nil then
        return 0
    end

    local act = m.action
    if act == ACT_SLEEPING or act == ACT_START_SLEEPING or act == ACT_SHIVERING then
        return 0
    end

    local scaleY = (m.marioObj.header.gfx ~= nil) and m.marioObj.header.gfx.scale.y or 1.0
    local baseOffset = (cfg.cloneHeightOffset ~= nil) and cfg.cloneHeightOffset or 50
    return baseOffset * scaleY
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
    if not cfg.cloneEnabled then
        return nil
    end

    -- 1. Сколько кадров истории (шагов) клону оставалось пройти до двери
    local remainingSteps = #history
    if isBlackMode and #duoHistory > 0 then
        remainingSteps = #duoHistory
    end
    if cloneObj == nil and (spawnWaitTimer or 0) > 0 then
        remainingSteps = remainingSteps + spawnWaitTimer
    end

    if remainingSteps <= 0 then
        remainingSteps = 25
    end

    -- 2. Вычисляем базовую скорость клона
    local effectiveStepsPerFrame = 1.0
    local activeRage = isRage or (isBlackMode and cfg.duoProblemsRage)

    if activeRage then
        local effectiveRageSpeed = cfg.rageExtraSpeed + (rageKickCount * cfg.rageKickSpeedBonus)
        effectiveStepsPerFrame = 1.0 + effectiveRageSpeed
    elseif isChasing or duoIsChasing then
        effectiveStepsPerFrame = 1.0 + cfg.chaseExtraSpeed
    else
        effectiveStepsPerFrame = math.max(0.25, 1.0 - (cfg.baseSlowdown or 0))
    end

    -- 3. Применяем замедление Nerfs Slowdown % на дверях (чем выше процент, тем дольше клон идёт через дверь)
    local nerfFactor = (cfg.nerfSlowdownFactor ~= nil) and cfg.nerfSlowdownFactor or 0.72
    local doorSpeedMult = math.max(0.12, 1.0 - nerfFactor)
    effectiveStepsPerFrame = effectiveStepsPerFrame * doorSpeedMult

    -- 4. Ограничиваем задержку (от 0.5 сек при 0% нёрфа до 18 сек при сильном замедлении)
    local travelFrames = math.floor(remainingSteps / effectiveStepsPerFrame)
    return math.max(15, math.min(540, travelFrames))
end

local function is_non_reset_cutscene(m)
    local act = m.action
    if act == ACT_PUTTING_ON_CAP or act == ACT_READING_NPC_DIALOG or act == ACT_READING_SIGN or act ==
        ACT_READING_AUTOMATIC_DIALOG or act == ACT_WAITING_FOR_DIALOG or act == ACT_PULLING_DOOR or act ==
        ACT_PUSHING_DOOR or act == ACT_UNLOCKING_KEY_DOOR or act == ACT_UNLOCKING_STAR_DOOR or act ==
        ACT_ENTERING_STAR_DOOR or act == ACT_WARP_DOOR_SPAWN or act == ACT_DISAPPEARED then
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
    blackModeDurationFrames = 0
    hallucinations = {}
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

local function trigger_clone_grab(m)
    local gfx = m.marioObj.header.gfx
    local animInfo = gfx.animInfo

    local floorH = find_floor_height(m.pos.x, m.pos.y + 80.0, m.pos.z)
    local baseFloorY = (floorH ~= nil and floorH > -11000 and m.pos.y <= floorH + 12.0) and floorH or m.pos.y

    -- Используем точно ту же логику высоты и масштаба, что и у клона
    local playerX = m.pos.x
    local playerY = baseFloorY + get_model_y_offset(m)
    local playerZ = m.pos.z
    local playerYaw = m.faceAngle.y
    local playerPitch = gfx.angle.x or 0
    local playerRoll = gfx.angle.z or 0
    local lastCurAnim = animInfo.curAnim
    local lastFrame = animInfo.animFrame or 0

    -- Вызываем штатный удар током ACT_SHOCKED для гибели игрока, но обнуляем скорость, чтобы не толкало
    set_mario_action(m, ACT_SHOCKED, 0)
    m.forwardVel = 0
    m.vel.x = 0
    m.vel.y = 0
    m.vel.z = 0

    if cfg.grabSilhouetteEnabled then
        local frontDist = 30.0
        grabPosX = playerX + sins(playerYaw) * frontDist
        grabPosZ = playerZ + coss(playerYaw) * frontDist
        grabPosY = playerY
        grabYaw = atan2s(playerZ - grabPosZ, playerX - grabPosX)
        grabAnimTimer = 25

        if spawn_shared_stop_silhouette ~= nil then
            spawn_shared_stop_silhouette(m, playerX, playerY, playerZ, playerYaw, playerPitch, playerRoll, lastCurAnim,
                lastFrame)
        end
    else
        reset_clone()
    end
end

local function apply_clone_hit_to_player(m)
    if shockedByClone or (grabAnimTimer or 0) > 0 or m.health <= 0x0FF then
        return
    end

    shockedByClone = true
    wasShockedByCloneInLife = true
    cloneHitCount = (cloneHitCount or 0) + 1

    -- 0x0FF — гарантированный 0 делений HP в sm64coopdx и Character Select (без зависания на 1 HP и без двойной смерти)
    m.health = 0x0FF
    m.hurtCounter = 0
    m.invincTimer = 30

    deathStaticTimer = 18
    noSignalTimer = 85
    if play_death_screamer_sound ~= nil then
        play_death_screamer_sound()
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
        duoBaseSlowAccum = 0
        duoNerfSlowAccum = 0
        duoWaterSlowAccum = 0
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

    -- 1. Запись истории (не раздуваем буфер лишними кадрами, пока игрок висит на уступе/дереве)
    local lastEntry = duoHistory[#duoHistory]
    local movedSinceLast = (lastEntry == nil) or
                               (math.abs(m.pos.x - lastEntry.x) > 1.0 or math.abs(m.pos.y - lastEntry.y) > 1.0 or
                                   math.abs(m.pos.z - lastEntry.z) > 1.0)

    if #duoHistory == 0 or (not standing and (not inSafeSpot or movedSinceLast)) then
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

    -- 2. Паузы в Rage Mode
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

    -- 3. Выбор кадра и расчёт шагов с учётом nerfSlowdownFactor
    local past = nil
    local botOnGround = (duoHistory[1] ~= nil and duoHistory[1].onGround)
    local botInWater = (duoHistory[1] ~= nil and duoHistory[1].inWater)
    local nerfFactor = (cfg.nerfSlowdownFactor ~= nil) and cfg.nerfSlowdownFactor or 0.72
    local isNerfedZone = (inSafeSpot or inDialogOrDoor) and (nerfFactor > 0)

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
        elseif duoIsChasing and not isNerfedZone and #duoHistory > 12 then
            duoSpeedAccum = duoSpeedAccum + (cfg.chaseExtraSpeed or 0.45)
            if duoSpeedAccum >= 1.0 then
                steps = 2
                duoSpeedAccum = duoSpeedAccum - 1.0
            end
        elseif not duoIsChasing and not standing and not isNerfedZone and #duoHistory < cfg.delayFrames then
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

        -- Применяем единый ползунок Nerfs Slowdown % ко второму клону
        if isNerfedZone and steps > 0 then
            if nerfFactor >= 0.95 then
                steps = 0
                duoNerfSlowAccum = 0
            else
                duoNerfSlowAccum = duoNerfSlowAccum + (steps * nerfFactor)
                while duoNerfSlowAccum >= 1.0 and steps > 0 do
                    steps = steps - 1
                    duoNerfSlowAccum = duoNerfSlowAccum - 1.0
                end
            end
        else
            duoNerfSlowAccum = 0
        end

        if steps == 0 then
            duoIsStopped = true
            past = duoHistory[1]
            if past ~= nil then
                past.animAccel = 0
            end
        else
            for i = 1, steps do
                if #duoHistory > 1 then
                    past = table.remove(duoHistory, 1)
                end
            end
            if past == nil then
                past = duoHistory[1]
            end
        end
    end

    if past == nil then
        return
    end

    -- 4. Отрисовка, кривая дефектная анимация и прозрачность второго клона
    local currentOffset = past.isSleeping and 0 or get_model_y_offset(m)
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

        local auraModel = E_MODEL_WHITE_PARTICLE
        if duoRageActive then
            auraModel = E_MODEL_RED_FLAME
        elseif duoIsChasing then
            auraModel = E_MODEL_BLUE_FLAME
        end
        spawn_non_sync_object(id_bhvWhiteFire, auraModel, past.x + math.random(-25, 25), past.y + math.random(10, 90),
            past.z + math.random(-25, 25), nil)

        local dx = m.pos.x - past.x
        local dy = m.pos.y - past.y
        local dz = m.pos.z - past.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

        if not duoRageActive and not isNerfedZone then
            if dist > cfg.chaseRadius then
                duoIsChasing = true
            elseif dist < cfg.catchupRadius then
                duoIsChasing = false
            end
        elseif isNerfedZone then
            duoIsChasing = false
        end
        local inCannon = cfg.nerfCannons and
                             ((m.action == ACT_IN_CANNON) or (m.action == ACT_SHOT_FROM_CANNON) or
                                 (m.action == ACT_DISAPPEARED))
        if not inCannon and not inDialogOrDoor and dist < cfg.killRadius then
            apply_clone_hit_to_player(m)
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

        local nerfFactor = (cfg.nerfSlowdownFactor ~= nil) and cfg.nerfSlowdownFactor or 0.72
        if nerfFactor > 0 then
            blackSpawnGraceTimer = math.max(blackSpawnGraceTimer or 0, math.floor(75 + 120 * nerfFactor))
        end
    end

    if (blackSpawnGraceTimer or 0) <= 0 then
        blackModeDurationFrames = (blackModeDurationFrames or 0) + 1
    end

    if (eyeGraceTimer or 0) > 0 then
        eyeGraceTimer = eyeGraceTimer - 1
    end

    eyeTimer = eyeTimer - 1

    if eyeState == "hidden" then
        if eyeTimer <= 0 then
            eyeState = "warning"
            eyeTimer = cfg.eyeWarningFrames or 36
            play_sound(SOUND_OBJ_BOO_BOUNCE_TOP, gfx.cameraToObject)
        end
    elseif eyeState == "warning" then
        if eyeTimer <= 0 then
            eyeState = "open"
            local baseOpen = cfg.eyeOpenFrames or 135 -- ~4.5 - 5 секунд по умолчанию
            eyeTimer = math.random(math.max(45, baseOpen - 15), baseOpen + 15)
            eyeGraceTimer = 8
            play_sound(SOUND_OBJ_MAD_PIANO_CHOMPING, gfx.cameraToObject)
        end
    elseif eyeState == "open" then
        if eyeTimer <= 0 then
            eyeState = "hidden"
            eyeTimer = math.random(120, 260)
            if randomize_eye_position ~= nil then
                randomize_eye_position()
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
            apply_clone_hit_to_player(m)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            trigger_clone_grab(m, m.pos.x, m.pos.y, m.pos.z, m.faceAngle.y, 0, 0)
            return
        end
    else
        -- Глаз закрыт: клон постоянно крадётся к игроку со скоростью blackCloneSpeed и делает быстрые наскоки!
        if cfg.blackLungeEnabled then
            if blackLungeState == "idle" then
                if distXZ > 1.0 then
                    blackCloneYaw = atan2s(dz, dx)
                    local creepSpeed = (cfg.blackCloneSpeed or 45.0) * 0.32 * (isOverdriveActive and 11.0 or 1.0)
                    if distXZ > 180.0 then
                        blackCloneX = blackCloneX + (dx / distXZ) * creepSpeed
                        blackCloneZ = blackCloneZ + (dz / distXZ) * creepSpeed
                    end
                end
                blackLungeTimer = (blackLungeTimer or 90) - 1
                if blackLungeTimer <= 0 and dist3D < 1300.0 then
                    blackLungeState = "windup"
                    blackLungeTimer = 22 -- Предупреждение (~0.75 сек) с индикатором
                    local src = gGlobalSoundSource or {
                        x = 0,
                        y = 0,
                        z = 0
                    }
                    if SOUND_OBJ_BOWSER_LAUGH ~= nil then
                        play_sound(SOUND_OBJ_BOWSER_LAUGH, src)
                    end
                    if SOUND_OBJ_MAD_PIANO_CHOMPING ~= nil then
                        play_sound(SOUND_OBJ_MAD_PIANO_CHOMPING, src)
                    end
                    spawn_electric_pulse_ring(blackCloneX, blackCloneY, blackCloneZ)
                end
            elseif blackLungeState == "windup" then
                if distXZ > 1.0 then
                    blackCloneYaw = atan2s(dz, dx)
                end
                blackCloneY = blackCloneY + 2.5
                blackLungeTimer = blackLungeTimer - 1
                if blackLungeTimer <= 0 then
                    blackLungeState = "lunging"
                    blackLungeTimer = 42
                    local spd = (cfg.blackLungeSpeed or 36.0) * (isOverdriveActive and 11.0 or 1.0)
                    local totalDist = math.max(1.0, dist3D)
                    blackLungeVelX = (dx / totalDist) * spd
                    blackLungeVelY = (dy / totalDist) * spd
                    blackLungeVelZ = (dz / totalDist) * spd
                    if cloneObj ~= nil then
                        local src = gGlobalSoundSource or {
                            x = 0,
                            y = 0,
                            z = 0
                        }
                        if SOUND_OBJ_BOWSER_ROAR ~= nil then
                            play_sound(SOUND_OBJ_BOWSER_ROAR, src)
                        end
                        if SOUND_GENERAL_BOWSER_BOMB_EXPLOSION ~= nil then
                            play_sound(SOUND_GENERAL_BOWSER_BOMB_EXPLOSION, src)
                        end
                        if SOUND_ACTION_FLYING_FAST ~= nil then
                            play_sound(SOUND_ACTION_FLYING_FAST, src)
                        end
                    end
                end
            elseif blackLungeState == "lunging" then
                blackCloneX = blackCloneX + blackLungeVelX
                blackCloneY = blackCloneY + blackLungeVelY
                blackCloneZ = blackCloneZ + blackLungeVelZ
                blackLungeTimer = blackLungeTimer - 1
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
                    blackLungeState = "recover"
                    blackLungeTimer = math.max(20, math.floor((cfg.blackLungeStunFrames or 55) * 0.6))
                    blackLungeVelX = blackLungeVelX * 0.3
                    blackLungeVelY = 0
                    blackLungeVelZ = blackLungeVelZ * 0.3
                end
            elseif blackLungeState == "recover" then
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
        if m.marioObj ~= nil and m.marioObj.header.gfx.animInfo.curAnim ~= nil then
            cGfx.animInfo.curAnim = m.marioObj.header.gfx.animInfo.curAnim
        end
        if MARIO_ANIM_WATER_IDLE ~= nil then
            cGfx.animInfo.animID = MARIO_ANIM_WATER_IDLE
        end
        cGfx.animInfo.animFrame = 0
        cGfx.animInfo.animAccel = 0
        cloneObj.oOpacity = 255
        spawn_white_fire_aura(blackCloneX, blackCloneY, blackCloneZ)
        if dist3D < cfg.killRadius then
            apply_clone_hit_to_player(m)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            trigger_clone_grab(m, m.pos.x, m.pos.y, m.pos.z, m.faceAngle.y, 0, 0)
        end
    end
    update_proximity_camera_shake(m)
end

local function spawn_rainbow_ground_beams(m)
    local count = cfg.rainbowBeamCount or 3
    for i = 1, count do
        local spawnAng = (i == 1) and (m.faceAngle.y + math.random(-4500, 4500)) or math.random(0, 65535)
        local spawnDist = (i == 1) and math.random(120, 240) or math.random(160, 400)
        local bx = m.pos.x + sins(spawnAng) * spawnDist
        local bz = m.pos.z + coss(spawnAng) * spawnDist
        local floorH = find_floor_height(bx, m.pos.y + 150.0, bz)
        local by = (floorH ~= nil and floorH > -11000) and floorH or m.pos.y

        -- Направляем луч круто вверх в небо (70°..88°) с лёгким наклоном в сторону игрока
        local aimYaw = atan2s(m.pos.z - bz, m.pos.x - bx) + math.random(-3500, 3500)
        local pitchRad = math.rad(math.random(70, 88))

        table.insert(rainbowBeams, {
            x = bx,
            y = by,
            z = bz,
            yaw = aimYaw,
            pitch = pitchRad,
            length = 950.0, -- Высокий луч вверх
            widthRadius = 85.0, -- Увеличенный радиус поражения под ширину луча
            state = "warn",
            timer = 32
        })
    end
    local src = gGlobalSoundSource or {
        x = 0,
        y = 0,
        z = 0
    }
    if SOUND_OBJ_BOO_BOUNCE_TOP ~= nil then
        play_sound(SOUND_OBJ_BOO_BOUNCE_TOP, src)
    end
end

local function is_player_touching_rainbow_ribbon(m, beam)
    local dirX = sins(beam.yaw) * math.cos(beam.pitch)
    local dirY = math.sin(beam.pitch)
    local dirZ = coss(beam.yaw) * math.cos(beam.pitch)

    -- Вектор от основания луча до центра тела игрока
    local px = m.pos.x - beam.x
    local py = (m.pos.y + 50.0) - beam.y
    local pz = m.pos.z - beam.z

    -- Проекция на ось луча
    local proj = px * dirX + py * dirY + pz * dirZ
    if proj < -20.0 or proj > (beam.length + 20.0) then
        return false
    end

    -- Ближайшая точка на центральной линии радуги
    local closestX = beam.x + dirX * proj
    local closestY = beam.y + dirY * proj
    local closestZ = beam.z + dirZ * proj

    local dx = m.pos.x - closestX
    local dy = (m.pos.y + 50.0) - closestY
    local dz = m.pos.z - closestZ
    local distSq = dx * dx + dy * dy + dz * dz

    return distSq <= (beam.widthRadius * beam.widthRadius)
end

local function update_rainbow_beams(m)
    -- Не спавним лучи и не наносим урон во время спавна, катсцен, прыжка в картину или неуязвимости
    local actionGroup = (m.action & ACT_GROUP_MASK)
    local isIntangible = (m.marioObj ~= nil and m.marioObj.oIntangibleTimer ~= 0)
    if (rainbowSpawnGraceTimer or 0) > 0 or actionGroup == ACT_GROUP_CUTSCENE or actionGroup == ACT_GROUP_AUTOMATIC or
        isIntangible then
        if rainbowBeams ~= nil and #rainbowBeams > 0 then
            clear_rainbow_beams()
        end
        return
    end

    rainbowBeamTimer = (rainbowBeamTimer or 90) - 1
    if rainbowBeamTimer <= 0 then
        rainbowBeamTimer = cfg.rainbowBeamCooldown or 120
        spawn_rainbow_ground_beams(m)
    end

    local gfx = m.marioObj.header.gfx

    -- 1. Обновляем и подсвечиваем частицами оставшиеся следы на земле под лучами
    if rainbowGroundTraces ~= nil then
        for i = #rainbowGroundTraces, 1, -1 do
            local tr = rainbowGroundTraces[i]
            tr.timer = tr.timer - 1
            if tr.timer <= 0 then
                table.remove(rainbowGroundTraces, i)
            elseif tr.timer % 2 == 0 and spawn_rainbow_ground_trace_particles ~= nil then
                spawn_rainbow_ground_trace_particles(tr.x, tr.y, tr.z, tr.yaw)
            end
        end
    end

    -- 2. Обновляем сами лучи и их 3D-частицы
    for i = #rainbowBeams, 1, -1 do
        local beam = rainbowBeams[i]
        beam.timer = beam.timer - 1

        if beam.state == "warn" then
            if beam.timer % 3 == 0 and spawn_rainbow_beam_visual ~= nil then
                spawn_rainbow_beam_visual(beam.x, beam.y, beam.z, beam.yaw, beam.pitch, beam.length, true)
            end
            if beam.timer <= 0 then
                beam.state = "active"
                beam.timer = 55

                if rainbowGroundTraces == nil then
                    rainbowGroundTraces = {}
                end
                table.insert(rainbowGroundTraces, {
                    x = beam.x,
                    y = beam.y,
                    z = beam.z,
                    yaw = beam.yaw,
                    timer = 180
                })

                spawn_electric_pulse_ring(beam.x, beam.y, beam.z)
                local src = gGlobalSoundSource or {
                    x = 0,
                    y = 0,
                    z = 0
                }
                if SOUND_GENERAL_BOWSER_BOMB_EXPLOSION ~= nil then
                    play_sound(SOUND_GENERAL_BOWSER_BOMB_EXPLOSION, src)
                end
            end
        elseif beam.state == "active" then
            if beam.timer % 2 == 0 and spawn_rainbow_beam_visual ~= nil then
                spawn_rainbow_beam_visual(beam.x, beam.y, beam.z, beam.yaw, beam.pitch, beam.length, false)
            end

            if is_player_touching_rainbow_ribbon(m, beam) then
                apply_clone_hit_to_player(m)
                set_mario_action(m, ACT_SHOCKED, 0)
                play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                reset_clone()
                return
            end

            if beam.timer <= 0 then
                table.remove(rainbowBeams, i)
            end
        end
    end
end

local function update_rainbow_mode_clone(m)
    rainbowHueTimer = (rainbowHueTimer or 0) + 1
    local gfx = m.marioObj.header.gfx
    local yOffset = get_model_y_offset(m)

    if not blackCloneInitialized then
        local backYaw = m.faceAngle.y + 32768
        blackCloneX = m.pos.x + sins(backYaw) * 520.0
        blackCloneZ = m.pos.z + coss(backYaw) * 520.0
        local floorH = find_floor_height(blackCloneX, m.pos.y + 120, blackCloneZ)
        blackCloneY = (floorH ~= nil and floorH > -11000) and floorH or m.pos.y
        blackCloneYaw = m.faceAngle.y
        blackCloneInitialized = true
    end

    local dx = m.pos.x - blackCloneX
    local dy = m.pos.y - blackCloneY
    local dz = m.pos.z - blackCloneZ
    local distXZ = math.sqrt(dx * dx + dz * dz)
    local dist3D = math.sqrt(dx * dx + dy * dy + dz * dz)

    if (rainbowSpawnGraceTimer or 0) > 0 then
        rainbowSpawnGraceTimer = rainbowSpawnGraceTimer - 1
        if distXZ > 1.0 then
            blackCloneYaw = atan2s(dz, dx)
        end
    else
        -- Полёты и наскоки (способность как у Тёмного режима)
        if blackLungeState == "idle" then
            if distXZ > 1.0 then
                blackCloneYaw = atan2s(dz, dx)
                local creepSpeed = (cfg.rainbowSpeed or 52.0) * 0.36 * (isOverdriveActive and 11.0 or 1.0)
                if distXZ > 140.0 then
                    blackCloneX = blackCloneX + (dx / distXZ) * creepSpeed
                    blackCloneZ = blackCloneZ + (dz / distXZ) * creepSpeed
                end
            end

            blackLungeTimer = (blackLungeTimer or 90) - 1
            if blackLungeTimer <= 0 and dist3D < 1500.0 then
                blackLungeState = "windup"
                blackLungeTimer = 20
                local src = gGlobalSoundSource or {
                    x = 0,
                    y = 0,
                    z = 0
                }
                if SOUND_OBJ_BOWSER_LAUGH ~= nil then
                    play_sound(SOUND_OBJ_BOWSER_LAUGH, src)
                end
                spawn_electric_pulse_ring(blackCloneX, blackCloneY, blackCloneZ)
            end
        elseif blackLungeState == "windup" then
            if distXZ > 1.0 then
                blackCloneYaw = atan2s(dz, dx)
            end
            blackCloneY = blackCloneY + 3.5
            blackLungeTimer = blackLungeTimer - 1
            if blackLungeTimer <= 0 then
                blackLungeState = "lunging"
                blackLungeTimer = 44
                local spd = (cfg.rainbowLungeSpeed or 48.0) * (isOverdriveActive and 11.0 or 1.0)
                local totalDist = math.max(1.0, dist3D)
                blackLungeVelX = (dx / totalDist) * spd
                blackLungeVelY = (dy / totalDist) * spd
                blackLungeVelZ = (dz / totalDist) * spd
                local src = gGlobalSoundSource or {
                    x = 0,
                    y = 0,
                    z = 0
                }
                if SOUND_OBJ_BOWSER_ROAR ~= nil then
                    play_sound(SOUND_OBJ_BOWSER_ROAR, src)
                end
                if SOUND_ACTION_FLYING_FAST ~= nil then
                    play_sound(SOUND_ACTION_FLYING_FAST, src)
                end
            end
        elseif blackLungeState == "lunging" then
            blackCloneX = blackCloneX + blackLungeVelX
            blackCloneY = blackCloneY + blackLungeVelY
            blackCloneZ = blackCloneZ + blackLungeVelZ
            blackLungeTimer = blackLungeTimer - 1

            if KICK_ACTIONS[m.action] and dist3D < (KICK_RADIUS + 45.0) then
                blackLungeState = "recover"
                blackLungeTimer = math.max(20, cfg.blackLungeStunFrames or 45)
                local pushAngle = m.faceAngle.y + ((math.random(0, 1) == 0) and -6500 or 6500)
                blackLungeVelX = sins(pushAngle) * 45.0
                blackLungeVelZ = coss(pushAngle) * 45.0
                blackLungeVelY = 20.0
                if cloneObj ~= nil then
                    play_sound(SOUND_ACTION_HIT, cloneObj.header.gfx.cameraToObject)
                    spawn_electric_pulse_ring(blackCloneX, blackCloneY, blackCloneZ)
                end
            elseif blackLungeTimer <= 0 then
                blackLungeState = "recover"
                blackLungeTimer = 25
                blackLungeVelX = blackLungeVelX * 0.3
                blackLungeVelY = 0
                blackLungeVelZ = blackLungeVelZ * 0.3
            end
        elseif blackLungeState == "recover" then
            blackCloneX = blackCloneX + blackLungeVelX
            blackCloneY = blackCloneY + blackLungeVelY
            blackCloneZ = blackCloneZ + blackLungeVelZ
            blackLungeVelX = blackLungeVelX * 0.82
            blackLungeVelY = blackLungeVelY * 0.82
            blackLungeVelZ = blackLungeVelZ * 0.82
            blackLungeTimer = blackLungeTimer - 1
            if blackLungeTimer <= 0 then
                blackLungeState = "idle"
                blackLungeTimer = cfg.rainbowLungeCooldown or 105
            end
        end

        -- Выпускает лучи из-под земли
        update_rainbow_beams(m)
        if shockedByClone then
            return
        end
    end

    local floorH = find_floor_height(blackCloneX, blackCloneY + 120.0, blackCloneZ)
    local targetY = m.pos.y
    if floorH ~= nil and floorH > -11000 and math.abs(floorH - m.pos.y) < 150.0 then
        targetY = floorH
    end
    blackCloneY = blackCloneY + (targetY - blackCloneY) * 0.18

    local posY = blackCloneY + yOffset
    if cloneObj == nil or cloneObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        cloneObj = spawn_non_sync_object(id_bhvStaticObject, obj_get_model_id_extended(m.marioObj), blackCloneX, posY,
            blackCloneZ, nil)
    end
    if cloneObj ~= nil then
        cloneObj.hookRender = 1
        obj_set_model_extended(cloneObj, obj_get_model_id_extended(m.marioObj))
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
        vec3f_set(cGfx.scale, 1.05, 1.05, 1.05)

        if m.marioObj ~= nil and m.marioObj.header.gfx.animInfo.curAnim ~= nil then
            cGfx.animInfo.curAnim = m.marioObj.header.gfx.animInfo.curAnim
        end
        if MARIO_ANIM_WATER_IDLE ~= nil then
            cGfx.animInfo.animID = MARIO_ANIM_WATER_IDLE
        end
        cGfx.animInfo.animFrame = 0
        cGfx.animInfo.animAccel = 0
        cloneObj.oOpacity = 255
        spawn_white_fire_aura(blackCloneX, blackCloneY, blackCloneZ)
        if dist3D < cfg.killRadius then
            apply_clone_hit_to_player(m)
            play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
            trigger_clone_grab(m, m.pos.x, m.pos.y, m.pos.z, m.faceAngle.y, 0, 0)
        end
    end
    update_proximity_camera_shake(m)
end

modeCycleTimer = 0
modeCycleIndex = 1
MODE_CYCLE_SEQUENCE = {"normal", "blue", "rage", "black", "rainbow"}

local function add_overdrive_bonus_seconds(sec)
    if not cfg.overdriveTimerEnabled or (sec or 0) <= 0 then
        return
    end
    local addFrames = math.floor(sec * 30)
    if isOverdriveActive then
        isOverdriveActive = false
        overdriveTimer = addFrames
    else
        overdriveTimer = (overdriveTimer or 0) + addFrames
    end
    overdriveMaxCurrentFrames = math.max(overdriveMaxCurrentFrames or 2700, overdriveTimer, (cfg.overdriveTimerSec or 90) * 30)
end

local warpBonusCooldown = 0
local overdriveInitialized = false

function update_clone_ai(m)
    if m.playerIndex ~= 0 then
        return
    end

    if isNcMenuOpen == true then
        return
    end

    if (warpBonusCooldown or 0) > 0 then
        warpBonusCooldown = warpBonusCooldown - 1
    end

    -- 1. Отслеживание варпов (+40 сек к Overdrive при обычном переходе без двойного срабатывания)
    local np = gNetworkPlayers[0]
    if np ~= nil then
        if not overdriveInitialized then
            overdriveInitialized = true
            lastWarpLevel = np.currLevelNum
            lastWarpArea = np.currAreaIndex
            lastWarpAct = np.currActNum
            overdriveTimer = math.max(30, (cfg.overdriveTimerSec or 90) * 30)
            overdriveMaxCurrentFrames = overdriveTimer
        elseif lastWarpLevel ~= np.currLevelNum or lastWarpArea ~= np.currAreaIndex then
            local isDeathRestart = (m.health <= 0x0FF) or shockedByClone
            lastWarpLevel = np.currLevelNum
            lastWarpArea = np.currAreaIndex
            lastWarpAct = np.currActNum
            prevTrackedCoins = m.numCoins

            if isDeathRestart then
                isOverdriveActive = false
                overdriveTimer = math.max(30, (cfg.overdriveTimerSec or 90) * 30)
                overdriveMaxCurrentFrames = overdriveTimer
            elseif warpBonusCooldown <= 0 then
                warpBonusCooldown = 45 -- Защита от повторного начисления при смене акта через пару кадров
                add_overdrive_bonus_seconds(cfg.overdriveWarpBonusSec or 40)
            end
        else
            lastWarpAct = np.currActNum
        end
    end

    -- 2. Отслеживание подбора монет (+1 сек за монету) и Звёзд (+3 минуты)
    if prevTrackedCoins == nil then
        prevTrackedCoins = m.numCoins
    elseif m.numCoins > prevTrackedCoins then
        local gainedCoins = m.numCoins - prevTrackedCoins
        add_overdrive_bonus_seconds(gainedCoins * (cfg.overdriveCoinBonusSec or 1))
    end
    prevTrackedCoins = m.numCoins

    if prevTrackedStars == nil then
        prevTrackedStars = m.numStars
    elseif m.numStars > prevTrackedStars then
        local gainedStars = m.numStars - prevTrackedStars
        add_overdrive_bonus_seconds(gainedStars * (cfg.overdriveStarBonusSec or 180))
    end
    prevTrackedStars = m.numStars

    -- 3. Откуп от Тёмного режима (Black Mode) за монеты (по умолчанию 50 монет)
    local bribeCost = cfg.blackBribeCoins or 0
    if cfg.cloneEnabled and isBlackMode and not cfg.perpetualBlackMode and bribeCost > 0 then
        if m.numCoins >= bribeCost then
            m.numCoins = m.numCoins - bribeCost
            prevTrackedCoins = m.numCoins

            isBlackMode = false
            isRage = false
            isChasing = false
            rageKickCount = 0
            blackCloneInitialized = false
            hallucinations = {}
            if cleanup_duo_clone ~= nil then
                cleanup_duo_clone()
            end
            reset_clone()

            local src = gGlobalSoundSource or { x = 0, y = 0, z = 0 }
            if SOUND_GENERAL_COIN ~= nil then
                play_sound(SOUND_GENERAL_COIN, src)
            end
            if SOUND_GENERAL2_RIGHT_ANSWER ~= nil then
                play_sound(SOUND_GENERAL2_RIGHT_ANSWER, src)
            end
            if djui_popup_create ~= nil then
                djui_popup_create(string.format("Paid %d coins to banish Black Mode!", bribeCost), 3)
            end
        end
    end

    -- 4. Обратный отсчёт таймера Overdrive
    if cfg.overdriveTimerEnabled then
        if not isOverdriveActive then
            if overdriveTimer <= 0 then
                overdriveTimer = math.max(30, (cfg.overdriveTimerSec or 90) * 30)
                overdriveMaxCurrentFrames = overdriveTimer
            end
            if cloneObj ~= nil and (emergeTimer or 0) <= 0 then
                overdriveTimer = overdriveTimer - 1
                if overdriveTimer <= 0 then
                    overdriveTimer = 0
                    isOverdriveActive = true
                    isRage = true
                    if SOUND_OBJ_BOWSER_ROAR ~= nil then
                        play_sound(SOUND_OBJ_BOWSER_ROAR, gGlobalSoundSource or { x = 0, y = 0, z = 0 })
                    end
                end
            end
        end
    else
        isOverdriveActive = false
        overdriveTimer = 0
    end

    -- Не обновляем таймер глаза и не атакуем игрока, пока открыта пауза или меню DJUI
    local inPauseMenu = (is_game_paused ~= nil and is_game_paused()) or
                            (djui_hud_is_pause_menu_created ~= nil and djui_hud_is_pause_menu_created()) or
                            (m.action == ACT_READING_AUTOMATIC_DIALOG or m.action == ACT_READING_NPC_DIALOG or m.action ==
                                ACT_READING_SIGN)
    if inPauseMenu then
        if blackEyes ~= nil then
            for _, eye in ipairs(blackEyes) do
                eye.graceTimer = math.max(eye.graceTimer or 0, 12)
            end
        end
        return
    end
    restore_player_appearance()
    if not cfg.cloneEnabled then
        if cloneObj ~= nil then
            reset_clone()
        end
        return
    end

    -- Рандомный режим: каждые N секунд перемешивает все настройки мода (кроме опций самого рандома)
    if cfg.randomModeEnabled then
        randomModeTimer = (randomModeTimer or ((cfg.randomModeIntervalSec or 20) * 30)) - 1

        -- Звуки с уровня Tick Tock Clock (бой больших часов и стук механизма) на последних 8 секундах
        if randomModeTimer > 0 and randomModeTimer <= 240 then
            local tickInterval = 20
            if randomModeTimer <= 45 then
                tickInterval = 4
            elseif randomModeTimer <= 90 then
                tickInterval = 7
            elseif randomModeTimer <= 150 then
                tickInterval = 12
            end

            if randomModeTimer % tickInterval == 0 then
                local src = gGlobalSoundSource or {
                    x = 0,
                    y = 0,
                    z = 0
                }
                if SOUND_GENERAL_BIG_CLOCK ~= nil then
                    play_sound(SOUND_GENERAL_BIG_CLOCK, src)
                end
                if randomModeTimer <= 90 and SOUND_GENERAL_SHORT_POUND1 ~= nil then
                    play_sound(SOUND_GENERAL_SHORT_POUND1, src)
                end
            end
        end

        if randomModeTimer <= 0 then
            randomModeTimer = math.max(150, (cfg.randomModeIntervalSec or 20) * 30)
            if apply_random_chaos_settings ~= nil then
                apply_random_chaos_settings()
            end
        end
    end

    m.marioObj.hookRender = 1

    -- Анимация захвата игрока при касании (клон держит игрока на месте под ударом током, не толкая его)
    if (grabAnimTimer or 0) > 0 then
        grabAnimTimer = grabAnimTimer - 1
        m.forwardVel = 0
        m.vel.x = 0
        m.vel.y = 0
        m.vel.z = 0
        m.faceAngle.y = atan2s(grabPosZ - m.pos.z, grabPosX - m.pos.x)

        if cloneObj ~= nil and cloneObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            cloneObj.hookRender = 1
            cloneObj.oPosX = grabPosX
            cloneObj.oPosY = grabPosY
            cloneObj.oPosZ = grabPosZ
            cloneObj.oFaceAngleYaw = grabYaw
            cloneObj.oFaceAnglePitch = 0
            cloneObj.oFaceAngleRoll = 0
            cloneObj.oOpacity = 235

            local cGfx = cloneObj.header.gfx
            vec3f_set(cGfx.pos, grabPosX, grabPosY, grabPosZ)
            vec3s_set(cGfx.angle, 0, grabYaw, 0)
            if lastCloneAnimPtr ~= nil then
                cGfx.animInfo.curAnim = lastCloneAnimPtr
                cGfx.animInfo.animFrame = lastCloneAnimFrame or 0
                cGfx.animInfo.animAccel = 0x18000
            end
        end

        if grabAnimTimer <= 0 then
            reset_clone()
        end
        return
    end

    -- 1. СНАЧАЛА проверяем смерть игрока (чтобы ACT_SHOCKED не прерывал запуск экрана NO SIGNAL!)
    if m.health <= 0x0FF then
        if wasShockedByCloneInLife and (deathStaticTimer or 0) <= 0 and (noSignalTimer or 0) <= 0 then
            deathStaticTimer = 30
            noSignalTimer = 120
            if play_death_screamer_sound ~= nil then
                play_death_screamer_sound()
            end
            wasShockedByCloneInLife = false
            cloneHitCount = 0
        end
        overdriveInitialized = false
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
    -- Гарантированно удаляем второго клона и возвращаем модель основного, если Тёмный режим больше не активен
    if not isBlackMode then
        if duoCloneObj ~= nil then
            if cleanup_duo_clone ~= nil then
                cleanup_duo_clone()
            else
                obj_mark_for_deletion(duoCloneObj)
                duoCloneObj = nil
                duoHistory = {}
            end
        end
        if cloneObj ~= nil and m.marioObj ~= nil then
            local playerModel = obj_get_model_id_extended(m.marioObj)
            if obj_get_model_id_extended(cloneObj) ~= playerModel then
                obj_set_model_extended(cloneObj, playerModel)
            end
        end
    end
    if isRainbowMode and cfg.rainbowModeEnabled then
        update_rainbow_mode_clone(m)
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
                pitch = recordPitch,
                roll = recordRoll,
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
    local isInsideOrShotCannon = (m.action == ACT_IN_CANNON) or (m.action == ACT_SHOT_FROM_CANNON) or
                                     (m.action == ACT_DISAPPEARED) or
                                     (m.marioObj ~= nil and m.marioObj.oIntangibleTimer ~= 0) or
                                     (m.usedObj ~= nil and obj_has_behavior_id ~= nil and
                                         obj_has_behavior_id(m.usedObj, id_bhvCannon) == 1)
    local inCannon = cfg.nerfCannons and isInsideOrShotCannon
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
    elseif not isRage and not isOverdriveActive and standing and botOnGround and not inSafeSpot and not inDialogOrDoor then
        canDamage = (not inDialogOrDoor) and (not inCannon)
        past = history[1]
        if past ~= nil then
            past.curAnim = animInfo.curAnim
            past.animFrame = animInfo.animFrame
            past.animAccel = animInfo.animAccel
            past.isSleeping = isSleeping
        end
    else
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
        -- Единый нёрф замедления для уступов, деревьев и диалогов/дверей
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
        if isOverdriveActive then
            steps = math.max(11, steps * 11)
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
    local currentOffset = past.isSleeping and 0 or get_model_y_offset(m)
    local groundPosY = past.y + currentOffset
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
        if cloneVhsPlayTimer > 0 then
            cloneVhsPlayTimer = cloneVhsPlayTimer - 1
        end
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
        local currentlyStopped = forcedPause or ((stoppedFramesCounter or 0) >= 5)
        if isCloneStopped and not currentlyStopped then
            cloneVhsPlayTimer = 55
        end
        isCloneStopped = currentlyStopped
        if isRage then
            cloneVhsState = "none"
        elseif currentlyStopped then
            cloneVhsState = "pause"
        elseif cloneVhsPlayTimer > 0 then
            cloneVhsState = "play"
        elseif isChasing then
            cloneVhsState = "ff"
        else
            cloneVhsState = "none"
        end
        if past.onGround and not past.inWater then
            past.pitch = 0
            past.roll = 0
        end
        local finalPitch = isEmerging and emergePitch or past.pitch
        local finalRoll = past.roll or 0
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
            local choppyFrame = math.floor((past.animFrame or 0) / 4) * 4
            if math.random(1, 9) == 1 then
                choppyFrame = 0
            end
            cGfx.animInfo.animFrame = choppyFrame
            cGfx.animInfo.animAccel = 0
            lastCloneAnimPtr = past.curAnim
            lastCloneAnimFrame = choppyFrame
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
                    m.hurtCounter = 0
                    deathStaticTimer = 18
                    noSignalTimer = 85
                    if play_death_screamer_sound ~= nil then
                        play_death_screamer_sound()
                    end
                    set_mario_action(m, ACT_HARD_BACKWARD_AIR_KB, 0)
                    play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                    reset_clone()
                else
                    -- Обычный удар током вне пушки
                    apply_clone_hit_to_player(m)
                    play_sound(SOUND_MARIO_ATTACKED, gfx.cameraToObject)
                    trigger_clone_grab(m)
                end
            end
        end
    end
    update_proximity_camera_shake(m)
end
