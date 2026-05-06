-- Header persistente em pre_match e match: voltar (esq), clock + play/pause (dir).
-- O hit-test é generoso (56px) pra facilitar clique. Ícones em 24px.
-- Estado é externo (vem do run/scene); este módulo só desenha e responde a clique.

local icons = require("src.render.icons")
local fontm = require("src.managers.font")
local screen = require("src.screen")

local M = {}

local PAD       = 16
local ICON_SIZE = 24
local HIT       = 56
local FG        = { 0.10, 0.10, 0.13, 1 }

local function format_time(secs)
    secs = math.max(0, math.floor(secs or 0))
    local m = math.floor(secs / 60)
    local s = secs % 60
    return string.format("%02d:%02d", m, s)
end

-- Calcula bounding boxes dos botões. Pre-condição: mesma layout no draw e click.
-- show_match_widgets: false em pre_match (esconde clock + play/pause).
local function layout(opts)
    local back = { x = PAD, y = PAD, w = HIT, h = HIT }
    if not opts.show_match_widgets then
        return { back = back }
    end

    local right = screen.W - PAD
    local pause_x = right - HIT
    right = pause_x - 4

    fontm.set_bold(20)
    local f = fontm.get_bold(20)
    local time_text = format_time(opts.time)
    local time_w = f:getWidth(time_text)
    local clock_block_w = ICON_SIZE + 8 + time_w
    local clock_block_x = right - clock_block_w - 8
    local clock_block_y = PAD + (HIT - ICON_SIZE) / 2

    return {
        back  = back,
        pause = { x = pause_x, y = PAD, w = HIT, h = HIT },
        clock = {
            icon_x = clock_block_x + ICON_SIZE / 2,
            icon_y = clock_block_y + ICON_SIZE / 2,
            text_x = clock_block_x + ICON_SIZE + 8,
            text_y = PAD + (HIT - f:getHeight()) / 2,
            text   = time_text,
            font   = f,
        },
    }
end

-- opts: { time = number, paused = bool, show_match_widgets = bool, region = string? }
function M.draw(opts)
    local L = layout(opts)

    icons.draw("arrow_left", L.back.x + HIT / 2, L.back.y + HIT / 2, ICON_SIZE, FG)

    -- Nome da região alinhado horizontalmente com o ícone de voltar.
    if opts.region and opts.region ~= "" then
        fontm.set_bold(22)
        local f = fontm.get_bold(22)
        love.graphics.setColor(FG)
        love.graphics.print(
            tostring(opts.region),
            L.back.x + HIT + 8,
            PAD + (HIT - f:getHeight()) / 2)
    end

    if not L.pause then return end

    local name = opts.paused and "play" or "pause"
    icons.draw(name, L.pause.x + HIT / 2, L.pause.y + HIT / 2, ICON_SIZE, FG)

    icons.draw("clock", L.clock.icon_x, L.clock.icon_y, ICON_SIZE, FG)
    love.graphics.setFont(L.clock.font)
    love.graphics.setColor(FG)
    love.graphics.print(L.clock.text, L.clock.text_x, L.clock.text_y)
end

local function point_in_rect(px, py, r)
    return px >= r.x and px <= r.x + r.w and py >= r.y and py <= r.y + r.h
end

-- Retorna "back" | "toggle_pause" | nil.
function M.handle_click(x, y, opts)
    local L = layout(opts)
    if point_in_rect(x, y, L.back) then return "back" end
    if L.pause and point_in_rect(x, y, L.pause) then return "toggle_pause" end
    return nil
end

return M
