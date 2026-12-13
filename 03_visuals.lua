-- 03_visuals.lua: Палитры клона (включая неметаллический Чёрный режим), эффекты частиц и HUD Глаза
local savedCapState = nil
local savedEyeState = nil
local savedHandState = nil

local function bhv_stop_silhouette_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.hookRender = 1
    obj.oOpacity = 185
    network_init_object(obj, true, {
        "oTimer",
        "oFaceAngleYaw",
        "oFaceAnglePitch",
        "oFaceAngleRoll",
        "oPosX",
        "oPosY",
        "oPosZ",
        "oBehParams"
    })
end

local frozenSilCurAnim = nil
local frozenSilFrame = 0
local frozenSilPos = nil
local frozenSilAngle = nil
local frozenSilScale = nil

local function bhv_stop_silhouette_loop(obj)
    local durationSec = cfg.stopSilhouetteDurationSec or 900
    local maxFrames = math.max(900, durationSec * 30)
    local remaining = maxFrames - obj.oTimer

    if remaining <= 0 then
        if network_is_server() or obj_has_behavior_id(obj, id_bhvStopSilhouette) == 1 then
            obj_mark_for_deletion(obj)
        end
        return
    end

    local sGfx = obj.header.gfx
    if sGfx ~= nil then
        if frozenSilPos ~= nil then
            obj.oPosX = frozenSilPos.x
            obj.oPosY = frozenSilPos.y
            obj.oPosZ = frozenSilPos.z
            vec3f_set(sGfx.pos, frozenSilPos.x, frozenSilPos.y, frozenSilPos.z)
        else
            vec3f_set(sGfx.pos, obj.oPosX, obj.oPosY, obj.oPosZ)
        end

        if frozenSilAngle ~= nil then
            vec3s_set(sGfx.angle, frozenSilAngle.x, frozenSilAngle.y, frozenSilAngle.z)
        else
            vec3s_set(sGfx.angle, obj.oFaceAnglePitch, obj.oFaceAngleYaw, obj.oFaceAngleRoll)
        end

        if frozenSilScale ~= nil then
            vec3f_set(sGfx.scale, frozenSilScale.x, frozenSilScale.y, frozenSilScale.z)
        end

        if frozenSilCurAnim ~= nil then
            sGfx.animInfo.curAnim = frozenSilCurAnim
        end
        sGfx.animInfo.animFrame = frozenSilFrame or 0
        sGfx.animInfo.animAccel = 0
    end

    if remaining < 90 then
        obj.oOpacity = math.max(15, math.floor(185 * (remaining / 90.0)))
    else
        obj.oOpacity = 185
    end
end

id_bhvStopSilhouette = hook_behavior(nil, OBJ_LIST_DEFAULT, true, bhv_stop_silhouette_init, bhv_stop_silhouette_loop)

function spawn_shared_stop_silhouette(m, x, y, z, yaw, pitch, roll, lastCurAnim, lastFrame)
    if not cfg.grabSilhouetteEnabled or id_bhvStopSilhouette == nil then
        return
    end

    if obj_get_first_with_behavior_id ~= nil then
        local existing = obj_get_first_with_behavior_id(id_bhvStopSilhouette)
        while existing ~= nil do
            local nextObj = obj_get_next_with_same_behavior_id(existing)
            obj_mark_for_deletion(existing)
            existing = nextObj
        end
    end

    local scaleX, scaleY, scaleZ = 1.0, 1.0, 1.0
    if m ~= nil and m.marioObj ~= nil and m.marioObj.header.gfx ~= nil then
        scaleX = m.marioObj.header.gfx.scale.x
        scaleY = m.marioObj.header.gfx.scale.y
        scaleZ = m.marioObj.header.gfx.scale.z
    end

    local floorH = find_floor_height(x, y + 100.0, z)
    local groundY = y

    frozenSilCurAnim = lastCurAnim
    frozenSilFrame = lastFrame or 0
    frozenSilPos = { x = x, y = groundY, z = z }
    frozenSilAngle = { x = pitch or 0, y = yaw, z = roll or 0 }
    frozenSilScale = { x = scaleX, y = scaleY, z = scaleZ }

    local modelId = (m ~= nil and m.marioObj ~= nil) and obj_get_model_id_extended(m.marioObj) or E_MODEL_MARIO

    local sil = spawn_sync_object(id_bhvStopSilhouette, modelId, x, groundY, z, function(obj)
        obj.oFaceAngleYaw = yaw
        obj.oFaceAnglePitch = pitch or 0
        obj.oFaceAngleRoll = roll or 0
        obj.globalPlayerIndex = gNetworkPlayers[0].globalIndex
    end)

    if sil ~= nil then
        sil.hookRender = 1
        local sGfx = sil.header.gfx
        vec3f_set(sGfx.pos, x, groundY, z)
        vec3s_set(sGfx.angle, pitch or 0, yaw, roll or 0)
        vec3f_set(sGfx.scale, scaleX, scaleY, scaleZ)
        if lastCurAnim ~= nil then
            sGfx.animInfo.curAnim = lastCurAnim
        end
        sGfx.animInfo.animFrame = lastFrame or 0
        sGfx.animInfo.animAccel = 0
    end
end

local function get_rainbow_rgb(offset)
    local t = ((rainbowHueTimer or 0) * 0.14) + (offset or 0)
    local r = math.floor(127.5 + 127.5 * math.sin(t))
    local g = math.floor(127.5 + 127.5 * math.sin(t + 2.094))
    local b = math.floor(127.5 + 127.5 * math.sin(t + 4.188))
    return r, g, b
end

local function render_proximity_effects()
    if not cfg.cloneEnabled then
        return
    end
    if is_game_paused ~= nil and is_game_paused() then
        return
    end

    local m = gMarioStates[0]
    if m == nil then
        return
    end

    local isBeingShocked = (m.action == ACT_SHOCKED or m.action == ACT_WATER_SHOCKED or m.action == ACT_ELECTROCUTION)
    local hits = cloneHitCount or 0
    -- 1 удар = +0.35 к силе помех, 2 удара = +0.70, 3+ удара = 1.00
    local hitBonus = math.min(0.85, hits * 0.35)

    local distProximity = 0.0
    if cfg.staticNoiseEnabled and cloneObj ~= nil and (emergeTimer or 0) <= 0 then
        local dx = cloneObj.oPosX - m.pos.x
        local dy = cloneObj.oPosY - m.pos.y
        local dz = cloneObj.oPosZ - m.pos.z
        local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
        local maxDist = math.max(100.0, cfg.staticNoiseRadius or 900.0)
        if dist < maxDist then
            distProximity = 1.0 - (dist / maxDist)
        end
    end

    local proximity = math.min(1.0, distProximity + hitBonus + (isBeingShocked and 0.45 or 0.0))
    if isRage or isBlackMode or isRainbowMode then
        proximity = math.min(1.0, proximity * 1.15)
    end

    if proximity <= 0.01 then
        return
    end

    -- Подбираем оттенок светлых частиц шума под текущий режим клона
    local lightR, lightG, lightB = 245, 245, 245
    if isBeingShocked then
        lightR, lightG, lightB = 255, 255, 160 -- Жёлто-белые искры при ударе током
    elseif isBlackMode then
        lightR, lightG, lightB = 135, 135, 145
    elseif isRage then
        lightR, lightG, lightB = 255, 45, 45
    elseif isRainbowMode then
        lightR, lightG, lightB = get_rainbow_rgb(0)
    elseif isChasing or isCloneStopped then
        lightR, lightG, lightB = 55, 145, 255
    end

    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()

    -- При каждом полученном ударе рамка помех становится заметно глубже (до 38% от каждого края экрана)
    local hitScale = math.min(1.0, (cloneHitCount or 0) * 0.45)
    local edgeDepthX = screenW * (0.04 + 0.12 * proximity + 0.22 * hitScale)
    local edgeDepthY = screenH * (0.04 + 0.12 * proximity + 0.22 * hitScale)
    local grainCount = math.floor(40 + 240 * proximity + 220 * hitScale)

    -- Полупрозрачная тёмная виньетка по краям, усиливающаяся с каждым полученным ударом
    if hitScale > 0 then
        local vigAlpha = math.floor(55 * hitScale)
        djui_hud_set_color(10, 10, 14, vigAlpha)
        djui_hud_render_rect(0, 0, screenW, edgeDepthY * 0.65)
        djui_hud_render_rect(0, screenH - edgeDepthY * 0.65, screenW, edgeDepthY * 0.65)
        djui_hud_render_rect(0, 0, edgeDepthX * 0.65, screenH)
        djui_hud_render_rect(screenW - edgeDepthX * 0.65, 0, edgeDepthX * 0.65, screenH)
    end

    for i = 1, grainCount do
        local side = math.random(1, 4)
        local depthFactor = (math.random() ^ 1.6)
        local gw = math.random(2, 7)
        local gh = math.random(2, 5)
        local gx, gy

        if side == 1 then
            gx = math.random(0, math.max(1, math.floor(screenW - gw)))
            gy = math.floor(depthFactor * edgeDepthY)
        elseif side == 2 then
            gx = math.random(0, math.max(1, math.floor(screenW - gw)))
            gy = math.max(0, math.floor(screenH - gh - depthFactor * edgeDepthY))
        elseif side == 3 then
            gx = math.floor(depthFactor * edgeDepthX)
            gy = math.random(0, math.max(1, math.floor(screenH - gh)))
        else
            gx = math.max(0, math.floor(screenW - gw - depthFactor * edgeDepthX))
            gy = math.random(0, math.max(1, math.floor(screenH - gh)))
        end

        local alpha = math.floor(math.random(85, 200) * proximity)
        if i % 2 == 0 then
            djui_hud_set_color(8, 8, 10, alpha)
        else
            local shade = 0.65 + math.random() * 0.35
            djui_hud_set_color(math.floor(lightR * shade), math.floor(lightG * shade), math.floor(lightB * shade), alpha)
        end
        djui_hud_render_rect(gx, gy, gw, gh)
    end
end

function capture_player_appearance(m, np)
    if savedModelState == nil and m ~= nil then
        savedModelState = m.marioBodyState.modelState
        savedCapState = m.marioBodyState.capState
        savedEyeState = m.marioBodyState.eyeState
        savedHandState = m.marioBodyState.handState
    end
    if not hasSavedPalette and np ~= nil then
        savedPalette = {}
        for i = 0, PLAYER_PART_MAX - 1 do
            local col = network_player_get_override_palette_color(np, i)
            if col ~= nil then
                savedPalette[i] = {
                    r = col.r,
                    g = col.g,
                    b = col.b
                }
            elseif network_player_get_palette_color ~= nil then
                local baseCol = network_player_get_palette_color(np, i)
                if baseCol ~= nil then
                    savedPalette[i] = {
                        r = baseCol.r,
                        g = baseCol.g,
                        b = baseCol.b
                    }
                end
            end
        end
        hasSavedPalette = true
    end
end

function restore_player_appearance()
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]

    if m ~= nil and savedModelState ~= nil then
        m.marioBodyState.modelState = savedModelState
        m.marioBodyState.capState = savedCapState
        m.marioBodyState.eyeState = savedEyeState
        m.marioBodyState.handState = savedHandState
        m.marioBodyState.shadeR = 127
        m.marioBodyState.shadeG = 127
        m.marioBodyState.shadeB = 127
        m.marioBodyState.lightR = 255
        m.marioBodyState.lightG = 255
        m.marioBodyState.lightB = 255
        savedModelState = nil
        savedCapState = nil
        savedEyeState = nil
        savedHandState = nil
    end

    if np ~= nil and hasSavedPalette then
        if network_player_reset_override_palette ~= nil then
            network_player_reset_override_palette(np)
        end
        for i = 0, PLAYER_PART_MAX - 1 do
            if savedPalette[i] ~= nil then
                network_player_set_override_palette_color(np, i, savedPalette[i])
            end
        end
        savedPalette = {}
        hasSavedPalette = false
    end

    cloneAppearanceApplied = false
end

-- Поведение частиц огня
local function bhv_white_fire_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oVelX = (math.random() - 0.5) * 4.0
    obj.oVelY = math.random(7, 14)
    obj.oVelZ = (math.random() - 0.5) * 4.0
    obj.oOpacity = 230
    obj_scale(obj, math.random(90, 140) / 100.0)
end

local function bhv_white_fire_loop(obj)
    obj.oPosX = obj.oPosX + obj.oVelX
    obj.oPosY = obj.oPosY + obj.oVelY
    obj.oPosZ = obj.oPosZ + obj.oVelZ

    obj.oVelX = obj.oVelX * 0.9
    obj.oVelZ = obj.oVelZ * 0.9

    local life = 1.0 - (obj.oTimer / 12.0)
    if life <= 0.05 then
        obj_mark_for_deletion(obj)
        return
    end
    obj_scale(obj, life * 1.1)
end

id_bhvWhiteFire = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_white_fire_init, bhv_white_fire_loop)

-- Электрические дуги в Rage Mode
local function bhv_rage_lightning_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oVelX = (math.random() - 0.5) * 18.0
    obj.oVelY = (math.random() - 0.5) * 18.0
    obj.oVelZ = (math.random() - 0.5) * 18.0
    obj_scale(obj, math.random(70, 130) / 100.0)
end

local function bhv_rage_lightning_loop(obj)
    obj.oPosX = obj.oPosX + obj.oVelX + (math.random() - 0.5) * 14.0
    obj.oPosY = obj.oPosY + obj.oVelY + (math.random() - 0.5) * 14.0
    obj.oPosZ = obj.oPosZ + obj.oVelZ + (math.random() - 0.5) * 14.0

    if obj.oTimer > 6 then
        obj_mark_for_deletion(obj)
    end
end

local id_bhvRageLightning = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_rage_lightning_init,
    bhv_rage_lightning_loop)

-- Расширяющееся кольцо электрического импульса
local function bhv_electric_pulse_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj_scale(obj, 0.75)
end

local function bhv_electric_pulse_loop(obj)
    local angle = obj.oMoveAngleYaw
    local speed = 15.0 + obj.oTimer * 1.6
    obj.oPosX = obj.oPosX + sins(angle) * speed
    obj.oPosZ = obj.oPosZ + coss(angle) * speed
    obj.oPosY = obj.oPosY + math.sin(obj.oTimer * 1.5) * 3.0

    local life = 1.0 - (obj.oTimer / 14.0)
    if life <= 0.05 then
        obj_mark_for_deletion(obj)
        return
    end
    obj_scale(obj, life * 0.9)
end

local id_bhvElectricPulse = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_electric_pulse_init,
    bhv_electric_pulse_loop)

function spawn_electric_pulse_ring(x, y, z)
    local points = 14
    for i = 0, points - 1 do
        local yaw = (i * 65536) // points
        local p = spawn_non_sync_object(id_bhvElectricPulse, E_MODEL_WHITE_PARTICLE, x, y + 45, z, nil)
        if p ~= nil then
            p.oMoveAngleYaw = yaw
        end
    end
end

local function bhv_rainbow_ribbon_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oOpacity = 255
    obj_scale(obj, 1.85) -- Крупные частицы для широкого луча
end

local function bhv_rainbow_ribbon_loop(obj)
    obj.oPosX = obj.oPosX + obj.oVelX
    obj.oPosY = obj.oPosY + obj.oVelY
    obj.oPosZ = obj.oPosZ + obj.oVelZ

    local life = 1.0 - (obj.oTimer / 14.0)
    if life <= 0.05 then
        obj_mark_for_deletion(obj)
        return
    end
    obj_scale(obj, 1.1 + life * 0.9)
end

local id_bhvRainbowRibbonSeg = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_rainbow_ribbon_init,
    bhv_rainbow_ribbon_loop)

-- Частицы для луча из земли вверх + искры для следа на земле
function spawn_rainbow_beam_visual(x, y, z, yaw, pitchAngle, length, isWarning)
    local dirX = sins(yaw) * math.cos(pitchAngle)
    local dirY = math.sin(pitchAngle)
    local dirZ = coss(yaw) * math.cos(pitchAngle)

    local sideX = coss(yaw)
    local sideZ = -sins(yaw)

    if isWarning then
        -- Пунктирная линия-предвестник вверх от точки спавна
        local steps = 9
        for s = 0, steps do
            local dist = (s / steps) * (length * 0.65)
            local px = x + dirX * dist
            local py = y + dirY * dist + 10.0
            local pz = z + dirZ * dist
            spawn_non_sync_object(id_bhvWhiteFire, E_MODEL_SPARKLES_ANIMATION, px, py, pz, nil)
        end
    else
        -- Высокий и широкий радужный столб-луч из цветных частиц
        local laneModels = {
            E_MODEL_RED_FLAME,
            E_MODEL_SPARKLES_ANIMATION,
            E_MODEL_BLUE_FLAME,
            E_MODEL_WHITE_PARTICLE
        }
        local segments = 16
        for s = 0, segments do
            local t = s / segments
            local dist = t * length
            local cx = x + dirX * dist
            local cy = y + dirY * dist + 12.0
            local cz = z + dirZ * dist

            for lane = -1, 1 do
                local offsetW = lane * 34.0
                local px = cx + sideX * offsetW
                local pz = cz + sideZ * offsetW
                local mdlIdx = ((s + lane + 1 + math.floor((rainbowHueTimer or 0) * 0.5)) % #laneModels) + 1
                local seg = spawn_non_sync_object(id_bhvRainbowRibbonSeg, laneModels[mdlIdx], px, cy, pz, nil)
                if seg ~= nil then
                    seg.oVelX = dirX * 14.0
                    seg.oVelY = dirY * 14.0
                    seg.oVelZ = dirZ * 14.0
                end
            end
        end
    end
end

function spawn_rainbow_ground_trace_particles(x, y, z, yaw)
    local models = { E_MODEL_RED_FLAME, E_MODEL_BLUE_FLAME, E_MODEL_SPARKLES_ANIMATION, E_MODEL_WHITE_PARTICLE }
    local ang = math.random(0, 65535)
    local rad = math.random(10, 75)
    local px = x + sins(ang) * rad
    local pz = z + coss(ang) * rad
    local mdl = models[math.random(1, #models)]
    local p = spawn_non_sync_object(id_bhvWhiteFire, mdl, px, y + 6.0, pz, nil)
    if p ~= nil then
        p.oVelY = math.random(2, 5)
    end
end

function spawn_white_fire_aura(x, y, z)
    if isBlackMode then
        -- В Чёрном режиме клон испускает редкий тёмный дым только когда бежит при открытом глазе
        if eyeState == "open" then
            for i = 1, 2 do
                local ox = x + math.random(-25, 25)
                local oy = y + math.random(0, 90)
                local oz = z + math.random(-25, 25)
                spawn_non_sync_object(id_bhvWhiteFire, E_MODEL_SMOKE, ox, oy, oz, nil)
            end
        end
        return
    end

    if isRainbowMode then
        for i = 1, FIRE_PARTICLES_PER_FRAME do
            local ox = x + math.random(-40, 40)
            local oy = y + math.random(0, 120)
            local oz = z + math.random(-40, 40)
            local model = (i % 3 == 0) and E_MODEL_SPARKLES_ANIMATION or ((i % 2 == 0) and E_MODEL_BLUE_FLAME or E_MODEL_RED_FLAME)
            spawn_non_sync_object(id_bhvWhiteFire, model, ox, oy, oz, nil)
        end
        if (rainbowHueTimer or 0) % 12 == 0 then
            spawn_electric_pulse_ring(x, y, z)
        end
        return
    end

    for i = 1, FIRE_PARTICLES_PER_FRAME do
        local ox = x + math.random(-35, 35)
        local oy = y + math.random(0, 115)
        local oz = z + math.random(-35, 35)

        local model
        if isRage then
            model = E_MODEL_RED_FLAME
        elseif isChasing then
            model = E_MODEL_BLUE_FLAME
        else
            model = (i % 2 == 0) and E_MODEL_WHITE_PARTICLE or E_MODEL_WHITE_PUFF
        end
        spawn_non_sync_object(id_bhvWhiteFire, model, ox, oy, oz, nil)
    end
    if isRage then
        for i = 1, 4 do
            local lx = x + math.random(-50, 50)
            local ly = y + math.random(5, 130)
            local lz = z + math.random(-50, 50)
            local lModel = (i % 2 == 0) and E_MODEL_SPARKLES_ANIMATION or E_MODEL_WHITE_PARTICLE
            spawn_non_sync_object(id_bhvRageLightning, lModel, lx, ly, lz, nil)
        end
        if chaseTimer % 10 == 0 then
            spawn_electric_pulse_ring(x, y, z)
        end
    end
end

local function apply_forced_clone_tint(m, np, col)
    for i = 0, PLAYER_PART_MAX - 1 do
        network_player_set_override_palette_color(np, i, col)
    end
    -- Меняем только локальные поля marioBodyState (освещение сцены не трогаем!)
    if m ~= nil and m.marioBodyState ~= nil then
        m.marioBodyState.shadeR = math.floor(col.r * 0.5)
        m.marioBodyState.shadeG = math.floor(col.g * 0.5)
        m.marioBodyState.shadeB = math.floor(col.b * 0.5)
        m.marioBodyState.lightR = col.r
        m.marioBodyState.lightG = col.g
        m.marioBodyState.lightB = col.b
    end
end

-- Отрисовка палитры клона (в Black Mode — без металлического блеска, полностью чёрный)
function apply_clone_render_style(obj)
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]
    if cloneObj ~= nil and obj == cloneObj then
        capture_player_appearance(m, np)
        -- Сбрасываем визуальные эффекты кепок (прозрачность Vanish Cap) на время рендера клона
        m.marioBodyState.capState = isBlackMode and MARIO_HAS_DEFAULT_CAP_OFF or MARIO_HAS_DEFAULT_CAP_ON
        m.marioBodyState.modelState = MODEL_STATE_METAL
        local targetColor
        if isRainbowMode then
            m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
            local rr, rg, rb = get_rainbow_rgb(0)
            targetColor = { r = rr, g = rg, b = rb }
        elseif isBlackMode then
            -- MODEL_STATE_METAL убирает пуговицы и текстуры лица, а {0, 0, 0} делает Луиджи сплошным чёрным
            m.marioBodyState.modelState = MODEL_STATE_METAL
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_OFF
            m.marioBodyState.eyeState = MARIO_EYES_CLOSED
            m.marioBodyState.handState = MARIO_HAND_OPEN
            m.marioBodyState.punchState = 0
            targetColor = {
                r = 0,
                g = 0,
                b = 0
            }
        else
            m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
            if isRage then
                targetColor = {
                    r = 255,
                    g = 35,
                    b = 35
                }
            elseif isCloneStopped then
                -- Тёмно-синий цвет, когда клон стоит на паузе в обычном режиме
                targetColor = {
                    r = 15,
                    g = 35,
                    b = 120
                }
            elseif isChasing then
                targetColor = {
                    r = 40,
                    g = 140,
                    b = 255
                }
            else
                targetColor = {
                    r = 255,
                    g = 255,
                    b = 255
                }
            end
        end
        apply_forced_clone_tint(m, np, targetColor)
        if (grabAnimTimer or 0) > 0 then
            m.marioBodyState.handState = MARIO_HAND_OPEN
        end
        cloneAppearanceApplied = true
    elseif duoCloneObj ~= nil and obj == duoCloneObj then
        capture_player_appearance(m, np)
        m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
        local duoColor
        if cfg.duoProblemsRage then
            duoColor = {
                r = 255,
                g = 35,
                b = 35
            }
        elseif duoIsStopped then
            -- Тёмно-синий цвет, когда второй клон стоит на паузе в обычном режиме
            duoColor = {
                r = 15,
                g = 35,
                b = 120
            }
        elseif duoIsChasing then
            -- Ярко-синий цвет при ускорении
            duoColor = {
                r = 40,
                g = 140,
                b = 255
            }
        else
            -- Стандартный белый цвет
            duoColor = {
                r = 255,
                g = 255,
                b = 255
            }
        end
        apply_forced_clone_tint(m, np, duoColor)
        cloneAppearanceApplied = true
    elseif id_bhvStopSilhouette ~= nil and obj_has_behavior_id ~= nil and obj_has_behavior_id(obj, id_bhvStopSilhouette) == 1 then
        capture_player_appearance(m, np)
        m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
        m.marioBodyState.handState = MARIO_HAND_OPEN
        local stopBlue = { r = 45, g = 145, b = 255 }
        for i = 0, PLAYER_PART_MAX - 1 do
            network_player_set_override_palette_color(np, i, stopBlue)
        end
        cloneAppearanceApplied = true
    elseif cloneAppearanceApplied or obj == m.marioObj then
        restore_player_appearance()
    end
end
-- Плавное растворение всех 3D-объектов в тумане в зависимости от дистанции
local function apply_distance_fog_to_objects()
    local m = gMarioStates[0]
    if m == nil then
        return
    end
    local fogStart = 450.0 -- С этой дистанции объекты начинают уходить в туман
    local fogEnd = 1600.0 -- На этой дистанции объекты полностью скрыты туманом
    for list = 0, NUM_OBJ_LISTS - 1 do
        local obj = obj_get_first(list)
        while obj ~= nil do
            -- Не трогаем самого Марио и клона (у клона своя прозрачность)
            if obj ~= m.marioObj and obj ~= cloneObj then
                local dx = obj.oPosX - m.pos.x
                local dy = obj.oPosY - m.pos.y
                local dz = obj.oPosZ - m.pos.z
                local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
                if dist <= fogStart then
                    obj.oOpacity = 255
                elseif dist >= fogEnd then
                    obj.oOpacity = 25
                else
                    local t = (dist - fogStart) / (fogEnd - fogStart)
                    obj.oOpacity = math.floor(255 - t * 230)
                end
            end
            obj = obj_get_next(obj)
        end
    end
end
local function restore_objects_opacity()
    for list = 0, NUM_OBJ_LISTS - 1 do
        local obj = obj_get_first(list)
        while obj ~= nil do
            if obj.oOpacity < 255 and obj ~= cloneObj then
                obj.oOpacity = 255
            end
            obj = obj_get_next(obj)
        end
    end
end
local blackModeAtmosphereApplied = false
function update_black_mode_fog()
    if cfg.cloneEnabled and isBlackMode then
        if set_fog_color ~= nil then
            set_fog_color(0, 45)
            set_fog_color(1, 45)
            set_fog_color(2, 55)
        end
        if set_fog_intensity ~= nil then
            set_fog_intensity(8.0)
        end
        if set_skybox_color ~= nil then
            set_skybox_color(0, 50)
            set_skybox_color(1, 50)
            set_skybox_color(2, 60)
        end
        if set_lighting_color ~= nil and set_lighting_color_ambient ~= nil then
            for i = 0, 2 do
                set_lighting_color(i, 185)
                set_lighting_color_ambient(i, 150)
            end
        end
        -- Окутываем все 3D-объекты на карте в туман по дистанции
        apply_distance_fog_to_objects()
        blackModeAtmosphereApplied = true
        if eyeState == "open" then
            -- Тряска 3D-камеры при открытом глазе
            if set_camera_shake_from_point ~= nil and gMarioStates[0] ~= nil then
                local mPos = gMarioStates[0].pos
                set_camera_shake_from_point(SHAKE_POS_SMALL, mPos.x, mPos.y, mPos.z)
            elseif gLakituState ~= nil then
                gLakituState.pos.x = gLakituState.pos.x + math.random(-6, 6)
                gLakituState.pos.y = gLakituState.pos.y + math.random(-6, 6)
                gLakituState.pos.z = gLakituState.pos.z + math.random(-6, 6)
            end
        end
    elseif blackModeAtmosphereApplied then
        if set_fog_intensity ~= nil then
            set_fog_intensity(1.0)
        end
        if set_skybox_color ~= nil then
            for i = 0, 2 do
                set_skybox_color(i, 255)
            end
        end
        if set_lighting_color ~= nil and set_lighting_color_ambient ~= nil then
            for i = 0, 2 do
                set_lighting_color(i, 255)
                set_lighting_color_ambient(i, 255)
            end
        end
        -- Возвращаем видимость всем объектам
        restore_objects_opacity()
        blackModeAtmosphereApplied = false
    end
end
local rageStopTex = nil
local rageStopTexChecked = false
local function get_rage_stop_texture()
    if not rageStopTexChecked then
        rageStopTexChecked = true
        if get_texture_info ~= nil then
            rageStopTex = get_texture_info("stop")
        end
    end
    return rageStopTex
end
local lungeWarnTex = nil
local lungeWarnTexChecked = false
local function get_lunge_warn_texture()
    if not lungeWarnTexChecked then
        lungeWarnTexChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "warning")
            if ok and tex ~= nil then
                lungeWarnTex = tex
            else
                lungeWarnTex = get_rage_stop_texture()
            end
        end
    end
    return lungeWarnTex
end

local function render_clone_status_overlay()
    if not cfg.cloneEnabled or cloneObj == nil then
        return
    end
    if djui_hud_world_pos_to_screen_pos == nil then
        return
    end
    local targetX = cloneObj.oPosX
    local targetY = cloneObj.oPosY
    local targetZ = cloneObj.oPosZ
    local camPos = gLakituState.pos
    local dx = targetX - camPos.x
    local dy = targetY - camPos.y
    local dz = targetZ - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    -- Скрываем картинку и текст, если клон за стеной
    if collision_find_surface_on_ray ~= nil and dist > 50.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end
    -- 0. В Тёмном режиме: индикатор поверх клона во время подготовки к рывку (windup)
    if isBlackMode or isRainbowMode then
        if blackLungeState == "windup" then
            local tex = get_lunge_warn_texture()
            if tex ~= nil then
                local feetScreen = {
                    x = 0,
                    y = 0,
                    z = 0
                }
                local headScreen = {
                    x = 0,
                    y = 0,
                    z = 0
                }
                local feetWorld = {
                    x = cloneObj.oPosX,
                    y = cloneObj.oPosY,
                    z = cloneObj.oPosZ
                }
                local headWorld = {
                    x = cloneObj.oPosX,
                    y = cloneObj.oPosY + 165.0,
                    z = cloneObj.oPosZ
                }
                if djui_hud_world_pos_to_screen_pos(feetWorld, feetScreen) and
                    djui_hud_world_pos_to_screen_pos(headWorld, headScreen) then
                    local charHeight = math.max(36, math.abs(feetScreen.y - headScreen.y))
                    local aspect = tex.width / tex.height
                    local drawH = charHeight
                    local drawW = drawH * aspect
                    local midX = (feetScreen.x + headScreen.x) * 0.5 + math.random(-4, 4)
                    local midY = (feetScreen.y + headScreen.y) * 0.5 + math.random(-4, 4)
                    djui_hud_set_color(255, 255, 255, 255)
                    djui_hud_render_texture(tex, midX - drawW * 0.5, midY - drawH * 0.5, drawW / tex.width,
                        drawH / tex.height)
                end
            end
        end
        return
    end
    -- 1. В Rage Mode: если клон остановился — показываем stop.png во весь рост клона
    if isRage then
        if isCloneStopped then
            local tex = get_rage_stop_texture()
            if tex ~= nil then
                local feetScreen = {
                    x = 0,
                    y = 0,
                    z = 0
                }
                local headScreen = {
                    x = 0,
                    y = 0,
                    z = 0
                }
                local feetWorld = {
                    x = cloneObj.oPosX,
                    y = cloneObj.oPosY,
                    z = cloneObj.oPosZ
                }
                local headWorld = {
                    x = cloneObj.oPosX,
                    y = cloneObj.oPosY,
                    z = cloneObj.oPosZ
                }
                if djui_hud_world_pos_to_screen_pos(feetWorld, feetScreen) and
                    djui_hud_world_pos_to_screen_pos(headWorld, headScreen) then
                    local charHeight = math.max(32, math.abs(feetScreen.y - headScreen.y))
                    local aspect = tex.width / tex.height
                    local drawH = charHeight
                    local drawW = drawH * aspect
                    local midX = (feetScreen.x + headScreen.x) * 0.5
                    local midY = (feetScreen.y + headScreen.y) * 0.5
                    djui_hud_set_color(255, 255, 255, 255)
                    djui_hud_render_texture(tex, midX - drawW * 0.5, midY - drawH * 0.5, drawW / tex.width,
                        drawH / tex.height)
                end
            end
        end
        return
    end
    -- 2. В обычном / синем режиме: крупный VHS-текст
    local label = nil
    local r, g, b = 255, 255, 255
    if cloneVhsState == "pause" then
        label = "|| PAUSE"
        r, g, b = 90, 140, 255
    elseif cloneVhsState == "play" then
        label = "> PLAY"
        r, g, b = 100, 255, 130
    elseif cloneVhsState == "ff" then
        label = "FF>>"
        r, g, b = 70, 190, 255
    end
    if label == nil then
        return
    end
    local screenPos = {
        x = 0,
        y = 0,
        z = 0
    }
    if not djui_hud_world_pos_to_screen_pos({
        x = targetX,
        y = targetY,
        z = targetZ
    }, screenPos) then
        return
    end
    local textScale = math.max(1.8, math.min(5.5, 3600.0 / math.max(dist, 300.0)))
    djui_hud_set_font(FONT_TINY)
    local textW = djui_hud_measure_text(label) * textScale
    local drawX = screenPos.x - textW * 0.5
    local drawY = screenPos.y - 12 * textScale
    djui_hud_set_color(0, 0, 0, 225)
    djui_hud_print_text(label, drawX + 3, drawY + 3, textScale)
    djui_hud_set_color(r, g, b, 255)
    djui_hud_print_text(label, drawX, drawY, textScale)
end
local customEyeTex = nil
local eyeTexChecked = false
local function get_eye_texture()
    if not eyeTexChecked then
        eyeTexChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "black_eye")
            if ok and tex ~= nil then
                customEyeTex = tex
            end
        end
    end
    return customEyeTex
end

local function render_stop_silhouette_label()
    if id_bhvStopSilhouette == nil or obj_get_first_with_behavior_id == nil or djui_hud_world_pos_to_screen_pos == nil then
        return
    end

    local sil = obj_get_first_with_behavior_id(id_bhvStopSilhouette)
    if sil == nil or sil.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        return
    end

    local camPos = gLakituState.pos
    local worldPos = { x = sil.oPosX, y = sil.oPosY, z = sil.oPosZ }
    local dx = worldPos.x - camPos.x
    local dy = worldPos.y - camPos.y
    local dz = worldPos.z - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

    -- Скрываем картинку и текст, если клон за стеной
    if collision_find_surface_on_ray ~= nil and dist > 50.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end

    local screenPos = { x = 0, y = 0, z = 0 }
    if not djui_hud_world_pos_to_screen_pos(worldPos, screenPos) then
        return
    end

    local label = "STOP"
    local scale = math.max(1.8, math.min(4.8, 3200.0 / math.max(dist, 280.0)))
    djui_hud_set_font(FONT_TINY)
    local textW = djui_hud_measure_text(label) * scale
    local drawX = screenPos.x - textW * 0.5
    local drawY = screenPos.y - 12 * scale

    local alpha = math.min(255, (sil.oOpacity or 185) + 55)
    djui_hud_set_color(0, 10, 35, alpha)
    djui_hud_print_text(label, drawX + 3, drawY + 3, scale)

    djui_hud_set_color(70, 185, 255, alpha)
    djui_hud_print_text(label, drawX, drawY, scale)
end

-- Пиксельная матрица 11x11 для японской надписи 信号なし ("Нет сигнала")
local JP_NO_SIGNAL_GLYPHS = { -- 信 (Сигнал / Вера)
{"..#..#####.", ".##........", "###.#######", ".##........", ".##..#####.", ".##........", ".##..#####.", ".##........",
 ".##..#####.", ".##..#...#.", ".##..#####."}, -- 号 (Номер / Знак)
{"..#######..", "..#.....#..", "..#######..", "...........", ".#########.", "....#......", "...######..", "........#..",
 "........#..", ".....#..#..", "......##..."}, -- な (Нет / Хирагана "на")
{"...#.......", ".#####..##.", "...#.....##", "..#........", "..#....###.", ".#.....#...", ".#....####.", "......#..#.",
 ".....#...#.", ".....#####.", "..........."}, -- し (Хирагана "си")
{"...##......", "...##......", "...##......", "...##......", "...##......", "...##......", "...##......", "...##.....#",
 "....##...#.", ".....#####.", "..........."}}

 local function draw_japanese_no_signal(centerX, centerY, px)
    local glyphW = 11
    local glyphH = 11
    local spacing = 3 -- Отступ между знаками в пикселях сетки
    local totalCols = (#JP_NO_SIGNAL_GLYPHS * glyphW) + ((#JP_NO_SIGNAL_GLYPHS - 1) * spacing)
    local startX = centerX - (totalCols * px) * 0.5
    local startY = centerY - (glyphH * px) * 0.5
    -- Сначала рисуем чёрную тень со сдвигом на 1 пиксель сетки
    djui_hud_set_color(0, 0, 0, 220)
    for gIdx, glyph in ipairs(JP_NO_SIGNAL_GLYPHS) do
        local gx = startX + (gIdx - 1) * (glyphW + spacing) * px
        for row = 1, glyphH do
            local line = glyph[row]
            for col = 1, glyphW do
                if line:sub(col, col) == "#" then
                    djui_hud_render_rect(gx + (col - 1) * px + px, startY + (row - 1) * px + px, px, px)
                end
            end
        end
    end
    -- Затем рисуем сами белые иероглифы 信号なし
    djui_hud_set_color(255, 255, 255, 255)
    for gIdx, glyph in ipairs(JP_NO_SIGNAL_GLYPHS) do
        local gx = startX + (gIdx - 1) * (glyphW + spacing) * px
        for row = 1, glyphH do
            local line = glyph[row]
            for col = 1, glyphW do
                if line:sub(col, col) == "#" then
                    djui_hud_render_rect(gx + (col - 1) * px, startY + (row - 1) * px, px, px)
                end
            end
        end
    end
end

local function render_vhs_death_screen()
    if (deathStaticTimer or 0) <= 0 and (noSignalTimer or 0) <= 0 then
        return
    end
    djui_hud_set_resolution(RESOLUTION_DJUI)
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    -- 1. Чистый синий экран VHS с надписью NO SIGNAL без белого шума
    if (noSignalTimer or 0) > 0 then
        noSignalTimer = noSignalTimer - 1
        djui_hud_set_color(10, 25, 175, 255)
        djui_hud_render_rect(-10, -10, screenW + 20, screenH + 20)
        -- Сканлайны старого телевизора
        djui_hud_set_color(0, 0, 25, 55)
        for y = 0, screenH, 6 do
            djui_hud_render_rect(-10, y, screenW + 20, 2)
        end
        -- Японская надпись 信号なし ровно по центру экрана
        draw_japanese_no_signal(screenW * 0.5, screenH * 0.5, 8)
    end
    -- 2. Начальная вспышка ТВ-шума перед появлением синего экрана
    if (deathStaticTimer or 0) > 0 then
        deathStaticTimer = deathStaticTimer - 1
        local alpha = math.floor(255 * (deathStaticTimer / 22.0))
        djui_hud_set_color(15, 15, 20, alpha)
        djui_hud_render_rect(-10, -10, screenW + 20, screenH + 20)
        for i = 1, 520 do
            local nw = math.random(8, 36)
            local nh = math.random(4, 14)
            local nx = math.random(-10, math.max(1, math.floor(screenW + 10)))
            local ny = math.random(-10, math.max(1, math.floor(screenH + 10)))
            local shade = (i % 2 == 0) and 15 or 250
            djui_hud_set_color(shade, shade, shade, alpha)
            djui_hud_render_rect(nx, ny, nw, nh)
        end
    end
end

local fakeEyes = {}

local function update_and_render_fake_eyes(screenW, screenH, level)
    local isPaused = (is_game_paused ~= nil and is_game_paused())

    if level >= 1 and not isPaused then
        local maxFakeEyes = math.min(4, level)
        local spawnChance = 0.008 + level * 0.008
        if #fakeEyes < maxFakeEyes and math.random() < spawnChance then
            table.insert(fakeEyes, {
                xNorm = math.random(15, 85) / 100.0,
                yNorm = math.random(15, 78) / 100.0,
                state = "warning",
                timer = math.random(24, 42)
            })
        end
    end

    local eyeTex = get_eye_texture()

    for i = #fakeEyes, 1, -1 do
        local fe = fakeEyes[i]
        if not isPaused then
            fe.timer = fe.timer - 1
            if fe.timer <= 0 then
                if fe.state == "warning" then
                    fe.state = "open"
                    fe.timer = math.random(25, 50)
                else
                    table.remove(fakeEyes, i)
                end
            end
        end

        if fakeEyes[i] ~= nil then
            local cx = screenW * fe.xNorm
            local cy = screenH * fe.yNorm

            if fe.state == "warning" then
                local blink = (math.floor(fe.timer / 3) % 2 == 0)
                if eyeTex ~= nil then
                    local size = 54
                    -- Фейк мигает холодным бледно-серым оттенком
                    if blink then
                        djui_hud_set_color(190, 200, 220, 200)
                    else
                        djui_hud_set_color(100, 110, 125, 165)
                    end
                    djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, size / eyeTex.width, size / eyeTex.height)
                else
                    djui_hud_set_color(180, 195, 215, blink and 220 or 140)
                    djui_hud_render_rect(cx - 24, cy - 6, 48, 12)
                end
            elseif fe.state == "open" then
                local ex = cx + math.random(-2, 2)
                local ey = cy + math.random(-2, 2)
                if eyeTex ~= nil then
                    local size = 54
                    -- Фейк открывается бледно-голубым/серым (без красного цвета настоящего глаза)
                    djui_hud_set_color(205, 215, 235, 220)
                    djui_hud_render_texture(eyeTex, ex - size * 0.5, ey - size * 0.5, size / eyeTex.width, size / eyeTex.height)
                else
                    djui_hud_set_color(220, 225, 235, 225)
                    djui_hud_render_rect(ex - 32, ey - 13, 64, 26)
                    -- Серый зрачок вместо красного
                    djui_hud_set_color(95, 105, 120, 225)
                    djui_hud_render_rect(ex - 12, ey - 12, 24, 24)
                end
            end
        end
    end
end

local function update_and_render_hallucinations(screenW, screenH)
    if (blackModeDurationFrames or 0) <= 0 then
        hallucinations = {}
        fakeEyes = {}
        return
    end

    local isPaused = (is_game_paused ~= nil and is_game_paused())
    local stepFrames = math.max(300, (cfg.hallucinationEscalationSeconds or 20) * 30)
    local level = math.min(6, math.floor(blackModeDurationFrames / stepFrames))

    update_and_render_fake_eyes(screenW, screenH, level)

    if level >= 1 and not isPaused then
        local maxActive = 2 + level * 2
        local spawnChance = 0.02 + level * 0.025
        if #hallucinations < maxActive and math.random() < spawnChance then
            local warnTex = get_lunge_warn_texture()
            local life = math.random(24, 58)

            -- Уменьшенный размер знаков предупреждения (38..68 пикселей)
            local targetPixels = math.random(38, 68) * (1.0 + level * 0.05)
            local baseTexH = (warnTex ~= nil and warnTex.height > 0) and warnTex.height or 64
            local computedScale = targetPixels / baseTexH

            table.insert(hallucinations, {
                tex = warnTex,
                xNorm = math.random(10, 90) / 100.0,
                yNorm = math.random(12, 86) / 100.0,
                scale = computedScale,
                life = life,
                maxLife = life
            })
        end
    end

    for i = #hallucinations, 1, -1 do
        local h = hallucinations[i]
        if not isPaused then
            h.life = h.life - 1
        end

        if h.life <= 0 then
            table.remove(hallucinations, i)
        else
            local progress = 1.0 - (h.life / h.maxLife)
            local fade = 1.0
            if progress < 0.12 then
                fade = progress / 0.12
            elseif progress > 0.80 then
                fade = (1.0 - progress) / 0.20
            end
            local alpha = math.max(0, math.min(255, math.floor(255 * fade)))

            local jitterX = math.random(-2, 2)
            local jitterY = math.random(-2, 2)
            local drawX = screenW * h.xNorm + jitterX
            local drawY = screenH * h.yNorm + jitterY

            if h.tex ~= nil then
                local w = h.tex.width * h.scale
                local hgt = h.tex.height * h.scale
                djui_hud_set_color(255, 255, 255, alpha)
                djui_hud_render_texture(h.tex, drawX - w * 0.5, drawY - hgt * 0.5, h.scale, h.scale)
            else
                local size = 34 * h.scale
                djui_hud_set_color(255, 220, 40, alpha)
                djui_hud_render_rect(drawX - size * 0.18, drawY - size * 0.5, size * 0.36, size * 0.65)
                djui_hud_render_rect(drawX - size * 0.18, drawY + size * 0.28, size * 0.36, size * 0.25)
            end
        end
    end
end

local function render_random_mode_timer_hud()
    if not cfg.cloneEnabled or not cfg.randomModeEnabled then
        return
    end
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return
    end

    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()

    local maxFrames = math.max(30, (cfg.randomModeIntervalSec or 20) * 30)
    local framesLeft = math.max(0, math.min(maxFrames, randomModeTimer or 0))
    local secLeft = framesLeft / 30.0
    local ratio = framesLeft / maxFrames

    local label = string.format("CHAOS MUTATION: %.1fs", secLeft)

    -- Увеличенный масштаб и лёгкая пульсация в последние 3 секунды
    local pulse = (secLeft <= 3.0) and (0.14 * math.abs(math.sin((framesLeft) * 0.45))) or 0.0
    local scale = 2.15 + pulse

    djui_hud_set_font(FONT_TINY)
    local textW = djui_hud_measure_text(label) * scale
    local textH = 14 * scale

    local padX = 16
    local padY = 10
    local boxW = textW + padX * 2
    local boxH = textH + padY * 2 + 8

    local boxX = screenW - boxW - 24
    local boxY = (screenH - boxH) * 0.5
    local drawX = boxX + padX
    local drawY = boxY + padY - 2

    -- Определяем цвет акцента (рамка, полоса прогресса, текст)
    local r, g, b = 90, 230, 255
    if secLeft <= 3.0 then
        local blink = (math.floor(framesLeft / 3) % 2 == 0)
        if blink then
            r, g, b = 255, 55, 55
        else
            r, g, b = 255, 225, 50
        end
    elseif secLeft <= 7.0 then
        r, g, b = 255, 165, 45
    end

    -- 1. Внешняя светящаяся рамка
    djui_hud_set_color(r, g, b, 220)
    djui_hud_render_rect(boxX - 3, boxY - 3, boxW + 6, boxH + 6)

    -- 2. Плотный тёмный фон плашки
    djui_hud_set_color(12, 12, 18, 225)
    djui_hud_render_rect(boxX, boxY, boxW, boxH)

    -- 3. Полоса обратного отсчёта внизу плашки
    local barMargin = 8
    local barMaxW = boxW - barMargin * 2
    local barH = 6
    local barY = boxY + boxH - barH - 6

    djui_hud_set_color(35, 35, 48, 220)
    djui_hud_render_rect(boxX + barMargin, barY, barMaxW, barH)

    djui_hud_set_color(r, g, b, 255)
    djui_hud_render_rect(boxX + barMargin, barY, math.max(2, barMaxW * ratio), barH)

    -- 4. Чёткая тень и крупный текст таймера
    djui_hud_set_color(0, 0, 0, 245)
    djui_hud_print_text(label, drawX + 3, drawY + 3, scale)

    djui_hud_set_color(r, g, b, 255)
    djui_hud_print_text(label, drawX, drawY, scale)
end

-- Отрисовка HUD для Чёрного режима, помех приближения и механики Глаза
function render_black_mode_hud()
    update_black_mode_fog()
    -- Рисуем VHS-надписи и картинку stop / lunge_warn в стандартном разрешении экрана
    djui_hud_set_resolution(RESOLUTION_DJUI)
    render_clone_status_overlay()
    render_stop_silhouette_label()
    render_random_mode_timer_hud()
    -- Переключаемся на RESOLUTION_N64 для помех по краям и глаза
    djui_hud_set_resolution(RESOLUTION_N64)
    render_proximity_effects()
    render_vhs_death_screen()
    -- Если активен синий экран смерти или вспышка помех — не рисуем поверх него Глаз и виньетку!
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return
    end
    if not cfg.cloneEnabled or not isBlackMode then
        return
    end
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local isEyeOpen = (eyeState == "open")
    local extraDark = isEyeOpen and 45 or 0
    local hudShakeX = isEyeOpen and math.random(-3, 3) or 0
    local hudShakeY = isEyeOpen and math.random(-3, 3) or 0
    -- Мягкая виньетка тумана по краям экрана
    local layers = 6
    for i = 1, layers do
        local alpha = math.floor((22 + extraDark * 0.5) - i * 2.5)
        local borderX = (screenW * 0.06) * (layers - i + 1)
        local borderY = (screenH * 0.06) * (layers - i + 1)
        djui_hud_set_color(isEyeOpen and 20 or 35, isEyeOpen and 15 or 38, isEyeOpen and 20 or 45, alpha)
        djui_hud_render_rect(0, 0, screenW, math.max(0, borderY + hudShakeY))
        djui_hud_render_rect(0, screenH - borderY + hudShakeY, screenW, borderY + 6)
        djui_hud_render_rect(0, 0, math.max(0, borderX + hudShakeX), screenH)
        djui_hud_render_rect(screenW - borderX + hudShakeX, 0, borderX + 6, screenH)
    end
    -- Общая дымка поверх картинки
    djui_hud_set_color(25, 22, 30, 32 + extraDark)
    djui_hud_render_rect(0, 0, screenW, screenH)

    -- Рандомные временные текстуры из игры (нарастают со временем в Тёмном режиме)
    update_and_render_hallucinations(screenW, screenH)

    -- Отрисовка единственного Глаза поверх галлюцинаций
    local cx = screenW * (eyePosXNorm or 0.50)
    local cy = screenH * (eyePosYNorm or 0.22)
    local eyeTex = get_eye_texture()
    
    local cx = screenW * (eyePosXNorm or 0.50)
    local cy = screenH * (eyePosYNorm or 0.22)
    local eyeTex = get_eye_texture()

    if eyeState == "hidden" then
        if eyeTex ~= nil then
            local size = 58
            djui_hud_set_color(65, 25, 30, 140)
            djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, size / eyeTex.width, size / eyeTex.height)
        else
            djui_hud_set_color(45, 10, 10, 200)
            djui_hud_render_rect(cx - 26, cy - 3, 52, 6)
        end
    elseif eyeState == "warning" then
        local blink = (math.floor(eyeTimer / 3) % 2 == 0)
        if eyeTex ~= nil then
            local size = 60
            -- Настоящий глаз мигает ярко-красным/оранжевым
            if blink then
                djui_hud_set_color(255, 75, 75, 240)
            else
                djui_hud_set_color(170, 55, 55, 195)
            end
            djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, size / eyeTex.width, size / eyeTex.height)
        else
            djui_hud_set_color(255, blink and 120 or 30, 20, 245)
            djui_hud_render_rect(cx - 26, cy - 6, 52, 12)
        end
    elseif eyeState == "open" then
        local ex = cx + math.random(-2, 2)
        local ey = cy + math.random(-2, 2)
        if eyeTex ~= nil then
            local size = 62
            -- Настоящий открытый глаз горит насыщенным красным цветом
            djui_hud_set_color(255, 125, 125, 255)
            djui_hud_render_texture(eyeTex, ex - size * 0.5, ey - size * 0.5, size / eyeTex.width, size / eyeTex.height)
        else
            djui_hud_set_color(255, 235, 235, 255)
            djui_hud_render_rect(ex - 34, ey - 14, 68, 28)
            djui_hud_set_color(235, 15, 15, 255)
            djui_hud_render_rect(ex - 13, ey - 13, 26, 26)
        end
    end
end
