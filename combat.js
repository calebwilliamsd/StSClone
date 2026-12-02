// Bellwrought combat foundation, rules version 1.
// Rendering and input adapters read view() and call dispatch().

const HAND_LIMIT = 10;
const START_ENERGY = 3;
const TURN_DRAW = 5;
const DURATIONS = ["weak", "vulnerable"];

const clone = value => JSON.parse(JSON.stringify(value));

function shuffled(cards, state) {
  for (let index = cards.length - 1; index > 0; index--) {
    // Mulberry32 with its state stored in the combat, independent of rendering.
    state.shuffle = (state.shuffle + 0x6d2b79f5) >>> 0;
    let random = state.shuffle;
    random = Math.imul(random ^ random >>> 15, random | 1);
    random ^= random + Math.imul(random ^ random >>> 7, random | 61);
    const sample = ((random ^ random >>> 14) >>> 0) / 4294967296;
    const other = Math.floor(sample * (index + 1));
    [cards[index], cards[other]] = [cards[other], cards[index]];
  }
}

function attackValue(amount, attacker, defender) {
  const base = Math.max(0, amount + attacker.status.strength);
  const weak = attacker.status.weak > 0 ? 3 : 4;
  const vulnerable = defender.status.vulnerable > 0 ? 3 : 2;
  return Math.floor(base * weak * vulnerable / 8);
}

function blockValue(amount, actor) {
  return Math.max(0, amount + actor.status.dexterity);
}

function actor(name, hp) {
  return {
    name, hp, maxHp: hp, block: 0, move: 0,
    status: {strength: 0, dexterity: 0, weak: 0, vulnerable: 0, poison: 0}
  };
}

function createRules(cards, encounters) {
  const definitions = clone(cards);
  const fights = clone(encounters);
  const has = (table, key) => Object.hasOwn(table, key);
  const natural = value => Number.isSafeInteger(value) && value >= 0;
  const statusNames = Object.keys(actor("", 1).status);
  const kinds = ["attack", "area", "block", "draw", "energy", "selfLoss", "status", "create"];

  for (const [id, card] of Object.entries(definitions)) {
    if (!card.name || !natural(card.cost) || !["attack", "skill", "power", "status", "curse"].includes(card.type)
        || !Array.isArray(card.effects) || (card.upgrade && !Array.isArray(card.upgrade.effects))) {
      throw Error("Invalid card: " + id);
    }
    if (card.upgrade?.cost != null && !natural(card.upgrade.cost)) throw Error("Invalid upgrade cost: " + id);
    for (const effect of card.effects.concat(card.upgrade?.effects || [])) {
      if (!kinds.includes(effect.kind) || !natural(effect.amount)
          || (effect.hits != null && (!natural(effect.hits) || effect.hits === 0))
          || (effect.kind === "status" && (!statusNames.includes(effect.status) || !["self", "enemy"].includes(effect.target)))
          || (effect.kind === "create" && !has(definitions, effect.card))) {
        throw Error("Invalid card effect: " + id);
      }
    }
  }
  for (const [id, enemies] of Object.entries(fights)) {
    if (!Array.isArray(enemies) || !enemies.length) throw Error("Empty encounter: " + id);
    for (const enemy of enemies) {
      if (!enemy.name || !natural(enemy.hp) || enemy.hp === 0 || !Array.isArray(enemy.moves) || !enemy.moves.length) {
        throw Error("Invalid enemy: " + id);
      }
      for (const move of enemy.moves) {
        if (!["attack", "block", "strength", "weak", "vulnerable"].includes(move.kind) || !natural(move.amount)
            || (move.hits != null && (!natural(move.hits) || move.hits === 0))) {
          throw Error("Invalid enemy move: " + id);
        }
      }
    }
  }

  function cardOf(card) {
    const base = definitions[card.card];
    return card.upgraded ? {...base, ...base.upgrade, name: base.name + "+"} : base;
  }

  function needsTarget(card) {
    return card.effects.some(effect => effect.kind === "attack" || effect.target === "enemy");
  }

  function addCard(state, card, upgraded = false) {
    return {card, upgraded, uid: state.nextUid++};
  }

  function draw(state, count) {
    const {hand, draw, discard} = state.piles;
    while (count-- > 0 && hand.length < HAND_LIMIT) {
      if (!draw.length) {
        if (!discard.length) break;
        draw.push(...discard.splice(0));
        shuffled(draw, state.rng);
      }
      hand.push(draw.pop());
    }
  }

  function log(state, kind, detail) {
    state.events.push({kind, ...detail});
  }

  function damage(state, defender, amount, bypassBlock = false) {
    if (!defender.hp || !amount) return;
    const absorbed = bypassBlock ? 0 : Math.min(defender.block, amount);
    const loss = Math.min(defender.hp, amount - absorbed);
    defender.block -= absorbed;
    defender.hp -= loss;
    log(state, "damage", {actor: defender.name, target: state.enemies.indexOf(defender), amount: loss, absorbed});
    if (!defender.hp) log(state, "death", {actor: defender.name});
  }

  function settle(state) {
    if (state.player.hp === 0) state.result = "defeat";
    else if (state.enemies.every(enemy => enemy.hp === 0)) state.result = "victory";
  }

  function strike(state, source, targets, amount, hits = 1) {
    for (let hit = 0; hit < hits; hit++) {
      if (!source.hp) break;
      for (const target of targets) {
        if (target.hp) damage(state, target, attackValue(amount, source, target));
      }
    }
  }

  function gainBlock(state, target, amount) {
    target.block += amount;
    log(state, "block", {actor: target.name, amount});
  }

  function giveStatus(state, target, key, amount) {
    if (!target.hp) return;
    target.status[key] += amount;
    log(state, "status", {actor: target.name, key, amount});
  }

  function tickPoison(state, target) {
    if (!target.status.poison) return;
    damage(state, target, target.status.poison, true);
    target.status.poison--;
  }

  function tickDuration(target) {
    for (const key of DURATIONS) {
      if (target.status[key]) target.status[key]--;
    }
  }

  function startPlayer(state) {
    state.turn++;
    state.player.block = 0;
    tickPoison(state, state.player);
    settle(state);
    if (state.result) return;
    state.energy = START_ENERGY;
    draw(state, TURN_DRAW);
    log(state, "turn", {turn: state.turn});
  }

  function cardEffect(state, effect, enemy) {
    const player = state.player;
    const {amount} = effect;
    switch (effect.kind) {
      case "attack": strike(state, player, [enemy], amount, effect.hits); break;
      case "area": strike(state, player, state.enemies, amount, effect.hits); break;
      case "block": gainBlock(state, player, blockValue(amount, player)); break;
      case "draw": draw(state, amount); break;
      case "energy": state.energy += amount; break;
      case "selfLoss": damage(state, player, amount, true); break;
      case "status": giveStatus(state, effect.target === "self" ? player : enemy, effect.status, amount); break;
      case "create":
        for (let index = 0; index < amount; index++) {
          const pile = state.piles.hand.length < HAND_LIMIT ? state.piles.hand : state.piles.discard;
          pile.push(addCard(state, effect.card));
        }
        break;
    }
  }

  function play(state, command) {
    const index = state.piles.hand.findIndex(card => card.uid === command.uid);
    const [instance] = state.piles.hand.splice(index, 1);
    const card = cardOf(instance);
    const target = state.enemies[command.target];
    state.energy -= card.cost;
    log(state, "play", {card: card.name});
    // The resolving card is outside all piles until its ordered effects finish.
    const queue = card.effects.slice();
    for (const effect of queue) {
      if (!state.player.hp) break;
      cardEffect(state, effect, target);
    }
    const destination = card.type === "power" ? "powers" : card.exhaust ? "exhaust" : "discard";
    state.piles[destination].push(instance);
    log(state, "move", {uid: instance.uid, to: destination});
    settle(state);
  }

  function enemyTurn(state, enemy, index) {
    if (!enemy.hp) return;
    enemy.block = 0;
    tickPoison(state, enemy);
    settle(state);
    if (state.result || !enemy.hp) return;

    const moves = fights[state.encounter][index].moves;
    const move = moves[enemy.move];
    switch (move.kind) {
      case "attack": strike(state, enemy, [state.player], move.amount, move.hits); break;
      case "block": gainBlock(state, enemy, move.amount); break;
      case "strength": giveStatus(state, enemy, "strength", move.amount); break;
      default: giveStatus(state, state.player, move.kind, move.amount);
    }
    tickDuration(enemy);
    enemy.move = (enemy.move + 1) % moves.length;
    settle(state);
  }

  function endTurn(state) {
    tickDuration(state.player);
    const retained = [];
    for (const card of state.piles.hand) {
      const definition = cardOf(card);
      if (definition.ethereal) {
        state.piles.exhaust.push(card);
        log(state, "move", {uid: card.uid, to: "exhaust"});
      } else if (definition.retain) retained.push(card);
      else state.piles.discard.push(card);
    }
    state.piles.hand = retained;

    for (const [index, enemy] of state.enemies.entries()) {
      if (state.result) break;
      enemyTurn(state, enemy, index);
    }
    if (!state.result) startPlayer(state);
  }

  function start(options) {
    const {seed, encounter, deck, hp = 64} = options;
    if (!natural(seed) || seed > 0xffffffff || !has(fights, encounter) || !natural(hp) || !hp
        || !Array.isArray(deck) || !deck.length) throw Error("Invalid combat setup");
    const state = {
      version: 1, seed, encounter, player: actor("The Bellkeeper", hp),
      enemies: fights[encounter].map(enemy => actor(enemy.name, enemy.hp)),
      energy: 0, turn: 0, nextUid: 1, result: null,
      piles: {draw: [], hand: [], discard: [], exhaust: [], powers: []},
      rng: {shuffle: (seed ^ 0x61797473) >>> 0}, events: [], commands: []
    };
    for (const entry of deck) {
      const item = typeof entry === "string" ? {card: entry} : entry;
      if (!item || !has(definitions, item.card) || (item.upgraded && !definitions[item.card].upgrade)) {
        throw Error("Invalid deck card");
      }
      state.piles.draw.push(addCard(state, item.card, !!item.upgraded));
    }
    shuffled(state.piles.draw, state.rng);
    startPlayer(state);
    return state;
  }

  function rejection(state, command) {
    if (state.result) return "Combat is over.";
    if (command?.type === "end") return null;
    if (command?.type !== "play") return "Unknown action.";
    const instance = state.piles.hand.find(card => card.uid === command.uid);
    if (!instance) return "Card is no longer in hand.";
    const card = cardOf(instance);
    if (card.unplayable) return "Unplayable.";
    if (state.energy < card.cost) return "Insufficient energy.";
    if (needsTarget(card) && (!natural(command.target) || !(state.enemies[command.target]?.hp > 0))) {
      return "Select a living enemy.";
    }
    return null;
  }

  function dispatch(state, command) {
    const reason = rejection(state, command);
    if (reason) return {ok: false, reason};
    const accepted = command.type === "end"
      ? {type: "end"}
      : {type: "play", uid: command.uid, target: natural(command.target) ? command.target : null};
    state.commands.push(accepted);
    if (command.type === "end") endTurn(state);
    else play(state, accepted);
    return {ok: true};
  }

  function replay(options, commands) {
    const state = start(options);
    for (const command of commands) {
      const result = dispatch(state, command);
      if (!result.ok) throw Error("Invalid replay: " + result.reason);
    }
    return state;
  }

  function preview(state, instance, targetIndex) {
    const enemy = state.enemies[targetIndex];
    if (needsTarget(cardOf(instance)) && !enemy?.hp) return [];
    // Use actual resolution on a copy so modifiers applied by earlier effects are visible.
    const copies = clone({...state, events: [], commands: []});
    if (!dispatch(copies, {type: "play", uid: instance.uid, target: targetIndex}).ok) return [];
    // Only reveal attack damage. Hidden cards drawn by this dry run do not affect these fixed effects.
    return copies.events.filter(event => event.kind === "damage" && event.target >= 0);
  }

  function view(state) {
    return {
      player: clone(state.player), turn: state.turn, energy: state.energy, result: state.result,
      hand: state.piles.hand.map(instance => ({
        ...instance, ...clone(cardOf(instance)), target: needsTarget(cardOf(instance))
      })),
      counts: Object.fromEntries(Object.entries(state.piles).map(([name, pile]) => [name, pile.length])),
      enemies: state.enemies.map((enemy, index) => {
        const move = fights[state.encounter][index].moves[enemy.move];
        return {
          name: enemy.name, hp: enemy.hp, maxHp: enemy.maxHp, block: enemy.block, status: clone(enemy.status),
          intent: !enemy.hp ? null : {
            ...move,
            amount: move.kind === "attack" ? attackValue(move.amount, enemy, state.player) : move.amount
          }
        };
      }),
      events: clone(state.events.slice(-12))
    };
  }

  return {start, dispatch, view, replay, rejection, preview};
}
