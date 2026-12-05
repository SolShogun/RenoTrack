# RenoTrack – Property Renovation & Expense Manager

A native iOS final project for Mobile Applications Development 2. RenoTrack helps property owners organize renovation projects, track expenses and monitor budgets.

## Platform and setup
- SwiftUI, SwiftData, Swift Charts; iOS 17 or newer.
- macOS with Xcode 15 or newer and an installed iOS simulator.
- Open `RenoTrack.xcodeproj`, select the RenoTrack scheme and an iPhone simulator, and press Command-R. No API keys or external packages are required.
- For a physical device, select your signing team in Signing & Capabilities.

## Features
Five tabs: Home, Projects, Expenses, Reports and Settings. Create, edit and delete projects and expenses, search and filter records, monitor budget usage, view category charts, toggle dark mode and budget warnings, and export CSV. Settings can load fictional sample records into an empty database. Deleting a project also deletes its expenses after confirmation.

## Architecture and storage
Project and Expense are SwiftData models with a one-to-many relationship. SwiftUI @Query retrieves records, @State manages forms and filters, and @AppStorage persists preferences. Reusable BudgetCard, ProjectRow and ExpenseRow views display records. Forms validate required text and positive amounts; failed saves roll back and display errors. Local storage is synchronous, so no network loading state is necessary. All amounts are USD, rounded to cents at entry.

## Credits
Apple SwiftUI, SwiftData, Swift Charts and UniformTypeIdentifiers frameworks. Initial source and documentation generated with ChatGPT assistance; student should review, test, understand and adapt the code before submission, and follow course AI disclosure rules. Fictional sample data only.

## Verification status
Swift syntax parsed successfully in a Linux environment. Apple SDK compilation and simulator runtime testing have not been performed. See TEST_AND_SUBMIT.md for the required manual checks.
