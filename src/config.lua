-- Tunables de gameplay. Visual/UI fica fora deste arquivo.

return {
    -- Geração da partida
    match = {
        countries_min       = 12,
        countries_max       = 22,
        ais_min             = 1,
        ais_max             = 3,
        adjacency_threshold = 0.05,
    },

    -- Tropas iniciais por dono
    initial_troops = {
        player  = 5,
        ai      = 2,
        neutral = 0,
    },

    -- Capacidade máxima de tropas
    cap = {
        player  = 50,
        ai      = 50,
        neutral = 15,
    },

    -- Produção (tropas/segundo)
    produce = {
        player  = 1.0,
        ai      = 0.7,
        neutral = 0.2,
    },

    -- Velocidade dos pelotões em trânsito (px/segundo)
    speed = {
        player  = 140,
        ai      = 110,
        default = 200,
    },

    -- Combate / batches
    combat = {
        attack_cooldown    = 0.3,
        flash_time         = 0.4,
        batch_min_duration = 0.5,
        troops_left_on_send = 1,    -- regra State.io: deixa 1, manda o resto
    },

    -- Pelotão (tropas em trânsito) — formação rígida na ida; unidades curvam pra borda do disco
    platoon = {
        max_per_row       = 5,     -- 5 por linha sempre
        circle_radius     = 6,     -- raio do círculo de cada unidade
        spacing           = 14,    -- distância lateral e profundidade entre unidades
        approach_distance = 60,    -- (px além do raio do disco) onde a unidade começa a curvar pro centro
        flash_cooldown    = 0.10,  -- intervalo mínimo entre flashes do mesmo target
        max_overshoot     = 1.5,   -- safety: força absorver tudo após este múltiplo do tempo de viagem
    },

    -- Powers (escolha pré-partida)
    powers = {
        offer_size = 2,    -- quantos cards são sorteados pra escolher antes da partida
    },

    -- IA
    ai = {
        tick_min            = 2.0,
        tick_max            = 4.0,
        grace_period        = 5.0,
        score_threshold     = 30,

        weakness_base       = 50,
        weakness_mult       = 0.5,
        distance_base       = 300,
        distance_mult       = 0.15,
        neutral_bonus       = 25,
        unwinnable_penalty  = -40,

        aggression_base     = 15,
        aggression_per_sec  = 1 / 30,
        aggression_max      = 30,
    },
}
