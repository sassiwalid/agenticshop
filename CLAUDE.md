# AgenticShop

One Swift package, with one library per feature under Packages/.
Package.swift is the source of truth for modules and their dependencies.

## Commands
- Build: swift build
- Test everything: swift test
- Test one module: swift test --filter CatalogTests

## Conventions
- Amounts use Money, built on Decimal. Never use Double for a price.
- Public types must be Sendable.
- Tests use Swift Testing (@Test, #expect), not XCTest.

## Before changing code
- Feature specifications live in Documentation/Features/. Read the relevant specification before changing a feature.
- Do not add dependencies between modules without asking first.

## Done means
- Run the relevant tests and report their results.
- Do not modify files outside the requested module unless the task requires it. Explain any cross-module changes.
