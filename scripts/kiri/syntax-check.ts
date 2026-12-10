// ============================================================
// English 1.0.3.0 — بررسی سینتکس import/export کل پروژه
//
//   bun scripts/kiri/syntax-check.ts
//
// چه چیزهایی را چک می‌کند؟
//   ۱) هر فایل .ts/.tsx/.js/.mjs پروژه با ترنسپایلر Bun
//      پارس می‌شود → هر خطای سینتکس (از جمله import/export
//      خراب: پرانتز/آکولاد باز، نام‌گذاری اشتباه، گرامر ESM
//      نامعتبر) همین‌جا کچ می‌شود.
//   ۲) همهٔ importها (ایستا و داینامیک) و export-fromها جمع
//      می‌شوند و مسیرهای داخلی (@/ ، ./ ، ../) باید واقعاً
//      به فایلی موجود روی دیسک اشاره کنند — «import error»
//      یعنی مسیر گم‌شده هم اینجا پیدا می‌شود.
//
// وابستگی: فقط bun (بدون نصب هیچ پکیجی) — چون پروژه خودش
// با bun اجرا می‌شود (scripts/diag-*.ts و …) از همان استفاده
// می‌کنیم.
// ============================================================

import { statSync, existsSync } from "node:fs";
import { readdir, readFile } from "node:fs/promises";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");

// پوشه‌هایی که چک می‌شوند (کل سورس پروژه + فایل‌های ریشه)
const SCAN_DIRS = ["app", "lib", "data", "prisma", "scripts", "tests", "types", "workers"];
const ROOT_FILES = ["next.config.ts", "vitest.config.ts"];

const SKIP_DIRS = new Set(["node_modules", ".next", ".tesseract-cache", "coverage"]);

type Loader = "ts" | "tsx" | "js";
type BunTranspiler = new (options: { loader: Loader }) => {
  transformSync(source: string): unknown;
};

declare const Bun: { Transpiler: BunTranspiler };

function loaderFor(file: string): Loader | null {
  if (file.endsWith(".tsx")) return "tsx";
  if (file.endsWith(".ts")) return "ts"; // شامل .d.ts
  if (file.endsWith(".mjs") || file.endsWith(".js")) return "js";
  return null;
}

async function* walk(dir: string): AsyncGenerator<string> {
  const entries = await readdir(dir, { withFileTypes: true });
  for (const e of entries) {
    if (SKIP_DIRS.has(e.name)) continue;
    const full = path.join(dir, e.name);
    if (e.isDirectory()) {
      yield* walk(full);
    } else if (e.isFile() && loaderFor(e.name)) {
      yield full;
    }
  }
}

// پسوندهایی که برای رزولوشن یک مسیر بدون پسوند امتحان می‌شوند
const RESOLVE_SUFFIXES = [
  "", ".ts", ".tsx", ".js", ".jsx", ".mjs", ".cjs",
  ".json", ".css", ".svg", ".png", ".jpg", ".webp",
];

function isFile(p: string): boolean {
  try {
    return statSync(p).isFile();
  } catch {
    return false;
  }
}

function resolveInternal(fromFile: string, spec: string): string | null {
  // فقط مسیرهای داخلی: @/... یا نسبی ./ ../
  let base: string | null = null;
  if (spec.startsWith("@/")) base = path.join(ROOT, spec.slice(2));
  else if (spec.startsWith("./") || spec.startsWith("../"))
    base = path.resolve(path.dirname(fromFile), spec);
  if (base === null) return null;

  for (const s of RESOLVE_SUFFIXES) {
    const c = base + s;
    if (isFile(c)) return c;
  }
  // مسیر پوشه → index.*
  for (const idx of ["index.ts", "index.tsx", "index.js", "index.mjs"]) {
    const c = path.join(base, idx);
    if (isFile(c)) return c;
  }
  return null;
}

// الگوی یافتن import/export — شامل importهای ایستا، داینامیک، require و export-from
const IMPORT_RE = /(?:\bfrom\s*|\bimport\s*\(?\s*|\brequire\s*\(\s*)["']([^"']+)["']/g;

async function main() {
  const files: string[] = [];

  for (const dir of SCAN_DIRS) {
    const abs = path.join(ROOT, dir);
    if (!existsSync(abs)) continue;
    for await (const f of walk(abs)) files.push(f);
  }
  for (const rf of ROOT_FILES) {
    const abs = path.join(ROOT, rf);
    if (existsSync(abs)) files.push(abs);
  }

  const Transpiler = Bun.Transpiler;

  let syntaxErrors = 0;
  let importErrors = 0;
  const problems: string[] = [];

  for (const file of files) {
    const loader = loaderFor(file)!;
    const rel = path.relative(ROOT, file);
    let code: string;
    try {
      code = await readFile(file, "utf8");
    } catch {
      problems.push(`[read] ${rel}: خواندن فایل ناموفق`);
      continue;
    }

    // ─── ۱) پارس سینتکس ───
    try {
      new Transpiler({ loader }).transformSync(code);
    } catch (err) {
      syntaxErrors++;
      problems.push(`[syntax] ${rel}: ${(err as Error).message.split("\n")[0]}`);
      continue; // اگر سینتکس خراب است، اسکن import هم معنا ندارد
    }

    // ─── ۲) رزولوشن importهای داخلی ───
    const specs = new Set<string>();
    for (const m of code.matchAll(IMPORT_RE)) specs.add(m[1]);
    for (const spec of specs) {
      if (spec.startsWith("@/") || spec.startsWith("./") || spec.startsWith("../")) {
        if (!resolveInternal(file, spec)) {
          importErrors++;
          problems.push(`[import] ${rel}: مسیر «${spec}» به فایلی موجود اشاره نمی‌کند`);
        }
      }
    }
  }

  console.log("──────────────────────────────────────────────");
  console.log(`فایل‌های بررسی‌شده:        ${files.length}`);
  console.log(`خطای سینتکس:              ${syntaxErrors}`);
  console.log(`خطای مسیر import داخلی:   ${importErrors}`);
  console.log("──────────────────────────────────────────────");

  if (problems.length) {
    console.log("— جزئیات —");
    for (const p of problems) console.log("  " + p);
  }

  if (syntaxErrors === 0 && importErrors === 0) {
    console.log("✅ هیچ خطای سینتکس یا import/export وجود ندارد.");
    process.exit(0);
  } else {
    console.log("❌ خطاها بالا فهرست شد — قبل از بیلد رفع شوند.");
    process.exit(1);
  }
}

await main();
