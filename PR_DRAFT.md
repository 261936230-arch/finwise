# Draft PR: OCR confirmation + tests + CI

Summary
- Make OCR receipt scanning safer by showing a confirmation dialog where users can accept or edit the extracted total before it fills the Amount field.
- Move extraction logic into a reusable, unit-tested helper (`lib/utils/receipt_parser.dart`) and add tests (`test/receipt_parser_test.dart`).
- Add a minimal GitHub Actions workflow to run `flutter test` on PRs.

Files changed (high level)
- `lib/screens/add_expense_screen.dart` — show confirmation dialog and wire to parser
- `lib/utils/receipt_parser.dart` — extraction helper
- `test/receipt_parser_test.dart` — unit tests
- `CHANGELOG.md`, `.github/workflows/flutter_test.yml`, `PR_DRAFT.md`

Testing
- Run `flutter pub get` then `flutter test` locally.
- Manually: launch app, open Add Expense -> Scan Receipt -> confirm amount dialog appears and selecting "Use Amount" fills form.

Notes
- I created a local branch `feature/ocr-confirmation` and committed these changes (see branch to push and open PR).
- If you want I can push and open the draft PR for you (requires authentication); otherwise push the branch and open PR from your environment.
