-- 03_visuals.lua: Палитры клона (включая неметаллический Чёрный режим), эффекты частиц и HUD Глаза
local savedCapState = nil
local savedEyeState = nil
local savedHandState = nil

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

    -- Возвращаем освещение мира сразу после отрисовки чёрного клона!
    if cloneAppearanceApplied and set_vertex_color ~= nil then
        for i = 0, 2 do
            set_vertex_color(i, 255)
        end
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

local id_bhvWhiteFire = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, false, bhv_white_fire_init, bhv_white_fire_loop)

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

-- Отрисовка палитры клона (в Black Mode — без металлического блеска, полностью чёрный)
function apply_clone_render_style(obj)
    local m = gMarioStates[0]
    local np = gNetworkPlayers[0]

    if cloneObj ~= nil and obj == cloneObj then
        capture_player_appearance(m, np)

        local targetColor
        if isBlackMode then
            -- MODEL_STATE_METAL убирает пуговицы и текстуры лица, а {0, 0, 0} делает Луиджи сплошным чёрным
            m.marioBodyState.modelState = MODEL_STATE_METAL
            m.marioBodyState.capState = MARIO_HAS_DEFAULT_CAP_OFF
            m.marioBodyState.eyeState = MARIO_EYES_CLOSED
            m.marioBodyState.handState = MARIO_HAND_OPEN
            m.marioBodyState.punchState = 0
            targetColor = { r = 0, g = 0, b = 0 }
        else
            m.marioBodyState.modelState = (m.marioBodyState.modelState | MODEL_STATE_METAL)
            if isRage then
                targetColor = { r = 255, g = 35, b = 35 }
            elseif isChasing then
                targetColor = { r = 40, g = 140, b = 255 }
            else
                targetColor = { r = 255, g = 255, b = 255 }
            end
        end

        for i = 0, PLAYER_PART_MAX - 1 do
            network_player_set_override_palette_color(np, i, targetColor)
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

    -- Внутри update_black_mode_fog() в 03_visuals.lua (внутри ветки if cfg.cloneEnabled and isBlackMode then):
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

end

-- Отрисовка HUD для Чёрного режима и механики Глаза
function render_black_mode_hud()
    update_black_mode_fog()
    if not cfg.cloneEnabled or not isBlackMode then
        return
    end

    djui_hud_set_resolution(RESOLUTION_N64)
    local screenW = djui_hud_get_screen_width()
    local screenH = djui_hud_get_screen_height()
    local cx = screenW * 0.5
    local cy = 44

    local isEyeOpen = (eyeState == "open")
    local extraDark = isEyeOpen and 45 or 0
    local hudShakeX = isEyeOpen and math.random(-3, 3) or 0
    local hudShakeY = isEyeOpen and math.random(-3, 3) or 0

    -- Мягкая виньетка тумана по краям экрана (сгущается и трясётся при открытом глазе)
    local layers = 6
    for i = 1, layers do
        local alpha = math.floor((22 + extraDark * 0.5) - i * 2.5)
        local borderX = (screenW * 0.06) * (layers - i + 1)
        local borderY = (screenH * 0.06) * (layers - i + 1)
        djui_hud_set_color(isEyeOpen and 20 or 35, isEyeOpen and 15 or 38, isEyeOpen and 20 or 45, alpha)
        -- Верх и низ
        djui_hud_render_rect(0, 0, screenW, math.max(0, borderY + hudShakeY))
        djui_hud_render_rect(0, screenH - borderY + hudShakeY, screenW, borderY + 6)
        -- Лево и право
        djui_hud_render_rect(0, 0, math.max(0, borderX + hudShakeX), screenH)
        djui_hud_render_rect(screenW - borderX + hudShakeX, 0, borderX + 6, screenH)
    end

    -- Общая дымка поверх картинки (темнеет при открытом глазе)
    djui_hud_set_color(25, 22, 30, 32 + extraDark)
    djui_hud_render_rect(0, 0, screenW, screenH)

    -- Пытаемся загрузить свой спрайт textures/black_eye.png или встроенную текстуру Mr. I из игры
    local customEyeTex = nil
    local eyeTexChecked = false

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

    local cx = screenW * (eyePosXNorm or 0.50)
    local cy = screenH * (eyePosYNorm or 0.22)
    local eyeTex = get_eye_texture()

    if eyeState == "hidden" then
        -- Закрытый глаз: очень затемнённый и полупрозрачный спрайт на случайной позиции
        if eyeTex ~= nil then
            local size = 56
            local scaleW = size / eyeTex.width
            local scaleH = size / eyeTex.height
            djui_hud_set_color(35, 35, 42, 115)
            djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, scaleW, scaleH)
        else
            djui_hud_set_color(10, 10, 10, 190)
            djui_hud_render_rect(cx - 24, cy - 3, 48, 6)
        end

    elseif eyeState == "warning" then
        -- Предупреждение: глаз набирает яркость и мигает
        local blink = (math.floor(eyeTimer / 3) % 2 == 0)
        if eyeTex ~= nil then
            local size = 56
            local scaleW = size / eyeTex.width
            local scaleH = size / eyeTex.height
            if blink then
                djui_hud_set_color(200, 170, 120, 210)
            else
                djui_hud_set_color(120, 80, 70, 175)
            end
            djui_hud_render_texture(eyeTex, cx - size * 0.5, cy - size * 0.5, scaleW, scaleH)
        else
            djui_hud_set_color(255, blink and 180 or 80, 0, 240)
            djui_hud_render_rect(cx - 24, cy - 6, 48, 12)
        end

        djui_hud_set_font(FONT_TINY)
        djui_hud_set_color(255, 200, 50, 255)
        djui_hud_print_text("!", cx - 2, cy + 30, 1.0)

    elseif eyeState == "open" then
        -- ОТКРЫТЫЙ ГЛАЗ: 100% оригинальная яркость PNG + тряска
        local shakeX = math.random(-2, 2)
        local shakeY = math.random(-2, 2)
        local ex = cx + shakeX
        local ey = cy + shakeY

        if eyeTex ~= nil then
            local size = 56
            local scaleW = size / eyeTex.width
            local scaleH = size / eyeTex.height
            -- Полная оригинальная яркость и цвета вашей PNG без тонирования
            djui_hud_set_color(255, 255, 255, 255)
            djui_hud_render_texture(eyeTex, ex - size * 0.5, ey - size * 0.5, scaleW, scaleH)
        else
            djui_hud_set_color(245, 245, 245, 255)
            djui_hud_render_rect(ex - 32, ey - 13, 64, 26)
            djui_hud_set_color(220, 20, 20, 255)
            djui_hud_render_rect(ex - 12, ey - 12, 24, 24)
        end

        djui_hud_set_font(FONT_TINY)
        djui_hud_set_color(255, 45, 45, 255)
        local warnText = "DON'T MOVE!"
        local textW = djui_hud_measure_text(warnText)
        djui_hud_print_text(warnText, cx - textW * 0.5, ey + 30, 1.0)
    end
end
