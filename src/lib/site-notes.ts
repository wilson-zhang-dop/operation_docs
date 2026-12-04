import { getCollection } from "astro:content";

export type NavigationLink = {
  href: string;
  label: string;
};

export type NavigationCategory = {
  label: string;
  subtitle?: string;
  icon?: string;
  children: NavigationLink[];
};

export type NavigationSection = {
  label: string;
  items: NavigationCategory[];
};

type NoteEntry = Awaited<ReturnType<typeof getCollection<"notes">>>[number];

const basePath = import.meta.env.BASE_URL.replace(/\/$/, "");

function notePath(id: string): string {
  const route = id.replace(/\/index$/, "");
  return `${basePath}/${route}/`;
}
/**
function notePath(id: string): string {
  const route = id.replace(/\/index$/, "");
  return `/${route}/`;
}
**/

/**
function categoryNotes(notes: NoteEntry[]): NoteEntry[] {
  return notes
    .filter((note) => note.id.endsWith("/index") && note.id.split("/").length === 2)
    .sort((a, b) => {
      const orderDifference = (a.data.navigation?.order ?? 99) - (b.data.navigation?.order ?? 99);
      return orderDifference || a.data.title.localeCompare(b.data.title);
    });
}
**/
function categoryNotes(notes: NoteEntry[]): NoteEntry[] {
  return notes
    .filter((note) => {
      const id = note.id.replace(/\/index$/, "");
      const isTopLevel = id.split("/").length === 1;
      const isCategoryIndex =
        note.id.endsWith("/index") || note.data.navigation?.key === id;

      return isTopLevel && isCategoryIndex;
    })
    .sort((a, b) => {
      const orderDifference =
        (a.data.navigation?.order ?? 99) - (b.data.navigation?.order ?? 99);
      return orderDifference || a.data.title.localeCompare(b.data.title);
    });
}

export async function getSiteNavigation(): Promise<NavigationSection[]> {
  const notes = await getCollection("notes");
  const categories = categoryNotes(notes);
  const sectionMap = new Map<string, NavigationCategory[]>();

  categories.forEach((category, index) => {
    const metadata = category.data.navigation;
    const key = category.id.split("/")[0];
    const group = metadata?.group ?? "运维手册";
    const children = notes
      .filter((note) => {
        if (note.id === category.id || !note.id.startsWith(`${key}/`)) return false;
        return (note.data.navigation?.parent ?? note.id.split("/")[0]) === key;
      })
      .sort((a, b) => {
        const orderDifference = (a.data.navigation?.order ?? 99) - (b.data.navigation?.order ?? 99);
        return orderDifference || a.data.title.localeCompare(b.data.title);
      });

    const item: NavigationCategory = {
      label: metadata?.label ?? category.data.title,
      subtitle: metadata?.subtitle,
      icon: metadata?.icon ?? String(index + 1).padStart(2, "0"),
      children: [
        { href: notePath(category.id), label: metadata?.overviewLabel ?? `${metadata?.label ?? category.data.title} 概览` },
        ...children.map((note) => ({
          href: notePath(note.id),
          label: note.data.navigation?.label ?? note.data.title,
        })),
      ],
    };

    const section = sectionMap.get(group) ?? [];
    section.push(item);
    sectionMap.set(group, section);
  });

  return [...sectionMap.entries()].map(([label, items]) => ({ label, items }));
}

export async function getHomePageData() {
  const [sitePages, notes] = await Promise.all([
    getCollection("site"),
    getCollection("notes"),
  ]);
  const sitePage = sitePages.find((page) => page.id === "home");
  const categories = categoryNotes(notes).map((note, index) => {
    const metadata = note.data.navigation;
    return {
      href: notePath(note.id),
      number: metadata?.icon ?? String(index + 1).padStart(2, "0"),
      title: metadata?.label ?? note.data.title,
      subtitle: note.data.homeCard?.subtitle ?? metadata?.subtitle ?? "",
      description: note.data.homeCard?.summary ?? note.data.description ?? "",
      tags: note.data.homeCard?.tags ?? [],
    };
  });
  const siteName = sitePage?.data.siteName ?? process.env.SITE_NAME ?? "Knowledge Base";
  const hero = sitePage?.data.hero ?? {
    eyebrow: "KNOWLEDGE BASE",
    title: siteName,
    subtitle: "笔记与操作手册",
    description: categories[0]?.description ?? "从分类目录中浏览项目笔记。",
    actionLabel: categories[0]?.title ?? "浏览笔记",
    actionHref: categories[0]?.href ?? "/",
  };

  return {
    title: sitePage?.data.title ?? siteName,
    description: sitePage?.data.description ?? hero.description,
    siteName,
    hero,
    categories,
  };
}

export async function getSiteName(): Promise<string> {
  const pages = await getCollection("site");
  return pages.find((page) => page.id === "home")?.data.siteName
    ?? process.env.SITE_NAME
    ?? "Knowledge Base";
}
