import { HtmlBasePlugin } from "@11ty/eleventy";
import { load as yamlLoad } from "js-yaml";
import markdownIt from "markdown-it";
import markdownItAttrs from "markdown-it-attrs";

// markdown-it-attrs lets YAML text add attributes in braces, e.g. [link](url){target="_blank"}
const md = markdownIt({ html: true, typographer: true }).use(markdownItAttrs);
import fs from "node:fs";
import path from "node:path";

// The site lives at svanhedger.github.io/2830A/. The preview build (PREVIEW=1) uses "/" instead.
const PREFIX = process.env.PREVIEW ? "/" : "/2830A/";
const esc = (s) => String(s).replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;");

// Bar added to the top of every knitted tutorial page, so the .html straight out of RStudio needs no editing.
const TUTORIAL_BAR = `
<style>
.c2830-bar{position:sticky;top:0;z-index:1000;display:flex;justify-content:space-between;align-items:center;gap:1rem;flex-wrap:wrap;padding:.6rem 1.5rem;background:#0c0249;border-bottom:3px solid #e31838;font:600 15px/1.4 system-ui,-apple-system,"Segoe UI",Roboto,Arial,sans-serif}
.c2830-bar a{color:#fff;text-decoration:none}.c2830-bar a:hover{text-decoration:underline;color:#fff}
.c2830-bar .c2830-links{display:flex;gap:1.2rem}
header.tut-title{text-align:center;padding:3rem 1rem 2rem}
header.tut-title h1{font-family:"Iowan Old Style","Palatino Linotype",Palatino,Georgia,serif;color:#0c0249;font-size:36px;line-height:1.2;margin:0}
.main-container img{border:3px solid #0c0249;border-radius:0}
</style>
<nav class="c2830-bar" aria-label="Course"><a href="${PREFIX}">Psychology 2830A</a><span class="c2830-links"><a href="${PREFIX}tutorials/">&larr; All tutorials</a><a href="${PREFIX}practice/">Practice Problems</a></span></nav>
`;

export default function (eleventyConfig) {
  eleventyConfig.addPlugin(HtmlBasePlugin);
  eleventyConfig.addDataExtension("yml", (c) => yamlLoad(c));
  eleventyConfig.addPassthroughCopy({ "src/assets": "assets", "content": "." });

  eleventyConfig.addFilter("md", (s) => md.render(s || ""));
  eleventyConfig.addFilter("where", (arr, k, v) => (arr || []).filter((x) => x[k] === v));
  // A button for a practice file; its label (PDF, DOCX) comes from the extension.
  eleventyConfig.addFilter("fileLink", (file, label, placeholder) => {
    const ext = path.extname(file).slice(1).toUpperCase();
    const inner = `${esc(label)} <span class="ext">${esc(ext)}</span>`;
    if (placeholder) return `<span class="file disabled">${inner}</span>`;
    return `<a class="file" href="/practice/${encodeURI(file)}">${inner}</a>`;
  });
  eleventyConfig.addShortcode("year", () => String(new Date().getFullYear()));

  // Check the data files and add the course bar to the knitted tutorials.
  eleventyConfig.on("eleventy.after", ({ directories, dir }) => {
    const out = (directories && directories.output) || dir.output;
    const data = (f) => yamlLoad(fs.readFileSync(`src/_data/${f}`, "utf8")) || [];
    const units = data("units.yml").map((u) => u.id);
    for (const t of data("tutorials.yml")) {
      if (!units.includes(t.unit)) throw new Error(`tutorials.yml: "${t.title}" has unknown unit "${t.unit}"`);
      if (t.kind && !["demo", "read-more", "r-tutorial"].includes(t.kind)) throw new Error(`tutorials.yml: "${t.title}" has kind "${t.kind}"; use demo, read-more or r-tutorial`);
      if (t.folder && !fs.existsSync(`content/tutorials/${t.folder}/index.html`)) throw new Error(`tutorials.yml: content/tutorials/${t.folder}/index.html not found`);
      if (t.code && !fs.existsSync(`content/tutorials/resources/${t.code}`)) throw new Error(`tutorials.yml: code file content/tutorials/resources/${t.code} not found`);
    }
    for (const p of data("practice.yml")) {
      if (!units.includes(p.unit)) throw new Error(`practice.yml: "${p.title}" has unknown unit "${p.unit}"`);
      if (p.placeholder) continue;
      for (const f of [p.file, p.answers].filter(Boolean))
        if (!fs.existsSync(`content/practice/${f}`)) throw new Error(`practice.yml: content/practice/${f} not found`);
    }
    // An entry is one app (folder apps/<name>/), or a page with several apps listed under "parts".
    const appEntries = data("apps.yml").flatMap((a) => (a.parts ? a.parts.map((p) => p.app) : [a.name]));
    const appDirs = fs.existsSync("apps") ? fs.readdirSync("apps").filter((d) => fs.statSync(`apps/${d}`).isDirectory()) : [];
    for (const d of appDirs) if (!appEntries.includes(d)) throw new Error(`apps/${d} is not used in src/_data/apps.yml (as a name, or as an app under parts)`);
    for (const a of appEntries) if (!appDirs.includes(a)) throw new Error(`apps.yml: app "${a}" has no folder apps/${a}/`);
    const tdir = path.join(out, "tutorials");
    for (const d of fs.readdirSync(tdir)) {
      const f = path.join(tdir, d, "index.html");
      if (d === "resources" || !fs.existsSync(f)) continue;
      let s = fs.readFileSync(f, "utf8");
      if (s.includes('class="c2830-bar"')) continue;
      s = s.replace(/<body([^>]*)>/i, (m) => m + TUTORIAL_BAR);
      fs.writeFileSync(f, s);
    }
  });

  return {
    pathPrefix: PREFIX,
    dir: { input: "src", includes: "_includes", output: "_site" },
    templateFormats: ["njk"],
    htmlTemplateEngine: "njk",
  };
}
