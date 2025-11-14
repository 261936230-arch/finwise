# Changelog

All notable changes to this project will be documented in this file.

## Unreleased

- Add OCR receipt scan confirmation dialog (user must accept/edit extracted amount) — `lib/screens/add_expense_screen.dart`.
- Move OCR amount extraction logic to a reusable helper `lib/utils/receipt_parser.dart` and add unit tests.
- Add GitHub Actions workflow to run `flutter test` on pull requests.
- Add `test/receipt_parser_test.dart` with basic extraction tests.
