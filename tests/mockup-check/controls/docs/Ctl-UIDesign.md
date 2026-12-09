# Ctl — UI Design

| | |
|---|---|
| App | Ctl |
| Kind | app |
| Size | Small |
| UI library | any |
| Theme | light |

## Design system

- **Shell:** a menu bar and a toolbar with one icon per menu option.

## Screens

### Screen: Alpha (`/alpha`)

**Mockup:** [mockups/a.html](mockups/a.html) · **Roles:** User · **BRD:** BRD-1

| Region | Control | Shows or binds |
|---|---|---|
| Board | DataTable (board-table) | five rows: the id, the title, the state |
| Prices | Card (prices-card) | prices read from the provider |

| Field | Type | Required | Validation |
|---|---|---|---|
| — | — | — | — |

**Dialogs opened here:** none

**States:** empty: — · loading: — · error: —

### Screen: Beta (`/beta`)

**Mockup:** [mockups/b.html](mockups/b.html) · **Roles:** User · **BRD:** BRD-2

| Region | Control | Shows or binds |
|---|---|---|
| Review | Card (review-checkin) | the week's counts |

| Field | Type | Required | Validation |
|---|---|---|---|
| — | — | — | — |

**Dialogs opened here:** none

**States:** empty: — · loading: — · error: —

## Mockup rules

| Rule | Screen | Target | Value | Why |
|---|---|---|---|---|
| calculated | Alpha | prices-card | — | prices are fetched from the provider on demand |
