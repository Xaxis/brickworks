// schema.org's vocabulary, and whether structured data is schema.org through
// and through: shared by tools/web/seo_check.mjs (profiles and lists) and
// tools/web/seo_audit.mjs (every kind of page). Moved out of seo_check.mjs
// as it was (seoaudit, 2026-12-10).
import { existsSync, mkdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { homedir } from "node:os";
import path from "node:path";

export const VOCAB = "https://schema.org/version/latest/schemaorg-current-https.jsonld";

// schema.org's vocabulary: its types, what each is a kind of, and its
// properties' domains and ranges.

export async function vocabulary() {
  const dir = path.join(process.env.XDG_CACHE_HOME || path.join(homedir(), ".cache"), "brickworks");
  const file = path.join(dir, "schemaorg-current-https.jsonld");
  const fresh = existsSync(file) && Date.now() - statSync(file).mtimeMs < 30 * 86400e3;
  if (!fresh) {
    try {
      const got = await fetch(VOCAB, { signal: AbortSignal.timeout(60_000) });
      if (!got.ok) throw new Error(`${got.status}`);
      const text = await got.text();
      JSON.parse(text);
      mkdirSync(dir, { recursive: true });
      writeFileSync(file, text);
    } catch (trouble) {
      if (!existsSync(file)) throw new Error(`schema.org's vocabulary could not be fetched (${trouble.message})`);
      console.log(`  (schema.org's vocabulary not fetched again: ${trouble.message}; the copy kept is used)`);
    }
  }
  const graph = JSON.parse(readFileSync(file, "utf8"))["@graph"];
  const name = (ref) => String(ref?.["@id"] ?? ref).replace(/^schema:/, "");
  const list = (value) => [].concat(value ?? []).map(name);
  const classes = new Map();
  const props = new Map();
  for (const node of graph) {
    const types = [].concat(node["@type"]);
    if (!String(node["@id"]).startsWith("schema:")) continue;
    if (types.includes("rdfs:Class") || types.includes("schema:DataType")) {
      classes.set(name(node), list(node["rdfs:subClassOf"]));
    }
    if (types.includes("rdf:Property")) {
      props.set(name(node), { domain: list(node["schema:domainIncludes"]), range: list(node["schema:rangeIncludes"]) });
    }
  }
  const kinds = new Map();
  const kindsOf = (type) => {
    if (!kinds.has(type)) {
      const found = new Set([type]);
      kinds.set(type, found);
      for (const parent of classes.get(type) || []) for (const one of kindsOf(parent)) found.add(one);
    }
    return kinds.get(type);
  };
  return { classes, props, kindsOf };
}

// ISO 8601 at a year, a month or a day ("2022" is a set's year).
const ISO_DATE = /^\d{4}(-\d{2}(-\d{2})?)?$/;
const ISO_DATETIME = /^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}:?\d{2})?$/;
const ISO_DURATION = /^P(?=\d|T\d)(\d+Y)?(\d+M)?(\d+W)?(\d+D)?(T(?=\d)(\d+H)?(\d+M)?(\d+(\.\d+)?S)?)?$/;

/// Every way [data] is not schema.org: a list of where and why.
export function conformance(vocab, data) {
  const problems = [];
  const { classes, props, kindsOf } = vocab;
  const textual = (range) => range.some((type) => kindsOf(type).has("Text"));
  const fits = (value, range) => {
    if (value && typeof value === "object") {
      const types = [].concat(value["@type"] || []);
      return types.some((type) => range.some((wanted) => kindsOf(type).has(wanted))) || `a ${types.join("/")} where ${range.join(" or ")} goes`;
    }
    if (typeof value === "number") {
      if (range.includes("Integer") && Number.isInteger(value)) return true;
      return range.some((type) => ["Number", "Float"].includes(type)) || `a number where ${range.join(" or ")} goes`;
    }
    if (typeof value === "boolean") return range.includes("Boolean") || `true/false where ${range.join(" or ")} goes`;
    if (typeof value !== "string") return `${typeof value} where ${range.join(" or ")} goes`;
    if (range.includes("Date") && ISO_DATE.test(value)) return true;
    if (range.includes("DateTime") && ISO_DATETIME.test(value)) return true;
    // A Duration is written as ISO 8601 says one ("PT4S"), as schema.org's
    // own examples and Google's video results give it.
    if (range.includes("Duration") && ISO_DURATION.test(value)) return true;
    // A type named by its address: that type, in the range.
    const named = /^https?:\/\/schema\.org\/([A-Za-z]+)$/.exec(value);
    if (named && classes.has(named[1])) {
      return range.some((wanted) => kindsOf(named[1]).has(wanted)) || `${named[1]} where ${range.join(" or ")} goes`;
    }
    if (textual(range)) {
      if (range.includes("URL") && !textual(range.filter((type) => type !== "URL")) && !/^https?:\/\//.test(value)) {
        return `"${value.slice(0, 40)}" is not an address`;
      }
      return true;
    }
    // Any other type may be given by its address (a reference).
    return (/^https?:\/\//.test(value) && range.some((type) => classes.has(type))) || `"${value.slice(0, 40)}" where ${range.join(" or ")} goes`;
  };
  const walk = (node, where) => {
    const types = [].concat(node["@type"] || []);
    if (!types.length) problems.push(`${where}: no @type`);
    for (const type of types) if (!classes.has(type)) problems.push(`${where}: ${type} is not a schema.org type`);
    const kinds = new Set(types.flatMap((type) => [...kindsOf(type)]));
    for (const [key, value] of Object.entries(node)) {
      if (key.startsWith("@")) continue;
      const prop = props.get(key);
      if (!prop) {
        problems.push(`${where}.${key}: not a schema.org property`);
        continue;
      }
      if (!prop.domain.some((type) => kinds.has(type))) problems.push(`${where}.${key}: not a property of ${types.join("/")}`);
      const many = Array.isArray(value);
      [].concat(value).forEach((one, at) => {
        const said = many ? `${where}.${key}[${at}]` : `${where}.${key}`;
        if (one === null || one === undefined) {
          problems.push(`${said}: empty`);
          return;
        }
        const fit = fits(one, prop.range);
        if (fit !== true) problems.push(`${said}: ${fit}`);
        if (one && typeof one === "object" && !Array.isArray(one)) walk(one, said);
      });
    }
  };
  for (const [at, node] of [].concat(data).entries()) {
    const where = Array.isArray(data) ? `[${at}]` : "";
    if (!/^https?:\/\/schema\.org\/?$/.test(String(node?.["@context"] || ""))) problems.push(`${where}@context: not schema.org`);
    walk(node || {}, where || node?.["@type"] || "?");
  }
  return problems;
}
