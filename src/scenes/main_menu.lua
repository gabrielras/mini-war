-- Tela inicial do jogo (Mini War). Card sidebar à esquerda (estilo briefing),
-- com mapa de fundo blurred. Botões Play (entra na partida) e Exit (sai do jogo).

local blur         = require("src.render.blur")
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
local BTN_W = 90
local BTN_H = 30
local BTN_GAP = 8
local BTN_COLOR = { 0xf9/255, 0xc9/255, 0x6c/255 }   -- #f9c96c

local function card_layout()
    local pad = CARD_PAD
    local spacer = 24
    local card_h = pad + TITLE_H + spacer + BTN_H + BTN_GAP + BTN_H + pad
    local btn_x = CARD_X + (CARD_W - BTN_W) / 2     -- centralizado horizontalmente
    local play_y = CARD_Y + pad + TITLE_H + spacer
    return {
        h        = card_h,
        title_y  = CARD_Y + pad,
        play     = { x = btn_x, y = play_y, w = BTN_W, h = BTN_H },
        exit     = { x = btn_x, y = play_y + BTN_H + BTN_GAP, w = BTN_W, h = BTN_H },
    }
end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

function M.enter()
    bg_world = World.new()
    bg_world:prepare_next_match()
end

function M.draw()
    if bg_world then
        blur.with_blur(function() world_render.draw(bg_world) end)
    end
    love.graphics.setColor(0, 0, 0, 0.10)
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)

    local L = card_layout()

    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", CARD_X, CARD_Y, CARD_W, L.h, CARD_RADIUS, CARD_RADIUS)

    fontm.set(TITLE_FONT)
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.printf("Mini War", CARD_X, L.title_y, CARD_W, "center")

    -- Play e Exit: retangulares, pontas vivas, fundo #f9c96c, texto branco
    fontm.set(18)
    for _, b in ipairs({ { rect = L.play, label = "Play" }, { rect = L.exit, label = "Exit" } }) do
        love.graphics.setColor(BTN_COLOR)
        love.graphics.rectangle("fill", b.rect.x, b.rect.y, b.rect.w, b.rect.h)
        love.graphics.setColor(1, 1, 1, 1)
        love.graphics.printf(b.label, b.rect.x, b.rect.y + (b.rect.h - 18) / 2, b.rect.w, "center")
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
