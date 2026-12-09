# Orchardly — UI Design

| | |
|---|---|
| App | Orchardly |
| Kind | app |
| Size | Medium |
| UI library | any |
| Theme | light and dark |

Orchardly is an invented app: the test fixture of the mockup check (tests/mockup-check). Its screens carry, on purpose, the faults the owner's two reviews name.

## Design system

- **Colour:** terracotta accent on white; dark theme from the switch at the top right.
- **Shell:** a menu bar and a toolbar of shortcuts to the menu.

## Screens

### Screen: Advisor's notes (`/AdvisorNotes`)

**Mockup:** [mockups/advisor-notes.html](mockups/advisor-notes.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-advisor-notes) | Advisor's notes |

### Screen: Change password (`/ChangePassword`)

**Mockup:** [mockups/change-password.html](mockups/change-password.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-change-password) | Change password |

### Screen: Field desk (`/FieldDesk`)

**Mockup:** [mockups/field-desk.html](mockups/field-desk.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-field-desk) | Field desk |

### Screen: Forgot password (`/ForgotPassword`)

**Mockup:** [mockups/forgot-password.html](mockups/forgot-password.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-forgot-password) | Forgot password |

### Screen: New graft (`/Grafting`)

**Mockup:** [mockups/grafting.html](mockups/grafting.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-grafting) | New graft |

### Screen: Home (Advisor) (`/Index`)

**Mockup:** [mockups/home-advisor.html](mockups/home-advisor.html) · **Roles:** Advisor

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-home-advisor) | Home |

### Screen: Home (Grower) (`/Index`)

**Mockup:** [mockups/home-grower.html](mockups/home-grower.html) · **Roles:** Grower

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-home-grower) | Home |

### Screen: Home (`/Index`)

**Mockup:** [mockups/home.html](mockups/home.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-home) | Home |

### Screen: New tree (`/NewTree`)

**Mockup:** [mockups/new-tree.html](mockups/new-tree.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-new-tree) | New tree |

### Screen: Reset password (`/ResetPassword`)

**Mockup:** [mockups/reset-password.html](mockups/reset-password.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-reset-password) | Reset password |

### Screen: Rootstocks (`/Rootstocks`)

**Mockup:** [mockups/rootstocks.html](mockups/rootstocks.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-rootstocks) | Rootstocks |

### Screen: Settings (`/Settings`)

**Mockup:** [mockups/settings.html](mockups/settings.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-settings) | Settings |

### Screen: Sign in (`/Login`)

**Mockup:** [mockups/sign-in.html](mockups/sign-in.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-sign-in) | Sign in |

### Screen: Sites (`/Sites`)

**Mockup:** [mockups/sites.html](mockups/sites.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-sites) | Sites |

### Screen: Treatments (`/Treatments`)

**Mockup:** [mockups/treatments.html](mockups/treatments.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-treatments) | Treatments |

### Screen: Tree list (`/TreeList`)

**Mockup:** [mockups/tree-list.html](mockups/tree-list.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-tree-list) | Tree list |

### Screen: Tree view (`/Trees/View/{id}`)

**Mockup:** [mockups/tree-view.html](mockups/tree-view.html) · **Roles:** Owner

The tree, full width: the canopy and root sketches side by side over the weather now and the season table.

| Region | Control | Shows or binds |
|---|---|---|
| Shell | Menubar + Toolbar (menubar, toolbar) | the shared shell (Design system) |
| Header | Typography (tree-header) | tree, planting day and site; under them the calculation stamp (calc-stamp) |
| Edit tree details, Field desk, Print | Buttons right of the title (tb-edit; tb-field-desk primary; tb-print) | Field desk is a button here, not on the toolbar |
| Tabs | Tabs (tree-tabs) | Overview, Weather, Harvest by month, Spray links, Information, Rules on this tree; no Advisor's notes |
| Overview | Cards (canopy-card, root-card, weather-card, season-table) | the two sketches, the weather now, the season |
| Weather | DataTable (weather-table) | the next seven days at the site, calculated afresh on opening the tab |
| Harvest by month, Spray links | DataTable (harvest-table, spray-table) | one row a month |
| Rules on this tree | Cards (fired-counts, fired-group-pruning, fired-group-soil) | the rules that fired, by kind |

### Screen: User profile (`/Profile`)

**Mockup:** [mockups/user-profile.html](mockups/user-profile.html) · **Roles:** Owner

The signed-in person's own details.

| Region | Control | Shows or binds |
|---|---|---|
| Form | Inputs (form) | name, email, phone |

### Screen: Varieties (`/Varieties`)

**Mockup:** [mockups/varieties.html](mockups/varieties.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-varieties) | Varieties |

### Screen: Visit history (`/VisitHistory`)

**Mockup:** [mockups/visit-history.html](mockups/visit-history.html) · **Roles:** Owner

| Region | Control | Shows or binds |
|---|---|---|
| Page | Page (page-visit-history) | Visit history |

## Click-through flow

```mermaid
flowchart LR
  A["Sign in"] --> B["Home"]
  B --> C["Tree list"]
  C --> D["Tree view"]
  D --> E["Field desk"]
```
