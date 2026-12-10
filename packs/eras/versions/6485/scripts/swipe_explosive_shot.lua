-- Swipe and Explosive Shot before patch 2.7.0.9166 (2015-06-15): the main target is hit, its on-damage triggers
-- run, then the others are hit, so a Grim Patron, Imp or Whelp those triggers summoned is hit too; the dead die only
-- after all the damage (a Harvest Golem's Damaged Golem is not hit). Since 2.7.0.9166 all their damage comes first (the
-- Classic scripts).
local cards = {}

-- Swipe: 4 damage to an enemy, then 1 to every other enemy (as they are after the first hit's triggers).
cards.VAN_CS2_012 = {
  target = "enemy_char",
  spell = function(g, me, t)
    local p = g.ctrl(t)
    g.damage(me, t, g.spell_dmg(me, 4))
    g.resolve(false)
    for _, c in ipairs(g.chars(p)) do
      if c ~= t then
        g.damage(me, c, g.spell_dmg(me, 1))
      end
    end
  end,
}

-- Explosive Shot: 5 damage to a minion, then 2 to the minions next to it (a dying target still stands there).
cards.VAN_EX1_537 = {
  target = "minion",
  spell = function(g, me, t)
    g.damage(me, t, g.spell_dmg(me, 5))
    g.resolve(false)
    local near = g.board_pos(t) and g.adjacent(t) or {}
    for _, m in ipairs(near) do
      g.damage(me, m, g.spell_dmg(me, 2))
    end
  end,
}

return cards
