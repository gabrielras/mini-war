-- Entidade pais/estado.
local Pool = require("src.meeple_pool")
local mathu = require("src.utils.math")

local Country = {}
Country.__index = Country

-- caps e produce_rate variam por owner
local CAPS = {
    player = 50, enemy1 = 50, enemy2 = 50, enemy3 = 50,
    neutral = 15,                       -- neutros: cap baixo
}
local PRODUCE_RATES = {
    player  = 1.0,                          -- 1 tropa/s
    enemy1  = 0.7, enemy2 = 0.7, enemy3 = 0.7,   -- IAs ~1.4s/tropa
    neutral = 0.2,                          -- neutros 5s/tropa
}

local function stats_for(owner)
    return CAPS[owner] or 50, PRODUCE_RATES[owner] or 0
end

function Country.new(opts)
    local self = setmetatable({}, Country)
    self.id = opts.id
    self.name = opts.name
    self.polys_lonlat = opts.polys_lonlat
    self.polys_screen = opts.polys_screen
    self.bbox_screen = opts.bbox_screen
    self.centroid = opts.centroid
    self.area = opts.area
    self.neighbors = {}
    self.owner = opts.owner or "neutral"
    self.troops = opts.troops or 0
    self.cap, self.produce_rate = stats_for(self.owner)
    self.cooldown = 0
    self.flash_t = 0
    self.selected = false
    self._produce_acc = 0
    self.pool = Pool.new(self)
    self.pool:sync(self.troops)
    return self
end

-- chamado pelo combat quando o owner muda
function Country:set_owner(new_owner)
    self.owner = new_owner
    self.cap, self.produce_rate = stats_for(new_owner)
    if self.troops > self.cap then self.troops = self.cap end
    self.pool:sync(self.troops)
end

function Country:update(dt)
    if self.cooldown > 0 then self.cooldown = math.max(0, self.cooldown - dt) end
    if self.flash_t > 0 then self.flash_t = math.max(0, self.flash_t - dt) end

    -- producao: enfileira birth (com vibrate). Troops sobe quando birth completa.
    -- Cap considera troops + births pendentes pra nao acumular animacoes infinitas.
    if self.produce_rate > 0 then
        self._produce_acc = self._produce_acc + self.produce_rate * dt
        while self._produce_acc >= 1 do
            local total = self.troops + #self.pool.births
            if total < self.cap then
                self.pool:start_birth()
            end
            self._produce_acc = self._produce_acc - 1
        end
    end

    self.pool:update(dt)
end

function Country:can_attack()
    return self.troops > 1 and self.cooldown <= 0
end

-- "deixa 1, manda o resto" = quanto vai sair
function Country:outgoing_count()
    return math.max(0, self.troops - 1)
end

-- Retorna as posicoes dos meeples que estavam saindo (pra o batch usar como
-- ponto de partida individual de cada meeple)
function Country:apply_send(count)
    local positions = {}
    local n = #self.pool.meeples
    -- pega as ULTIMAS `count` posicoes (que serao removidas pelo sync)
    for i = math.max(1, n - count + 1), n do
        local m = self.pool.meeples[i]
        if m then table.insert(positions, { x = m.x, y = m.y }) end
    end
    self.troops = self.troops - count
    self.cooldown = 0.3
    self.pool:sync(self.troops)
    return positions
end

function Country:point_inside(x, y)
    for _, poly in ipairs(self.polys_screen) do
        if mathu.point_in_polygon(x, y, poly) then return true end
    end
    return false
end

return Country
