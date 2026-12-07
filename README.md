# Virunga Field Data Collection App

An offline-first Android application for collecting agricultural field data and supporting farm-level traceability for the Virunga Foundation.

## Overview

The Virunga Field Data Collection App is being developed to help field agents collect and manage agricultural data in areas with limited or unreliable internet connectivity.

The application is intended to support the registration of farmers and households, the mapping of agricultural fields, and the collection of related field information. By allowing agents to work offline and synchronize their records when connectivity becomes available, the app aims to make field data collection more reliable and accessible.

This project is being developed as part of Oregon State University's CS461 capstone course in collaboration with the Virunga Foundation.

## Features

The following features describe the project's intended functionality. Not all features are implemented yet.

### Core Features

- **Offline data collection:** Register and manage field records without an active internet connection.
- **Farmer and household registration:** Collect information about farmers, household members, and associated homes.
- **Field mapping:** Record agricultural field boundaries and access paths using device GPS.
- **Geometry validation:** Check field boundaries for issues such as unclosed shapes, self-intersections, and overlaps.
- **Area calculation:** Calculate field areas from recorded geographic boundaries.
- **Data synchronization:** Upload locally collected records to a central database when connectivity is available.
- **Record history and conflict handling:** Preserve record versions and identify conflicting updates rather than silently overwriting data.

### Additional Planned Features

- Data-driven forms that can be updated without rebuilding the application.
- Offline map support.
- External Bluetooth GPS receiver support.
- Field visits and tree inventory collection.
- Investigation of geofencing to support field verification.

A web-based supervisor interface is a potential stretch goal and is not a dependency of the mobile application.

## Technology Stack

| Component | Planned Technology |
| :---- | :---- |
| Mobile application | Flutter / Dart |
| Local database | SQLite with Drift |
| Local database encryption | SQLite3 Multiple Ciphers |
| Encryption key storage | flutter\_secure\_storage |
| File encryption | `cryptography` package |
| Local geographic data | Well-Known Binary (WKB) |
| Backend API | Python / FastAPI |
| Cloud database | PostgreSQL / PostGIS |
| Geographic API format | GeoJSON |
| Cloud infrastructure | AWS |
| Geometry checks | dart\_jts |
| Mapping | `flutter_map` with offline map support |
| Location | Geolocator, plus NMEA external receiver support |
| Background synchronization | Workmanager |
| CI | GitHub Actions |

The application is designed around an offline-first architecture. Data is stored locally on the device and synchronized with the backend when a connection is available.

For more information about the architecture, data model, synchronization approach, and technical decisions, see [`docs/DESIGN.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/DESIGN.md).

## Documentation

| Document | Contents |
| :---- | :---- |
| [`docs/DESIGN.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/DESIGN.md) | Architecture, tech stack, data, synchronization, security, open decisions |
| [`docs/REQUIREMENTS.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/REQUIREMENTS.md) | Functional and non-functional requirements, constraints, open questions |
| [`docs/RISK.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/RISK.md) | Risk register and what we are waiting on |
| [`docs/CONTRIBUTING.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/CONTRIBUTING.md) | Workflow, Definition of Done, CI/CD, release process |
| [`docs/AGENTS.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/AGENTS.md) | Rules for AI-assisted work and the confidentiality boundary |

## Getting Started

### Prerequisites

To build and run the mobile application, you will need:

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.47.9 (the exact version CI uses, pinned in `app/pubspec.yaml`); it includes Dart `^3.13.7`
- [Android Studio](https://developer.android.com/studio), including the Android SDK
- An Android emulator or physical Android device
- Git

Verify your Flutter installation:

```sh
flutter doctor
```

### Installation

1. Clone the repository:

```sh
git clone https://github.com/VirungaPark/vCollect
```

Navigate to the Flutter project:

```sh
cd vCollect/app
```

Install the project dependencies:

```sh
flutter pub get
```

2. Connect an Android device or start an emulator.
3. Run the application:

```sh
flutter run
```

> **Note:** The application is currently under development. Setup instructions and configuration requirements may change as the project progresses. Backend services may require additional configuration as they are introduced.

## Usage

The intended field-agent workflow is:

1. Open the application and access the field data collection workflow.
2. Search for an existing farmer or household before creating a new record.
3. Register or update the relevant farmer and household information.
4. Record the agricultural field boundary and, where applicable, its access path.
5. Review the collected geographic data and resolve any validation issues.
6. Save the record locally.
7. Synchronize collected records with the central backend when an internet connection is available.

The application is being designed to retain locally collected data until the server confirms successful receipt.

## Project Structure

The repository's structure will evolve as development progresses. The main areas of the project are expected to include:

| Directory | Purpose |
| :---- | :---- |
| app/ | Flutter application (Android) |
| app/lib/ | Application source code |
| app/lib/features/ | One folder per screen or flow (see Screens below) |
| app/lib/navigation/ | App shell with the bottom navigation bar |
| app/lib/widgets/ | Widgets shared between screens |
| app/lib/theme/ | Colors, spacing and button styles from the Virunga mood board |
| app/lib/strings.dart | Every user-facing string, kept in one file until localization is set up |
| app/assets/map/ | Synthetic sample map and fields for the Map screen |
| app/test/ | Automated tests |
| app/test/helpers/ | Shared test setup and the tap-target accessibility check |
| docs/ | Project documentation and technical design |
| .github/workflows/ | CI workflows |
| .github/actions/ | Shared CI setup steps |
| .github/ISSUE\_TEMPLATE/ | Bug, feature, documentation, and spike issue templates |
| .run/ | Shared Android Studio run configuration |
| tool/ | Developer scripts, such as the sample map generator |

### Screens

Map and Settings are built. Every other screen is a blank placeholder (a title and a one-line description) that you can reach through the app's navigation. To build one, replace the `PlaceholderBody` in its file and add tests next to the existing ones in `app/test/`.

| Screen | How to reach it | File |
| :---- | :---- | :---- |
| Home | Bottom nav | `features/home/home_screen.dart` |
| Search | Bottom nav | `features/search/search_screen.dart` |
| Farmer file | Search, then *Open a farmer file* | `features/search/farmer_file_screen.dart` |
| Map (built, see below) | Bottom nav | `features/map/map_screen.dart` |
| Send to office | Bottom nav (*Send*) | `features/sync/send_to_office_screen.dart` |
| Settings (built, see below; holds Language) | Gear at the top of Home | `features/settings/settings_screen.dart` |
| Registration flow: Find the farmer, ID card, Field walk, Summary & signature | *New farmer* on Home | `features/registration/` |

The registration steps open full screen without the bottom nav. Their order and the step indicator (step names in tooltips) are defined in `features/registration/registration_step.dart`.

### Map screen

The Map tab shows the agent's position and their fields on an offline map (Issue #13). Layers is a placeholder for a later issue. Go to shows the whole campaign map until it has real destinations, so an agent who panned away always has one tap back. The layout follows App Demo 2's field walk screen, with colors and shapes from the Virunga mood board.

| File in `app/lib/features/map/` | Role |
| :---- | :---- |
| `map_screen.dart` | The screen: map, location card, zoom buttons and bottom controls |
| `map_services.dart` | `MapServices`: where positions, the basemap and fields come from. `VCollectApp` provides it, and tests swap in fakes (`test/helpers/fake_map_services.dart`) |
| `position_source.dart` | Location access and positions from the phone's GPS. An external receiver can implement the same interface later |
| `basemap_source.dart` | Opens an MBTiles file. If the file can't be opened, the map shows a plain background instead of failing |
| `data/sample_field.dart` | Reads field outlines from GeoJSON |
| `map_geometry.dart` | The starting view, the campaign area Go to returns to, the pan limit, the cover past the map's edge, and where field labels go and how far they shrink to stay inside their field |
| `widgets/` | The position marker, zoom buttons, bottom controls and map messages |

The location prompt appears the first time the Map tab opens, not at launch, and the GPS turns off while another tab is open.

**Sample data.** `app/assets/map/sample.mbtiles` and `sample_fields.geojson` are synthetic. They show no real place: plain tiles and two regular shapes around 0°N 0°E. To change the tiles, edit and rerun the generator from the repository root. It needs only Python's standard library and gives the same file on every run:

```sh
python tool/generate_sample_mbtiles.py
```

**Swapping the map file.** Any raster MBTiles file (PNG, JPEG or WebP tiles) works:

1. Put the file in `app/assets/map/`.
2. Point `MbTilesBasemapSource(asset: ...)` at it in `MapServices.real`.

The zoom limits come from the file's `minzoom` and `maxzoom` metadata (14 and 18 in the sample, so zoomed all the way out the 2 km map still takes half the screen), and the campaign area comes from its `bounds`. Without `bounds`, the app uses the area around the fields instead. Real campaign maps will be downloaded rather than bundled (FR-6), so this asset is for development only. Never commit real field boundaries or coordinates.

### Settings screen

Settings is split into General, Storage, Account and Misc. sections. Language opens a sub-screen (English, French, Swahili). Switch and language values are held in widget state only and are not persisted yet, and most other rows show a "not ready yet" snackbar.

| File in `app/lib/features/settings/` | Role |
| :---- | :---- |
| `settings_screen.dart` | The screen and its four sections |
| `settings_section.dart` | Section header, tiles and divider |
| `languages_screen.dart` | Language picker, returns the choice to Settings |

## Data and Security

Because the application handles potentially sensitive farmer and household information, data protection is an important design consideration.

Planned security measures include:

- Encrypted local database storage.
- Secure storage of encryption keys using platform-provided facilities.
- Encrypted attachment storage.
- HTTPS communication with backend services.
- Role- and geographic-zone-based access controls.
- Record versioning and conflict handling during synchronization.

**Development and testing must use synthetic data only. Do not commit real farmer information, photographs, credentials, API keys, or other sensitive information to this repository.**

## Development and Testing

The project uses GitHub Actions for continuous integration. Pull requests into `main` that change `app/` or the CI configuration run all of these checks; other pull requests run only the secret scan:

- Formatting and static analysis (`dart format`, `flutter analyze`).
- Unit and widget tests.
- A debug Android APK build (arm64), downloadable from the run's summary page for 7 days.
- A dependency license check. Only MIT, BSD-2-Clause, BSD-3-Clause, Apache-2.0, ISC and Zlib are allowed, so check a package's license before adding it.
- A secret scan of the full git history.

Dependabot opens weekly pull requests for package and GitHub Actions updates.

Run the same checks locally from `app/`:

```sh
dart format --set-exit-if-changed .
flutter analyze
flutter test
```

## Contributing

This project is being developed collaboratively as part of a university capstone project. See [`docs/CONTRIBUTING.md`](https://github.com/VirungaPark/vCollect/blob/main/docs/CONTRIBUTING.md) for the full workflow.

When contributing:

1. Check existing issues and project documentation before starting work.
2. Coordinate changes that affect shared interfaces, data models, or synchronization contracts with the team.
3. Keep changes focused and include tests where appropriate.
4. Ensure `dart format`, `flutter analyze` and `flutter test` pass before submitting a pull request.
5. Describe the purpose and impact of your changes in the pull request, and update the documentation in the same pull request.

For significant architectural changes, consult the team before implementation and document the resulting decisions.

## Project Status

*In active development.*

The initial development work focuses on establishing the Flutter application structure, development workflows, and core offline data collection functionality.

Features, dependencies, and implementation details are subject to change as requirements are refined with the project partner.

## Acknowledgments

Developed by an Oregon State University CS461 capstone team in collaboration with the **Virunga Foundation**.

The project supports the Foundation's agricultural traceability and field data collection efforts.

## License

A project license has not yet been selected. Licensing information will be added once it has been determined.

&nbsp;