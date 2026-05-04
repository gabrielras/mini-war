-- Cena de fim de partida: modal centralizado com VITÓRIA/DERROTA + info do
-- mapa (região, partida) + tempo + ranking de eliminação.
-- - Vitória: PRÓXIMA PARTIDA → mantém o run (powers acumulados, match_number).
-- - Derrota: VOLTAR AO MENU → run termina; main_menu cria run novo do zero.

local world_render = require("src.render.world")
local fontm        = require("src.managers.font")
local screen       = require("src.screen")
local colors       = require("src.render.colors")

local M = {}
local current_world
local elapsed
local result          -- "victory" | "defeat"
local ranking         -- list of { owner, label, status, color }

local MODAL_W = 520
local ROW_H   = 28
local BTN_H   = 56
local BTN_W   = 280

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
    -- 1) sobreviventes (no topo)
    for owner in pairs(world._owners_alive) do
        out[#out + 1] = {
            owner  = owner,
            label  = owner_label(world, owner),
            status = "sobreviveu",
            color  = colors.of(owner),
        }
    end
    -- 2) eliminados em ordem reversa (último morto = melhor colocação)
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

local function modal_layout()
    local n = #ranking
    local h = 24 + 56 + 16 + 22 + 16 + 28 + 16 + 22 + 8 + n * ROW_H + 24 + BTN_H + 24
    local x = (screen.W - MODAL_W) / 2
    local y = (screen.H - h) / 2
    return {
        x = x, y = y, w = MODAL_W, h = h,
        btn_x = x + (MODAL_W - BTN_W) / 2,
        btn_y = y + h - 24 - BTN_H,
        btn_w = BTN_W,
        btn_h = BTN_H,
    }
end

function M.enter(params)
    current_world = params.world
    elapsed = params.elapsed or 0
    result = current_world.state    -- "victory" | "defeat"
    ranking = build_ranking(current_world)
end

function M.draw()
    -- mundo de fundo + overlay escuro suave (sem blur)
    world_render.draw(current_world)
    love.graphics.setColor(0, 0, 0, 0.20)
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)

    local L = modal_layout()

    -- modal branco arredondado
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.rectangle("fill", L.x, L.y, L.w, L.h, 12, 12)

    -- título VITÓRIA / DERROTA
    fontm.set(48)
    if result == "victory" then
        love.graphics.setColor(0.30, 0.65, 0.35, 1)
        love.graphics.printf("VITÓRIA", L.x, L.y + 24, L.w, "center")
    else
        love.graphics.setColor(0.85, 0.30, 0.30, 1)
        love.graphics.printf("DERROTA", L.x, L.y + 24, L.w, "center")
    end

    -- região · partida #N
    local sub_y = L.y + 24 + 56 + 16
    fontm.set(16)
    love.graphics.setColor(0.45, 0.45, 0.50, 1)
    love.graphics.printf(
        string.format("%s · partida #%d",
            string.upper(tostring(current_world.region)),
            current_world.match_number or 1),
        L.x, sub_y, L.w, "center")

    -- tempo
    local time_label_y = sub_y + 22 + 16
    fontm.set(13)
    love.graphics.setColor(0.55, 0.55, 0.60, 1)
    love.graphics.printf("TEMPO DA PARTIDA", L.x, time_label_y, L.w, "center")
    fontm.set(28)
    love.graphics.setColor(0.10, 0.10, 0.13, 1)
    love.graphics.printf(format_time(elapsed), L.x, time_label_y + 16, L.w, "center")

    -- ranking
    local rank_y = time_label_y + 16 + 28 + 16
    fontm.set(12)
    love.graphics.setColor(0.55, 0.55, 0.60, 1)
    love.graphics.printf("RANKING", L.x, rank_y, L.w, "center")

    fontm.set(15)
    local row_x_pos = L.x + 32
    local row_x_dot = L.x + 80
    local row_x_label = L.x + 100
    local row_x_status = L.x + L.w - 90
    for i, e in ipairs(ranking) do
        local y = rank_y + 22 + (i - 1) * ROW_H + 4
        love.graphics.setColor(0.10, 0.10, 0.13, 1)
        love.graphics.print(string.format("%dº", i), row_x_pos, y)
        love.graphics.setColor(e.color)
        love.graphics.circle("fill", row_x_dot, y + 8, 8, 24)
        love.graphics.setColor(0.10, 0.10, 0.13, 1)
        love.graphics.print(e.label, row_x_label, y)
        love.graphics.setColor(0.40, 0.40, 0.45, 1)
        love.graphics.print(e.status, row_x_status, y)
    end

    -- botão (texto varia por result)
    love.graphics.setColor(0.18, 0.18, 0.20, 1)
    love.graphics.rectangle("fill", L.btn_x, L.btn_y, L.btn_w, L.btn_h, 10, 10)
    fontm.set(20)
    love.graphics.setColor(1, 1, 1, 1)
    local btn_text = (result == "victory") and "PRÓXIMA PARTIDA" or "VOLTAR AO MENU"
    love.graphics.printf(btn_text, L.btn_x, L.btn_y + 16, L.btn_w, "center")
end

function M.mousepressed(x, y, b)
    if b ~= 1 then return end
    local L = modal_layout()
    if not point_in_rect(x, y, L.btn_x, L.btn_y, L.btn_w, L.btn_h) then return end
    local scene = require("src.managers.scene")
    if result == "victory" then
        local pre_match = require("src.scenes.pre_match")
        current_world:prepare_next_match()
        scene.set(pre_match, { world = current_world })
    else
        -- derrota: descarta o run atual; main_menu cria mundo novo no INICIAR.
        current_world = nil
        local main_menu = require("src.scenes.main_menu")
        scene.set(main_menu)
    end
end

return M
