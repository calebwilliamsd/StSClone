// DOM adapter smoke test. This test does not render pixels or emulate visual layout.
class NodeStub {
  constructor(document) {
    this.document = document;
    this.children = [];
    this.dataset = {};
    this.listeners = {};
    this.disabled = false;
  }
  append(node) { this.children.push(node); }
  replaceChildren() { this.children = []; }
  addEventListener(type, action) { this.listeners[type] = action; }
  setAttribute() {}
  focus() { this.document.activeElement = this; }
  querySelector() { return this.children.find(node => !node.disabled); }
  querySelectorAll() { return this.children; }
  click() { if (!this.disabled) (this.onclick || this.listeners.click)?.(); }
}
function fixture() {
  const nodes = new Map();
  const document = {
    getElementById(id) {
      if (!nodes.has(id)) nodes.set(id, new NodeStub(this));
      return nodes.get(id);
    },
    createElement() { return new NodeStub(this); },
    addEventListener(_, callback) { this.keydown = callback; }
  };
  document.getElementById("seed").valueAsNumber = 42;
  document.getElementById("encounter").value = "rookery";
  return document;
}
const document = fixture();
mountCombatLab(document);
const get = id => document.getElementById(id);
const checks = [];
function check(label, ok) { if (!ok) throw Error(label); checks.push(label); }
check("combat mounts", get("hand").children.length === 5 && get("actors").children.length === 2);
const card = get("hand").children.find(node => ["Bell Hammer", "Hook and Brace", "Mark the Seam"].includes(node.children[0].textContent));
check("targeted card available", Boolean(card));
card.click();
check("select card", get("message").textContent.startsWith("Choose an enemy"));
document.keydown({key: "Escape"});
check("cancel", get("message").textContent === "Choose a card to play.");
card.click();
const target = get("actors").children.find(node => node.children[0].textContent === "Lead Talon");
target.click();
check("commit", get("hand").children.length === 4 && get("log").children.some(node => node.textContent.startsWith("Played ")));
target.click();
check("repeat click", get("hand").children.length === 4);
get("end").click();
check("turn advancement", get("hero").textContent.startsWith("Turn 2"));
get("seed").valueAsNumber = -1;
get("restart").click();
check("invalid seed", get("message").textContent.startsWith("Enter a whole seed") && get("hero").textContent.startsWith("Turn 2"));
get("seed").valueAsNumber = 23;
get("encounter").value = "sexton";
get("restart").click();
check("restart", get("hero").textContent.startsWith("Turn 1") && get("actors").children.length === 1);
return checks;
