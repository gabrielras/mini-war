-- Cena de loja entre o pre_match e o match: mapa do match já preparado é
-- desenhado borrado + escurecido; em cima vão os 3 shapes de power e o CTA
-- "COMEÇAR" (que só fica visível depois de escolher um power).

local world_render = require("src.render.world")
local screen       = require("src.screen")
local fontm        = require("src.managers.font")
local ui           = require("src.ui")
local header       = require("src.ui.header")
local dialog       = require("src.ui.dialog")
local i18n         = require("src.managers.i18n")
local run          = require("src.managers.run")

local M = {}
local current_world

local TEXT_LIGHT   = { 1, 1, 1, 1 }

local function header_opts()
    return { time = 0, paused = false, show_match_widgets = false }
end

local function draw_bg()
    world_render.draw(current_world)
end

function M.enter(params)
    current_world = (params and params.world) or run.world
    run.world = current_world
    run.set_scene("shop")
end

local TITLE_FONT    = 56
local SUBTITLE_FONT = 18
local TITLE_TOP     = 96   -- distância do topo até a baseline do título

function M.draw()
    dialog.draw_backdrop(draw_bg, 0.55)

    -- título: nome da partida (PARTIDA #N) + subtítulo amistoso
    fontm.set_black(TITLE_FONT)
    love.graphics.setColor(TEXT_LIGHT)
    local title = string.format(i18n.t("pre_match.match"), current_world.match_number or 1)
    love.graphics.printf(title, 0, TITLE_TOP, screen.W, "center")

    fontm.set_bold(SUBTITLE_FONT)
    love.graphics.setColor(TEXT_LIGHT)
    love.graphics.printf(i18n.t("shop.subtitle"),
        0, TITLE_TOP + TITLE_FONT + 8, screen.W, "center")

    -- shapes centralizados no eixo da tela + badges no rodapé
    ui.draw_power_offer(current_world)
    ui.draw_badges(current_world)

    header.draw(header_opts())
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end

    local hit = header.handle_click(x, y, header_opts())
    if hit == "back" then
        local scene = require("src.managers.scene")
        local pre_match = require("src.scenes.pre_match")
        scene.set(pre_match, { world = current_world })
        return
    end

    -- selecionar um power já transiciona pro match
    local action, payload = ui.click_power(current_world, x, y)
    if action == "choose" then
        current_world:choose_power(payload)
        run.persist()
        local scene = require("src.managers.scene")
        local match = require("src.scenes.match")
        scene.set(match, { world = current_world })
    end
end

return M
