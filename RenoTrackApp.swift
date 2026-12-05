import SwiftUI
import SwiftData
import Charts
import UniformTypeIdentifiers

@Model final class Project {
    var name: String
    var address: String
    var budget: Double
    var status: String
    @Relationship(deleteRule: .cascade, inverse: \Expense.project) var expenses: [Expense] = []
    init(name: String, address: String, budget: Double, status: String = "Planned") {
        self.name = name; self.address = address; self.budget = budget; self.status = status
    }
    var spent: Double { expenses.reduce(0) { $0 + $1.amount } }
}
@Model final class Expense {
    var name: String
    var amount: Double
    var category: String
    var date: Date
    var project: Project?
    init(name: String, amount: Double, category: String, date: Date, project: Project?) {
        self.name = name; self.amount = amount; self.category = category; self.date = date; self.project = project
    }
}
let categories = ["Materials", "Labor", "Permits", "Equipment", "Other"]
let statuses = ["Planned", "In progress", "Completed"]
func usd(_ n: Double) -> String { n.formatted(.currency(code: "USD")) }
func validAmount(_ s: String) -> Double? { guard let n = Double(s), n.isFinite, n > 0, n <= 1_000_000_000 else { return nil }; return (n * 100).rounded() / 100 > 0 ? (n * 100).rounded() / 100 : nil }

@main struct RenoTrackApp: App {
    private let result: Result<ModelContainer, Error> = Result { try ModelContainer(for: Project.self, Expense.self) }
    var body: some Scene {
        WindowGroup {
            switch result {
            case .success(let container): RootView().modelContainer(container)
            case .failure(let error): ContentUnavailableView("Storage unavailable", systemImage: "externaldrive.badge.exclamationmark", description: Text(error.localizedDescription))
            }
        }
    }
}
struct RootView: View {
    @AppStorage("darkMode") private var dark = false
    var body: some View {
        TabView {
            NavigationStack { Dashboard() }.tabItem { Label("Home", systemImage: "house") }
            NavigationStack { ProjectsView() }.tabItem { Label("Projects", systemImage: "hammer") }
            NavigationStack { ExpensesView() }.tabItem { Label("Expenses", systemImage: "receipt") }
            NavigationStack { ReportsView() }.tabItem { Label("Reports", systemImage: "chart.bar") }
            NavigationStack { SettingsView() }.tabItem { Label("Settings", systemImage: "gear") }
        }.tint(.teal).preferredColorScheme(dark ? .dark : nil)
    }
}
struct BudgetCard: View {
    let budget: Double
    let spent: Double
    @AppStorage("warnings") private var warnings = true
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Renovation budget").font(.subheadline)
            Text(usd(budget)).font(.largeTitle.bold())
            ProgressView(value: budget > 0 ? min(spent / budget, 1) : 0).tint(.mint)
            HStack { VStack(alignment: .leading) { Text("Spent"); Text(usd(spent)).bold() }; Spacer(); VStack(alignment: .trailing) { Text("Remaining"); Text(usd(budget-spent)).bold() } }
            if warnings && budget > 0 && spent >= budget * 0.9 { Label(spent > budget ? "Over budget" : "Budget limit approaching", systemImage: "exclamationmark.triangle.fill").foregroundStyle(.yellow) }
        }.padding(20).foregroundStyle(.white).background(Color(red: 0.06, green: 0.23, blue: 0.32), in: RoundedRectangle(cornerRadius: 20))
    }
}
struct Dashboard: View {
    @Query private var projects: [Project]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Your renovation overview").foregroundStyle(.secondary)
                BudgetCard(budget: projects.reduce(0) {$0+$1.budget}, spent: projects.reduce(0) {$0+$1.spent})
                HStack { Label("\(projects.count) projects", systemImage: "house"); Spacer(); Label("\(projects.filter {$0.status == "Completed"}.count) completed", systemImage: "checkmark.circle") }.font(.subheadline)
                Text("Your projects").font(.title2.bold())
                if projects.isEmpty { ContentUnavailableView("No projects yet", systemImage: "hammer", description: Text("Open Projects to create your first renovation.")) }
                ForEach(projects) { p in NavigationLink { ProjectDetail(project: p) } label: { ProjectRow(project: p) }.buttonStyle(.plain) }
            }.padding()
        }.navigationTitle("RenoTrack")
    }
}
struct ProjectRow: View {
    let project: Project
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack { Text(project.name).font(.headline); Spacer(); Text(project.status).font(.caption).foregroundStyle(.secondary) }
            Text(project.address).font(.subheadline).foregroundStyle(.secondary)
            ProgressView(value: project.budget > 0 ? min(project.spent/project.budget,1) : 0).tint(project.spent > project.budget ? .red : .teal)
            Text("\(usd(project.spent)) / \(usd(project.budget))").font(.caption)
        }.padding(12).background(.quaternary, in: RoundedRectangle(cornerRadius: 12))
    }
}
struct ProjectsView: View {
    @Query(sort: \Project.name) private var projects: [Project]
    @State private var search = ""
    @State private var filter = "All"
    @State private var adding = false
    var visible: [Project] { projects.filter { (filter == "All" || $0.status == filter) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || $0.address.localizedCaseInsensitiveContains(search)) } }
    var body: some View {
        List {
            Picker("Status", selection: $filter) { ForEach(["All"] + statuses, id: \.self) { Text($0) } }
            if visible.isEmpty { ContentUnavailableView("No matching projects", systemImage: "magnifyingglass", description: Text("Add a project or change your filters.")) }
            ForEach(visible) { p in NavigationLink { ProjectDetail(project: p) } label: { ProjectRow(project: p) } }
        }.navigationTitle("Projects").searchable(text: $search).toolbar { Button { adding = true } label: { Label("Add project", systemImage: "plus") } }.sheet(isPresented: $adding) { ProjectEditor() }
    }
}
struct ProjectDetail: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let project: Project
    @State private var editing = false
    @State private var adding = false
    @State private var deleting = false
    @State private var error: String?
    var body: some View {
        List {
            Section { Text(project.address); Text(project.status); BudgetCard(budget: project.budget, spent: project.spent) }
            Section("Expenses") {
                Button { adding = true } label: { Label("Add expense", systemImage: "plus.circle") }
                if project.expenses.isEmpty { Text("No expenses recorded.").foregroundStyle(.secondary) }
                ForEach(project.expenses.sorted {$0.date > $1.date}) { e in NavigationLink { ExpenseDetail(expense: e) } label: { ExpenseRow(expense: e) } }
            }
            Button("Delete project", role: .destructive) { deleting = true }
        }.navigationTitle(project.name).toolbar { Button("Edit") { editing = true } }
        .sheet(isPresented: $editing) { ProjectEditor(project: project) }.sheet(isPresented: $adding) { ExpenseEditor(initialProject: project) }
        .confirmationDialog("Delete project and all its expenses?", isPresented: $deleting, titleVisibility: .visible) { Button("Delete", role: .destructive) { context.delete(project); do { try context.save(); dismiss() } catch { context.rollback(); self.error = error.localizedDescription } } }
        .alert("Unable to save", isPresented: Binding(get: {error != nil}, set: {if !$0 {error = nil}})) { Button("OK") {error = nil} } message: {Text(error ?? "")}
    }
}
struct ProjectEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    var project: Project? = nil
    @State private var name = ""
    @State private var address = ""
    @State private var budget = ""
    @State private var status = "Planned"
    @State private var error: String?
    var body: some View {
        NavigationStack { Form {
            TextField("Project name", text: $name); TextField("Property address", text: $address); TextField("Budget (USD)", text: $budget).keyboardType(.decimalPad)
            Picker("Status", selection: $status) { ForEach(statuses, id: \.self) {Text($0)} }
            if let error { Text(error).foregroundStyle(.red) }
        }.navigationTitle(project == nil ? "New project" : "Edit project").toolbar { ToolbarItem(placement: .cancellationAction) {Button("Cancel") {dismiss()}}; ToolbarItem(placement: .confirmationAction) {Button("Save", action: save)} } }
        .onAppear { if let p = project {name=p.name; address=p.address; budget=String(p.budget); status=p.status} }
    }
    func save() {
        let n=name.trimmingCharacters(in: .whitespacesAndNewlines), a=address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !n.isEmpty, !a.isEmpty, let b=validAmount(budget) else {error="Enter a name, address and positive budget."; return}
        if let p=project {p.name=n; p.address=a; p.budget=b; p.status=status} else {context.insert(Project(name:n,address:a,budget:b,status:status))}
        do {try context.save(); dismiss()} catch {context.rollback(); self.error=error.localizedDescription}
    }
}
struct ExpenseRow: View {
    let expense: Expense
    var body: some View { HStack { VStack(alignment: .leading) {Text(expense.name).font(.headline); Text("\(expense.category) • \(expense.project?.name ?? "Unassigned")").font(.caption).foregroundStyle(.secondary); Text(expense.date, style: .date).font(.caption2)}; Spacer(); Text(usd(expense.amount)).bold() } }
}
struct ExpensesView: View {
    @Query(sort: \Expense.date, order: .reverse) private var expenses: [Expense]
    @Query private var projects: [Project]
    @State private var search = ""
    @State private var category = "All"
    @State private var adding = false
    var visible: [Expense] {expenses.filter { (category == "All" || $0.category == category) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) || ($0.project?.name.localizedCaseInsensitiveContains(search) ?? false)) }}
    var body: some View { List {
        Picker("Category", selection: $category) {ForEach(["All"]+categories,id: \.self){Text($0)}}
        if visible.isEmpty {ContentUnavailableView("No matching expenses", systemImage: "receipt", description: Text(projects.isEmpty ? "Create a project first." : "Add an expense or change filters."))}
        ForEach(visible) {e in NavigationLink {ExpenseDetail(expense:e)} label: {ExpenseRow(expense:e)}}
    }.navigationTitle("Expenses").searchable(text:$search).toolbar {Button {adding=true} label: {Label("Add expense",systemImage:"plus")}.disabled(projects.isEmpty)}.sheet(isPresented:$adding){ExpenseEditor()} }
}
struct ExpenseDetail: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    let expense: Expense
    @State private var editing=false
    @State private var deleting=false
    @State private var error: String?
    var body: some View { List { ExpenseRow(expense:expense); Button("Delete expense",role:.destructive){deleting=true} }.navigationTitle("Expense details").toolbar {Button("Edit"){editing=true}}.sheet(isPresented:$editing){ExpenseEditor(expense:expense)}.confirmationDialog("Delete this expense?",isPresented:$deleting,titleVisibility:.visible){Button("Delete",role:.destructive){context.delete(expense); do {try context.save(); dismiss()} catch {context.rollback(); self.error=error.localizedDescription}}}.alert("Unable to save",isPresented:Binding(get:{error != nil},set:{if !$0 {error=nil}})){Button("OK"){error=nil}} message:{Text(error ?? "")} }
}
struct ExpenseEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Project.name) private var projects: [Project]
    var expense: Expense? = nil
    var initialProject: Project? = nil
    @State private var selected: PersistentIdentifier?
    @State private var name=""
    @State private var amount=""
    @State private var category="Materials"
    @State private var date=Date()
    @State private var error: String?
    var body: some View { NavigationStack {Form {
        Picker("Project",selection:$selected){Text("Select project").tag(nil as PersistentIdentifier?); ForEach(projects){p in Text(p.name).tag(Optional(p.persistentModelID))}}
        TextField("Description",text:$name); TextField("Amount (USD)",text:$amount).keyboardType(.decimalPad)
        Picker("Category",selection:$category){ForEach(categories,id:\.self){Text($0)}}; DatePicker("Date",selection:$date,displayedComponents:.date)
        if let error {Text(error).foregroundStyle(.red)}
    }.navigationTitle(expense == nil ? "New expense" : "Edit expense").toolbar {ToolbarItem(placement:.cancellationAction){Button("Cancel"){dismiss()}}; ToolbarItem(placement:.confirmationAction){Button("Save",action:save)}}}.onAppear {selected=(expense?.project ?? initialProject ?? projects.first)?.persistentModelID; if let e=expense {name=e.name; amount=String(e.amount); category=e.category; date=e.date}} }
    func save(){let n=name.trimmingCharacters(in:.whitespacesAndNewlines); guard !n.isEmpty,let a=validAmount(amount),let p=projects.first(where:{$0.persistentModelID == selected}) else {error="Select a project and enter a description and positive amount.";return}; if let e=expense {e.name=n;e.amount=a;e.category=category;e.date=date;e.project=p} else {context.insert(Expense(name:n,amount:a,category:category,date:date,project:p))}; do {try context.save();dismiss()} catch {context.rollback();self.error=error.localizedDescription}}
}
struct ReportsView: View {
    @Query private var expenses: [Expense]
    @Query private var projects: [Project]
    @State private var selected: PersistentIdentifier?
    var filtered: [Expense] {expenses.filter {selected == nil || $0.project?.persistentModelID == selected}}
    var body: some View { ScrollView {VStack(alignment:.leading,spacing:20){
        Picker("Property",selection:$selected){Text("All projects").tag(nil as PersistentIdentifier?);ForEach(projects){p in Text(p.name).tag(Optional(p.persistentModelID))}}
        Text("Total spending").foregroundStyle(.secondary);Text(usd(filtered.reduce(0){$0+$1.amount})).font(.largeTitle.bold())
        if filtered.isEmpty {ContentUnavailableView("No spending yet",systemImage:"chart.bar",description:Text("Record expenses to see a breakdown."))} else {
            Chart(categories,id:\.self){c in BarMark(x:.value("Category",c),y:.value("Amount",filtered.filter{$0.category == c}.reduce(0){$0+$1.amount})).foregroundStyle(by:.value("Category",c))}.frame(height:240).chartLegend(.hidden)
            ForEach(categories,id:\.self){c in HStack{Text(c);Spacer();Text(usd(filtered.filter{$0.category == c}.reduce(0){$0+$1.amount}))}}
        }
    }.padding()}.navigationTitle("Reports") }
}
struct CSVDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.commaSeparatedText] }
    var text: String
    init(text:String){self.text=text}
    init(configuration: ReadConfiguration) throws {text=String(decoding:configuration.file.regularFileContents ?? Data(),as:UTF8.self)}
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {FileWrapper(regularFileWithContents:Data(text.utf8))}
}
struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query private var projects: [Project]
    @Query private var expenses: [Expense]
    @AppStorage("darkMode") private var dark=false
    @AppStorage("warnings") private var warnings=true
    @State private var exporting=false
    @State private var document=CSVDocument(text:"")
    @State private var message: String?
    var body: some View {Form {
        Section("Preferences"){Toggle("Dark mode",isOn:$dark);Toggle("Budget warnings",isOn:$warnings)}
        Section("Data"){Button("Load fictional sample data",action:seed).disabled(!projects.isEmpty);Button("Export expenses (CSV)"){document=CSVDocument(text:csv());exporting=true}.disabled(expenses.isEmpty)}
        Section("About"){Text("RenoTrack 1.0");Text("Mobile Applications Development 2");Text("All records are stored locally on this device.")}
    }.navigationTitle("Settings").fileExporter(isPresented:$exporting,document:document,contentType:.commaSeparatedText,defaultFilename:"RenoTrack-Expenses"){result in switch result {case .success: message="Expenses exported.";case .failure(let error):message=error.localizedDescription}}.alert("RenoTrack",isPresented:Binding(get:{message != nil},set:{if !$0 {message=nil}})){Button("OK"){message=nil}} message:{Text(message ?? "")} }
    func seed(){let p=Project(name:"Maple House",address:"100 Example Lane",budget:30000,status:"In progress");let q=Project(name:"Oak Cottage",address:"200 Sample Avenue",budget:20000,status:"Planned");context.insert(p);context.insert(q);context.insert(Expense(name:"Cabinets",amount:4500,category:"Materials",date:Date(),project:p));context.insert(Expense(name:"Painting",amount:2500,category:"Labor",date:Date(),project:p));context.insert(Expense(name:"Permit",amount:500,category:"Permits",date:Date(),project:q));do{try context.save();message="Sample projects added."}catch{context.rollback();message=error.localizedDescription}}
    func csv()->String {func quote(_ s:String)->String {let safe = ["=","+","-","@","\t","\r"].contains(String(s.prefix(1))) ? "'"+s : s;return "\""+safe.replacingOccurrences(of:"\"",with:"\"\"")+"\""};return "Project,Description,Category,Amount,Date\n"+expenses.map{e in [quote(e.project?.name ?? ""),quote(e.name),quote(e.category),String(format:"%.2f",e.amount),quote(e.date.ISO8601Format())].joined(separator:",")}.joined(separator:"\n")}
}
