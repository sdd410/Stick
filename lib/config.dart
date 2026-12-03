/// Test builds pass `--dart-define=ALL_PRO=true`: everyone is a tester.
const bool allProBuild = bool.fromEnvironment('ALL_PRO');

/// PostHog project token passed via `--dart-define=POSTHOG_KEY=...`.
const String posthogKey = String.fromEnvironment('POSTHOG_KEY');
