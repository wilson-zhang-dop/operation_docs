const exampleModules = import.meta.glob<string>(
  "../../content/examples/**/*.{yaml,yml,sql,sh,ini,conf}",
  { eager: true, query: "?raw", import: "default" },
);

export type ExampleSource = {
  path: string;
  filename: string;
  source: string;
  language: string;
};

function languageFor(path: string): string {
  const extension = path.slice(path.lastIndexOf(".")).toLowerCase();
  if (extension === ".yaml" || extension === ".yml") return "yaml";
  if (extension === ".sql") return "sql";
  if (extension === ".sh") return "bash";
  if (extension === ".ini") return "ini";
  if (extension === ".conf" && path.includes("nginx")) return "nginx";
  if (extension === ".conf") return "conf";
  return "text";
}

export function listExampleSources(): ExampleSource[] {
  return Object.entries(exampleModules).map(([modulePath, source]) => {
    const path = modulePath
      .replace(/^\.\.\/\.\.\/content\/examples\//, "")
      .replaceAll("\\", "/");

    return {
      path,
      filename: path.split("/").at(-1) ?? path,
      source,
      language: languageFor(path),
    };
  });
}
