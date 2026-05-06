-- Tela de seleção de idioma reutilizável. Mesma estética do quit_confirm:
-- blur do background + escurecimento + texto direto. A scene chamadora
-- decide quando abrir/fechar e age no retorno do handle_click.

local screen = require("src.screen")
local fontm  = require("src.managers.font")
local i18n   = require("src.managers.i18n")
local icons  = require("src.render.icons")
local dialog = require("src.ui.dialog")

local M = {}

local PAD         = 16
local BACK_HIT    = 56
local ICON_SIZE   = 22
local TITLE_FONT  = 56
local ROW_H       = 64
local ROW_FONT    = 32
local FG          = { 1, 1, 1, 1 }
local FG_DIM      = { 0.75, 0.75, 0.78, 1 }

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

local function list_y0(n_items)
    local total_h = TITLE_FONT + 32 + n_items * ROW_H
    return (screen.H - total_h) / 2 + TITLE_FONT + 32
end

function M.draw(bg_fn)
    dialog.draw_backdrop(bg_fn, 0.55)

    icons.draw("arrow_left", PAD + BACK_HIT / 2, PAD + BACK_HIT / 2, ICON_SIZE, FG)

    local list = i18n.available()
    local list_y = list_y0(#list)

    fontm.set_black(TITLE_FONT)
    love.graphics.setColor(FG)
    love.graphics.printf(i18n.t("menu.language"),
        0, list_y - TITLE_FONT - 32, screen.W, "center")

    fontm.set_black(ROW_FONT)
    local current = i18n.get_locale()
    for i, locale in ipairs(list) do
        local row_y = list_y + (i - 1) * ROW_H
        love.graphics.setColor(locale == current and FG or FG_DIM)
        love.graphics.printf(i18n.t("language." .. locale),
            0, row_y + (ROW_H - ROW_FONT) / 2, screen.W, "center")
    end
end

-- Retorna "cancel" | { locale = "<id>" } | nil.
function M.handle_click(x, y)
    if point_in_rect(x, y, PAD, PAD, BACK_HIT, BACK_HIT) then return "cancel" end

    local list = i18n.available()
    local list_y = list_y0(#list)
    for i, locale in ipairs(list) do
        local row_y = list_y + (i - 1) * ROW_H
        if point_in_rect(x, y, 0, row_y, screen.W, ROW_H) then
            return { locale = locale }
        end
    end
    return nil
end

return M
