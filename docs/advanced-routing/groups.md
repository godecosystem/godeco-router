---
title: Group Folders
description: Organize routes and layouts with group folders that do not appear in URLs.
---

## What are groups?

Group folders have names wrapped in parentheses, such as `(app)` or `(marketing)`. They organize routes and can provide shared layouts without adding a URL segment.

## Example structure

<!-- godeco:tree -->
<!-- godeco:tree-options
{"open": ["routes/(app)", "routes/(marketing)"]}
-->
```text
routes/
  (app)/
    dashboard/
      +page.tscn
    item/
      +page.tscn
    +layout.tscn
  (marketing)/
    about/
      +page.tscn
    testimonials/
      +page.tscn
    +layout.tscn
  admin/
    +page.tscn
  +layout.tscn
```

In this example, routes like `/dashboard` and `/item` will use the `(app)` layout, while `/about` and `/testimonials` will use the `(marketing)` layout. The group folder names do not appear in the URL.

## Pages in group folders

A `+page.tscn` directly inside `(app)` maps to `/`, as does one directly inside `(marketing)`. Only one page may produce a given URL: defining both, or also defining `routes/+page.tscn`, causes a duplicate-route error.

Filesystem route IDs retain group names even though URLs omit them. For example, `GodecoRouter.get_routes("(app)")` returns routes under that group.