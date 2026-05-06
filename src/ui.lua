-- UI: HUD topo, card de briefing, cards de power e badges acumulados.
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local colors       = require("src.render.colors")
local powers_data  = require("src.systems.powers.data")
local powers_shapes = require("src.render.shapes")
local powers_icons = require("src.render.icons")
local i18n         = require("src.managers.i18n")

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
-- CARD_Y deixa espaço pro header (PAD 16 + HIT 56 + folga 24 = 96).
local CARD_X, CARD_Y = 64, 96
local CARD_W = 320
local CARD_PAD = 24
local CARD_RADIUS = 10
local AI_DOT_R = 14
local AI_DOT_GAP = 36
local START_BTN_H = 52

-- Power tiles (centro/direita) — só shape + ícone, sem card/título/descrição.
local POWER_SHAPE_SIZE = 140
local POWER_GAP        = 32
local POWER_HIT_PAD    = 12   -- bbox do hit-test um pouco maior que o shape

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

-- Ratio do ícone dentro do shape. O rotated_square "rouba" área visual nos
-- cantos do diamond, então o ícone precisa ser maior pra parecer
-- proporcional aos shapes circle/rounded_square.
local function icon_ratio(shape)
    if shape == "rotated_square" then return 0.68 end
    return 0.60
end

-- Posições dos N shapes de power, centralizados horizontalmente em todo o
-- viewport (a shop é full-screen, sem sidebar). Centro vertical: screen.H/2.
local function power_cards_layout(n)
    local total_w = n * POWER_SHAPE_SIZE + (n - 1) * POWER_GAP
    local start_x = (screen.W - total_w) / 2
    local cy      = screen.H / 2
    local hit     = POWER_SHAPE_SIZE + POWER_HIT_PAD * 2
    local rects = {}
    for i = 1, n do
        local cx = start_x + (i - 1) * (POWER_SHAPE_SIZE + POWER_GAP) + POWER_SHAPE_SIZE / 2
        rects[i] = {
            cx = cx, cy = cy,
            x  = cx - hit / 2,
            y  = cy - hit / 2,
            w  = hit,
            h  = hit,
        }
    end
    return rects
end

-- Card de briefing. Renderiza sempre que houver `world.preview` (a partida
-- já foi preparada). Não consulta `world.state`: a UI da cena é controlada
-- pela própria cena ativa, não pelo ciclo de vida do mundo.
function M.draw_pre_match(world)
    if not world.preview then return end
    local prev = world.preview
    local L = briefing_layout()

    -- (sem overlay escuro — fundo é blurred no main.lua)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", CARD_X, CARD_Y, CARD_W, L.card_h, CARD_RADIUS, CARD_RADIUS)

    fontm.set(14)
    love.graphics.setColor(0.55, 0.55, 0.60, 1)
    love.graphics.print(string.format(i18n.t("pre_match.match"), prev.match_number or 1),
        CARD_X + CARD_PAD, L.y_match)

    local upper_region = string.upper(tostring(prev.region))
    fontm.set(fit_region_font(upper_region, CARD_W - CARD_PAD * 2))
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.printf(upper_region,
        CARD_X + CARD_PAD, L.y_region, CARD_W - CARD_PAD * 2, "left")

    fontm.set(16)
    love.graphics.setColor(0.45, 0.45, 0.50, 1)
    love.graphics.print(i18n.t("pre_match.opponents"), CARD_X + CARD_PAD, L.y_label)

    local dx = CARD_X + CARD_PAD + AI_DOT_R
    local dy = L.y_dots + AI_DOT_R
    for i, owner in ipairs(prev.ai_owners) do
        local c = colors.of(owner)
        love.graphics.setColor(c[1], c[2], c[3], 1)
        love.graphics.circle("fill", dx + (i - 1) * AI_DOT_GAP, dy, AI_DOT_R, 48)
    end

    -- botão CONTINUAR (sempre liberado; power é escolhido na shop seguinte).
    love.graphics.setColor(0.18, 0.18, 0.20, 1)
    love.graphics.rectangle("fill", L.btn_x, L.btn_y, L.btn_w, L.btn_h, 8, 8)
    fontm.set(24)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.printf(i18n.t("pre_match.continue"), L.btn_x, L.btn_y + 12, L.btn_w, "center")
end

-- Cards de power. Desenha shape+ícone enquanto o power não foi escolhido.
function M.draw_power_offer(world)
    if world.power_chosen then return end
    if not world.power_offer or #world.power_offer == 0 then return end
    local rects = power_cards_layout(#world.power_offer)

    for i, pid in ipairs(world.power_offer) do
        local p = powers_data.by_id(pid)
        if p then
            local r = rects[i]
            powers_shapes.draw(p.shape, r.cx, r.cy, POWER_SHAPE_SIZE, p.shape_color)
            powers_icons.draw(p.icon, r.cx, r.cy, POWER_SHAPE_SIZE * icon_ratio(p.shape), p.icon_color, p.icon_color2)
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
        -- Mesmo icon_ratio do draw_power_offer pra que shop e badge fiquem
        -- visualmente coesos (rotated_square usa ratio maior pra compensar).
        powers_shapes.draw(e.p.shape, x, y, BADGE_SIZE, e.p.shape_color)
        powers_icons.draw(e.p.icon, x, y, BADGE_SIZE * icon_ratio(e.p.shape), e.p.icon_color, e.p.icon_color2)

        -- Contador no canto sup. direito: mesma cor da forma do power,
        -- número branco. Sem aro extra.
        local bx = x + BADGE_SIZE * 0.36
        local by = y - BADGE_SIZE * 0.36
        local br = 10
        love.graphics.setColor(e.p.shape_color)
        love.graphics.circle("fill", bx, by, br, 32)
        fontm.set_bold(12)
        love.graphics.setColor(1, 1, 1, 1)
        local s = tostring(e.n)
        local font = fontm.get_bold(12)
        local tw = font:getWidth(s)
        local th = font:getHeight()
        love.graphics.print(s, bx - tw / 2, by - th / 2)
    end
end

-- Hit-test do botão do briefing (CONTINUAR no pre_match). Aceita qualquer
-- world.state — a cena pre_match é quem chama, e isso vale também no caso
-- de retomada (back do match preserva state="playing").
function M.click_briefing_button(world, mx, my)
    if not world.preview then return nil end
    local L = briefing_layout()
    if point_in_rect(mx, my, L.btn_x, L.btn_y, L.btn_w, L.btn_h) then
        return "continue"
    end
    return nil
end

-- Hit-test dos shapes de power (usado pela shop).
function M.click_power(world, mx, my)
    if world.power_chosen then return nil end
    if not world.power_offer or #world.power_offer == 0 then return nil end
    local rects = power_cards_layout(#world.power_offer)
    for i, pid in ipairs(world.power_offer) do
        local r = rects[i]
        if point_in_rect(mx, my, r.x, r.y, r.w, r.h) then
            return "choose", pid
        end
    end
    return nil
end

return M
