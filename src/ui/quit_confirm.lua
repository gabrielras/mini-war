-- Tela de confirmação "encerrar partida?" reutilizável. A scene chamadora
-- decide quando abrir/fechar e o que fazer no confirm. Estética idêntica à
-- tela de idioma e ao post_match: blur do background + escurecimento + texto
-- direto sobre, sem painel.

local screen = require("src.screen")
local fontm  = require("src.managers.font")
local i18n   = require("src.managers.i18n")
local icons  = require("src.render.icons")
local dialog = require("src.ui.dialog")

local M = {}

local PAD            = 16
local BACK_HIT       = 56
local ICON_SIZE      = 22
local TITLE_FONT     = 56
local SUBTITLE_FONT  = 18
local CTA_FONT       = 24
local CTA_PAD_X      = 28
local FG             = { 1, 1, 1, 1 }

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

local function cta_rect()
    local f = fontm.get_black(CTA_FONT)
    local w = f:getWidth(i18n.t("quit_run.confirm"))
    local box_w = w + CTA_PAD_X * 2
    local box_h = CTA_FONT + 16
    return (screen.W - box_w) / 2, screen.H / 2 + 80, box_w, box_h
end

function M.draw(bg_fn)
    dialog.draw_backdrop(bg_fn, 0.55)

    icons.draw("arrow_left", PAD + BACK_HIT / 2, PAD + BACK_HIT / 2, ICON_SIZE, FG)

    fontm.set_black(TITLE_FONT)
    love.graphics.setColor(FG)
    love.graphics.printf(i18n.t("quit_run.title"),
        0, screen.H / 2 - TITLE_FONT - 24, screen.W, "center")

    fontm.set_bold(SUBTITLE_FONT)
    love.graphics.setColor(FG)
    love.graphics.printf(i18n.t("quit_run.subtitle"),
        0, screen.H / 2 - 8, screen.W, "center")

    fontm.set_black(CTA_FONT)
    love.graphics.setColor(FG)
    local _, cy = cta_rect()
    love.graphics.printf(i18n.t("quit_run.confirm"),
        0, cy + 8, screen.W, "center")
end

-- Retorna "confirm" | "cancel" | nil.
function M.handle_click(x, y)
    if point_in_rect(x, y, PAD, PAD, BACK_HIT, BACK_HIT) then return "cancel" end
    local cx, cy, cw, ch = cta_rect()
    if point_in_rect(x, y, cx, cy, cw, ch) then return "confirm" end
    return nil
end

return M
