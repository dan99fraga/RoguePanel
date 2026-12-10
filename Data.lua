local _, NS = ...

NS.MAX_ENERGY = 100         -- Cambia a 110 si llevas talento de energia extra
NS.ENERGY_TICK = 20         -- Energia por tick en picaro
NS.ENERGY_INTERVAL = 2.0    -- Segundos entre ticks

-- stealth: "only" (solo sigilo), "never" (fuera de sigilo), "any" (siempre)
NS.Spells = {
    { id = 8676, cost = 60, cpGain = 1, stealth = "only",  minCP = 0, maxCP = 5, cd = 0  }, -- Emboscada
    { id = 1833, cost = 60, cpGain = 2, stealth = "only",  minCP = 0, maxCP = 5, cd = 0  }, -- Golpe bajo
    { id = 53,   cost = 60, cpGain = 1, stealth = "never", minCP = 0, maxCP = 4, cd = 0  }, -- Puñalada
    { id = 1752, cost = 45, cpGain = 1, stealth = "never", minCP = 0, maxCP = 4, cd = 0  }, -- Golpe siniestro (40 con talento)
    { id = 1776, cost = 45, cpGain = 1, stealth = "never", minCP = 0, maxCP = 5, cd = 10 }, -- Gubia
    { id = 5171, cost = 25, isFinisher = true, stealth = "never", minCP = 1, maxCP = 5, cd = 0 }, -- Hacer picadillo
    { id = 2098, cost = 35, isFinisher = true, stealth = "never", minCP = 1, maxCP = 5, cd = 0 }, -- Eviscerar
}
