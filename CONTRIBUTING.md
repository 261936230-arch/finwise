# Contributing to FinWise

Thanks for contributing to FinWise.

## Local setup

1. Fork the repository (if external) and clone it locally.
2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Configure Firebase for your environment:

   - Add `android/app/google-services.json`
   - If needed, regenerate Firebase options with:

     ```bash
     flutterfire configure
     ```

4. Run the app:

   ```bash
   flutter run
   ```

## Branching strategy

- Branch from `main`
- Use clear branch names, for example:
  - `feature/add-goal-progress-widget`
  - `fix/analytics-date-filter-bug`
  - `chore/update-dependencies`

## Coding standards

- Follow existing folder/module boundaries
- Keep changes focused to the requested feature or fix
- Avoid unrelated refactors in the same PR
- Prefer descriptive naming and small, testable units

## Pre-PR checklist

Before opening a pull request, run:

```bash
flutter analyze
flutter test
```

Also ensure:

- The app runs locally for affected flows
- New behavior is covered by tests where practical
- Documentation is updated if setup/behavior changed

## Pull request expectations

- Use a clear title and summary
- Describe what changed and why
- Include manual verification steps
- Attach screenshots/GIFs for UI changes

## Commit guidance

- Keep commits atomic
- Use informative commit messages
- Example format:
  - `feat: add monthly spending summary chart`
  - `fix: handle null receipt timestamp in history`
  - `docs: update firebase setup instructions`

## Security and secrets

- Never commit private keys, API secrets, or local credentials
- Keep environment-specific files out of version control
- Use project-level templates and docs for required local config