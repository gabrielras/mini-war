-- Cena de fim de partida: mapa borrado + escuro como fundo, texto direto
-- (sem modal). Vitória avança a run; derrota limpa o save.

local world_render = require("src.render.world")
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local colors       = require("src.render.colors")
local i18n         = require("src.managers.i18n")
local run          = require("src.managers.run")
local dialog       = require("src.ui.dialog")

local M = {}
local current_world
local elapsed
local result          -- "victory" | "defeat"
local ranking         -- list of { owner, label, status, color }

-- Layout vertical (todos centrados em x). Cada bloco tem font/altura própria.
local TITLE_FONT     = 56
local SUB_FONT       = 16
local TIME_LABEL     = 13
local TIME_FONT      = 32
local RANK_LABEL     = 12
local RANK_FONT      = 16
local ROW_H          = 28
local CTA_FONT       = 22

local TEXT_LIGHT = { 1.00, 1.00, 1.00, 1 }
local CTA_COLOR  = { 1.00, 1.00, 1.00, 1 }

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

local function format_time(secs)
    local m = math.floor(secs / 60)
    local s = math.floor(secs % 60)
    return string.format("%02d:%02d", m, s)
end

local function owner_label(world, owner)
    if owner == "player" then return "PLAYER" end
    return world.opponent_label[owner] or owner
end

local function build_ranking(world)
    local out = {}
    for owner in pairs(world._owners_alive) do
        out[#out + 1] = {
            owner  = owner,
            label  = owner_label(world, owner),
            status = i18n.t("post_match.survived"),
            color  = colors.of(owner),
        }
    end
    for i = #world.eliminated, 1, -1 do
        local e = world.eliminated[i]
        out[#out + 1] = {
            owner  = e.owner,
            label  = owner_label(world, e.owner),
            status = format_time(e.time),
            color  = colors.of(e.owner),
        }
    end
    return out
end

-- Posições verticais de cada bloco. Centralizadas no eixo Y.
local function layout()
    local n = #ranking
    local total_h =
        TITLE_FONT + 12 +
        SUB_FONT   + 24 +
        TIME_LABEL + 8  + TIME_FONT + 28 +
        RANK_LABEL + 12 + n * ROW_H + 32 +
        CTA_FONT   + 24
    local y0 = (screen.H - total_h) / 2

    local title_y = y0
    local sub_y   = title_y + TITLE_FONT + 12
    local tlbl_y  = sub_y   + SUB_FONT   + 24
    local time_y  = tlbl_y  + TIME_LABEL + 8
    local rlbl_y  = time_y  + TIME_FONT  + 28
    local rrow_y  = rlbl_y  + RANK_LABEL + 12
    local cta_y   = rrow_y  + n * ROW_H  + 32

    return {
        title_y = title_y,
        sub_y   = sub_y,
        tlbl_y  = tlbl_y,
        time_y  = time_y,
        rlbl_y  = rlbl_y,
        rrow_y  = rrow_y,
        cta_y   = cta_y,
    }
end

-- Hit-test do CTA: bbox do texto centralizado.
local function cta_rect()
    local L = layout()
    local f = fontm.get_bold(CTA_FONT)
    local txt = (result == "victory")
        and i18n.t("post_match.next_match")
        or  i18n.t("post_match.back_menu")
    local w = f:getWidth(txt)
    local pad_x = 24
    local box_w = w + pad_x * 2
    local box_h = CTA_FONT + 16
    return (screen.W - box_w) / 2, L.cta_y - 8, box_w, box_h
end

local function draw_bg()
    world_render.draw(current_world)
end

function M.enter(params)
    current_world = params.world
    elapsed = params.elapsed or 0
    result = current_world.state    -- "victory" | "defeat"
    ranking = build_ranking(current_world)
    run.set_scene("post_match")
end

function M.draw()
    -- mapa de fundo borrado + escurecido (mesma estética da tela de idioma).
    dialog.draw_backdrop(draw_bg, 0.55)

    local L = layout()

    -- VITÓRIA / DERROTA (sempre branco)
    fontm.set_black(TITLE_FONT)
    love.graphics.setColor(TEXT_LIGHT)
    local title = (result == "victory")
        and i18n.t("post_match.victory")
        or  i18n.t("post_match.defeat")
    love.graphics.printf(title, 0, L.title_y, screen.W, "center")

    -- sub: REGION · partida #N
    fontm.set_bold(SUB_FONT)
    love.graphics.setColor(TEXT_LIGHT)
    love.graphics.printf(
        string.format(i18n.t("post_match.sub"),
            string.upper(tostring(current_world.region)),
            current_world.match_number or 1),
        0, L.sub_y, screen.W, "center")

    -- TEMPO DA PARTIDA + MM:SS
    fontm.set_bold(TIME_LABEL)
    love.graphics.setColor(TEXT_LIGHT)
    love.graphics.printf(i18n.t("post_match.time"), 0, L.tlbl_y, screen.W, "center")
    fontm.set_black(TIME_FONT)
    love.graphics.setColor(TEXT_LIGHT)
    love.graphics.printf(format_time(elapsed), 0, L.time_y, screen.W, "center")

    -- RANKING + linhas
    fontm.set_bold(RANK_LABEL)
    love.graphics.setColor(TEXT_LIGHT)
    love.graphics.printf(i18n.t("post_match.ranking"), 0, L.rlbl_y, screen.W, "center")

    fontm.set_bold(RANK_FONT)
    -- Layout do ranking centralizado: encontra o label mais largo pra alinhar
    -- pos+dot+label num bloco e status à direita do bloco.
    local block_w = 360
    local block_x = (screen.W - block_w) / 2
    for i, e in ipairs(ranking) do
        local y = L.rrow_y + (i - 1) * ROW_H
        love.graphics.setColor(TEXT_LIGHT)
        love.graphics.print(string.format("%dº", i), block_x, y + 4)
        love.graphics.setColor(e.color)
        love.graphics.circle("fill", block_x + 48, y + 12, 7, 24)
        love.graphics.setColor(TEXT_LIGHT)
        love.graphics.print(e.label, block_x + 64, y + 4)
        love.graphics.setColor(TEXT_LIGHT)
        local status_w = fontm.get_bold(RANK_FONT):getWidth(e.status)
        love.graphics.print(e.status, block_x + block_w - status_w, y + 4)
    end

    -- CTA: só texto, sem retângulo. Hit area expandida (cta_rect).
    fontm.set_black(CTA_FONT)
    love.graphics.setColor(CTA_COLOR)
    local cta = (result == "victory")
        and i18n.t("post_match.next_match")
        or  i18n.t("post_match.back_menu")
    love.graphics.printf(cta, 0, L.cta_y, screen.W, "center")
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end
    local cx, cy, cw, ch = cta_rect()
    if not point_in_rect(x, y, cx, cy, cw, ch) then return end
    local scene = require("src.managers.scene")
    if result == "victory" then
        local pre_match = require("src.scenes.pre_match")
        current_world:prepare_next_match()
        run.persist()
        scene.set(pre_match, { world = current_world })
    else
        run.clear()
        local main_menu = require("src.scenes.main_menu")
        scene.set(main_menu)
    end
end

return M
