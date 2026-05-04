-- Combate por unidade absorvida (estilo State.io).
-- Cada unidade que toca a borda do disco destino dispara apply_one.
local audio  = require("src.managers.audio")
local config = require("src.data.config")

local M = {}

local function trigger_flash(target)
    local cd = config.platoon.flash_cooldown or 0.1
    target._flash_cd = target._flash_cd or 0
    if target._flash_cd <= 0 then
        target.flash_t = config.combat.flash_time
        target._flash_cd = cd
    end
end

function M.update_flash_cooldowns(world, dt)
    for _, c in ipairs(world.tiles) do
        if c._flash_cd and c._flash_cd > 0 then
            c._flash_cd = math.max(0, c._flash_cd - dt)
        end
    end
end

-- Aplica 1 hit no target. Reforço se mesmo owner; senão decrementa, podendo
-- virar neutro e em seguida flipar pro novo owner.
function M.apply_one(owner, target)
    trigger_flash(target)

    if owner == target.owner then
        if target.troops < target.cap then
            target.troops = target.troops + 1
        end
        return
    end

    if owner == "player" or target.owner == "player" then
        audio.play("bubbles")
    end

    if target.troops > 0 then
        target.troops = target.troops - 1
        if target.troops == 0 and target.owner ~= "neutral" then
            target:set_owner("neutral")
        end
        return
    end

    -- target estava em 0 (ou neutro/0): flipa pro atacante e começa em 1
    target:set_owner(owner)
    target.troops = math.min(1, target.cap)
end

return M
