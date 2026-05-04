-- UI: HUD topo, card de briefing, cards de power e badges acumulados.
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local colors       = require("src.render.colors")
local powers_data  = require("src.systems.powers.data")
local powers_shapes = require("src.render.shapes")
local powers_icons = require("src.systems.powers.icons")

local M = {}

function M.init() end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

-- Maior fonte cujo getWidth(text) cabe em max_w.
local function fit_region_font(text, max_w)
    for _, size in ipairs({ 32, 28, 24, 20 }) do
        if fontm.get(size):getWidth(text) <= max_w then return size end
    end
    return 20
end

-- Card de briefing (lateral superior esquerdo) ----------------------------------
local CARD_X, CARD_Y = 64, 64
local CARD_W = 320
local CARD_PAD = 24
local CARD_RADIUS = 10
local AI_DOT_R = 14
local AI_DOT_GAP = 36
local START_BTN_H = 52

-- Cards de power (centro/direita) -----------------------------------------------
local POWER_CARD_W = 240
local POWER_CARD_H = 320
local POWER_CARD_GAP = 24
local POWER_CARD_Y = (screen.H - 320) / 2
local POWER_CARD_PAD = 16
local POWER_CARD_RADIUS = 12
local POWER_SHAPE_SIZE = 110
local POWER_BTN_H = 44

-- Badges (rodapé) ---------------------------------------------------------------
local BADGE_SIZE = 44
local BADGE_GAP = 14
local BADGE_Y = screen.H - 64

local function briefing_layout()
    local y = CARD_Y + CARD_PAD
    local match_h = 18
    local region_h = 36
    local label_h = 22
    local dots_h = AI_DOT_R * 2
    local spacer_before_btn = 22

    local y_match  = y
    local y_region = y_match + match_h + 4
    local y_label  = y_region + region_h + 12
    local y_dots   = y_label + label_h + 10
    local btn_y    = y_dots + dots_h + spacer_before_btn
    local card_h   = (btn_y + START_BTN_H + CARD_PAD) - CARD_Y

    return {
        y_match  = y_match,
        y_region = y_region,
        y_label  = y_label,
        y_dots   = y_dots,
        btn_x    = CARD_X + CARD_PAD,
        btn_y    = btn_y,
        btn_w    = CARD_W - CARD_PAD * 2,
        btn_h    = START_BTN_H,
        card_h   = card_h,
    }
end

-- Calcula posições dos N power cards centralizados na área à direita do briefing.
local function power_cards_layout(n)
    local area_x = CARD_X + CARD_W + 32
    local area_w = screen.W - area_x - 32
    local total_w = n * POWER_CARD_W + (n - 1) * POWER_CARD_GAP
    local start_x = area_x + (area_w - total_w) / 2
    local rects = {}
    for i = 1, n do
        rects[i] = {
            x = start_x + (i - 1) * (POWER_CARD_W + POWER_CARD_GAP),
            y = POWER_CARD_Y,
            w = POWER_CARD_W,
            h = POWER_CARD_H,
        }
        rects[i].btn_x = rects[i].x + POWER_CARD_PAD
        rects[i].btn_y = rects[i].y + POWER_CARD_H - POWER_CARD_PAD - POWER_BTN_H
        rects[i].btn_w = POWER_CARD_W - POWER_CARD_PAD * 2
        rects[i].btn_h = POWER_BTN_H
    end
    return rects
end

-- HUD ---------------------------------------------------------------------------
function M.draw_hud(world)
    if world.state ~= "playing" then return end
    fontm.set(20)
    love.graphics.setColor(0.10, 0.10, 0.13)
    local player_n, total_n = 0, #world.tiles
    for _, c in ipairs(world.tiles) do
        if c.owner == "player" then player_n = player_n + 1 end
    end
    love.graphics.print(string.format("%s   %d/%d   IAs: %d   FPS %d",
        tostring(world.region), player_n, total_n, world.num_ais,
        love.timer.getFPS()), 14, 12)
end

-- Card de briefing (com COMEÇAR bloqueado se ainda não escolheu power)
function M.draw_pre_match(world)
    if world.state ~= "pre_match" or not world.preview then return end
    local prev = world.preview
    local L = briefing_layout()

    -- (sem overlay escuro — fundo é blurred no main.lua)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", CARD_X, CARD_Y, CARD_W, L.card_h, CARD_RADIUS, CARD_RADIUS)

    fontm.set(14)
    love.graphics.setColor(0.55, 0.55, 0.60, 1)
    love.graphics.print(string.format("PARTIDA #%d", prev.match_number or 1),
        CARD_X + CARD_PAD, L.y_match)

    local upper_region = string.upper(tostring(prev.region))
    fontm.set(fit_region_font(upper_region, CARD_W - CARD_PAD * 2))
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.printf(upper_region,
        CARD_X + CARD_PAD, L.y_region, CARD_W - CARD_PAD * 2, "left")

    fontm.set(16)
    love.graphics.setColor(0.45, 0.45, 0.50, 1)
    love.graphics.print("Adversários", CARD_X + CARD_PAD, L.y_label)

    local dx = CARD_X + CARD_PAD + AI_DOT_R
    local dy = L.y_dots + AI_DOT_R
    for i, owner in ipairs(prev.ai_owners) do
        local c = colors.of(owner)
        love.graphics.setColor(c[1], c[2], c[3], 1)
        love.graphics.circle("fill", dx + (i - 1) * AI_DOT_GAP, dy, AI_DOT_R, 48)
    end

    -- botão COMEÇAR (bloqueado se !power_chosen)
    if world.power_chosen then
        love.graphics.setColor(0.18, 0.18, 0.20, 1)
    else
        love.graphics.setColor(0.65, 0.65, 0.68, 1)
    end
    love.graphics.rectangle("fill", L.btn_x, L.btn_y, L.btn_w, L.btn_h, 8, 8)
    fontm.set(24)
    love.graphics.setColor(1, 1, 1, world.power_chosen and 1 or 0.7)
    love.graphics.printf("COMEÇAR", L.btn_x, L.btn_y + 12, L.btn_w, "center")
end

-- Cards de power (só visíveis se ainda não escolheu)
function M.draw_power_offer(world)
    if world.state ~= "pre_match" or world.power_chosen then return end
    if not world.power_offer or #world.power_offer == 0 then return end
    local rects = power_cards_layout(#world.power_offer)

    for i, pid in ipairs(world.power_offer) do
        local p = powers_data.by_id(pid)
        if p then
            local r = rects[i]
            -- card branco
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.rectangle("fill", r.x, r.y, r.w, r.h, POWER_CARD_RADIUS, POWER_CARD_RADIUS)

            -- shape + icon centrados no topo
            local cx = r.x + r.w / 2
            local cy = r.y + POWER_CARD_PAD + POWER_SHAPE_SIZE / 2 + 8
            powers_shapes.draw(p.shape, cx, cy, POWER_SHAPE_SIZE, p.shape_color)
            powers_icons.draw(p.icon, cx, cy, POWER_SHAPE_SIZE * 0.62, p.icon_color, p.icon_color2)

            -- título
            fontm.set(22)
            love.graphics.setColor(0.10, 0.10, 0.13, 1)
            local title_y = cy + POWER_SHAPE_SIZE / 2 + 16
            love.graphics.printf(p.name, r.x + POWER_CARD_PAD, title_y, r.w - POWER_CARD_PAD * 2, "center")

            -- descrição
            fontm.set(14)
            love.graphics.setColor(0.45, 0.45, 0.50, 1)
            love.graphics.printf(p.desc, r.x + POWER_CARD_PAD, title_y + 32,
                r.w - POWER_CARD_PAD * 2, "center")

            -- botão ESCOLHER
            love.graphics.setColor(0.18, 0.18, 0.20, 1)
            love.graphics.rectangle("fill", r.btn_x, r.btn_y, r.btn_w, r.btn_h, 8, 8)
            fontm.set(18)
            love.graphics.setColor(1, 1, 1, 1)
            love.graphics.printf("ESCOLHER", r.btn_x, r.btn_y + 11, r.btn_w, "center")
        end
    end
end

-- Badges acumulados no rodapé (ícones mini com contador)
function M.draw_badges(world)
    if not world.power_stacks then return end
    -- coletar entries em ordem fixa do catálogo
    local entries = {}
    for _, p in ipairs(powers_data.list) do
        local n = world.power_stacks[p.id]
        if n and n > 0 then entries[#entries + 1] = { p = p, n = n } end
    end
    if #entries == 0 then return end

    local total_w = #entries * BADGE_SIZE + (#entries - 1) * BADGE_GAP
    local start_x = (screen.W - total_w) / 2

    for i, e in ipairs(entries) do
        local x = start_x + (i - 1) * (BADGE_SIZE + BADGE_GAP) + BADGE_SIZE / 2
        local y = BADGE_Y + BADGE_SIZE / 2
        powers_shapes.draw(e.p.shape, x, y, BADGE_SIZE, e.p.shape_color)
        powers_icons.draw(e.p.icon, x, y, BADGE_SIZE * 0.60, e.p.icon_color, e.p.icon_color2)

        -- contador (círculo branco com número escuro no canto sup. direito)
        local bx = x + BADGE_SIZE * 0.36
        local by = y - BADGE_SIZE * 0.36
        local br = 10
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.circle("fill", bx, by, br, 32)
        love.graphics.setColor(0.10, 0.10, 0.13, 1)
        love.graphics.setLineWidth(1.5)
        love.graphics.circle("line", bx, by, br, 32)
        fontm.set(12)
        local s = tostring(e.n)
        local font = fontm.get(12)
        local tw = font:getWidth(s)
        local th = font:getHeight()
        love.graphics.print(s, bx - tw / 2, by - th / 2)
    end
end

function M.handle_click(world, mx, my)
    if world.state ~= "pre_match" then return nil end

    -- power cards
    if not world.power_chosen and world.power_offer and #world.power_offer > 0 then
        local rects = power_cards_layout(#world.power_offer)
        for i, pid in ipairs(world.power_offer) do
            local r = rects[i]
            if point_in_rect(mx, my, r.btn_x, r.btn_y, r.btn_w, r.btn_h) then
                return "choose", pid
            end
        end
    end

    -- COMEÇAR (só funciona se já escolheu)
    if world.power_chosen then
        local L = briefing_layout()
        if point_in_rect(mx, my, L.btn_x, L.btn_y, L.btn_w, L.btn_h) then
            return "start"
        end
    end

    return nil
end

return M
