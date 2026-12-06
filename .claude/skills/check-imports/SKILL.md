---
name: check-imports
description: Checks whether a Swift module imports only the dependencies declared in Package.swift. Use when reviewing module dependencies or after changing imports.
allowed-tools: Read, Grep, Glob
---

# Check the imports of a module

Check whether a Swift module imports only the dependencies declared for its targets in `Package.swift`.

This skill is read-only. It must report dependency violations without modifying any file.

## 1. Read the package manifest

1. Read `Package.swift`.
2. Locate the target corresponding to the requested module.
3. Record the dependencies declared for that target.
4. Locate its test target and record its dependencies separately.

Do not assume that the test target inherits the dependencies of the production target.

## 2. Inspect Swift imports

1. List all Swift files under:
   - `Packages/<Module>/Sources`
   - `Packages/<Module>/Tests`
2. Inspect each file and identify its `import` statements.
3. Keep production imports and test imports in separate groups.
4. Record the file path and line number for every import.

## 3. Classify imports

Ignore standard Apple and Swift modules that do not need to be declared as package target dependencies for this check, including:

- Foundation
- SwiftUI
- Testing
- XCTest
- CoreGraphics

Treat other imports as candidate package dependencies that must be checked against the corresponding target in `Package.swift`.

Do not assume that an imported module is a package dependency just because its name appears in an import statement.

## 4. Compare and report

1. Compare production imports with the dependencies declared by the production target.
2. Compare test imports with the dependencies declared by the test target.
3. Identify imports that are not declared in the corresponding target.
4. For each violation, report:
   - The imported module.
   - The file path.
   - The line number.
   - The target that is missing the dependency.
5. If no violations are found, report that all checked imports are covered by the declared dependencies.

If you cannot confidently map an imported module to a package dependency, report it as unresolved rather than declaring it a violation.

Do not modify `Package.swift` or any Swift file.