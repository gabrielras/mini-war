-- Aplica os stacks acumulados de powers no mundo recém-criado.
-- Idempotente: pode ser chamado a cada new_match. Speed do player é
-- recomputada a partir do valor base pra evitar drift entre partidas.

local config = require("src.config")

local M = {}

local _player_speed_base

function M.apply(world, stacks)
    stacks = stacks or {}
    local s_queen  = stacks.queen  or 0
    local s_target = stacks.target or 0
    local s_fire   = stacks.fire   or 0

    -- snapshot do speed base no primeiro apply
    _player_speed_base = _player_speed_base or config.speed.player
    config.speed.player = _player_speed_base + 0.1 * s_target

    -- aplica nos países do player (geralmente 1 no início da partida)
    for _, c in ipairs(world.countries) do
        if c.owner == "player" then
            c.cap = c.cap + 3 * s_fire
            c.troops = math.min(c.cap, c.troops + 3 * s_queen)
        end
    end
end

return M
