-- IA por scoring + throttling. Cada opponent (cor) tem personalidade própria
-- sorteada uma vez (aggression/threshold/prudence) dentro dos ranges do level.
-- Por tick, pega os top-N (parallelism) ataques entre todos os seus países,
-- com no máximo 1 ataque por país por tick.

local config = require("src.data.config")

local M = {}

local ai_state = {}    -- owner -> { next_tick, aggression, threshold, prudence }

function M.reset()
    ai_state = {}
end

local function rand_in(range)
    return range[1] + math.random() * (range[2] - range[1])
end

local function init_state(world)
    local lvl = world.level
    local pr = (lvl and lvl.ai.personality_ranges) or {
        aggression = { 15, 30 },
        threshold  = { 25, 35 },
        prudence   = { 0.0, 0.4 },
    }
    -- Em menu_mode, IA ataca já no primeiro tick (sem cooldown inicial).
    return {
        next_tick   = world.menu_mode and 0 or config.ai.grace_period,
        aggression  = rand_in(pr.aggression),
        threshold   = rand_in(pr.threshold),
        prudence    = rand_in(pr.prudence),
    }
end

local function get_state(owner, world)
    if not ai_state[owner] then
        ai_state[owner] = init_state(world)
    end
    return ai_state[owner]
end

local function score_target(my_country, target, st)
    local cfg = config.ai
    -- target inimigo ou neutro; quanto menor target.troops, melhor
    local s = (cfg.weakness_base - target.troops) * cfg.weakness_mult

    -- distancia (centroide)
    local dx = target.centroid.x - my_country.centroid.x
    local dy = target.centroid.y - my_country.centroid.y
    local d = math.sqrt(dx * dx + dy * dy)
    s = s + math.max(0, (cfg.distance_base - d)) * cfg.distance_mult

    if target.owner == "neutral" then s = s + cfg.neutral_bonus end
    if target.owner == "player" then s = s + st.aggression end

    -- batalha duvidosa: prudence amplifica o castigo
    if my_country.troops - 1 <= target.troops then
        s = s + cfg.unwinnable_penalty * (1 + st.prudence)
    end

    return s
end

function M.update(world, dt)
    if world.state ~= "playing" then return end
    if world.time < config.ai.grace_period then return end

    local lvl = world.level
    local parallelism = (lvl and lvl.ai.parallelism) or 1
    local tick_min    = (lvl and lvl.ai.tick_min)    or config.ai.tick_min
    local tick_max    = (lvl and lvl.ai.tick_max)    or config.ai.tick_max

    local ai_owners = {}
    for _, c in ipairs(world.tiles) do
        if c.owner ~= "player" and c.owner ~= "neutral" then
            ai_owners[c.owner] = true
        end
    end

    for owner in pairs(ai_owners) do
        local st = get_state(owner, world)
        st.next_tick = st.next_tick - dt
        if st.next_tick <= 0 then
            st.next_tick = tick_min + math.random() * (tick_max - tick_min)

            -- coleta candidatos (my, target, score) acima do threshold pessoal
            local cands = {}
            for _, my in ipairs(world.tiles) do
                if my.owner == owner and my:can_attack() then
                    local best, best_score = nil, -math.huge
                    for _, target in ipairs(world.tiles) do
                        if target.owner ~= owner then
                            local sc = score_target(my, target, st)
                            if sc > best_score then best_score = sc; best = target end
                        end
                    end
                    if best and best_score > st.threshold then
                        cands[#cands + 1] = { my = my, target = best, score = best_score }
                    end
                end
            end

            -- ordena por score desc; pega até `parallelism`, 1 ataque por país
            table.sort(cands, function(a, b) return a.score > b.score end)
            local launched, used = 0, {}
            for _, c in ipairs(cands) do
                if launched >= parallelism then break end
                if not used[c.my] then
                    world:spawn_batch(c.my, c.target)
                    used[c.my] = true
                    launched = launched + 1
                end
            end
        end
    end
end

return M
