-- Pelotão em trânsito (estilo State.io).
-- Cada unidade tem posição própria. Inicializa em formação rígida no entorno
-- do centróide de origem; viaja em linha reta seguindo a rota até chegar perto
-- do destino, quando a velocidade gradualmente rotaciona em direção ao
-- centróide do disco. Unidade some ao tocar a borda do disco — visualmente
-- "passa por trás" do disco branco do indicator (que é desenhado depois).

local config = require("src.data.config")
local combat = require("src.systems.combat")

local Batch = {}
Batch.__index = Batch

local function speed_for(owner)
    if owner == "player" then return config.speed.player end
    if owner == "neutral" then return config.speed.default end
    return config.speed.ai
end

local function row_sizes(count, max_per_row)
    local n_rows = math.ceil(count / max_per_row)
    local per = math.floor(count / n_rows)
    local extra = count - per * n_rows
    local sizes = {}
    for i = 1, n_rows do
        sizes[i] = per + (i <= extra and 1 or 0)
    end
    return sizes
end

function Batch.new(origin, target, count, owner)
    local self = setmetatable({}, Batch)
    self.origin = origin
    self.target = target
    self.count = count
    self.owner = owner

    local cfg = config.platoon
    local sizes = row_sizes(count, cfg.max_per_row)
    local n_rows = #sizes

    local sx, sy = origin.centroid.x, origin.centroid.y
    local ex, ey = target.centroid.x, target.centroid.y
    local dx, dy = ex - sx, ey - sy
    local dist = math.sqrt(dx * dx + dy * dy)
    if dist < 1 then dist = 1 end

    self.sx, self.sy = sx, sy
    self.ex, self.ey = ex, ey
    self.dist = dist
    self.fx, self.fy = dx / dist, dy / dist
    self.elapsed = 0
    self.travel = math.max(config.combat.batch_min_duration, dist / speed_for(owner))

    -- posições iniciais: formação rígida em torno do centróide de origem
    local lx, ly = -self.fy, self.fx
    self.units = {}
    for r, sz in ipairs(sizes) do
        local dep = ((n_rows - 1) / 2 - (r - 1)) * cfg.spacing
        for i = 1, sz do
            local lat = (i - (sz + 1) / 2) * cfg.spacing
            self.units[#self.units + 1] = {
                x = sx + lat * lx + dep * self.fx,
                y = sy + lat * ly + dep * self.fy,
                absorbed = false,
            }
        end
    end
    return self
end

function Batch:update(dt)
    self.elapsed = self.elapsed + dt
    local target = self.target
    local target_r = target:disc_radius()
    local cfg = config.platoon
    local speed = speed_for(self.owner)
    local approach_zone = target_r + cfg.approach_distance

    local remaining = 0
    for _, u in ipairs(self.units) do
        if not u.absorbed then
            local ddx = self.ex - u.x
            local ddy = self.ey - u.y
            local dist_to_target = math.sqrt(ddx * ddx + ddy * ddy)

            if dist_to_target <= target_r then
                u.absorbed = true
                combat.apply_one(self.owner, target)
            else
                -- direção desejada: para o centróide
                local desired_x = ddx / dist_to_target
                local desired_y = ddy / dist_to_target

                -- blend entre rota original e direção pro centróide
                local blend = 0
                if dist_to_target < approach_zone then
                    blend = (approach_zone - dist_to_target) / (approach_zone - target_r)
                    if blend > 1 then blend = 1 end
                end

                local vx = self.fx * (1 - blend) + desired_x * blend
                local vy = self.fy * (1 - blend) + desired_y * blend
                local vlen = math.sqrt(vx * vx + vy * vy)
                if vlen > 1e-6 then
                    vx, vy = vx / vlen, vy / vlen
                end

                u.x = u.x + vx * speed * dt
                u.y = u.y + vy * speed * dt
                remaining = remaining + 1
            end
        end
    end

    if remaining == 0 then return true end

    -- safety: força absorver tudo se demorou demais
    if self.elapsed > self.travel * (cfg.max_overshoot or 1.5) then
        for _, u in ipairs(self.units) do
            if not u.absorbed then
                u.absorbed = true
                combat.apply_one(self.owner, target)
            end
        end
        return true
    end

    return false
end

function Batch:draw(color)
    local r = config.platoon.circle_radius
    love.graphics.setColor(color)
    for _, u in ipairs(self.units) do
        if not u.absorbed then
            love.graphics.circle("fill", u.x, u.y, r, 32)
        end
    end
end

return Batch
