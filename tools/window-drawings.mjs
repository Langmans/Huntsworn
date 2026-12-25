// Draws the tabs of Huntsworn's window for its pages, in docs/images/. tests/window-drawings.lua writes down what they show,
// with the addon itself on the test client. Needs ImageMagick (`magick`). In the addon's folder, with busted on the PATH
// or its path in BUSTED, and the SpellName table of the game's data as .csv in WINDOW_SPELLS:
//
//   node tools/window-drawings.mjs <folder with the game's icons as .tga>
//
// boar.webp is the one model in them: it is cut from a screenshot.
import { execFileSync, execSync } from "node:child_process";
import { readFileSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";

const ICONS = process.argv[2];
if (!ICONS) throw new Error("Which folder has the icons?");
const OUT = "docs/images/";
// As in Core/Window.lua and the tabs' own files.
const WIDTH = 680, HEIGHT = 460, PAD = 12, TAB = 96, TOP = PAD + 24 + 12, ROW = 18, MARGIN = 20;
const INNER = WIDTH - 2 * PAD;
const TABS = ["Pets", "Abilities", "Beasts", "Families", "Stable"];
const ICON_OF = {
    Bite: "Ability_Racial_Cannibalize", Charge: "Ability_Hunter_Pet_Boar", Claw: "Ability_Druid_Rake", Cower: "Ability_Druid_Cower",
    Dash: "Ability_Druid_Dash", "Demoralizing Screech": "Ability_Hunter_Pet_Bat", Dismember: "Ability_Hunter_Pet_Crocolisk",
    Dive: "Spell_Shadow_BurningSpirit", "Dust Cloud": "Spell_Nature_Sleep", "Furious Howl": "Ability_Hunter_Pet_Wolf",
    "Lightning Breath": "Spell_Nature_Lightning", "Mine!": "Spell_Nature_NaturesWrath", Pinch: "Ability_Hunter_Pet_Crab",
    Prowl: "Ability_Druid_SupriseAttack", "Savage Rend": "Ability_Hunter_Pet_Raptor", "Scorpid Poison": "Ability_PoisonSting",
    "Shell Shield": "Ability_Hunter_Pet_Turtle", "Sonic Blast": "Spell_Nature_Lightning", Swipe: "INV_Misc_MonsterClaw_03",
};

const json = join(tmpdir(), "huntsworn-window.json");
execSync(`"${process.env.BUSTED ?? "busted"}" --output=plainTerminal tests/window-drawings.lua`, {
    env: { ...process.env, WINDOW_JSON: json },
    stdio: ["ignore", "ignore", "inherit"],
});
const [pets, stable, abilities, card] = JSON.parse(readFileSync(json, "utf8"));

const escape = (s) => s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
/** A text of the game with its colours as tspans, and the plural it stands for. */
function rich(content) {
    const plural = content.replace(/(\d+)( \|4)(\w+):(\w+);/g, (_, count, __, one, more) => `${count} ${count === "1" ? one : more}`);
    return escape(plural).replace(/\|cff([0-9a-f]{6})(.*?)\|r/gi, '<tspan fill="#$1">$2</tspan>');
}
const plain = (content) => content.replace(/\|c[0-9a-f]{8}|\|r/gi, "");
const text = (x, y, content, style = "") => `<text x="${x}" y="${y}" ${style}>${rich(content)}</text>`;
const box = (x, y, w, h, style) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" ${style}/>`;
const button = (x, y, w, name, h = 22) => box(x, y, w, h, 'fill="#1b1b1b" stroke="#000"') + text(x + w / 2, y + h / 2 + 4, name, 'class="gold mid"');

/** Lines of at most `room` wide; a colour never spans two lines. */
function wrap(content, room, size) {
    const lines = [""];
    for (const word of content.split(/ (?![^|]*\|r)/)) {
        const longer = lines.at(-1) ? `${lines.at(-1)} ${word}` : word;
        if (plain(longer).length * size * 0.55 > room && lines.at(-1)) lines.push(word);
        else lines[lines.length - 1] = longer;
    }
    return lines;
}
/** Paragraphs from `y` down; returns where the next would start. */
function paragraphs(out, x, y, room, size, contents, style = "") {
    for (const line of contents.flatMap((content) => wrap(content, room, size))) {
        out.push(text(x, y, line, `font-size="${size}" ${style}`));
        y += size + 3;
    }
    return y;
}

function picture(file, open, title, body, defs = "") {
    const tabs = TABS.map((name, index) => {
        const x = WIDTH - 34 - (TABS.length - index) * (TAB + 4) + 4;
        return text(x + TAB / 2, PAD + 16, name, `class="mid" fill="${name === open ? "#fff" : "#999"}"`)
            + (name === open ? box(x, PAD + 23, TAB, 2, 'fill="#1784d1"') : "");
    });
    const w = WIDTH + 2 * MARGIN, h = HEIGHT + 2 * MARGIN;
    writeFileSync(`${OUT}${file}.svg`, `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${w} ${h}" width="${w}" height="${h}" font-family="Verdana, Segoe UI, Arial, sans-serif" font-size="11" fill="#fff">
<title>${escape(title)}</title>
<style>.gold{fill:#ffd100}.dim{fill:#999}.mid{text-anchor:middle}.right{text-anchor:end}</style>
<defs>${defs}</defs>
<rect width="${w}" height="${h}" rx="10" fill="#1b1d26"/>
<g transform="translate(${MARGIN} ${MARGIN})">
${box(0, 0, WIDTH, HEIGHT, 'fill="#101010" stroke="#000"')}
${text(PAD, PAD + 16, "Huntsworn", 'class="gold" font-size="14"')}${tabs.join("")}${text(WIDTH - 16, PAD + 16, "×", 'class="mid" font-size="16"')}
${box(PAD, TOP - 10, INNER, 1, 'fill="#fff" opacity=".15"')}
<g transform="translate(${PAD} ${TOP})">
${body.join("\n")}
</g>
</g>
</svg>
`);
    console.log(`${file}\t${title}`);
}

/** The filter box over a grid: [name, width, side] per column, 0 for the one that takes the rest. */
function grid(columns, rows, filter, cell = (content) => content) {
    const rest = INNER - columns.reduce((sum, [, width]) => sum + width, 0);
    const body = [box(0, 0, INNER - 148, 22, 'fill="#0a0a0a" stroke="#000"'), filter ? text(6, 15, filter) : "", button(INNER - 142, 0, 68, "Apply"), button(INNER - 68, 0, 68, "Builder")];
    let x = 0;
    const places = columns.map(([, width, side]) => {
        const w = width || rest, left = x;
        x += w;
        return side === "right" ? { x: left + w - 4, style: 'class="right"' } : side === "mid" ? { x: left + w / 2, style: 'class="mid"' } : { x: left + 4, style: "" };
    });
    columns.forEach(([name], i) => body.push(text(places[i].x, 46, name, places[i].style.replace('"', '"gold ') || 'class="gold"')));
    rows.forEach((row, index) => {
        const y = 52 + index * ROW;
        if (index % 2) body.push(box(0, y, INNER, ROW, 'fill="#fff" opacity=".04"'));
        row.forEach((content, i) => content && columns[i] && body.push(cell(content, i, places[i], y) ?? text(places[i].x, y + 13, content, places[i].style)));
    });
    return body;
}

const R = "right";
picture("pets-tab", "Pets", "The Pets tab: a filter box over a grid of every pet with its family, level, loyalty, stats, training points, and when it was tamed and released; the pet out in white, the others grey",
    grid([["Pet", 0], ["Family", 70], ["Lvl", 30, R], ["Loy", 30, R], ["Health", 48, R], ["Armor", 44, R], ["AP", 34, R], ["DPS", 36, R], ["Speed", 42, R], ["Resist", 44, R], ["TP", 28, R], ["Tamed", 76], ["Released", 76]], pets, "", () => undefined));

const MODEL = 180;
const boar = `<image id="boar" width="178" height="160" href="data:image/webp;base64,${readFileSync("tools/boar.webp").toString("base64")}"/>`;
{
    const [name, level, spec, journal, own] = card, room = INNER - MODEL - 20;
    const body = [button(0, 0, 80, "Back"), text(90, 16, name, 'class="gold" font-size="16"'), `<use href="#boar" x="${INNER - MODEL}" y="0"/>`];
    let y = paragraphs(body, 0, 44, room, 12, [level]);
    y = paragraphs(body, 0, y + 4, room, 12, [spec], 'class="gold"') + 8;
    body.push(text(0, y, "Train:", 'class="gold" font-size="12"'), text(48, y, "Upgrades", 'fill="#1784d1" font-size="12"'), text(120, y, "Tank", 'class="dim" font-size="12"'), text(162, y, "DPS", 'class="dim" font-size="12"'));
    y = paragraphs(body, 0, y + 28, room, 12, journal.split("\n")) + 8;
    paragraphs(body, 0, y, room, 12, [own]);
    picture("pet-card", "Pets", "A pet's card: Back, a boar's name, model, level, loyalty and specialization, the choice of training advice, when it came, what it eats, the time out together, its deaths and its abilities", body, boar);
}

{
    const GAP = 8, W = (INNER - 2 * GAP) / 3, H = 190, SIZE = 80, body = [];
    stable.forEach(([name, level, spec, own, teach], index) => {
        const x = index * (W + GAP);
        body.push(box(x, 0, W, H, 'fill="#161616" stroke="#000"'), text(x + 6, 18, name, 'class="gold" font-size="13"'));
        if (name === "Kaldor") body.push(`<use href="#boar" transform="translate(${x + W - SIZE - 4} 4) scale(${SIZE / 178})"/>`);
        const y = paragraphs(body, x + 6, 34, W - SIZE - 16, 11, [level]);
        paragraphs(body, x + 6, y + 2, W - SIZE - 16, 11, [spec]);
        paragraphs(body, x + 6, SIZE + 21, W - 12, 11, [own]);
        body.push(text(x + 6, H - 8, teach, 'class="gold"'));
    });
    picture("stable-tab", "Stable", "The Stable tab: a card for each pet you have, with its level, loyalty, specialization, abilities and how many ranks it could still teach you", body, boar);
}

const icons = [...new Set(abilities.map(([name]) => name))].map((name) => {
    const file = ICON_OF[name];
    if (!file) throw new Error(`No icon for ${name}`);
    const args = [`${ICONS}/${file}.tga`, "-gravity", "center", "-crop", "86%x86%+0+0", "+repage", "-resize", "32x32", "-quality", "85", "webp:-"];
    return `<image id="${name.replace(/\W/g, "")}" width="16" height="16" href="data:image/webp;base64,${execFileSync("magick", args).toString("base64")}"/>`;
});
picture("abilities-tab", "Abilities", "The Abilities tab: per pet ability how many ranks you know, whether a beast at your level teaches the next one now, the pet level it needs, its nearest teacher and how far that is",
    grid([["Ability", 150], ["Known", 50, R], ["Now", 40, "mid"], ["Next lvl", 60, R], ["Nearest teacher of the next rank", 0], ["Distance", 70, R]], abilities, "", (content, i, place, y) => {
        if (i === 0) return `<use href="#${content.replace(/\W/g, "")}" x="2" y="${y + 1}"/>` + text(22, y + 13, content);
        if (i === 2) return text(place.x, y + 14, "!", 'class="gold mid" font-size="14" font-weight="bold"');
        if (i === 4) return text(place.x + 6, y + 13, content);
    }), icons.join(""));
