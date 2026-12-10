"""Build a copy of the site in preview/ with relative links, so it opens straight from disk (file://)."""
import os, re, shutil, subprocess
dst = "preview"
shutil.rmtree(dst, ignore_errors=True)
subprocess.run("npx @11ty/eleventy --quiet --output=preview", shell=True, check=True, env={**os.environ, "PREVIEW": "1"})
for root, _, files in os.walk(dst):
    for f in files:
        if not f.endswith(".html") or "tutorials/resources" in root.replace("\\", "/"): continue
        p = os.path.join(root, f)
        depth = os.path.relpath(p, dst).count(os.sep)
        up = "../" * depth or "./"
        s = open(p, encoding="utf-8").read()
        def fix(m):
            attr, url = m.group(1), m.group(2)
            path, sep, frag = url.partition("#")
            path = path.lstrip("/")
            if path == "" or path.endswith("/"): path += "index.html"
            return f'{attr}="{up}{path}{sep}{frag}"'
        s = re.sub(r'(href|src)="(/[^"/][^"]*|/)"', fix, s)
        open(p, "w", encoding="utf-8").write(s)
print("preview written: open preview/index.html")
