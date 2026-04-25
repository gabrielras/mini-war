-- IA simples por scoring + throttling. Cada IA decide independente.
local M = {}

local TICK_MIN = 2.0
local TICK_MAX = 4.0
local GRACE_PERIOD = 5.0
local SCORE_THRESHOLD = 30

local ai_state = {}    -- owner -> {next_tick}

function M.reset()
    ai_state = {}
end

local function get_state(owner)
    if not ai_state[owner] then
        ai_state[owner] = { next_tick = GRACE_PERIOD }
    end
    return ai_state[owner]
end

local function score_target(my_country, target, agressividade)
    -- target inimigo ou neutro; quanto menor target.troops, melhor
    local s = (50 - target.troops) * 0.5

    -- distancia (centroide)
    local dx = target.centroid.x - my_country.centroid.x
    local dy = target.centroid.y - my_country.centroid.y
    local d = math.sqrt(dx * dx + dy * dy)
    s = s + math.max(0, (300 - d)) * 0.15

    if target.owner == "neutral" then s = s + 25 end
    if target.owner == "player" then s = s + agressividade end

    -- tem que conseguir vencer (atacante > defensor pra conquistar)
    if my_country.troops - 1 <= target.troops then
        s = s - 40   -- desmotiva
    end

    return s
end

function M.update(world, dt)
    if world.state ~= "playing" then return end
    if world.time < GRACE_PERIOD then return end

    -- pra cada IA owner ativo, tick
    local ai_owners = {}
    for _, c in ipairs(world.countries) do
        if c.owner ~= "player" and c.owner ~= "neutral" then
            ai_owners[c.owner] = true
        end
    end

    for owner in pairs(ai_owners) do
        local s = get_state(owner)
        s.next_tick = s.next_tick - dt
        if s.next_tick <= 0 then
            s.next_tick = TICK_MIN + math.random() * (TICK_MAX - TICK_MIN)

            -- agressividade cresce levemente com o tempo
            local agr = 15 + math.min(30, world.time / 30)

            -- pra cada pais dessa IA, encontrar melhor alvo
            local my_countries = {}
            for _, c in ipairs(world.countries) do
                if c.owner == owner and c:can_attack() then
                    my_countries[#my_countries + 1] = c
                end
            end

            for _, my in ipairs(my_countries) do
                local best, best_score = nil, -math.huge
                for _, target in ipairs(world.countries) do
                    if target.owner ~= owner then
                        local sc = score_target(my, target, agr)
                        if sc > best_score then best_score = sc; best = target end
                    end
                end
                if best and best_score > SCORE_THRESHOLD then
                    world:spawn_batch(my, best)
                end
            end
        end
    end
end

return M
