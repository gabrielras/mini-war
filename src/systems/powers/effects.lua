-- Aplica os stacks acumulados de powers no mundo recém-criado.
-- Idempotente. Lê world.level pra os valores base (evita drift entre matches);
-- mutação no config é absorvida pelo resto do código (country, batch).

local config = require("src.data.config")

local M = {}

function M.apply(world, stacks)
    stacks = stacks or {}
    local s_queen  = stacks.queen  or 0
    local s_target = stacks.target or 0
    local s_fire   = stacks.fire   or 0

    local lvl = world.level
    if not lvl then return end

    -- recompute a partir do base do level + bônus dos stacks
    config.speed.player = lvl.player.speed + 0.1 * s_target
    config.cap.player   = lvl.player.cap + 3 * s_fire

    -- aplica em cada país do player (geralmente 1 no início; também propaga
    -- o novo cap pra países conquistados depois)
    for _, c in ipairs(world.tiles) do
        if c.owner == "player" then
            c.cap = config.cap.player
            c.troops = math.min(c.cap, c.troops + 3 * s_queen)
        end
    end
end

return M
