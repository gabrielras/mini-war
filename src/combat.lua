-- Resolve chegada de batch no destino. Combate 1:1 puro com animacao de morte.
-- Defensores que morrem viram dying particles nas posicoes onde estavam no pool.
-- Atacantes que morrem viram dying particles nas suas posicoes de chegada (ex,ey).

local dying  = require("src.dying")
local colors = require("src.colors")
local audio  = require("src.managers.audio")

local M = {}

local function batch_end_positions(batch, count)
    local out = {}
    count = math.min(count, #batch.meeples)
    for i = 1, count do
        local m = batch.meeples[i]
        out[#out + 1] = { x = m.ex, y = m.ey }
    end
    return out
end

local function spawn_deaths_at_attacker_positions(batch, count)
    count = math.min(count, #batch.meeples)
    local color = colors.meeple_of(batch.owner)
    for i = 1, count do
        local m = batch.meeples[i]
        if m then dying.spawn(m.ex, m.ey, color) end
    end
end

local function spawn_deaths_at_defender_positions(target, count)
    local pool = target.pool.meeples
    local n = #pool
    count = math.min(count, n)
    local color = colors.meeple_of(target.owner)
    for i = math.max(1, n - count + 1), n do
        local m = pool[i]
        if m then dying.spawn(m.x, m.y, color) end
    end
end

function M.resolve(batch, target)
    target.flash_t = 0.4
    local incoming = #batch.meeples            -- pode ser < batch.count se houve colisoes em transito

    if batch.owner == target.owner then
        -- reforco aliado: nada morre
        local positions = batch_end_positions(batch, incoming)
        target.pool:add_at(positions)
        target.troops = target.troops + incoming
    else
        -- combate envolvendo player toca bubbles
        if batch.owner == "player" or target.owner == "player" then
            audio.play("bubbles")
        end
        if incoming > target.troops then
            -- conquista
            local defenders_dead = target.troops
            spawn_deaths_at_defender_positions(target, defenders_dead)
            local survivors = incoming - defenders_dead
            target:set_owner(batch.owner)
            target.pool:clear()
            local capped = math.min(survivors, target.cap)
            local positions = batch_end_positions(batch, capped)
            target.pool:add_at(positions)
            target.troops = capped
        elseif incoming == target.troops then
            -- empate
            spawn_deaths_at_defender_positions(target, target.troops)
            spawn_deaths_at_attacker_positions(batch, incoming)
            target:set_owner(batch.owner)
            target.pool:clear()
            target.troops = 0
        else
            -- defesa parcial
            spawn_deaths_at_defender_positions(target, incoming)
            spawn_deaths_at_attacker_positions(batch, incoming)
            target.troops = target.troops - incoming
            target.pool:sync(target.troops)
        end
    end
end

return M
