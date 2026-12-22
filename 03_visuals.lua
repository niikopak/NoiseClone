-- 03_visuals.lua: Скины, палитры, разделённые эффекты частиц, силуэт STOP, CCTV-рамка и HUD Глаза
local savedCapState = nil
local savedEyeState = nil
local savedHandState = nil

-- ==========================================
-- 1. ЗАГРУЗЧИКИ ТЕКСТУР И ВСПОМОГАТЕЛЬНЫЕ ФУНКЦИИ
-- ==========================================

local rageStopTex = nil
local rageStopTexChecked = false
local function get_rage_stop_texture()
    if not rageStopTexChecked then
        rageStopTexChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "stop")
            if ok and tex ~= nil then
                rageStopTex = tex
            end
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

local graceEyeTex = nil
local graceEyeTexChecked = false
local function get_grace_eye_texture()
    if not graceEyeTexChecked then
        graceEyeTexChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "graceEye")
            if ok and tex ~= nil then
                graceEyeTex = tex
            end
        end
    end
    return graceEyeTex
end

local customClockTex = nil
local clockTexChecked = false
local function get_clock_texture()
    if not clockTexChecked then
        clockTexChecked = true
        if get_texture_info ~= nil then
            local ok, tex = pcall(get_texture_info, "clock")
            if ok and tex ~= nil then
                customClockTex = tex
            end
        end
    end
    return customClockTex
end

local function get_rainbow_rgb(offset)
    local t = ((rainbowHueTimer or 0) * 0.14) + (offset or 0)
    local r = math.floor(127.5 + 127.5 * math.sin(t))
    local g = math.floor(127.5 + 127.5 * math.sin(t + 2.094))
    local b = math.floor(127.5 + 127.5 * math.sin(t + 4.188))
    return r, g, b
end

local function get_clean_player_name()
    local np = gNetworkPlayers[0]
    if np == nil or np.name == nil or np.name == "" then
        return "PLAYER"
    end
    local clean = np.name:gsub("\\#.-\\", "")
    if clean == "" then
        return "PLAYER"
    end
    return clean
end

-- ==========================================
-- 2. СЕТЕВОЙ СИНИЙ СИЛУЭТ "STOP" (ВИДЯТ ВСЕ ИГРОКИ)
-- ==========================================

local frozenSilCurAnim = nil
local frozenSilFrame = 0
local frozenSilPos = nil
local frozenSilAngle = nil
local frozenSilScale = nil

local function bhv_stop_silhouette_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oGraphYOffset = 0
    obj.hookRender = 1
    obj.oOpacity = 185
    network_init_object(obj, true,
        {"oTimer", "oFaceAngleYaw", "oFaceAnglePitch", "oFaceAngleRoll", "oPosX", "oPosY", "oPosZ"})
end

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

    frozenSilCurAnim = lastCurAnim
    frozenSilFrame = lastFrame or 0
    frozenSilPos = {
        x = x,
        y = y,
        z = z
    }
    frozenSilAngle = {
        x = pitch or 0,
        y = yaw,
        z = roll or 0
    }
    frozenSilScale = {
        x = scaleX,
        y = scaleY,
        z = scaleZ
    }

    local modelId = (m ~= nil and m.marioObj ~= nil) and obj_get_model_id_extended(m.marioObj) or E_MODEL_MARIO

    local sil = spawn_sync_object(id_bhvStopSilhouette, modelId, x, y, z, function(obj)
        obj.oFaceAngleYaw = yaw
        obj.oFaceAnglePitch = pitch or 0
        obj.oFaceAngleRoll = roll or 0
        obj.globalPlayerIndex = gNetworkPlayers[0].globalIndex
    end)

    if sil ~= nil then
        sil.hookRender = 1
        local sGfx = sil.header.gfx
        vec3f_set(sGfx.pos, x, y, z)
        vec3s_set(sGfx.angle, pitch or 0, yaw, roll or 0)
        vec3f_set(sGfx.scale, scaleX, scaleY, scaleZ)
        if lastCurAnim ~= nil then
            sGfx.animInfo.curAnim = lastCurAnim
        end
        sGfx.animInfo.animFrame = lastFrame or 0
        sGfx.animInfo.animAccel = 0
    end
end

-- ==========================================
-- 3. 3D-ЧАСТИЦЫ И РАЗДЕЛЁННЫЕ ЭФФЕКТЫ СКИНОВ
-- ==========================================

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

local function bhv_rainbow_ribbon_init(obj)
    obj.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    obj.oOpacity = 255
    obj_scale(obj, 1.85)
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

function spawn_electric_pulse_ring(x, y, z)
    -- Электрические кольца принадлежат только базовому облику NOISE (skin == 0)
    if (cfg.cloneSkin or 0) ~= 0 then
        return
    end
    local points = 14
    for i = 0, points - 1 do
        local yaw = (i * 65536) // points
        local p = spawn_non_sync_object(id_bhvElectricPulse, E_MODEL_WHITE_PARTICLE, x, y + 45, z, nil)
        if p ~= nil then
            p.oMoveAngleYaw = yaw
        end
    end
end
function spawn_rainbow_beam_visual(x, y, z, yaw, pitchAngle, length, isWarning)
    local dirX = sins(yaw) * math.cos(pitchAngle)
    local dirY = math.sin(pitchAngle)
    local dirZ = coss(yaw) * math.cos(pitchAngle)
    local sideX = coss(yaw)
    local sideZ = -sins(yaw)
    if isWarning then
        local steps = 9
        for s = 0, steps do
            local dist = (s / steps) * (length * 0.65)
            local px = x + dirX * dist
            local py = y + dirY * dist + 10.0
            local pz = z + dirZ * dist
            spawn_non_sync_object(id_bhvWhiteFire, E_MODEL_SPARKLES_ANIMATION, px, py, pz, nil)
        end
    else
        local laneModels = {E_MODEL_RED_FLAME, E_MODEL_SPARKLES_ANIMATION, E_MODEL_BLUE_FLAME, E_MODEL_WHITE_PARTICLE}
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
    local models = {E_MODEL_RED_FLAME, E_MODEL_BLUE_FLAME, E_MODEL_SPARKLES_ANIMATION, E_MODEL_WHITE_PARTICLE}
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
    local skin = cfg.cloneSkin or 0
    -- 1. Doppelganger: без частиц и эффектов
    if skin == 1 then
        return
    end
    -- 2. Shadow Ray: только тёмный дым
    if skin == 2 then
        for i = 1, 2 do
            local ox = x + math.random(-28, 28)
            local oy = y + math.random(5, 95)
            local oz = z + math.random(-28, 28)
            spawn_non_sync_object(id_bhvWhiteFire, E_MODEL_SMOKE, ox, oy, oz, nil)
        end
        return
    end
    -- 3. Grace Eye: облако из полностью чёрных силуэтов текстуры глаза, ведущих себя как густой туман
    if skin == 3 then
        if graceEyeTrails == nil then
            graceEyeTrails = {}
        end

        -- Спавним по 2-3 чёрных силуэта-клуба тумана каждый кадр вокруг тела клона
        for i = 1, 3 do
            if #graceEyeTrails < 85 then
                local life = math.random(45, 85)
                table.insert(graceEyeTrails, {
                    x = x + math.random(-65, 65),
                    y = y + math.random(10, 145),
                    z = z + math.random(-65, 65),
                    vx = (math.random() - 0.5) * 4.2,
                    vy = math.random(5, 22) / 10.0,
                    vz = (math.random() - 0.5) * 4.2,
                    baseSize = math.random(65, 105), -- Крупный размер, сопоставимый с самим глазом
                    timer = life,
                    maxTimer = life
                })
            end
        end
        return
    end
    -- 0. NOISE (Classic Metal): стандартные эффекты по стадиям
    if isBlackMode then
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
            local model = (i % 3 == 0) and E_MODEL_SPARKLES_ANIMATION or
                              ((i % 2 == 0) and E_MODEL_BLUE_FLAME or E_MODEL_RED_FLAME)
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
-- ==========================================
-- 4. ПЕРЕКРАСКА МОДЕЛЕЙ И СОХРАНЕНИЕ ПАЛИТРЫ ИГРОКА
-- ==========================================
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
    if (cfg.cloneSkin or 0) == 2 and not isBlackMode and not isNcMenuOpen then
        if set_lighting_color ~= nil then
            set_lighting_color(0, 255)
            set_lighting_color(1, 255)
            set_lighting_color(2, 255)
        end
        if set_lighting_color_ambient ~= nil then
            set_lighting_color_ambient(0, 127)
            set_lighting_color_ambient(1, 127)
            set_lighting_color_ambient(2, 127)
        end
        if set_vertex_color ~= nil then
            set_vertex_color(0, 255)
            set_vertex_color(1, 255)
            set_vertex_color(2, 255)
        end
    end
    cloneAppearanceApplied = false
end
local function apply_forced_clone_tint(m, np, col)
    for i = 0, PLAYER_PART_MAX - 1 do
        network_player_set_override_palette_color(np, i, col)
    end
    if m ~= nil and m.marioBodyState ~= nil then
        m.marioBodyState.shadeR = math.floor(col.r * 0.5)
        m.marioBodyState.shadeG = math.floor(col.g * 0.5)
        m.marioBodyState.shadeB = math.floor(col.b * 0.5)
        m.marioBodyState.lightR = col.r
        m.marioBodyState.lightG = col.g
        m.marioBodyState.lightB = col.b
    end
end
function apply_clone_render_style(obj)
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]
    local skin = cfg.cloneSkin or 0
    if cloneObj ~= nil and obj == cloneObj then
        capture_player_appearance(m, np)
        if skin == 1 then
            -- 1. Doppelganger (без металла и перекраски)
            m.marioBodyState.modelState = 0
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_ON
            if (grabAnimTimer or 0) > 0 then
                m.marioBodyState.handState = MARIO_HAND_OPEN
            end
        elseif skin == 2 then
            -- 2. Shadow Ray (полностью чёрный силуэт с оранжевыми глазами поверх)
            m.marioBodyState.modelState = MODEL_STATE_METAL
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_ON
            m.marioBodyState.eyeState = MARIO_EYES_OPEN
            m.marioBodyState.handState = MARIO_HAND_OPEN
            m.marioBodyState.punchState = 0
            apply_forced_clone_tint(m, np, {
                r = 0,
                g = 0,
                b = 0
            })
        elseif skin == 3 then
            -- 3. Grace Eye (чёрное туловище под крупным спрайтом глаза и чёрным дымом)
            m.marioBodyState.modelState = MODEL_STATE_METAL
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_OFF
            m.marioBodyState.eyeState = MARIO_EYES_CLOSED
            m.marioBodyState.handState = MARIO_HAND_OPEN
            apply_forced_clone_tint(m, np, {
                r = 0,
                g = 0,
                b = 0
            })
        else
            -- 0. NOISE (Classic Metal)
            m.marioBodyState.capState = isBlackMode and MARIO_HAS_DEFAULT_CAP_OFF or MARIO_HAS_DEFAULT_CAP_ON
            m.marioBodyState.modelState = MODEL_STATE_METAL
            local targetColor
            if isRainbowMode then
                local rr, rg, rb = get_rainbow_rgb(0)
                targetColor = {
                    r = rr,
                    g = rg,
                    b = rb
                }
            elseif isBlackMode then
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
                if isRage then
                    targetColor = {
                        r = 255,
                        g = 35,
                        b = 35
                    }
                elseif isCloneStopped then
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
        end
        cloneAppearanceApplied = true
    elseif duoCloneObj ~= nil and obj == duoCloneObj then
        capture_player_appearance(m, np)
        if skin == 1 then
            m.marioBodyState.modelState = 0
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_ON
        elseif skin == 2 or skin == 3 then
            m.marioBodyState.modelState = MODEL_STATE_METAL
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_OFF
            m.marioBodyState.eyeState = MARIO_EYES_CLOSED
            apply_forced_clone_tint(m, np, {
                r = 0,
                g = 0,
                b = 0
            })
        else
            m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
            local duoColor
            if cfg.duoProblemsRage then
                duoColor = {
                    r = 255,
                    g = 35,
                    b = 35
                }
            elseif duoIsStopped then
                duoColor = {
                    r = 15,
                    g = 35,
                    b = 120
                }
            elseif duoIsChasing then
                duoColor = {
                    r = 40,
                    g = 140,
                    b = 255
                }
            else
                duoColor = {
                    r = 255,
                    g = 255,
                    b = 255
                }
            end
            apply_forced_clone_tint(m, np, duoColor)
        end
        cloneAppearanceApplied = true
    elseif id_bhvStopSilhouette ~= nil and obj_has_behavior_id ~= nil and obj_has_behavior_id(obj, id_bhvStopSilhouette) ==
        1 then
        capture_player_appearance(m, np)
        m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
        m.marioBodyState.handState = MARIO_HAND_OPEN
        local stopBlue = {
            r = 45,
            g = 145,
            b = 255
        }
        for i = 0, PLAYER_PART_MAX - 1 do
            network_player_set_override_palette_color(np, i, stopBlue)
        end
        cloneAppearanceApplied = true
    elseif cloneAppearanceApplied or obj == m.marioObj then
        restore_player_appearance()
    end
end
-- ==========================================
-- 5. ТУМАН И АТМОСФЕРА ТЁМНОГО РЕЖИМА
-- ==========================================
local function apply_distance_fog_to_objects()
    local m = gMarioStates[0]
    if m == nil then
        return
    end
    local fogStart = 450.0
    local fogEnd = 1600.0
    for list = 0, NUM_OBJ_LISTS - 1 do
        local obj = obj_get_first(list)
        while obj ~= nil do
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
        apply_distance_fog_to_objects()
        blackModeAtmosphereApplied = true
        if eyeState == "open" then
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
        restore_objects_opacity()
        blackModeAtmosphereApplied = false
    end
end
-- ==========================================
-- 6. 2D-ОВЕРЛЕИ (GRACE EYE, СТАТУСЫ, CCTV, СИЛУЭТ, ТАЙМЕР)
-- ==========================================
local function render_grace_eye_trails()
    if (cfg.cloneSkin or 0) ~= 3 or graceEyeTrails == nil or #graceEyeTrails == 0 then
        return
    end
    if djui_hud_world_pos_to_screen_pos == nil then
        return
    end

    local isPaused = (is_game_paused ~= nil and is_game_paused())
    local eyeTex = get_grace_eye_texture() or get_eye_texture()
    local camPos = gLakituState.pos

    for i = #graceEyeTrails, 1, -1 do
        local tr = graceEyeTrails[i]
        if not isPaused then
            tr.timer = tr.timer - 1
            -- Поведение тумана: плавный дрейф, расширение и торможение
            tr.x = tr.x + (tr.vx or 0)
            tr.y = tr.y + (tr.vy or 0.8)
            tr.z = tr.z + (tr.vz or 0)
            tr.vx = (tr.vx or 0) * 0.96
            tr.vz = (tr.vz or 0) * 0.96
        end

        if tr.timer <= 0 then
            table.remove(graceEyeTrails, i)
        else
            local sp = {
                x = 0,
                y = 0,
                z = 0
            }
            if djui_hud_world_pos_to_screen_pos({
                x = tr.x,
                y = tr.y,
                z = tr.z
            }, sp) then
                local dx = tr.x - camPos.x
                local dy = tr.y - camPos.y
                local dz = tr.z - camPos.z
                local dist = math.max(120.0, math.sqrt(dx * dx + dy * dy + dz * dz))

                -- Плавное появление и рассеивание тумана
                local lifeRatio = tr.timer / (tr.maxTimer or 60)
                local fade = (lifeRatio > 0.8) and ((1.0 - lifeRatio) / 0.2) or math.min(1.0, lifeRatio / 0.5)
                local alpha = math.max(0, math.min(245, math.floor(235 * fade)))

                -- Клуб тумана плавно расширяется по мере рассеивания
                local expand = 1.0 + (1.0 - lifeRatio) * 0.55
                local size = math.max(48.0, math.min(360.0, ((tr.baseSize or 85) * 1450.0 * expand) / dist))

                -- Полностью чёрный силуэт текстуры глаза (0, 0, 0)
                if eyeTex ~= nil then
                    local aspect = eyeTex.width / eyeTex.height
                    local drawH = size
                    local drawW = drawH * aspect
                    djui_hud_set_color(0, 0, 0, alpha)
                    djui_hud_render_texture(eyeTex, sp.x - drawW * 0.5, sp.y - drawH * 0.5, drawW / eyeTex.width,
                        drawH / eyeTex.height)
                else
                    djui_hud_set_color(0, 0, 0, alpha)
                    djui_hud_render_rect(sp.x - size * 0.5, sp.y - size * 0.35, size, size * 0.7)
                end
            end
        end
    end
end

local function render_grace_eye_body_overlay_for_obj(targetObj)
    if targetObj == nil or targetObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        return
    end
    local camPos = gLakituState.pos
    local offset = (cfg.cloneHeightOffset ~= nil) and cfg.cloneHeightOffset or 50
    local feetY = targetObj.oPosY - offset
    local headY = feetY + 165.0
    local centerY = feetY + 85.0
    local dx = targetObj.oPosX - camPos.x
    local dy = centerY - camPos.y
    local dz = targetObj.oPosZ - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if collision_find_surface_on_ray ~= nil and dist > 60.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y + 60.0, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end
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
    if not djui_hud_world_pos_to_screen_pos({
        x = targetObj.oPosX,
        y = feetY,
        z = targetObj.oPosZ
    }, feetScreen) or not djui_hud_world_pos_to_screen_pos({
        x = targetObj.oPosX,
        y = headY,
        z = targetObj.oPosZ
    }, headScreen) then
        return
    end
    local charHeight = math.max(55.0, math.abs(feetScreen.y - headScreen.y))
    local midX = (feetScreen.x + headScreen.x) * 0.5 + math.random(-2, 2)
    local midY = (feetScreen.y + headScreen.y) * 0.5 + math.random(-2, 2)
    local tex = get_grace_eye_texture() or get_eye_texture()
    if tex ~= nil then
        local aspect = tex.width / tex.height
        local drawH = charHeight * 1.55
        local drawW = drawH * aspect
        djui_hud_set_color(255, 255, 255, 255)
        djui_hud_render_texture(tex, midX - drawW * 0.5, midY - drawH * 0.5, drawW / tex.width, drawH / tex.height)
    else
        local eyeW = charHeight * 1.65
        local eyeH = charHeight * 0.95
        djui_hud_set_color(255, 255, 255, 255)
        djui_hud_render_rect(midX - eyeW * 0.5, midY - eyeH * 0.5, eyeW, eyeH)
        djui_hud_set_color(10, 10, 14, 255)
        djui_hud_render_rect(midX - eyeH * 0.25, midY - eyeH * 0.25, eyeH * 0.5, eyeH * 0.5)
    end
end
local function render_grace_eye_body_overlay()
    if not cfg.cloneEnabled or (cfg.cloneSkin or 0) ~= 3 then
        return
    end
    if djui_hud_world_pos_to_screen_pos == nil then
        return
    end
    render_grace_eye_body_overlay_for_obj(cloneObj)
    render_grace_eye_body_overlay_for_obj(duoCloneObj)
end
local function render_clone_status_overlay()
    if not cfg.cloneEnabled or (cfg.cloneSkin or 0) ~= 0 or cloneObj == nil then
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
    if collision_find_surface_on_ray ~= nil and dist > 50.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end
    -- 0. В Тёмном / Радужном режиме: индикатор поверх клона во время подготовки к рывку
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
                    y = cloneObj.oPosY + 165.0,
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
        y = targetY + 80.0,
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
local function render_cctv_target_box_for_obj(targetObj, tagSuffix)
    if targetObj == nil or targetObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        return
    end
    local camPos = gLakituState.pos
    local dx = targetObj.oPosX - camPos.x
    local dy = targetObj.oPosY - camPos.y
    local dz = targetObj.oPosZ - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if collision_find_surface_on_ray ~= nil and dist > 60.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y + 60.0, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end
    local offset = (cfg.cloneHeightOffset ~= nil) and cfg.cloneHeightOffset or 50
    local feetY = targetObj.oPosY - offset
    local headY = feetY + 165.0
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
    if not djui_hud_world_pos_to_screen_pos({
        x = targetObj.oPosX,
        y = feetY,
        z = targetObj.oPosZ
    }, feetScreen) or not djui_hud_world_pos_to_screen_pos({
        x = targetObj.oPosX,
        y = headY,
        z = targetObj.oPosZ
    }, headScreen) then
        return
    end
    local boxH = math.max(36.0, math.abs(feetScreen.y - headScreen.y) * 1.12)
    local boxW = boxH * 0.62
    local centerX = (feetScreen.x + headScreen.x) * 0.5
    local centerY = (feetScreen.y + headScreen.y) * 0.5
    local left = centerX - boxW * 0.5
    local top = centerY - boxH * 0.5
    local right = left + boxW
    local bottom = top + boxH
    local thick = 3.0
    local corner = math.min(18.0, boxW * 0.28)
    djui_hud_set_color(255, 30, 30, 150)
    djui_hud_render_rect(left, top, boxW, 1.5)
    djui_hud_render_rect(left, bottom - 1.5, boxW, 1.5)
    djui_hud_render_rect(left, top, 1.5, boxH)
    djui_hud_render_rect(right - 1.5, top, 1.5, boxH)
    djui_hud_set_color(255, 35, 35, 255)
    djui_hud_render_rect(left, top, corner, thick)
    djui_hud_render_rect(left, top, thick, corner)
    djui_hud_render_rect(right - corner, top, corner, thick)
    djui_hud_render_rect(right - thick, top, thick, corner)
    djui_hud_render_rect(left, bottom - thick, corner, thick)
    djui_hud_render_rect(left, bottom - corner, thick, corner)
    djui_hud_render_rect(right - corner, bottom - thick, corner, thick)
    djui_hud_render_rect(right - thick, bottom - corner, thick, corner)
    local label = "NOISE-OBJ-" .. get_clean_player_name() .. (tagSuffix or "")
    local textScale = math.max(1.1, math.min(2.1, boxW / 95.0))
    djui_hud_set_font(FONT_TINY)
    local textH = 14 * textScale
    local textX = left
    local textY = top - textH - 4
    djui_hud_set_color(0, 0, 0, 220)
    djui_hud_print_text(label, textX + 2, textY + 2, textScale)
    djui_hud_set_color(255, 45, 45, 255)
    djui_hud_print_text(label, textX, textY, textScale)
end
local function render_cctv_overlays()
    if not cfg.cloneEnabled or not cfg.cctvBoxEnabled then
        return
    end
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return
    end
    if djui_hud_world_pos_to_screen_pos == nil then
        return
    end
    render_cctv_target_box_for_obj(cloneObj, "")
    render_cctv_target_box_for_obj(duoCloneObj, "-2")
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
    local worldPos = {
        x = sil.oPosX,
        y = sil.oPosY + 110.0,
        z = sil.oPosZ
    }
    local dx = worldPos.x - camPos.x
    local dy = worldPos.y - camPos.y
    local dz = worldPos.z - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if collision_find_surface_on_ray ~= nil and dist > 50.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end
    local screenPos = {
        x = 0,
        y = 0,
        z = 0
    }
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
local function format_timer_by_unit(framesLeft)
    local unit = cfg.timerDisplayUnit or 1 -- По умолчанию 1 = ск (1:11)
    local totalSec = math.max(0, framesLeft) / 30.0
    local totalMins = math.floor(totalSec / 60)
    local remSec = math.floor(totalSec % 60)
    local ms = math.floor((totalSec - math.floor(totalSec)) * 1000 + 0.5)
    if ms >= 1000 then
        ms = 999
    end

    if unit == 0 then
        -- мл (1:11:111) -> Минуты:Секунды:Миллисекунды
        return string.format("%d:%02d:%03d", totalMins, remSec, ms)
    elseif unit == 2 then
        -- мн (1) -> Только минуты
        return string.format("%d", math.ceil(totalSec / 60.0))
    else
        -- ск (1:11) -> Минуты:Секунды
        return string.format("%d:%02d", totalMins, remSec)
    end
end

-- Рисование линии между двумя точками на HUD (для стрелок часов и контуров)
local function draw_hud_line(x1, y1, x2, y2, thick, r, g, b, a)
    djui_hud_set_color(r, g, b, a)
    local dx = x2 - x1
    local dy = y2 - y1
    local dist = math.sqrt(dx * dx + dy * dy)
    local steps = math.max(1, math.ceil(dist))
    local half = thick * 0.5
    for i = 0, steps do
        local t = i / steps
        djui_hud_render_rect(x1 + dx * t - half, y1 + dy * t - half, thick, thick)
    end
end

-- Отрисовка аналоговых часов (поддерживает 1 или несколько цветных стрелок на одном циферблате)
local function draw_analog_clock_widget(cx, cy, radius, hands, accentR, accentG, accentB)
    local steps = math.ceil(radius * 2)
    for i = 0, steps do
        local dy = i - radius
        local dx = math.sqrt(math.max(0, radius * radius - dy * dy))
        djui_hud_set_color(14, 16, 24, 238)
        djui_hud_render_rect(cx - dx, cy + dy, dx * 2, 1.2)
    end

    -- Цветное кольцо ободка
    for deg = 0, 355, 4 do
        local rad = math.rad(deg)
        local px = cx + math.cos(rad) * radius
        local py = cy + math.sin(rad) * radius
        djui_hud_set_color(accentR, accentG, accentB, 235)
        djui_hud_render_rect(px - 1.5, py - 1.5, 3.2, 3.2)
    end

    -- 12 часовых делений на циферблате
    for h = 0, 11 do
        local ang = (h / 12.0) * math.pi * 2.0 - math.pi * 0.5
        local innerR = radius * ((h % 3 == 0) and 0.72 or 0.82)
        local outerR = radius * 0.92
        draw_hud_line(cx + math.cos(ang) * innerR, cy + math.sin(ang) * innerR, cx + math.cos(ang) * outerR,
            cy + math.sin(ang) * outerR, (h % 3 == 0) and 2.4 or 1.5, 220, 225, 240, 215)
    end

    -- Рисуем все переданные стрелки (каждая со своим углом, длиной и цветом)
    for _, hand in ipairs(hands) do
        local ang = (1.0 - math.max(0, math.min(1, hand.ratio or 0))) * math.pi * 2.0 - math.pi * 0.5
        local len = radius * (hand.lenMult or 0.75)
        local thick = hand.thick or 2.6
        draw_hud_line(cx, cy, cx + math.cos(ang) * len, cy + math.sin(ang) * len, thick, hand.r, hand.g, hand.b, 255)
    end

    -- Центральная ось стрелок
    djui_hud_set_color(255, 255, 255, 255)
    djui_hud_render_rect(cx - 3.0, cy - 3.0, 6, 6)
end

local function render_timer_skin_card(title, valueText, ratio, framesLeft, posXNorm, posYNorm, baseR, baseG, baseB, bounceY, pulseScale)
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local skin = cfg.timerSkin or 0
    local sc = cfg.timerScale or 1.45
    local clampedRatio = math.max(0, math.min(1, ratio or 1.0))

    local px = math.max(0.01, math.min(0.99, posXNorm or 0.98))
    local py = math.max(0.02, math.min(0.95, posYNorm or 0.28))

    local r, g, b = baseR, baseG, baseB
    if framesLeft ~= nil and framesLeft > 0 and (framesLeft / 30.0) <= 3.0 then
        local blink = (math.floor(framesLeft / 3) % 2 == 0)
        if blink then
            r, g, b = 255, 55, 65
        else
            r, g, b = 255, 225, 65
        end
    end

    local font = (djui_menu_get_font ~= nil and djui_menu_get_font()) or FONT_NORMAL
    djui_hud_set_font(font)

    if skin == 1 then
        -- СКИН 1: ОТДЕЛЬНЫЕ АНАЛОГОВЫЕ ЧАСЫ ДЛЯ КАЖДОГО ТАЙМЕРА
        local radius = 26 * sc
        local boxW = 215 * sc
        local boxH = 58 * sc
        local boxX = math.max(10, math.min(screenW - boxW - 10, (screenW - boxW) * px))
        local boxY = math.max(10, math.min(screenH - boxH - 10, (screenH - boxH) * py + (bounceY or 0) * sc))

        djui_hud_set_color(14, 16, 24, 210)
        djui_hud_render_rect(boxX + radius, boxY + 4 * sc, boxW - radius, boxH - 8 * sc)
        djui_hud_set_color(r, g, b, 200)
        djui_hud_render_rect(boxX + boxW - 3 * sc, boxY + 4 * sc, 3 * sc, boxH - 8 * sc)

        local secInMin = ((math.max(0, framesLeft or 0) / 30.0) % 60.0) / 60.0
        local hands = {
            { ratio = clampedRatio, lenMult = 0.62, thick = 2.6 * sc, r = 255, g = 255, b = 255 },
            { ratio = secInMin, lenMult = 0.84, thick = 1.8 * sc, r = r, g = g, b = b }
        }
        draw_analog_clock_widget(boxX + radius + 4 * sc, boxY + boxH * 0.5, radius, hands, r, g, b)

        local textX = boxX + radius * 2 + 14 * sc
        djui_hud_set_color(r, g, b, 255)
        djui_hud_print_text(title, textX, boxY + 8 * sc, 0.54 * sc)

        local valScale = (0.76 + (pulseScale or 0)) * sc
        djui_hud_set_color(252, 254, 255, 255)
        djui_hud_print_text(valueText, textX, boxY + 25 * sc, valScale)

    elseif skin == 2 then
        -- СКИН 2: VHS-СЧЁТЧИК КАССЕТЫ
        local boxW = 225 * sc
        local boxH = 44 * sc
        local boxX = math.max(10, math.min(screenW - boxW - 10, (screenW - boxW) * px))
        local boxY = math.max(10, math.min(screenH - boxH - 10, (screenH - boxH) * py + (bounceY or 0) * sc))

        djui_hud_set_color(8, 10, 14, 225)
        djui_hud_render_rect(boxX, boxY, boxW, boxH)
        djui_hud_set_color(220, 225, 235, 130)
        djui_hud_render_rect(boxX, boxY, boxW, 1.5)
        djui_hud_render_rect(boxX, boxY + boxH - 1.5, boxW, 1.5)

        local recOn = (math.floor((get_global_timer ~= nil and get_global_timer() or 0) / 12) % 2 == 0)
        if recOn then
            djui_hud_set_color(r, g, b, 255)
            djui_hud_render_rect(boxX + 10 * sc, boxY + 15 * sc, 10 * sc, 10 * sc)
        end

        local fullStr = string.format("%s  %s", title, valueText)
        local scale = (0.66 + (pulseScale or 0)) * sc
        djui_hud_set_color(245, 248, 255, 255)
        djui_hud_print_text(fullStr, boxX + 26 * sc, boxY + 11 * sc, scale)

    else
        -- СКИН 0: NEON BAR
        local fullStr = string.format("%s: %s", title, valueText)
        local scale = (0.68 + (pulseScale or 0)) * sc
        local textW = djui_hud_measure_text(fullStr) * scale
        local boxW = math.max(215 * sc, math.min(340 * sc, textW + 28 * sc))
        local boxH = 44 * sc
        local boxX = math.max(10, math.min(screenW - boxW - 10, (screenW - boxW) * px))
        local boxY = math.max(10, math.min(screenH - boxH - 10, (screenH - boxH) * py + (bounceY or 0) * sc))

        djui_hud_set_color(r, g, b, 200)
        djui_hud_render_rect(boxX - 1.5, boxY - 1.5, boxW + 3, boxH + 3)
        djui_hud_set_color(14, 15, 22, 232)
        djui_hud_render_rect(boxX, boxY, boxW, boxH)

        djui_hud_set_color(r, g, b, 255)
        djui_hud_render_rect(boxX, boxY, 4 * sc, boxH)

        djui_hud_set_color(250, 252, 255, 255)
        djui_hud_print_text(fullStr, boxX + 13 * sc, boxY + 7 * sc, scale)

        local barX = boxX + 10 * sc
        local barY = boxY + boxH - 8 * sc
        local barW = boxW - 20 * sc
        djui_hud_set_color(255, 255, 255, 35)
        djui_hud_render_rect(barX, barY, barW, 4 * sc)
        djui_hud_set_color(r, g, b, 255)
        djui_hud_render_rect(barX, barY, math.max(2, barW * clampedRatio), 4 * sc)
    end
end

-- Стрелка с тёмным контуром, заострённым наконечником и яркой цветной сердцевиной
local function draw_outlined_clock_hand(cx, cy, angle, length, baseThick, r, g, b)
    local dirX = math.cos(angle)
    local dirY = math.sin(angle)
    local perpX = -dirY
    local perpY = dirX

    -- Небольшой противовес сзади оси (как у настоящих часовых стрелок)
    local backLen = length * 0.20
    local startX = cx - dirX * backLen
    local startY = cy - dirY * backLen
    local endX = cx + dirX * length
    local endY = cy + dirY * length

    local totalDist = backLen + length
    local steps = math.max(1, math.ceil(totalDist))

    -- 1. Внешний тёмный контур (чтобы стрелка чётко выделялась на золотом циферблате clock.png)
    djui_hud_set_color(12, 12, 16, 250)
    for i = 0, steps do
        local t = i / steps
        local px = startX + (endX - startX) * t
        local py = startY + (endY - startY) * t
        -- Сужаем стрелку к острию на последних 28% длины
        local taper = (t > 0.72) and math.max(0.25, 1.0 - (t - 0.72) / 0.28) or 1.0
        local w = baseThick * taper + 3.2
        djui_hud_render_rect(px - w * 0.5, py - w * 0.5, w, w)
    end

    -- 2. Внутренняя цветная заливка стрелки
    djui_hud_set_color(r, g, b, 255)
    for i = 1, steps - 1 do
        local t = i / steps
        local px = startX + (endX - startX) * t
        local py = startY + (endY - startY) * t
        local taper = (t > 0.72) and math.max(0.20, 1.0 - (t - 0.72) / 0.28) or 1.0
        local w = math.max(1.5, baseThick * taper)
        djui_hud_render_rect(px - w * 0.5, py - w * 0.5, w, w)
    end

    -- 3. Тонкий светлый блик вдоль центра стрелки
    local hiR = math.min(255, r + 65)
    local hiG = math.min(255, g + 65)
    local hiB = math.min(255, b + 65)
    djui_hud_set_color(hiR, hiG, hiB, 210)
    for i = 2, math.floor(steps * 0.85) do
        local t = i / steps
        local px = startX + (endX - startX) * t
        local py = startY + (endY - startY) * t
        local hw = math.max(1.0, baseThick * 0.32)
        djui_hud_render_rect(px - hw * 0.5, py - hw * 0.5, hw, hw)
    end
end

-- СКИН 3: ЕДИНЫЙ ЦИФЕРБЛАТ (textures/clock.png) С 3 РАЗНОЦВЕТНЫМИ СТРЕЛКАМИ С КОНТУРОМ
local function render_triple_clock_hud(entries)
    if #entries == 0 then
        return
    end
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local sc = cfg.timerScale or 1.45
    local gTimer = (get_global_timer ~= nil and get_global_timer() or 0)

    local posXNorm = math.max(0.01, math.min(0.99, cfg.tripleClockPosX or 0.96))
    local posYNorm = math.max(0.02, math.min(0.92, cfg.tripleClockPosY or 0.24))

    local radius = 52 * sc
    local dialSize = radius * 2.0
    local legendW = math.max(dialSize + 12, 150 * sc)
    local totalH = dialSize + 10 * sc + (#entries * 22 * sc)

    local blockX = math.max(10, math.min(screenW - legendW - 10, (screenW - legendW) * posXNorm))
    local blockY = math.max(10, math.min(screenH - totalH - 10, (screenH - totalH) * posYNorm))

    -- Общий подскок часов при смене секунды у любого из таймеров
    local maxBounce = 0
    for _, ent in ipairs(entries) do
        if (ent.bounceY or 0) < maxBounce then
            maxBounce = ent.bounceY
        end
    end

    local centerX = blockX + legendW * 0.5
    local centerY = blockY + radius + maxBounce * sc

    -- 1. Отрисовка текстуры циферблата clock.png (или резервного круга, если файл не найден)
    local clkTex = get_clock_texture()
    if clkTex ~= nil then
        djui_hud_set_color(255, 255, 255, 255)
        djui_hud_render_texture(
            clkTex,
            centerX - radius,
            centerY - radius,
            dialSize / math.max(1, clkTex.width),
            dialSize / math.max(1, clkTex.height)
        )
    else
        draw_analog_clock_widget(centerX, centerY, radius, {}, 240, 210, 95)
    end

    -- 2. Отрисовка 3 разноцветных стрелок с тёмным контуром
    local lenMultipliers = { 0.80, 0.68, 0.54 }
    local thickMultipliers = { 3.2, 4.0, 4.8 }

    for idx, ent in ipairs(entries) do
        local handRatio = ent.ratio or 0
        if ent.framesLeft ~= nil and ent.framesLeft > 0 then
            handRatio = ((ent.framesLeft / 30.0) % 60.0) / 60.0
        elseif ent.isMaxAlert then
            handRatio = (gTimer % 30) / 30.0
        end

        local ang = (1.0 - math.max(0, math.min(1, handRatio))) * math.pi * 2.0 - math.pi * 0.5
        local handLen = radius * (lenMultipliers[idx] or 0.70)
        local handThick = (thickMultipliers[idx] or 3.6) * sc
        draw_outlined_clock_hand(centerX, centerY, ang, handLen, handThick, ent.r, ent.g, ent.b)
    end

    -- 3. Центральная шляпка-ось с контуром поверх всех стрелок
    local capOuter = 7.5 * sc
    local capInner = 4.2 * sc
    djui_hud_set_color(12, 12, 16, 255)
    djui_hud_render_rect(centerX - capOuter * 0.5, centerY - capOuter * 0.5, capOuter, capOuter)
    djui_hud_set_color(250, 225, 110, 255)
    djui_hud_render_rect(centerX - capInner * 0.5, centerY - capInner * 0.5, capInner, capInner)

    -- 4. Цветная легенда значений каждой стрелки под часами
    local font = (djui_menu_get_font ~= nil and djui_menu_get_font()) or FONT_NORMAL
    djui_hud_set_font(font)

    local curY = centerY + radius + 8 * sc
    local rowH = 22 * sc

    for _, ent in ipairs(entries) do
        djui_hud_set_color(14, 16, 24, 215)
        djui_hud_render_rect(blockX, curY, legendW, rowH - 2)
        djui_hud_set_color(ent.r, ent.g, ent.b, 255)
        djui_hud_render_rect(blockX, curY, 4 * sc, rowH - 2)

        local txt = string.format("%s: %s", ent.shortTitle, ent.valueText)
        local tScale = 0.54 * sc
        djui_hud_set_color(ent.r, ent.g, ent.b, 255)
        djui_hud_print_text(txt, blockX + 9 * sc, curY + 2 * sc, tScale)
        curY = curY + rowH
    end
end

local function compute_timer_bounce(framesLeft)
    local safeFrames = math.max(0, framesLeft)
    local subSecFrames = safeFrames % 30
    local jumpPhase = (30 - subSecFrames) / 30.0
    if jumpPhase < 0.38 and safeFrames > 0 then
        local t = jumpPhase / 0.38
        return -math.sin(t * math.pi) * 8.0
    end
    return 0.0
end

local function draw_styled_hud_timer_card(title, framesLeft, maxFrames, posXNorm, posYNorm, baseR, baseG, baseB)
    local safeFrames = math.max(0, framesLeft)
    local secLeft = safeFrames / 30.0
    local ratio = safeFrames / math.max(1, maxFrames)
    local bounceY = compute_timer_bounce(safeFrames)
    local pulse = (secLeft <= 3.0 and safeFrames > 0) and (0.08 * math.abs(math.sin(safeFrames * 0.45))) or 0.0
    local timeStr = format_timer_by_unit(safeFrames)
    render_timer_skin_card(title, timeStr, ratio, safeFrames, posXNorm, posYNorm, baseR, baseG, baseB, bounceY, pulse)
end

local function render_random_mode_timer_hud()
    if not cfg.cloneEnabled then
        return
    end
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return
    end

    local skin = cfg.timerSkin or 0
    local gTimer = (get_global_timer ~= nil and get_global_timer() or 0)
    -- Если выбран скин 3 (Triple Clock): собираем все активные таймеры в один общий круг с 3 стрелками
    if skin == 3 then
        local entries = {}
        if cfg.randomModeEnabled then
            local maxFrames = math.max(30, (cfg.randomModeIntervalSec or 20) * 30)
            local framesLeft = math.max(0, math.min(maxFrames, randomModeTimer or 0))
            table.insert(entries, {
                shortTitle = "CHAOS",
                valueText = format_timer_by_unit(framesLeft),
                ratio = framesLeft / maxFrames,
                framesLeft = framesLeft,
                bounceY = compute_timer_bounce(framesLeft),
                r = 85,
                g = 220,
                b = 255
            })
        end
        if cfg.showStageTimer then
            if isRainbowMode then
                local rr, rg, rb = get_rainbow_rgb(0)
                table.insert(entries, {
                    shortTitle = "STAGE",
                    valueText = "RAINBOW",
                    ratio = 1.0,
                    r = rr,
                    g = rg,
                    b = rb
                })
            elseif isBlackMode then
                table.insert(entries, {
                    shortTitle = "STAGE",
                    valueText = "BLACK",
                    ratio = 1.0,
                    r = 175,
                    g = 185,
                    b = 210
                })
            elseif isRage or cfg.perpetualRage then
                if cfg.blackModeEnabled then
                    local targetKicks = math.max(1, targetBlackKicks or cfg.blackModeMinKicks or 3)
                    local curKicks = math.min(targetKicks, rageKickCount or 0)
                    table.insert(entries, {
                        shortTitle = "BLACK",
                        valueText = string.format("%d/%d", curKicks, targetKicks),
                        ratio = 1.0 - (curKicks / targetKicks),
                        r = 255,
                        g = 75,
                        b = 85
                    })
                else
                    table.insert(entries, {
                        shortTitle = "STAGE",
                        valueText = "RAGE",
                        ratio = 1.0,
                        r = 255,
                        g = 55,
                        b = 55
                    })
                end
            elseif cfg.rageAllowed then
                local maxRage = math.max(30, cfg.rageTimeFrames or 900)
                local rageLeft = math.max(0, maxRage - (chaseTimer or 0))
                table.insert(entries, {
                    shortTitle = "RAGE",
                    valueText = format_timer_by_unit(rageLeft),
                    ratio = rageLeft / maxRage,
                    framesLeft = rageLeft,
                    bounceY = compute_timer_bounce(rageLeft),
                    r = 255,
                    g = 85,
                    b = 75
                })
            else
                table.insert(entries, {
                    shortTitle = "STAGE",
                    valueText = isChasing and "BLUE" or "NORMAL",
                    ratio = 1.0,
                    r = 70,
                    g = 165,
                    b = 255
                })
            end
        end
        if cfg.overdriveTimerEnabled then
            if isOverdriveActive then
                local blink = (math.floor(gTimer / 3) % 2 == 0)
                table.insert(entries, {
                    shortTitle = "OVER",
                    valueText = "+1000%",
                    ratio = 1.0,
                    isMaxAlert = true,
                    r = blink and 255 or 200,
                    g = blink and 45 or 15,
                    b = blink and 45 or 15
                })
            else
                local maxOd = math.max(30, overdriveMaxCurrentFrames or ((cfg.overdriveTimerSec or 90) * 30))
                local odLeft = math.max(0, math.min(maxOd, overdriveTimer or maxOd))
                table.insert(entries, {
                    shortTitle = "OVER",
                    valueText = format_timer_by_unit(odLeft),
                    ratio = odLeft / maxOd,
                    framesLeft = odLeft,
                    bounceY = compute_timer_bounce(odLeft),
                    r = 255,
                    g = 155,
                    b = 45
                })
            end
        end
        render_triple_clock_hud(entries)
        return
    end
    -- Остальные скины (0 = Neon Bar, 1 = Analog Clock, 2 = VHS Counter)
    -- 1. Таймер хаотичной мутации (Chaos Randomizer)
    if cfg.randomModeEnabled then
        local maxFrames = math.max(30, (cfg.randomModeIntervalSec or 20) * 30)
        local framesLeft = math.max(0, math.min(maxFrames, randomModeTimer or 0))
        draw_styled_hud_timer_card("CHAOS", framesLeft, maxFrames, cfg.chaosPosX, cfg.chaosPosY, 90, 225, 255)
    end

    -- 2. Индикатор режима клона
    if cfg.showStageTimer then
        if isRainbowMode then
            local rr, rg, rb = get_rainbow_rgb(0)
            render_timer_skin_card("STAGE", "RAINBOW", 1.0, nil, cfg.stagePosX, cfg.stagePosY, rr, rg, rb, 0, 0)
        elseif isBlackMode then
            render_timer_skin_card("STAGE", "BLACK", 1.0, nil, cfg.stagePosX, cfg.stagePosY, 175, 185, 210, 0, 0)
        elseif isRage or cfg.perpetualRage then
            if cfg.blackModeEnabled then
                local targetKicks = math.max(1, targetBlackKicks or cfg.blackModeMinKicks or 3)
                local curKicks = math.min(targetKicks, rageKickCount or 0)
                local ratio = 1.0 - (curKicks / targetKicks)
                render_timer_skin_card("BLACK KICKS", string.format("%d / %d", curKicks, targetKicks),
                    ratio, nil, cfg.stagePosX, cfg.stagePosY, 255, 75, 85, 0, 0)
            else
                render_timer_skin_card("STAGE", "RAGE", 1.0, nil, cfg.stagePosX, cfg.stagePosY, 255, 55, 55, 0, 0)
            end
        elseif cfg.rageAllowed then
            local maxRage = math.max(30, cfg.rageTimeFrames or 900)
            local rageLeft = math.max(0, maxRage - (chaseTimer or 0))
            draw_styled_hud_timer_card("RAGE IN", rageLeft, maxRage, cfg.stagePosX, cfg.stagePosY, 255, 95, 75)
        else
            render_timer_skin_card("STAGE", isChasing and "BLUE" or "NORMAL", 1.0, nil, cfg.stagePosX, cfg.stagePosY, 70, 165, 255, 0, 0)
        end
    end

    -- 3. Таймер неизбежного ускорения Overdrive
    if cfg.overdriveTimerEnabled then
        if isOverdriveActive then
            local blink = (math.floor(gTimer / 3) % 2 == 0)
            render_timer_skin_card("OVERDRIVE", "+1000% SPD", 1.0, 30, cfg.overdrivePosX, cfg.overdrivePosY,
                blink and 255 or 200, blink and 45 or 15, blink and 45 or 15, 0, 0.06)
        else
            local maxOd = math.max(30, overdriveMaxCurrentFrames or ((cfg.overdriveTimerSec or 90) * 30))
            local odLeft = math.max(0, math.min(maxOd, overdriveTimer or maxOd))
            draw_styled_hud_timer_card("OVERDRIVE", odLeft, maxOd, cfg.overdrivePosX, cfg.overdrivePosY, 255, 130, 40)
        end
    end
end

local function render_shadow_ray_eyes_for_obj(targetObj)
    if targetObj == nil or targetObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        return
    end

    local camPos = gLakituState.pos
    local offset = (cfg.cloneHeightOffset ~= nil) and cfg.cloneHeightOffset or 50
    local headY = (targetObj.oPosY - offset) + 118.0
    local yaw = targetObj.oFaceAngleYaw or 0

    -- Выносим точки глаз чуть вперёд по направлению лица клона
    local fwdX = sins(yaw) * 26.0
    local fwdZ = coss(yaw) * 26.0
    local sideX = coss(yaw) * 11.0
    local sideZ = -sins(yaw) * 11.0

    local centerWorld = {
        x = targetObj.oPosX + fwdX,
        y = headY,
        z = targetObj.oPosZ + fwdZ
    }
    local dx = centerWorld.x - camPos.x
    local dy = centerWorld.y - camPos.y
    local dz = centerWorld.z - camPos.z
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)

    -- Скрываем глаза, если клон за стеной или смотрит строго от камеры
    if collision_find_surface_on_ray ~= nil and dist > 60.0 then
        local hit = collision_find_surface_on_ray(camPos.x, camPos.y + 60.0, camPos.z, dx, dy, dz)
        if hit ~= nil and hit.surface ~= nil then
            return
        end
    end

    -- Проверяем, что клон повёрнут лицом к камере (скалярное произведение вектора взгляда и вектора к камере > 0)
    local toCamX = -dx / math.max(1.0, dist)
    local toCamZ = -dz / math.max(1.0, dist)
    local dot = sins(yaw) * toCamX + coss(yaw) * toCamZ
    if dot < -0.15 then
        return
    end

    local leftEyeWorld = {
        x = centerWorld.x + sideX,
        y = headY,
        z = centerWorld.z + sideZ
    }
    local rightEyeWorld = {
        x = centerWorld.x - sideX,
        y = headY,
        z = centerWorld.z - sideZ
    }
    local leftScreen = {
        x = 0,
        y = 0,
        z = 0
    }
    local rightScreen = {
        x = 0,
        y = 0,
        z = 0
    }

    if djui_hud_world_pos_to_screen_pos(leftEyeWorld, leftScreen) and
        djui_hud_world_pos_to_screen_pos(rightEyeWorld, rightScreen) then
        local eyeSize = math.max(3.0, math.min(18.0, 4200.0 / math.max(120.0, dist)))
        -- Оранжевое свечение вокруг глаз
        djui_hud_set_color(255, 90, 0, 140)
        djui_hud_render_rect(leftScreen.x - eyeSize * 0.75, leftScreen.y - eyeSize * 0.75, eyeSize * 1.5, eyeSize * 1.5)
        djui_hud_render_rect(rightScreen.x - eyeSize * 0.75, rightScreen.y - eyeSize * 0.75, eyeSize * 1.5,
            eyeSize * 1.5)

        -- Ярко-оранжевое ядро глаз
        djui_hud_set_color(255, 165, 20, 255)
        djui_hud_render_rect(leftScreen.x - eyeSize * 0.5, leftScreen.y - eyeSize * 0.5, eyeSize, eyeSize)
        djui_hud_render_rect(rightScreen.x - eyeSize * 0.5, rightScreen.y - eyeSize * 0.5, eyeSize, eyeSize)
    end
end

local function render_shadow_ray_eyes()
    if not cfg.cloneEnabled or (cfg.cloneSkin or 0) ~= 2 then
        return
    end
    if djui_hud_world_pos_to_screen_pos == nil then
        return
    end
    render_shadow_ray_eyes_for_obj(cloneObj)
    render_shadow_ray_eyes_for_obj(duoCloneObj)
end
-- ==========================================
-- 7. ЭКРАННЫЕ ПОМЕХИ, ЭКРАН СМЕРТИ И ГАЛЛЮЦИНАЦИИ
-- ==========================================
local function render_proximity_effects()
    if not cfg.cloneEnabled or isNcMenuOpen == true or isNcMenuRendering == true then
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
    local lightR, lightG, lightB = 245, 245, 245
    if isBeingShocked then
        lightR, lightG, lightB = 255, 255, 160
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
    local hitScale = math.min(1.0, (cloneHitCount or 0) * 0.45)
    local edgeDepthX = screenW * (0.04 + 0.12 * proximity + 0.22 * hitScale)
    local edgeDepthY = screenH * (0.04 + 0.12 * proximity + 0.22 * hitScale)
    local grainCount = math.floor(40 + 240 * proximity + 220 * hitScale)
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

local JP_NO_SIGNAL_GLYPHS = {{"..#..#####.", ".##........", "###.#######", ".##........", ".##..#####.", ".##........",
                              ".##..#####.", ".##........", ".##..#####.", ".##..#...#.", ".##..#####."},
                             {"..#######..", "..#.....#..", "..#######..", "...........", ".#########.", "....#......",
                              "...######..", "........#..", "........#..", ".....#..#..", "......##..."},
                             {"...#.......", ".#####..##.", "...#.....##", "..#........", "..#....###.", ".#.....#...",
                              ".#....####.", "......#..#.", ".....#...#.", ".....#####.", "..........."},
                             {"...##......", "...##......", "...##......", "...##......", "...##......", "...##......",
                              "...##......", "...##.....#", "....##...#.", ".....#####.", "..........."}}

local function draw_japanese_no_signal(centerX, centerY, px)
    local glyphW = 11
    local glyphH = 11
    local spacing = 3
    local totalCols = (#JP_NO_SIGNAL_GLYPHS * glyphW) + ((#JP_NO_SIGNAL_GLYPHS - 1) * spacing)
    local startX = centerX - (totalCols * px) * 0.5
    local startY = centerY - (glyphH * px) * 0.5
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
    if (noSignalTimer or 0) > 0 then
        noSignalTimer = noSignalTimer - 1
        djui_hud_set_color(10, 25, 175, 255)
        djui_hud_render_rect(-10, -10, screenW + 20, screenH + 20)
        djui_hud_set_color(0, 0, 25, 55)
        for y = 0, screenH, 6 do
            djui_hud_render_rect(-10, y, screenW + 20, 2)
        end
        draw_japanese_no_signal(screenW * 0.5, screenH * 0.5, 8)
    end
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
                    if blink then
                        djui_hud_set_color(190, 200, 220, 200)
                    else
                        djui_hud_set_color(100, 110, 125, 165)
                    end
                    djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, size / eyeTex.width,
                        size / eyeTex.height)
                else
                    djui_hud_set_color(180, 195, 215, blink and 220 or 140)
                    djui_hud_render_rect(cx - 24, cy - 6, 48, 12)
                end
            elseif fe.state == "open" then
                local ex = cx + math.random(-2, 2)
                local ey = cy + math.random(-2, 2)
                if eyeTex ~= nil then
                    local size = 54
                    djui_hud_set_color(205, 215, 235, 220)
                    djui_hud_render_texture(eyeTex, ex - size * 0.5, ey - size * 0.5, size / eyeTex.width,
                        size / eyeTex.height)
                else
                    djui_hud_set_color(220, 225, 235, 225)
                    djui_hud_render_rect(ex - 32, ey - 13, 64, 26)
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
-- ==========================================
-- 8. ГЛАВНЫЙ ХУК ОТРИСОВКИ HUD (HOOK_ON_HUD_RENDER)
-- ==========================================
function render_black_mode_hud()
    update_black_mode_fog()
    -- 1. Высокое разрешение DJUI для 3D-меток, следов Grace Eye, рамки CCTV и таймера хаоса
    djui_hud_set_resolution(RESOLUTION_DJUI)
    render_grace_eye_trails()
    render_clone_status_overlay()
    render_grace_eye_body_overlay()
    render_shadow_ray_eyes()
    render_cctv_overlays()
    render_stop_silhouette_label()
    render_random_mode_timer_hud()
    -- 2. Разрешение N64 для помех по краям, экрана смерти NO SIGNAL и механики Глаза
    djui_hud_set_resolution(RESOLUTION_N64)
    render_proximity_effects()
    render_vhs_death_screen()
    if (noSignalTimer or 0) > 0 or (deathStaticTimer or 0) > 0 then
        return
    end
    if not cfg.cloneEnabled or not isBlackMode or isNcMenuOpen == true or isNcMenuRendering == true then
        return
    end
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local isEyeOpen = (eyeState == "open")
    local extraDark = isEyeOpen and 45 or 0
    local hudShakeX = isEyeOpen and math.random(-3, 3) or 0
    local hudShakeY = isEyeOpen and math.random(-3, 3) or 0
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
    djui_hud_set_color(25, 22, 30, 32 + extraDark)
    djui_hud_render_rect(0, 0, screenW, screenH)
    update_and_render_hallucinations(screenW, screenH)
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
