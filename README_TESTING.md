Testing guide

## Test organization

Tests mirror the application feature structure:

- `test/features/auth/` - authentication use cases, provider state, and auth pages
- `test/features/patient/` - patient CRUD, search, and antecedent behavior
- `test/features/appointment/` - appointment use cases and provider state
- `test/features/waiting_room/` - waiting-room streams and patient-state transitions
- `test/features/profile/` - profile use cases and provider state
- `test/features/weather/` - weather loading, fallback, and error behavior
- `test/widget_test.dart` - app-level widget smoke and form validation
- `integration_test/` - user journeys across multiple widgets and providers

Keep unit tests in `domain/usecases/`, provider tests in `presentation/providers/`, and widget tests in `presentation/pages/`. Mock Firebase, HTTP, geolocation, file storage, and other platform services rather than making tests depend on external state.

## Commands

Run all tests:

```bash
flutter test
```

Run a single test file:

```bash
flutter test test/features/auth/domain/usecases/sign_in_with_email_test.dart
```

Run the auth integration flow on a connected device or emulator:

```bash
flutter test integration_test/auth_flow_test.dart
```

Generate coverage:

```bash
flutter test --coverage
# then use genhtml (linux/mac) to view
# genhtml coverage/lcov.info -o coverage/html
```

## Best practices:
- Mock external dependencies (Firebase, HTTP) with `mocktail`.
- Keep usecases pure and thoroughly unit-tested.
- Test provider state transitions (loading/success/error).
- Keep widget tests fast and focused.
- Use GH Actions to run tests on CI and upload coverage artifacts.
