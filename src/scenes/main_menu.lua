-- Tela inicial do jogo (Mini War). Card sidebar à esquerda (estilo briefing),
-- com mapa de fundo (América Latina). Botões Play (entra na partida) e Exit
-- (sai do jogo).

local world_render = require("src.render.world")
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local World        = require("src.world")

local M = {}
local bg_world

local CARD_X, CARD_Y = 64, 64
local CARD_W = 320
local CARD_PAD = 24
local CARD_RADIUS = 10
local TITLE_FONT = 48
local TITLE_H = 56
local BTN_H = 52
local BTN_GAP = 10
local BTN_FONT = 18
local BTN_RADIUS = 12
local BTN_COLOR = { 0.18, 0.18, 0.20, 1 }   -- igual post_match

local function card_layout()
    local pad = CARD_PAD
    local spacer = 24
    local card_h = pad + TITLE_H + spacer + BTN_H + BTN_GAP + BTN_H + pad
    local btn_x = CARD_X + pad
    local btn_w = CARD_W - pad * 2
    local play_y = CARD_Y + pad + TITLE_H + spacer
    return {
        h        = card_h,
        title_x  = CARD_X + pad,
        title_y  = CARD_Y + pad,
        play     = { x = btn_x, y = play_y, w = btn_w, h = BTN_H },
        exit     = { x = btn_x, y = play_y + BTN_H + BTN_GAP, w = btn_w, h = BTN_H },
    }
end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function M.enter()
    bg_world = World.new()
    bg_world:prepare_next_match("América Latina")
    bg_world.menu_mode = true
end

function M.draw()
    if bg_world then
        world_render.draw(bg_world)
    end

    local L = card_layout()

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", CARD_X, CARD_Y, CARD_W, L.h, CARD_RADIUS, CARD_RADIUS)

    fontm.set(TITLE_FONT)
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.printf("mini war", CARD_X, L.title_y, CARD_W, "center")

    -- Play e Exit: estilo post_match (dark, rounded, texto branco em caixa-alta)
    fontm.set(BTN_FONT)
    for _, b in ipairs({ { rect = L.play, label = "PLAY" }, { rect = L.exit, label = "EXIT" } }) do
        love.graphics.setColor(BTN_COLOR)
        love.graphics.rectangle("fill", b.rect.x, b.rect.y, b.rect.w, b.rect.h, BTN_RADIUS, BTN_RADIUS, 16)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, b.rect.x, b.rect.y + (b.rect.h - BTN_FONT) / 2, b.rect.w, "center")
    end
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end
    local L = card_layout()
    if point_in_rect(x, y, L.play.x, L.play.y, L.play.w, L.play.h) then
        local scene = require("src.managers.scene")
        local pre_match = require("src.scenes.pre_match")
        local run_world = World.new()
        run_world:prepare_next_match()
        scene.set(pre_match, { world = run_world })
    elseif point_in_rect(x, y, L.exit.x, L.exit.y, L.exit.w, L.exit.h) then
        love.event.quit()
    end
end

return M
