// Load combat.js and content.js before this file in the same runtime.
function runTests() {
  const report = [];
  const assert = (label, actual, expected = true) => {
    if (JSON.stringify(actual) !== JSON.stringify(expected)) {
      throw Error(label + ": got " + JSON.stringify(actual) + ", expected " + JSON.stringify(expected));
    }
  };
  const test = (name, check) => { check(); report.push(name); };
  const start = (deck, encounter = "corroded", hp = 64) => rules.start({seed: 42, deck, encounter, hp});
  function play(state, card, target = 0) {
    const uid = state.piles.hand.find(instance => instance.card === card)?.uid;
    assert("legal play " + card, rules.dispatch(state, {type: "play", uid, target}), {ok: true});
  }
  const end = state => assert("end turn", rules.dispatch(state, {type: "end"}), {ok: true});

  test("starting energy, block and draw", () => {
    const state = start(startingDeck);
    assert("start", [state.turn, state.energy, state.player.block, state.piles.hand.length, state.piles.draw.length],
      [1, 3, 0, 5, 5]);
  });
  test("block absorbs attack before HP, expires at owner start", () => {
    const state = start(["closeShutters", "hookAndBrace"]);
    play(state, "closeShutters");
    play(state, "hookAndBrace");
    assert("mixed effects", [state.enemies[0].hp, state.player.block, state.energy], [34, 10, 1]);
    end(state);
    assert("new turn", [state.player.hp, state.player.block, state.energy, state.enemies[0].move], [64, 0, 3, 1]);
  });
  test("one rounding step after strength, Weak and Vulnerable", () => {
    const state = start(["bellHammer", "redSparks", "markTheSeam"]);
    state.player.status.weak = 1;
    state.enemies[0].block = 4;
    play(state, "redSparks");
    play(state, "markTheSeam");
    const instance = state.piles.hand.find(item => item.card === "bellHammer");
    const snapshot = JSON.stringify(state);
    const damage = rules.preview(state, instance, 0);
    assert("preview preserved state", JSON.stringify(state), snapshot);
    assert("damage before absorption is floor((7+2)*.75*1.5) = 10", [damage[0].amount, damage[0].absorbed], [6, 4]);
    play(state, "bellHammer");
    assert("actual matches preview", [state.enemies[0].hp, state.enemies[0].block, state.player.hp], [32, 0, 62]);
  });
  test("changed intent reports Weak and player Vulnerable", () => {
    const state = start(["bitterOil"]);
    play(state, "bitterOil");
    state.player.status.vulnerable = 2;
    assert("intent", rules.view(state).enemies[0].intent.amount, 9);
    end(state);
    assert("actual damage", state.player.hp, 55);
  });
  test("draw into reshuffle excludes the resolving card", () => {
    const state = start(["closeShutters", "woundUp"]);
    play(state, "closeShutters");
    play(state, "woundUp");
    assert("card comes back, resolving card exhausts", [
      state.piles.hand.map(card => card.card), state.piles.exhaust.map(card => card.card), state.energy, state.player.hp
    ], [["closeShutters"], ["woundUp"], 3, 62]);
  });
  test("hand stops at ten and excess created cards go to discard", () => {
    const state = start(["tearTheClapper", "tearTheClapper", "tearTheClapper", "woundUp",
      ...Array(11).fill("closeShutters")]);
    // Move each needed instance into the visible hand for a fixed scenario.
    const all = state.piles.hand.concat(state.piles.draw);
    const copiesOf = id => all.filter(card => card.card === id);
    const shutters = copiesOf("closeShutters");
    state.piles.hand = [...copiesOf("tearTheClapper"), ...copiesOf("woundUp"), shutters[0]];
    state.piles.draw = shutters.slice(1);
    play(state, "tearTheClapper");
    play(state, "tearTheClapper");
    play(state, "tearTheClapper");
    assert("creation preserves all cards", [state.piles.hand.length, state.piles.discard.length, state.nextUid], [10, 4, 25]);
    play(state, "woundUp");
    assert("only one draw fits", [state.piles.hand.length, state.piles.draw.length], [10, 9]);
  });
  test("Retain and Ethereal resolve before the next draw", () => {
    const state = start(["rustFlake", "hushCloth", "closeShutters"]);
    const retained = state.piles.hand.find(item => item.card === "hushCloth");
    end(state);
    assert("retained card survives with its identity", state.piles.hand[0], retained);
    assert("ethereal destination", state.piles.exhaust.map(item => item.card), ["rustFlake"]);
  });
  test("power leaves the cycle and upgraded Dexterity modifies card Block", () => {
    const state = start([{card: "steadyRinging", upgraded: true}, "closeShutters"]);
    play(state, "steadyRinging");
    play(state, "closeShutters");
    assert("power and block", [state.player.status.dexterity, state.player.block, state.piles.powers.length], [2, 8, 1]);
    end(state);
    assert("next hand", state.piles.hand.map(item => item.card), ["closeShutters"]);
  });
  test("Poison bypasses Block and cancels dead enemy's announced action", () => {
    const state = start(["bitterOil"], "rookery");
    state.enemies[0].hp = 3;
    state.enemies[0].block = 5;
    play(state, "bitterOil");
    end(state);
    assert("only second enemy took its action", [state.enemies[0].hp, state.enemies[0].status.poison,
      state.player.hp, state.enemies[1].status.strength], [0, 2, 64, 2]);
  });
  test("Weak lasts through the subject's next turn", () => {
    const state = start(["bitterOil", "bellHammer"], "rookery");
    play(state, "bitterOil");
    end(state);
    assert("Weak reduced left attack from 5 to 3", state.player.hp, 61);
    assert("enemy Weak expired", state.enemies[0].status.weak, 0);
    end(state);
    assert("player Weak survives enemy phase", state.player.status.weak, 1);
    play(state, "bellHammer", 1);
    assert("player Weak reduced attack from 7 to 5", state.enemies[1].hp, 22);
    end(state);
    assert("player Weak expired", state.player.status.weak, 0);
  });
  test("area affects both targets; multi-hit skips a target after lethal", () => {
    const state = start(["cathedralSweep", "tollTwice"], "rookery");
    state.enemies[0].hp = 8;
    const area = state.piles.hand.find(instance => instance.card === "cathedralSweep");
    assert("area preview across targets", rules.preview(state, area).map(value => value.target), [0, 1]);
    play(state, "cathedralSweep");
    play(state, "tollTwice");
    assert("targets", state.enemies.map(value => value.hp), [0, 22]);
    assert("single hit landed before death", state.events.filter(value => value.kind === "damage").length, 3);
  });
  test("created cards exhaust, retain unique IDs and do not change the deck", () => {
    const deck = ["tearTheClapper"];
    const state = start(deck);
    play(state, "tearTheClapper");
    play(state, "copperSplinter");
    assert("identity and destination", [state.nextUid, state.piles.exhaust[0].card, state.enemies[0].hp], [5, "copperSplinter", 35]);
    assert("persistent deck", deck, ["tearTheClapper"]);
  });
  test("upgraded costs and effects are taken from validated data", () => {
    const local = createRules({change: {
      name: "Change", type: "skill", cost: 2, effects: [{kind: "energy", amount: 1}],
      upgrade: {cost: 0, effects: [{kind: "energy", amount: 2}]}
    }}, encounters);
    const state = local.start({seed: 9, encounter: "sexton", deck: [{card: "change", upgraded: true}]});
    assert("previewable upgrade", local.view(state).hand[0].name, "Change+");
    assert("free play", local.dispatch(state, {type: "play", uid: 1}).ok);
    assert("energy refund", state.energy, 5);
  });
  test("victory grants no extra enemy turn and defeat rejects subsequent commands", () => {
    const win = start(["bellHammer"]);
    win.enemies[0].hp = 7;
    play(win, "bellHammer");
    assert("victory", win.result, "victory");
    assert("rejection", rules.dispatch(win, {type: "end"}).ok, false);
    const loss = start(["woundUp"], "corroded", 2);
    play(loss, "woundUp");
    assert("defeat interrupts the queue", [loss.result, loss.energy], ["defeat", 3]);
    assert("no future moves", rules.dispatch(loss, {type: "end"}).ok, false);
  });
  test("illegal commands and mutated presentation data cannot alter combat", () => {
    const state = start(["bellHammer", "rustFlake"]);
    const snapshot = JSON.stringify(state);
    const view = rules.view(state);
    const hammer = view.hand.find(item => item.card === "bellHammer");
    hammer.effects[0].amount = 900;
    assert("invalid target", rules.dispatch(state, {type: "play", uid: hammer.uid, target: 1}).ok, false);
    assert("unplayable", rules.dispatch(state, {type: "play", uid: view.hand.find(item => item.card === "rustFlake").uid, target: 0}).ok, false);
    assert("no state writes on rejection", JSON.stringify(state), snapshot);
    play(state, "bellHammer");
    assert("card definition is isolated from view", state.enemies[0].hp, 31);
  });
  test("bad card and encounter definitions are rejected", () => {
    const throws = body => {
      try { body(); } catch (error) { return true; }
      return false;
    };
    assert("unknown effect", throws(() => createRules({
      bad: {name: "Bad", type: "skill", cost: 1, effects: [{kind: "unknown", amount: 1}]}
    }, encounters)));
    assert("empty encounter", throws(() => createRules(cards, {bad: []})));
  });

  test("attack preview is independent of hidden draw order", () => {
    const state = start([...Array(10).fill("bellHammer")]);
    const instance = state.piles.hand[0];
    const before = rules.preview(state, instance, 0);
    state.piles.draw.reverse();
    state.rng.shuffle ^= 55;
    assert("same damage without privileged information", rules.preview(state, instance, 0), before);
  });
  test("the current resolution rule lets lethal self-loss take precedence in one card", () => {
    const local = createRules({oath: {
      name: "Oath", type: "attack", cost: 0, effects: [attack(38), {kind: "selfLoss", amount: 2}]
    }}, encounters);
    const state = local.start({seed: 42, deck: ["oath"], encounter: "corroded", hp: 2});
    assert("resolved once", local.dispatch(state, {type: "play", uid: 1, target: 0}).ok);
    assert("both defeated, with player defeat taking precedence", [state.player.hp, state.enemies[0].hp, state.result], [0, 0, "defeat"]);
  });
  let wins = 0;
  let losses = 0;
  let decisions = 0;
  test("192 matched replays preserve card identity and legal resources", () => {
    const encounterIds = Object.keys(encounters);
    for (let seed = 0; seed < 192; seed++) {
      const options = {seed, deck: startingDeck, encounter: encounterIds[seed % encounterIds.length]};
      const state = rules.start(options);
      for (let step = 0; step < 320 && !state.result; step++) {
        const visible = rules.view(state);
        const targets = visible.enemies.map((enemy, index) => ({...enemy, index})).filter(enemy => enemy.hp);
        targets.sort((left, right) => left.hp - right.hp);
        const live = targets[0].index;
        // A simple policy over public state only. Reserve card scarcity or random tests for other policies.
        const available = visible.hand.filter(item => !item.unplayable && item.cost <= visible.energy)
          .map(item => ({...item, preview: rules.preview(state, item, live)}));
        const incoming = targets.reduce((sum, enemy) => sum + (enemy.intent.kind === "attack"
          ? enemy.intent.amount * (enemy.intent.hits || 1) : 0), 0);
        const score = item => {
          const lethal = item.preview.some(hit => hit.amount >= targets.find(target => target.index === hit.target).hp);
          if (lethal) return 100;
          return item.effects.reduce((sum, effect) => sum + (
            effect.kind === "block" ? Math.min(effect.amount, Math.max(0, incoming - visible.player.block)) * 1.5
              : effect.kind === "selfLoss" ? -effect.amount
              : effect.kind === "status" ? 2
              : effect.kind === "create" || effect.kind === "energy" ? effect.amount * 4
              : effect.kind === "draw" ? effect.amount
              : 0
          ), item.preview.reduce((sum, hit) => sum + hit.amount, 0));
        };
        available.sort((left, right) => score(right) - score(left));
        const item = available[0];
        const command = item ? {type: "play", uid: item.uid, target: live} : {type: "end"};
        assert("visible policy dispatch", rules.dispatch(state, command).ok);
        const ids = Object.values(state.piles).flat().map(card => card.uid);
        assert("no duplicate or missing IDs", [ids.length, new Set(ids).size], [state.nextUid - 1, state.nextUid - 1]);
        assert("resource bounds", state.energy >= 0 && state.player.hp >= 0 && state.player.block >= 0
          && state.piles.hand.length <= HAND_LIMIT);
        decisions++;
      }
      assert("fight ends within sample bound", !!state.result);
      assert("state and RNG reproduce", rules.replay(options, state.commands), state);
      if (state.result === "victory") wins++;
      else losses++;
    }
  });
  return {scenarios: report.length, isolatedFights: wins + losses, decisions, wins, losses, report};
}
return runTests();
