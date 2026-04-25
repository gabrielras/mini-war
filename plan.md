# King — Plano da mecânica básica

## Context

Esse é um jogo State.io-like em Love2D. Até agora o projeto teve 3 protótipos descartáveis:
- Mapa procedural (Voronoi + region growing) — descartado
- Concept de meeple isolado (visual + walk + sacolejo) — código vai virar `src/meeple.lua`
- Mapa real (GeoJSON, 5 regiões selecionáveis via botão) — base do jogo

Agora consolidamos numa **versão modular** que junta tudo: mapa real + meeples reais nos países + drag-and-drop estilo State.io + IAs simples + combate. **Sem roguelike** — é o playground de mecânica básica antes de adicionar cartas/runs.

## Decisões fechadas

| Tópico | Decisão |
|--------|---------|
| Estrutura | Tudo em `src/`, sem `exemplo/` (meeple portado) |
| Mapa | Real (GeoJSON), 5 regiões via botão (Europa, USA, Brasil, SA, África) |
| Comando | **Drag-and-drop fiel ao State.io** com multi-select |
| Envio | **Tudo menos 1** tropa (não 50%) |
| Multi-select | Arrastar passando por vários países seus = todos atacam o alvo onde soltar |
| IA | **1-3 inimigos** (sorteado por partida), scoring + throttling, não cooperam |
| Cap | **Uniforme 50** por país |
| Produção | **1 tropa/segundo** por país controlado |
| Render tropas | **1 meeple por tropa** dentro do polígono (cap visual = cap real = 50) |
| Indicador | Balão (quadrado+triângulo) no centroide com número, cor por owner |
| Meeples espalhados | Pés dentro do polígono via rejection sampling (point-in-polygon) |
| Mapa inicial | Europa |
| Partida | Cada click no botão de região = **nova partida randomizada** |
| Quantidade países | **12-22 sorteado** por partida |
| Posições iniciais | Player + IAs sorteados via farthest-point (longe entre si) |
| Sem roguelike | Vence/perde abre tela final + botão "nova partida" — sem progressão |

## Fatos-chave de State.io que replicamos

- Produção 1 tropa/s por país controlado
- Cap 50 (zonas só param de produzir nesse limite, mas reforços de fora podem ultrapassar — pode acumular 100+ ao receber batches)
- Combate 1:1 puro (sem bônus de defensor). Se atacante > defensor, país muda de owner com `troops = atacante - defensor`
- Drag-and-drop: pressiona origem, arrasta (passando por outros países seus = multi-select), solta no alvo. Cada origem despacha tudo menos 1
- Tropas em trânsito visíveis marchando no mapa (~1.5s por travessia)
- Vitória: conquistou tudo. Derrota: perdeu tudo
- Partida típica: 1-3 minutos

## Estrutura de pastas

```
king/
├── main.lua               # entry, callbacks Love (load/update/draw/mouse/key)
├── conf.lua               # janela 1000x1000, MSAA 8, highdpi
├── plan.md                # este arquivo
├── data/
│   ├── countries.geojson  # Natural Earth 1:110m countries
│   └── states.geojson     # Natural Earth 1:50m admin_1 states
├── lib/
│   └── json.lua           # rxi/json.lua (parser)
└── src/
    ├── world.lua          # estado central (countries, batches, time, owners, partida)
    ├── map.lua            # carrega GeoJSON, monta 5 regiões, render polígonos
    ├── country.lua        # entidade país
    ├── meeple.lua         # render procedural + animação de 1 meeple
    ├── meeple_pool.lua    # N meeples espalhados num país (rejection sampling)
    ├── troop_batch.lua    # batches em trânsito
    ├── combat.lua         # resolve chegada de batch
    ├── ai.lua             # decisão por scoring + throttling
    ├── input.lua          # drag-and-drop com multi-select
    ├── indicator.lua      # balão (quadrado+triângulo) no centroide
    ├── ui.lua             # botões de região + tela vitória/derrota
    └── utils/
        ├── math.lua       # point_in_polygon, lerp, distance, clamp
        └── geom.lua       # bbox, area, centroid, are_adjacent (do main atual)
```

## Componentes

### `world.lua` — estado central
```lua
World = {
    countries = {},        -- todos os países do cluster atual
    batches = {},          -- TroopBatch em trânsito
    time = 0,
    state = "playing",     -- "playing" | "victory" | "defeat"
    region = "Europe",     -- região atual selecionada
    seed = ...,
}

World:new_match(region) -- sorteia novo cluster + owners + IAs
World:update(dt)        -- update de tudo
World:check_end()       -- detecta vitória/derrota
```

### `map.lua` — load + render do mapa
- Mantém o que `main.lua` atual já faz: carrega countries+states, mapeia 5 regiões, computa adjacência, sortea cluster com BFS+compactness
- Funções reutilizáveis pelas outras partes: `load_data()`, `pick_cluster(region, n)`, `project(lon, lat)`, `render_polygons(countries)`
- Render minimalista: fill cinza `#b1b1b1`, borda branca, fundo `#e7e7e7`

### `country.lua` — entidade país
```lua
Country = {
    id, name,
    polys,                 -- lista de polygons em coords da tela
    centroid = {x, y},
    bbox,
    area,
    neighbors = {},        -- countries vizinhos no grafo
    owner = "neutral",     -- "player" | "enemy1" | "enemy2" | "enemy3" | "neutral"
    troops = 0,
    cap = 50,
    produce_rate = 1.0,
    pool,                  -- MeeplePool
    cooldown = 0,          -- evita spam pós-envio
    flash_t = 0,           -- pulse quando recebe ataque
}

Country:update(dt)         -- produção (se controlado), update do pool
Country:can_attack()       -- true se troops > 1 e cooldown == 0
Country:send_to(target)    -- spawn TroopBatch com troops-1, deixa 1
Country:point_inside(x,y)  -- ponto na tela está dentro?
```

### `meeple.lua` — render de 1 meeple
Portado de `exemplo/meeple/main.lua` (que vai ser deletado). Constantes finais aprovadas:
- `HEAD_R = 3.5`, `HEAD_GAP = -1`, sem borda na cabeça
- `BODY_W = 8`, `BODY_H = 10`, branco
- `LIMB_W = 2`, `ARM_L = 7`, `LEG_L = 5`, retângulos retos quase pretos
- Animação: bounce + sacolejo do corpo (lean ±8°, sway 1.5px), bobeio extra da cabeça (±18°), balanço alternado dos braços (±60°) e pernas (±38°)
- Função `meeple.draw(m, color)` recebe `{x, y, anim_t, moving, facing}` + cor de facção pra cabeça/corpo (branco default = neutro/player; vermelho/verde pra IAs)

### `meeple_pool.lua`
- Mantém `count` meeples (= `country.troops`) com posições próprias dentro do polígono
- `add(n)`: spawn em posições aleatórias (rejection sampling: amostra random no bbox, testa point_in_polygon, repete até OK ou desiste após 30 tentativas)
- `remove(n, towards)`: remove `n` meeples, preferindo os mais próximos da direção `towards` (alvo do batch)
- `update(dt)`: cada meeple bobeia levemente (idle), nenhum walking
- `draw(faction_color)`: depth sort por Y, draw cada meeple

### `troop_batch.lua`
```lua
TroopBatch = {
    origin, target,        -- Country
    count, owner,
    progress = 0,          -- 0..1
    speed = 1.5,           -- segundos pra travessia
    meeples,               -- lista de {dx, dy, phase, speed_mult}
}

TroopBatch:update(dt)      -- progress += dt/duration; se progress >= 1 → combat.resolve
TroopBatch:draw(color)     -- desenha N meeples andando entre origin.centroid e target.centroid
                            -- com offsets aleatórios (formação enxame, não fila)
```

### `combat.lua`
```lua
combat.resolve(batch, target):
    if batch.owner == target.owner then
        target.troops = math.min(target.cap + ..., target.troops + batch.count)  -- reforço
    else
        target.troops = target.troops - batch.count
        if target.troops < 0 then
            target.owner = batch.owner
            target.troops = -target.troops
        elseif target.troops == 0 then
            target.owner = batch.owner
            target.troops = 0
        end
    end
    target.flash_t = 0.4    -- pulse visual
```

### `ai.lua`
- 1-3 IAs (sorteado em `World:new_match`), cores fixas: vermelho, verde, amarelo
- Tick a cada 2-4s (random por IA)
- Score por candidato:
  ```
  score = (50 - target.troops) * 0.5
        + (200 - distance) * 0.3
        + (target.owner == "neutral" ? 30 : 0)
        + (target.owner == "player" ? 25 : 0)
  ```
- Threshold mínimo pra disparar; senão a IA não age nesse tick
- Cooldown 3s por país após enviar
- Grace period 5s no início da partida

### `input.lua` — drag-and-drop
```
mousepressed(x, y, button=1):
    país = country_at(x, y)
    if país.owner == "player" and país.troops > 1:
        state = "dragging"
        origins = {país}

mousemoved(x, y):
    if state == "dragging":
        cursor = {x, y}
        país_under = country_at(x, y)
        if país_under and país_under.owner == "player" and país_under not in origins:
            origins:add(país_under)

mousereleased(x, y):
    if state == "dragging":
        target = country_at(x, y)
        if target and target ~= origins[1]:
            for origin in origins:
                if origin.troops > 1:
                    spawn batch(origin, target, origin.troops - 1)
                    origin.troops = 1
                    origin.cooldown = 0.3
        state = "idle"
        origins = {}
```

Cancela com botão direito ou ESC. Visual durante drag: linha branca de cada origem ao cursor, borda do(s) origin(s) pulsando.

### `indicator.lua` — balão no país
- Renderiza pra cada país: pequena retângulo arredondado branco + triângulo pra baixo (forma de "marcador de mapa")
- Posicionado: triângulo aponta pro centroide; balão fica ~30px acima
- Conteúdo: número de tropas em fonte Jersey10
- Cor da borda: por owner (azul player, vermelho/verde/amarelo IAs, cinza neutro)
- Selecionado (origin no drag): cor 1.5× mais saturada + pulse 2Hz
- Flash branco rápido quando recebe ataque (`flash_t`)

### `ui.lua` — UI da partida
- 5 botões na lateral direita (Europe, USA, Brazil, South America, Africa)
- Click em botão = `World:new_match(region)`
- Tela de vitória/derrota: overlay semi-transparente + texto + botão "nova partida"
- HUD topo: nome da região, FPS, total de países do player

## Ciclo de jogo

```
love.load:
    map.load_data()         -- 5 regiões prontas
    world = World:new_match("Europe")

love.update(dt):
    world:update(dt)
        for c in countries: c:update(dt)
        for b in batches: b:update(dt)
        ai:tick(dt)
        check_end()

love.draw:
    map.render(world.countries)              -- polygons
    sort countries por meeples count, draw pools  -- meeples espalhados
    for batch: batch:draw()                  -- meeples em trânsito
    for c in countries: indicator.draw(c)    -- balões
    if dragging: input.draw_seta()           -- linha do drag
    ui.draw()                                -- botões + HUD + overlay end-game

love.mousepressed/moved/released:
    input.handle(...)

love.keypressed:
    if key == "escape" then love.event.quit() end
```

## Arquivos críticos (ordem de implementação)

1. `src/utils/math.lua` + `src/utils/geom.lua` — utilitários puros (extração do main atual)
2. `src/map.lua` — extração do código de load/cluster do main atual + `pick_cluster(region, n)`
3. `src/country.lua` — entidade
4. `src/meeple.lua` — portar de `exemplo/meeple/main.lua`
5. `src/meeple_pool.lua` — meeples espalhados via rejection sampling
6. `src/indicator.lua` — balão simples
7. `src/world.lua` — orquestrador (`new_match` cria countries, sortea owners)
8. `src/troop_batch.lua` + `src/combat.lua` — movimento + chegada
9. `src/input.lua` — drag-and-drop com multi-select
10. `src/ai.lua` — decisão por scoring
11. `src/ui.lua` — botões + tela end-game
12. `main.lua` — só callbacks Love que delegam pro world/input/ui

## Verificação end-to-end

Roda `love .` na raiz. Testes manuais:

1. **Render do mapa**: abre na Europa, vê 12-22 países cinza com bordas brancas, balões com números nos centroides
2. **Player + IAs visíveis**: 1 país azul (player) + 1-3 países coloridos (IAs) + restantes cinza neutros
3. **Meeples espalhados**: cada país controlado tem N meeples (= troops) com pés dentro do polígono, espalhados (não empilhados num ponto)
4. **Produção**: contador do player país sobe 1 por segundo até 50. Novo meeple aparece a cada incremento
5. **Drag simples**: pressiona país azul, vê linha branca acompanhar cursor, solta em país neutro vizinho. Tropas marcham (meeples se deslocam visualmente entre os países). Chegando, combate acontece, neutro vira azul (se player venceu)
6. **Multi-select**: pressiona país A, sem soltar arrasta passando por país B (também seu), continua até C, solta. A e B atacam C ao mesmo tempo (2 batches simultâneos visíveis)
7. **IA agindo**: após 5s, IA vermelha começa a expandir em neutros vizinhos
8. **Combate visual**: batch chega, número do alvo cai, se for inimigo e batch > defesa, alvo muda de cor
9. **Trocar região**: click em "USA" → nova partida com estados americanos, owners reposicionados aleatoriamente
10. **Vitória**: conquista tudo → overlay "Vitória" + botão "nova partida"
11. **Derrota**: perde tudo (deixa IA atacar sem defender) → overlay "Derrota"
12. **Performance**: ~20 países × ~50 meeples = 1000 meeples na tela em 60 FPS estável (o meeple usa render direto love.graphics)

## Fora de escopo (próximas fases)

Quando essa mecânica básica estiver fechada e divertida, próximos passos (cada um com seu plano):
- Cartas roguelike (3 tipos: guarnição, produção, capacidade)
- Estrutura de run (sequência de partidas, dificuldade progressiva)
- Som / música
- Polish visual (partículas de combate, animação de conquista, screen shake)
- Tutorial / menus

Por agora, **só** o playground: mapa real + meeples + drag-and-drop + IAs + combate. Quando essa base estiver redonda, decidimos o que evoluir primeiro.
