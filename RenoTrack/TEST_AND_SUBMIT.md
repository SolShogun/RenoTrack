# Test and submit

## Manual acceptance checks (not yet executed)
1. Launch on an iOS 17+ simulator. Empty dashboard should show zero totals and a helpful message.
2. Settings > Load fictional sample data. Expect $50,000 budget, $7,500 spent, $42,500 remaining.
3. Projects > +. Create Demo House, 123 Example Street, $10,000, In progress. Try saving blank fields first: expect validation.
4. Open Demo House > Add expense. Enter Flooring, $2,000, Materials. Expect $8,000 remaining for that property.
5. Edit Flooring to $2,500. Expect $7,500 remaining. Reports filtered to Demo House should show $2,500 Materials.
6. Search for Demo House; filter status. Search for Flooring and filter Materials in Expenses.
7. Edit project budget to $2,000. Expect over-budget warning. Toggle warnings in Settings.
8. Stop and rerun the app without uninstalling. Verify records remain.
9. Export CSV via Settings and inspect the saved file. Toggle dark mode.
10. Delete Flooring and verify totals update. Delete Demo House and confirm. Verify project and associated expenses are removed (add another expense before deleting to test cascade).

## GitHub
Create a new repository named RenoTrack on github.com. Extract the ZIP and open the RenoTrack folder in Terminal. Run the commands below, replacing YOUR_USERNAME with your GitHub username. Authenticate when prompted.

```sh
git init
git add .
git commit -m "Initial RenoTrack final project"
git branch -M main
git remote add origin https://github.com/YOUR_USERNAME/RenoTrack.git
git push -u origin main
```
Submit the actual repository URL after verifying the files appear. Do not submit a placeholder URL.

## Demo video (3–4 minutes)
- 0:00 Introduce the app and explain the problem.
- 0:20 Show dashboard and sample data.
- 0:45 Create Demo House and show validation.
- 1:15 Add Flooring and edit its amount.
- 1:50 Search/filter and open reports; explain totals.
- 2:20 Show budget warning, settings and CSV export.
- 2:50 Stop and relaunch to demonstrate persistence.
- 3:15 Delete an expense and explain updated totals.
Record the simulator using macOS Shift-Command-5 (select the simulator window area); enable microphone in Options if narrating. Save the recording and submit according to course instructions.
