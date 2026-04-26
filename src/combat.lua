-- Resolve chegada de batch no destino. Combate 1:1 puro com animacao de morte.
-- Defensores que morrem viram dying particles nas posicoes onde estavam no pool.
-- Atacantes que morrem viram dying particles nas suas posicoes de chegada (ex,ey).

local dying  = require("src.dying")
local colors = require("src.colors")
local audio  = require("src.managers.audio")
local speech = require("src.speech")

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
            local was_player_target = (target.owner == "player")
            local defenders_dead = target.troops
            spawn_deaths_at_defender_positions(target, defenders_dead)
            -- 1:1: atacantes que cairam em combate (mesmo numero dos defensores mortos)
            spawn_deaths_at_attacker_positions(batch, defenders_dead)
            local survivors = incoming - defenders_dead
            target:set_owner(batch.owner)
            target.pool:clear()
            local capped = math.min(survivors, target.cap)
            -- pega as ULTIMAS posicoes do batch (os sobreviventes — primeiros morreram)
            local positions = {}
            local n = #batch.meeples
            for i = math.max(1, n - capped + 1), n do
                local m = batch.meeples[i]
                positions[#positions + 1] = { x = m.ex, y = m.ey }
            end
            target.pool:add_at(positions)
            target.troops = capped
            -- speech: depende de quem atacou e quem foi atacado
            local m = target.pool.meeples[1]
            if batch.owner == "player" then
                speech.try_say("player_conquer", m)
            elseif was_player_target then
                speech.try_say("ai_conquer_player", m)
            end
        elseif incoming == target.troops then
            -- empate: todos morrem, territorio fica NEUTRO
            spawn_deaths_at_defender_positions(target, target.troops)
            spawn_deaths_at_attacker_positions(batch, incoming)
            target:set_owner("neutral")
            target.pool:clear()
            target.troops = 0
        else
            -- defesa parcial
            spawn_deaths_at_defender_positions(target, incoming)
            spawn_deaths_at_attacker_positions(batch, incoming)
            target.troops = target.troops - incoming
            target.pool:sync(target.troops)
            -- player perdeu tropas (sendo atacante) → speech
            if batch.owner == "player" then
                speech.try_say("player_lost_troops", target.pool.meeples[1])
            end
        end
    end
end

return M
