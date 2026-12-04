# Astro Notes Theme

Reusable layout and styles for Astro note and runbook sites.

## Use in this workspace

Add the workspace dependency:

~~~sh
pnpm add @ops-runbook/astro-notes-theme@workspace:*
~~~

Then import the shared layout and home component:

~~~astro
---
import SiteLayout from "@ops-runbook/astro-notes-theme/layout";
import HomePage from "@ops-runbook/astro-notes-theme/home";
---

<SiteLayout title="My Notes" description="Project notes" navigation={navigation}>
  <HomePage hero={hero} categories={categories} />
</SiteLayout>
~~~

The package owns the sidebar, page typography, code blocks, home cards, and source-page controls. A consuming project supplies note content and navigation metadata.

For standalone Astro repositories, copy this package into the repository and add it as a local workspace package, or publish it to an npm-compatible registry and install the published version.
