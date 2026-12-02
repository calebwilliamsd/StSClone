// Bellwrought combat lab, using the same combat.js as the numerical tests.
function mountCombatLab(document) {
  const element = id => document.getElementById(id);
  const actorList = element("actors");
  const hand = element("hand");
  const end = element("end");
  const setup = element("encounter");
  const message = element("message");
  let state;
  let selected = null;

  const add = (parent, tag, value) => {
    const node = document.createElement(tag);
    if (value != null) node.textContent = value;
    parent.append(node);
    return node;
  };

  const labels = source => Object.entries(source.status).filter(([, value]) => value)
    .map(([name, value]) => name[0].toUpperCase() + name.slice(1) + " " + value).join(" · ");

  function describe(effect) {
    const count = effect.amount;
    const hits = effect.hits ? " × " + effect.hits : "";
    switch (effect.kind) {
      case "attack": return "Deal " + count + hits + " damage.";
      case "area": return "Deal " + count + hits + " damage to all enemies.";
      case "block": return "Gain " + count + " Block.";
      case "draw": return "Draw " + count + ".";
      case "energy": return "Gain " + count + " Energy.";
      case "selfLoss": return "Lose " + count + " HP.";
      case "create": return "Create " + count + " " + cards[effect.card].name + ".";
      case "status": return (effect.target === "self" ? "Gain " : "Apply ") + count + " "
        + effect.status[0].toUpperCase() + effect.status.slice(1) + ".";
      default: return "";
    }
  }

  function intentText(intent) {
    if (intent.kind === "attack") return "Attacks for " + intent.amount + (intent.hits ? " × " + intent.hits : "");
    if (intent.kind === "block") return "Gains " + intent.amount + " Block";
    if (intent.kind === "strength") return "Gains " + intent.amount + " Strength";
    return "Applies " + intent.amount + " " + intent.kind;
  }

  function logText(event) {
    if (event.kind === "turn") return "Turn " + event.turn;
    if (event.kind === "play") return "Played " + event.card;
    if (event.kind === "death") return event.actor + " fell";
    if (event.kind === "damage") return event.actor + " lost " + event.amount + " HP"
      + (event.absorbed ? " and blocked " + event.absorbed : "");
    if (event.kind === "block") return event.actor + " gained " + event.amount + " Block";
    if (event.kind === "status") return event.actor + " gained " + event.amount + " " + event.key;
    return "";
  }

  function commit(command) {
    const result = rules.dispatch(state, command);
    if (result.ok) selected = null;
    render(result.reason);
  }

  function render(error) {
    const view = rules.view(state);
    const activeCard = view.hand.find(card => card.uid === selected);
    const oldFocus = document.activeElement?.dataset?.focus;
    const focusTargets = new Map();
    actorList.replaceChildren();
    hand.replaceChildren();
    const log = element("log");
    log.replaceChildren();
    element("hero").textContent = [
      "Turn " + view.turn, view.player.hp + " / " + view.player.maxHp + " HP",
      "Block " + view.player.block, "Energy " + view.energy, labels(view.player)
    ].filter(Boolean).join("  ·  ");
    element("piles").textContent = "Draw " + view.counts.draw + "  ·  Discard " + view.counts.discard
      + "  ·  Exhaust " + view.counts.exhaust + "  ·  Powers " + view.counts.powers;
    end.disabled = Boolean(view.result);
    message.textContent = error || (view.result
      ? (view.result === "victory" ? "Victory." : "Defeat.") + " Choose Restart to fight again."
      : activeCard ? "Choose an enemy for " + activeCard.name + ". Escape cancels."
      : "Choose a card to play.");

    for (const [index, enemy] of view.enemies.entries()) {
      const target = add(actorList, "button");
      target.type = "button";
      target.className = "target";
      target.disabled = !enemy.hp;
      target.setAttribute("aria-disabled", String(!activeCard || !enemy.hp));
      target.dataset.focus = "enemy" + index;
      focusTargets.set(target.dataset.focus, target);
      add(target, "b", enemy.name);
      add(target, "span", enemy.hp + " / " + enemy.maxHp + " HP  ·  Block " + enemy.block);
      add(target, "span", enemy.intent ? intentText(enemy.intent) : "Defeated").setAttribute("data-intent", "");
      if (labels(enemy)) add(target, "span", labels(enemy));
      if (activeCard && enemy.hp) {
        const hits = rules.preview(state, activeCard, index);
        if (hits.length) add(target, "small", "Projected HP loss " + hits.reduce((sum, hit) => sum + hit.amount, 0));
      }
      target.onclick = () => { if (selected != null) commit({type: "play", uid: selected, target: index}); };
    }

    for (const card of view.hand) {
      const button = add(hand, "button");
      button.type = "button";
      button.className = "card";
      button.dataset.kind = card.type;
      button.dataset.focus = "card" + card.uid;
      focusTargets.set(button.dataset.focus, button);
      button.dataset.selected = String(card.uid === selected);
      const reason = view.result ? "Combat is over." : card.unplayable ? "Unplayable."
        : card.cost > view.energy ? "Insufficient energy." : "";
      button.disabled = Boolean(reason);
      button.title = reason || (card.target ? "Select this card, then choose an enemy." : "Click to play.");
      add(button, "b", card.name);
      add(button, "small", [card.cost + " Energy", card.type].join(" · "));
      add(button, "span", [
        ...card.effects.map(describe), card.retain && "Retain.", card.exhaust && "Exhaust.",
        card.ethereal && "Ethereal.", card.unplayable && "Unplayable."
      ].filter(Boolean).join(" "));
      button.onclick = () => {
        if (!card.target) commit({type: "play", uid: card.uid});
        else {
          selected = selected === card.uid ? null : card.uid;
          render();
          if (selected != null) actorList.querySelector("button:not(:disabled)")?.focus();
        }
      };
    }
    for (const event of view.events) {
      const line = logText(event);
      if (line) add(log, "li", line);
    }
    if (oldFocus && state.result) element("restart").focus();
    else if (oldFocus) {
      const replacement = focusTargets.get(oldFocus);
      if (replacement && !replacement.disabled) replacement.focus();
      else (hand.querySelector("button:not(:disabled)") || end).focus();
    }
  }

  function restart() {
    const field = element("seed");
    const seed = field.valueAsNumber;
    if (!Number.isInteger(seed) || seed < 0 || seed > 0xffffffff) {
      message.textContent = "Enter a whole seed between 0 and 4,294,967,295.";
      field.focus();
      return;
    }
    state = rules.start({seed, encounter: setup.value, deck: startingDeck});
    selected = null;
    render();
  }

  element("restart").addEventListener("click", restart);
  end.addEventListener("click", () => commit({type: "end"}));
  document.addEventListener("keydown", event => {
    if (event.key === "Escape" && selected != null) {
      const previous = selected;
      selected = null;
      render();
      [...hand.querySelectorAll("button")].find(button => button.dataset.focus === "card" + previous)?.focus();
    }
  });
  restart();
}
