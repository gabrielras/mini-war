-- Tropas em transito: cada meeple tem PONTO DE PARTIDA individual (onde estava
-- no pool do origin) e PONTO DE CHEGADA individual (random no target).
-- Quando progress >= 1, dispara combat.resolve.

local meeple = require("src.meeple")
local Pool = require("src.meeple_pool")

local Batch = {}
Batch.__index = Batch

local SPEEDS = {
    player = 90,
    enemy1 = 60, enemy2 = 60, enemy3 = 60,
}

function Batch.new(origin, target, count, owner, source_positions)
    local self = setmetatable({}, Batch)
    self.origin = origin
    self.target = target
    self.count = count
    self.owner = owner
    self.progress = 0

    local speed = SPEEDS[owner] or 200

    -- pra cada meeple, define start e end individuais
    self.meeples = {}
    local total_dist = 0
    for i = 1, count do
        -- start: posicao real do meeple no pool do origin (se houver),
        -- senao centroide do origin
        local sx, sy
        if source_positions and source_positions[i] then
            sx, sy = source_positions[i].x, source_positions[i].y
        else
            sx, sy = origin.centroid.x, origin.centroid.y
        end
        -- end: posicao random dentro do target
        local ex, ey = Pool.random_pos_in_country(target)

        local dx = ex - sx
        local dy = ey - sy
        local d = math.sqrt(dx * dx + dy * dy)
        total_dist = total_dist + d

        table.insert(self.meeples, {
            sx = sx, sy = sy, ex = ex, ey = ey,
            phase = math.random() * 0.4,
            speed_mult = 0.92 + math.random() * 0.16,
            anim_t = math.random(),
            facing = (ex > sx) and 1 or -1,
            moving = true,
        })
    end

    -- duracao baseada em distancia media
    local avg_dist = (count > 0) and (total_dist / count) or 100
    self.duration = math.max(0.6, avg_dist / speed)
    return self
end

function Batch:update(dt)
    self.progress = self.progress + dt / self.duration
    for _, m in ipairs(self.meeples) do
        meeple.update(m, dt)
    end
    return self.progress >= 1
end

function Batch:draw(color)
    -- ordena por dy do start (depth aproximada)
    local sorted = {}
    for _, m in ipairs(self.meeples) do sorted[#sorted + 1] = m end
    table.sort(sorted, function(a, b) return a.sy < b.sy end)

    for _, m in ipairs(sorted) do
        local p = math.max(0, math.min(1, self.progress * m.speed_mult - m.phase * 0.05))
        m.x = m.sx + (m.ex - m.sx) * p
        m.y = m.sy + (m.ey - m.sy) * p
        meeple.draw(m, color)
    end
end

return Batch
