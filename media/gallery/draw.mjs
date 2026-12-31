// Draws the slides of the gallery on CurseForge and in the README: a heading, a few lines and a picture each.
// node media/gallery/draw.mjs, from anywhere; needs Microsoft Edge and ImageMagick (magick).
import { execFile } from "node:child_process";
import { mkdtempSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { promisify } from "node:util";

const EDGE = "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe";
const run = promisify(execFile);
const here = fileURLToPath(new URL(".", import.meta.url));
const root = resolve(here, "../..");
const work = mkdtempSync(join(tmpdir(), "gallery-"));

const image = (path, name = "") => `<img class="${name}" src="${pathToFileURL(resolve(root, path)).href}">`;
const doc = (name, kind) => image(`docs/images/${name}.svg`, kind);
const stack = (...names) => `<div class="stack">${names.map((name) => doc(name)).join("")}</div>`;

const SLIDES = [
  {
    name: "huntsworn",
    title: "Huntsworn",
    big: true,
    text: "For hunters: your pet, what it can learn and from which beast, your ammo, your aspect and your next shot. Each part on or off.",
    picture: `<div class="fan">${doc("abilities-tab")}${doc("pet-card")}</div>`,
  },
  {
    name: "pet-care",
    title: "One key for your pet",
    text: "It mends, revives or calls, whichever your pet needs. A second button feeds it the right food while it is not happy.",
    picture: stack("modules/care-button", "modules/feeding"),
  },
  {
    name: "abilities",
    title: "Who teaches Claw?",
    text: "Every pet ability, the ranks you know, and the nearest beast that teaches the next one. A click shows you the way.",
    picture: doc("abilities-tab", "window"),
  },
  {
    name: "ability-learned",
    title: "You learned it",
    text: "A toast when your pet has taught you an ability, gains training points or loses loyalty. No more watching the chat.",
    picture: doc("modules/ability-learned"),
  },
  {
    name: "pet-journal",
    title: "Every pet you had",
    text: "Where you tamed it, what it eats, how long you were out together, and what it can still teach you. Stabled pets too.",
    picture: `<div class="row">${doc("pet-card")}${doc("stable-tab")}</div>`,
  },
  {
    name: "autocast-check",
    title: "Growl or Cower",
    text: "Your pet holds the mobs when you are alone, the tank does in a dungeon. One key sets both right when they do not fit.",
    picture: doc("modules/autocast-check"),
  },
  {
    name: "aspect-and-shot",
    title: "Don't get dazed, don't clip your shot",
    text: "A warning before a mob hits you in Cheetah or Pack. On WoW: Forever, also the moment to stand still for Auto Shot.",
    picture: stack("modules/aspect-check", "modules/aim-mark"),
  },
  {
    name: "ammo",
    title: "Never out of arrows",
    text: "How long your ammo lasts at the pace of your fight, and the way to a vendor. It fills your quiver when you get there.",
    picture: stack("modules/ammo", "modules/data-broker"),
  },
  {
    name: "feed-emotes",
    title: "Tastes like well-aged gnome",
    text: "Another emote each time you feed your pet, in six languages, with your own lines too. Off until you switch it on.",
    picture: doc("modules/feed-emotes"),
  },
  {
    name: "modules",
    title: "Only what you use",
    text: "Eleven modules, each with a switch and a page of its own. Native in ElvUI and EllesmereUI: their own look, no skin needed.",
    picture: doc("modules", "window"),
  },
];

const CSS = `
* { box-sizing: border-box; margin: 0 }
body { width: 1600px; height: 900px; overflow: hidden; color: #e9f2e4; font-family: "Segoe UI", sans-serif;
  background: radial-gradient(circle at 60% 55%, #3a5a43 0, #1b2e25 50%, #0a130f 100%) }
.limb { position: absolute; width: 1500px; height: 1500px; border-radius: 50%; top: -300px }
.left { left: -1330px; border-right: 16px solid #c47f37; box-shadow: 0 0 60px #c47f3755 }
.right { right: -1330px; border-left: 16px solid #abd473; box-shadow: 0 0 60px #abd47355 }
header { position: absolute; left: 230px; top: 48px; display: flex; align-items: center; gap: 18px; font-size: 27px; color: #bdd3b6 }
header img { width: 62px }
.words { position: absolute; left: 230px; top: 132px; width: 1140px; display: flex; flex-direction: column; gap: 14px }
h1 { font: 700 58px/1.08 "Palatino Linotype", Georgia, serif; color: #d8f59f }
p { font-size: 28px; line-height: 1.42 }
.picture { position: absolute; left: 230px; top: 312px; width: 1140px; height: 548px; display: flex; align-items: center; justify-content: center }
.picture img { display: block; width: 100%; filter: drop-shadow(0 14px 30px #0009) }
.picture .window { width: auto; height: 100% }
.stack { width: 960px; display: flex; flex-direction: column; gap: 22px }
.row { width: 100%; display: grid; grid-template-columns: 1fr 1fr; gap: 24px }
.big .words { top: 0; width: 420px; height: 900px; justify-content: center; gap: 26px }
.big .words img { width: 190px }
.big h1 { font-size: 78px }
.big .picture { left: 690px; top: 60px; width: 740px; height: 780px }
.fan { position: relative; width: 100%; height: 100% }
.fan img { position: absolute; width: 640px }
.fan img:first-child { left: 0; top: 60px }
.fan img:last-child { right: 0; bottom: 60px }
`;

/** Draws one slide, with a browser profile of its own so that several can run at once. */
async function draw({ name, title, text, picture, big }) {
  const page = join(work, `${name}.html`);
  const shot = join(work, `${name}.png`);
  const logo = image("media/logo.png");
  writeFileSync(
    page,
    `<!doctype html><meta charset="utf-8"><style>${CSS}</style><body class="${big ? "big" : ""}">
<div class="limb left"></div><div class="limb right"></div>${big ? "" : `<header>${logo}Huntsworn</header>`}
<div class="words">${big ? logo : ""}<h1>${title}</h1><p>${text}</p></div>
<div class="picture">${picture}</div>`,
  );
  await run(
    EDGE,
    [
      "--headless=new",
      "--disable-gpu",
      "--hide-scrollbars",
      "--allow-file-access-from-files",
      `--user-data-dir=${join(work, name)}`,
      "--window-size=1600,900",
      "--virtual-time-budget=3000",
      `--screenshot=${shot}`,
      pathToFileURL(page).href,
    ],
    { windowsHide: true, timeout: 50000 },
  );
  await run("magick", [shot, "-sampling-factor", "4:4:4", "-quality", "92", join(here, `${name}.jpg`)], {
    windowsHide: true,
  });
  return name;
}

// Three at a time.
const queue = [...SLIDES];
await Promise.all(
  Array.from({ length: 3 }, async () => {
    while (queue.length) console.log(await draw(queue.shift()));
  }),
);
rmSync(work, { recursive: true, force: true, maxRetries: 5, retryDelay: 200 });
