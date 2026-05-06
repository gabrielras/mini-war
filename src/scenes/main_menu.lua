-- Tela inicial: card sidebar à esquerda com itens só texto + ícone (sem
-- botão visual). Sentido horário a partir de "jogar" (→). Tela de idioma
-- delegada pra src/ui/language_view (UI reutilizável com blur + texto).

local world_render = require("src.render.world")
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local World        = require("src.world")
local i18n         = require("src.managers.i18n")
local save         = require("src.managers.save")
local run          = require("src.managers.run")
local icons        = require("src.render.icons")
local language_view = require("src.ui.language_view")
local ai           = require("src.systems.ai")
local config       = require("src.data.config")

local M = {}
local bg_world
local cached_has_run = false
local language_modal_open = false

-- Card --------------------------------------------------------------------------
local CARD_X, CARD_Y = 64, 64
local CARD_W = 320
local CARD_PAD = 24
local CARD_RADIUS = 10

local TITLE_FONT = 48
local TITLE_H = 56
local SPACER_AFTER_TITLE = 32

local ITEM_H = 44
local ITEM_GAP = 8
local ITEM_FONT = 22
local ITEM_ICON = 22
local ITEM_FG  = { 0.10, 0.10, 0.13, 1 }
local ITEM_DIM = { 0.45, 0.45, 0.50, 1 }   -- usado em hover futuro

-- Highlight por trás do texto+ícone (efeito "marca-texto"). Cantos retos.
-- Cores únicas por item.
local HL_PAD_X       = 10
local HL_PAD_Y       = 4
local HL_PLAY        = { 0xfd / 255, 0xc6 / 255, 0x6d / 255, 1 }   -- #fdc66d
local HL_OTHER       = { 0xc0 / 255, 0xd4 / 255, 0xd7 / 255, 1 }   -- #c0d4d7
local HL_TITLE       = { 1, 1, 1, 1 }                              -- branco

-- Items do menu (label resolvido dinamicamente em draw)
local function items()
    return {
        { id = "play",     icon = "arrow_right" },
        { id = "language", icon = "arrow_down_right" },
        { id = "exit",     icon = "arrow_down_left" },
    }
end

local function play_label_key()
    if run.has_active() or cached_has_run then return "menu.continue" end
    return "menu.play"
end

local function item_label(id)
    if id == "play"     then return i18n.t(play_label_key()) end
    if id == "language" then return i18n.t("menu.language") end
    if id == "exit"     then return i18n.t("menu.exit") end
    return id
end

local function item_rects()
    local first_y = CARD_Y + CARD_PAD + TITLE_H + SPACER_AFTER_TITLE
    local x = CARD_X + CARD_PAD
    local w = CARD_W - CARD_PAD * 2
    local rects = {}
    for i, it in ipairs(items()) do
        rects[i] = {
            id = it.id,
            icon = it.icon,
            x = x,
            y = first_y + (i - 1) * (ITEM_H + ITEM_GAP),
            w = w,
            h = ITEM_H,
        }
    end
    return rects
end

local function card_h()
    local n = #items()
    return CARD_PAD + TITLE_H + SPACER_AFTER_TITLE
        + n * ITEM_H + (n - 1) * ITEM_GAP + CARD_PAD
end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

-- Bg pra blur (background sem o card branco) -----------------------------------
local function draw_bg()
    if bg_world then world_render.draw(bg_world) end
end

-- Lifecycle --------------------------------------------------------------------
-- Pega um owner enemy_X que ainda não está em uso no mundo (pra dar uma cor
-- distinta ao tile que era do player no bg_world).
local function pick_unused_enemy(world)
    local used = {}
    for _, t in ipairs(world.tiles) do used[t.owner] = true end
    for _, name in ipairs({ "enemy1", "enemy2", "enemy3", "enemy4", "enemy5", "enemy6" }) do
        if not used[name] then return name end
    end
    return "enemy1"
end

-- Gera uma partida de fundo: 5 IAs total batalhando entre si, já com tropas
-- distribuídas e ai pronta pra atacar. Quando uma sobra (state ~= "playing"
-- no menu_mode), M.update recicla pra outra partida.
local function init_bg_match()
    -- Força 4 opponents no level (+ 1 do tile-do-player viraIA = 5 IAs).
    local levelmod = require("src.systems.level")
    local original = levelmod.for_match
    levelmod.for_match = function(n)
        local l = original(n)
        l.opponents = 4
        return l
    end

    bg_world = World.new()
    bg_world:prepare_next_match("América Latina")
    bg_world.menu_mode = true

    levelmod.for_match = original

    local extra = pick_unused_enemy(bg_world)
    for _, t in ipairs(bg_world.tiles) do
        if t.owner == "player" then
            t:set_owner(extra)
            t.troops = config.initial_troops.ai
        end
    end
    bg_world._owners_alive["player"] = nil
    bg_world._owners_alive[extra] = true
    bg_world.opponent_label[extra] = "IA"

    ai.reset()
    bg_world:new_match()

    -- Warm-up parcial: tropas distribuídas, mas dá ~2s de respiro antes da
    -- IA começar a atacar (tempo virtual fica pouco antes do grace global).
    bg_world.time = math.max(0, config.ai.grace_period - 2)
    for _, t in ipairs(bg_world.tiles) do
        if t.owner ~= "neutral" then
            t.troops = math.random(15, math.max(15, math.floor(t.cap * 0.7)))
        end
    end
end

function M.enter()
    init_bg_match()
    cached_has_run = save.has_run()
    language_modal_open = false
end

function M.update(dt)
    if not bg_world then return end
    bg_world:update(dt)
    ai.update(bg_world, dt)
    if bg_world.state ~= "playing" then
        init_bg_match()
    end
end

-- Draw -------------------------------------------------------------------------
local function draw_main_card()
    -- Title "Mini War" centralizado com highlight branco atrás.
    local title = i18n.t("menu.title")
    local title_font = fontm.get_bold(TITLE_FONT)
    fontm.set_bold(TITLE_FONT)
    local title_w = title_font:getWidth(title)
    local title_h = title_font:getHeight()
    local title_x = CARD_X + (CARD_W - title_w) / 2
    local title_y = CARD_Y + CARD_PAD
    -- Highlight do título: largura igual aos itens (HL_PAD_X de cada lado),
    -- altura colada no bbox do texto (sem padding vertical).
    love.graphics.setColor(HL_TITLE)
    love.graphics.rectangle("fill",
        title_x - HL_PAD_X, title_y,
        title_w + HL_PAD_X * 2, title_h)
    love.graphics.setColor(ITEM_FG)
    love.graphics.print(title, title_x, title_y)

    -- Items: highlight cobrindo ícone + texto, cantos retos. Ícone e texto
    -- desenhados por cima.
    local item_font = fontm.get_bold(ITEM_FONT)
    fontm.set_bold(ITEM_FONT)
    for _, r in ipairs(item_rects()) do
        local label = item_label(r.id)
        local tw = item_font:getWidth(label)
        local th = item_font:getHeight()
        local text_x = r.x + ITEM_ICON + 14
        local text_y = r.y + (r.h - ITEM_FONT) / 2 - 2

        local hl_x = text_x - HL_PAD_X
        local hl_y = r.y + (r.h - th) / 2 - HL_PAD_Y
        local hl_w = tw + HL_PAD_X * 2
        local hl_h = th + HL_PAD_Y * 2

        love.graphics.setColor((r.id == "play") and HL_PLAY or HL_OTHER)
        love.graphics.rectangle("fill", hl_x, hl_y, hl_w, hl_h)

        love.graphics.setColor(ITEM_FG)
        love.graphics.print(label, text_x, text_y)
        icons.draw(r.icon, r.x + ITEM_ICON / 2, r.y + r.h / 2, ITEM_ICON, ITEM_FG)
    end
end

function M.draw()
    draw_bg()

    if language_modal_open then
        language_view.draw(draw_bg)
    else
        draw_main_card()
    end
end

-- Click handlers ---------------------------------------------------------------
local function language_view_click(x, y)
    local hit = language_view.handle_click(x, y)
    if hit == "cancel" then
        language_modal_open = false
    elseif type(hit) == "table" and hit.locale then
        i18n.set_locale(hit.locale)
        if run.has_active() then
            run.persist()
        else
            save.save({ version = 1, language = hit.locale })
        end
        language_modal_open = false
        cached_has_run = save.has_run()
    end
end

local function enter_run()
    if not run.has_active() then
        if cached_has_run then
            run.load_from_disk()
        else
            run.start_new()
        end
    end
    if run.has_active() then
        local scene = require("src.managers.scene")
        local pre_match = require("src.scenes.pre_match")
        scene.set(pre_match, { world = run.world })
    end
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end

    if language_modal_open then
        language_view_click(x, y)
        return
    end

    for _, r in ipairs(item_rects()) do
        if point_in_rect(x, y, r.x, r.y, r.w, r.h) then
            if r.id == "play" then
                enter_run()
            elseif r.id == "language" then
                language_modal_open = true
            elseif r.id == "exit" then
                love.event.quit()
            end
            return
        end
    end
end

function M.keypressed(key)
    if key == "escape" and language_modal_open then
        language_modal_open = false
        return true
    end
end

return M
