import { mkdir, readFile, writeFile } from "node:fs/promises";

const directory = new URL("./", import.meta.url);
const read = (name) => readFile(new URL(name, directory), "utf8");
const [combat, content, ui, scenarioTests, uiTests, markup] = await Promise.all(
  ["combat.js", "content.js", "combat-lab.js", "combat.test.js", "combat-lab.test.js", "combat-lab.html"].map(read)
);
const core = [combat, content].join("\n\n");
const start = "\nmountCombatLab(document);";
const entry = "<!-- Run the bundled combat, content and UI source here. -->";

if (process.argv[2] === "test") {
  const results = new Function([core, scenarioTests].join("\n\n"))();
  const checks = new Function([core, ui, uiTests].join("\n\n"))();
  console.log(JSON.stringify({...results, uiChecks: checks}, null, 2));
} else if (process.argv[2] === "build") {
  if (!markup.includes(entry)) throw Error("Missing lab script entry");
  const bundle = [core, ui, start].join("\n\n");
  const compiled = markup.replace(entry, () => "<script>\n" + bundle + "\n</script>");
  await mkdir(new URL("dist/", directory), {recursive: true});
  await writeFile(new URL("dist/bellwrought-lab.html", directory), compiled);
  console.log("Built dist/bellwrought-lab.html");
} else {
  throw Error("Usage: node lab.mjs test|build");
}
