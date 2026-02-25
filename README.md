# FocusForge

Build your city. One focus session at a time.

FocusForge is a productivity app that turns focus sessions into a growing pixel-art city. Complete pomodoro timers, custom sessions, or deep work blocks to earn XP, unlock buildings, and watch your city come to life on an isometric grid.

## Features

- **Focus Timer** — Pomodoro (25/5 min cycles), custom duration (15-60 min), and deep work mode (60-120 min)
- **City Builder** — Earn buildings from sessions placed on a 12x12 isometric grid with day/night cycle and weather effects
- **Building Upgrades** — Spend XP to upgrade buildings through 5 levels, each with growing population
- **Quests** — Complete city-building objectives to earn bonus XP and reach milestones
- **Streaks** — Track daily focus habits with streak shields, fire/ice indicators, and milestones at 7/30/100 days
- **Analytics** — Weekly bar charts, session type breakdown, total stats, and full session history
- **Leaderboard** — Compare XP with other users
- **Friends** — Send/accept friend requests and view friends' stats
- **Offline-First** — All data saved locally via SQLite, synced to Supabase when online
- **Pixel Art UI** — Retro aesthetic with hand-crafted isometric sprites, pixel icons, and DotGothic16 font

## Screenshots

_Coming soon_

## Tech Stack

| Layer | Technology |
|-------|-----------|
| Framework | Flutter 3.x + Dart 3.9 |
| State Management | Riverpod 3.x (NotifierProvider pattern) |
| Local Database | Drift (SQLite) with code generation |
| Backend | Supabase (Auth + PostgreSQL + Row-Level Security) |
| Navigation | GoRouter |
| Icons | pixelarticons |
| Audio | audioplayers |
| Notifications | flutter_local_notifications |

## Architecture

Feature-first structure with `data/`, `domain/`, and `presentation/` layers per feature:

```
lib/
├── core/              # Constants, database, router, theme, utils
├── features/
│   ├── analytics/     # Stats, charts, session history
│   ├── auth/          # Login, signup, password reset
│   ├── city/          # Isometric grid, buildings, quests, weather, citizens
│   ├── friends/       # Friend requests, friend list
│   ├── home/          # Tab shell with bottom nav
│   ├── leaderboard/   # Global XP rankings
│   ├── settings/      # Profile, theme, sound, debug toggle
│   ├── streaks/       # Daily streak tracking, shields, milestones
│   └── timer/         # Pomodoro, custom, deep work timers
├── services/          # Notifications, sound, sprites, Supabase, sync
└── shared/            # Providers, widgets (bottom nav)
```

## Getting Started

### Prerequisites

- Flutter SDK >= 3.x (`flutter --version`)
- Dart >= 3.9

### Setup

```bash
# Clone the repo
git clone https://github.com/yourusername/focus_forge.git
cd focus_forge

# Install dependencies
flutter pub get

# Run code generation (Drift database)
dart run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
```

### Environment

The app uses Supabase for backend services. The anon key is bundled in the source (safe — Row-Level Security enforces access control). To use your own Supabase project, update `lib/core/constants/supabase_config.dart`.

### Database Migrations

Supabase SQL migrations live in `supabase/migrations/`:

| File | Description |
|------|-------------|
| `001_initial_schema.sql` | Users, sessions, cities, buildings, streaks |
| `002_building_upgrades.sql` | Building level and upgrade XP tracking |
| `003_city_quests.sql` | Quest progress and claim tracking |

## Tests

```bash
flutter test
```

168 tests covering timer state, analytics, city constants, building data, streaks, quests, milestones, citizen simulation, day/night cycle, weather, database migrations, and more.

## Assets

All sprites are procedurally generated via `dart run tool/generate_sprites.dart`:

- **Buildings** — 10 types (cottage, house, shop, bakery, park, library, factory, tower, temple, castle) as 32x48 isometric PNGs
- **Tiles** — Grass, cobblestone, sidewalk variants with light/dark themes
- **Decorations** — Trees, bushes, grass tufts
- **Infrastructure** — Benches, fences, lamp posts
- **Citizens** — 3 variants of tiny walking sprites

Sound effects generated via `dart run tool/generate_sounds.dart`.

## License

[MIT](LICENSE)
