-- Cena de briefing pré-partida: card de região + adversários. Sem overlay
-- escuro (mapa fica visível "limpo"). Power offer agora vive na shop scene.
-- Botão trash no canto inf. dir abre confirmação de encerrar a run.

local world_render  = require("src.render.world")
local ui            = require("src.ui")
local header        = require("src.ui.header")
local run           = require("src.managers.run")
local screen        = require("src.screen")
local icons         = require("src.render.icons")
local powers_shapes = require("src.render.shapes")
local quit_confirm  = require("src.ui.quit_confirm")

local M = {}
local current_world
local quit_confirm_open = false

-- Trash button: mesma estética dos powers (circle bg #484750 + ícone branco).
local TRASH_PAD     = 16
local TRASH_HIT     = 56
local TRASH_BG_SIZE = 48
local TRASH_ICON    = 22
local TRASH_BG      = { 0x48 / 255, 0x47 / 255, 0x50 / 255 }
local TRASH_FG      = { 1, 1, 1, 1 }

local function header_opts()
    return { time = 0, paused = false, show_match_widgets = false }
end

local function trash_rect()
    return screen.W - TRASH_PAD - TRASH_HIT,
           screen.H - TRASH_PAD - TRASH_HIT,
           TRASH_HIT, TRASH_HIT
end

local function draw_trash_button()
    local x, y, w, h = trash_rect()
    local cx, cy = x + w / 2, y + h / 2
    powers_shapes.draw("circle", cx, cy, TRASH_BG_SIZE, TRASH_BG)
    icons.draw("trash", cx, cy, TRASH_ICON, TRASH_FG)
end

local function point_in_rect(px, py, x, y, w, h)
    return px >= x and px <= x + w and py >= y and py <= y + h
end

local function draw_bg()
    world_render.draw(current_world)
end

function M.enter(params)
    current_world = (params and params.world) or run.world
    run.world = current_world
    run.set_scene("pre_match")
    quit_confirm_open = false
end

function M.draw()
    draw_bg()

    if quit_confirm_open then
        quit_confirm.draw(draw_bg)
        return
    end

    ui.draw_pre_match(current_world)
    ui.draw_badges(current_world)

    header.draw(header_opts())
    draw_trash_button()
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end

    if quit_confirm_open then
        local hit = quit_confirm.handle_click(x, y)
        if hit == "cancel" then
            quit_confirm_open = false
        elseif hit == "confirm" then
            run.clear()
            local scene = require("src.managers.scene")
            local main_menu = require("src.scenes.main_menu")
            scene.set(main_menu)
        end
        return
    end

    local hit = header.handle_click(x, y, header_opts())
    if hit == "back" then
        run.persist()
        local scene = require("src.managers.scene")
        local main_menu = require("src.scenes.main_menu")
        scene.set(main_menu)
        return
    end

    local tx, ty, tw, th = trash_rect()
    if point_in_rect(x, y, tx, ty, tw, th) then
        quit_confirm_open = true
        return
    end

    if ui.click_briefing_button(current_world, x, y) == "continue" then
        local scene = require("src.managers.scene")
        if current_world.power_chosen then
            local match = require("src.scenes.match")
            scene.set(match, { world = current_world })
        else
            local shop = require("src.scenes.shop")
            scene.set(shop, { world = current_world })
        end
    end
end

function M.keypressed(key)
    if key == "escape" and quit_confirm_open then
        quit_confirm_open = false
        return true
    end
end

return M
