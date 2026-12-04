import { defineCollection } from "astro:content";
import { glob } from "astro/loaders";
import { z } from "astro/zod";

const navigationSchema = z.object({
  group: z.string().optional(),
  key: z.string().optional(),
  parent: z.string().optional(),
  label: z.string().optional(),
  subtitle: z.string().optional(),
  icon: z.string().optional(),
  order: z.number().optional(),
  overviewLabel: z.string().optional(),
});

const notes = defineCollection({
  loader: glob({ pattern: "**/*.md", base: "./content/notes" }),
  schema: z.object({
    title: z.string(),
    description: z.string().optional(),
    tags: z.array(z.string()).default([]),
    navigation: navigationSchema.optional(),
    homeCard: z.object({
      subtitle: z.string().optional(),
      summary: z.string().optional(),
      tags: z.array(z.string()).default([]),
    }).optional(),
  }),
});

const site = defineCollection({
  loader: glob({ pattern: "*.md", base: "./content/site" }),
  schema: z.object({
    title: z.string(),
    siteName: z.string().default("Knowledge Base"),
    description: z.string().optional(),
    hero: z.object({
      eyebrow: z.string().default("KNOWLEDGE BASE"),
      title: z.string(),
      subtitle: z.string(),
      description: z.string(),
      actionLabel: z.string(),
      actionHref: z.string(),
    }),
  }),
});

export const collections = { notes, site };
