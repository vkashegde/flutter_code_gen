

Opinionated Dart CLI tool that generates real Clean Architecture feature scaffolding for Flutter apps.

### What it does

- **Feature-level generation**
  - `data / domain / presentation` folders
  - Repository interfaces + implementations
  - Use case classes
  - Entities + DTOs + basic mappers
  - Cubit-based presentation layer (Bloc-style API)
  - Test skeletons for use cases and Cubits

- **Config-driven**
  - YAML config (`clean_arch.yaml`)
  - Control feature/test roots and state management (Cubit/Bloc)

### Getting started

From this project root:

```bash
dart pub get
dart run bin/flutter_code_gen.dart --help
```

### Initialize a Flutter project for generation

Run the init command from inside your Flutter app root:

```bash
dart run flutter_code_gen init
```

This will:

- Create a `clean_arch.yaml` file with sensible defaults
- Ensure base folders exist:
  - `lib/core`
  - `lib/features`
  - `test/features`

You can tweak `clean_arch.yaml` to match your preferences.

### Generate a feature

Example (your Auth example):

```bash
dart run flutter_code_gen feature auth \
  -e User,Token \
  -u Login,Register
```

This will create a structure like:

- `lib/features/auth/data`
- `lib/features/auth/domain`
- `lib/features/auth/presentation`
- `test/features/auth/...`

With:

- Repository interface + implementation
- `Login` / `Register` use cases
- `User` / `Token` entities + DTOs
- `AuthCubit` + `AuthState`
- Test skeletons

### Notes

- The generator is intentionally **minimal but strongly opinionated** – it gives you a solid Clean Architecture skeleton without over-generating boilerplate.
- For now, templates use plain Dart classes; Freezed-based templates can be added on top later if desired.


