.pragma library

// The modules of Yuvomi as the app shows them. A module either has its own
// page (page) or is a generic collection (collection): a list endpoint, the
// fields of its form and the routes that create, change and delete a row.
//
// Field types: text, multiline, number, integer, money (sent as is), cents
// (shown in units, sent as cents), date, time, datetime, bool, flag (0/1),
// color, enum (options), member, members, url, email, phone, password, json.
// decimal (a number sent as text with a dot, "12.50", for routes that want it so).
// Field options: required, defaultToday, defaultNow, defaultHoursAhead (n),
// example (a valid sample value, used by tools/apicheck.js),
// utc (a datetime sent as "YYYY-MM-DDTHH:MM:SSZ" and shown in local time).

function opt(values) {
    var r = []
    for (var i = 0; i < values.length; i++) {
        var v = values[i]
        r.push(typeof v === "string" ? { value: v, text: v.replace(/_/g, " ") } : v)
    }
    return r
}

var VISIBILITY = opt(["all", "assignees", "private"])
var VISIBILITY_SIMPLE = opt(["all", "private"])
// Visibility lists of the modules that use their own words.
var VIS_BUDGET = opt(["shared", "shared_amount", "private"])
var VIS_SHARED = opt(["shared", "private"])
var VIS_HEALTH = opt(["family", "private"])
var VIS_DOCUMENTS = opt(["family", "restricted", "private"])
// Split expenses: the older categories and the "how to split" choices.
var SPLIT_CATEGORIES = opt(["general", "groceries", "rent", "utilities", "baby", "pets", "school", "travel", "shopping", "subscriptions", "health", "home"])

var collections = {
    contacts: {
        title: "Contacts",
        list: "/api/v1/contacts",
        search: "q",
        create: "/api/v1/contacts",
        update: { method: "PUT", path: "/api/v1/contacts/{id}" },
        remove: "/api/v1/contacts/{id}",
        titleField: "name",
        subtitleFields: ["phone", "email", "category"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "phone", label: "Phone", type: "phone" },
            { key: "email", label: "E-mail", type: "email" },
            { key: "address", label: "Address", type: "multiline" },
            { key: "birthday", label: "Birthday", type: "date" },
            { key: "birthday_year_unknown", label: "Year of birth unknown", type: "bool" },
            { key: "category", label: "Category", type: "remoteEnum", source: "/api/v1/contacts/categories", valueField: "key", textField: "name" },
            { key: "notes", label: "Notes", type: "multiline" }
        ],
        children: [
            { title: "Contact categories", collection: "contactCategories", global: true }
        ]
    },
    contactCategories: {
        title: "Contact categories",
        list: "/api/v1/contacts/categories",
        create: "/api/v1/contacts/categories",
        update: { method: "PUT", path: "/api/v1/contacts/categories/{key}" },
        remove: "/api/v1/contacts/categories/{key}",
        idField: "key",
        titleField: "name",
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "color", label: "Colour", type: "enum", options: [
                { value: "var(--color-accent)", text: "accent" }, { value: "var(--color-success)", text: "green" },
                { value: "var(--color-warning)", text: "orange" }, { value: "var(--color-danger)", text: "red" },
                { value: "var(--module-budget)", text: "budget colour" }, { value: "var(--module-meals)", text: "meals colour" },
                { value: "var(--color-text-secondary)", text: "grey" } ] }
        ]
    },
    birthdays: {
        title: "Birthdays",
        list: "/api/v1/birthdays",
        create: "/api/v1/birthdays",
        update: { method: "PUT", path: "/api/v1/birthdays/{id}" },
        remove: "/api/v1/birthdays/{id}",
        titleField: "name",
        subtitleFields: ["next_date", "birth_date", "notes"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "birth_date", label: "Date of birth", type: "date", required: true },
            { key: "year_unknown", label: "Year unknown", type: "bool" },
            { key: "name_day", label: "Name day (MM-DD)", type: "text", example: "06-24" },
            { key: "notes", label: "Notes", type: "multiline" }
        ],
        extraViews: [
            { title: "Upcoming birthdays", path: "/api/v1/birthdays/upcoming" }
        ]
    },
    budget: {
        title: "Budget entries",
        list: "/api/v1/budget",
        period: "month",
        create: "/api/v1/budget",
        update: { method: "PUT", path: "/api/v1/budget/{id}" },
        remove: "/api/v1/budget/{id}",
        titleField: "title",
        subtitleFields: ["amount", "date", "category"],
        amountField: "amount",
        fields: [
            { key: "title", label: "Title", type: "text", required: true },
            { key: "amount", label: "Amount (negative for an expense)", type: "number", required: true },
            { key: "date", label: "Date", type: "date", required: true, defaultToday: true },
            { key: "category", label: "Category", type: "remoteEnum", source: "/api/v1/budget/categories", valueField: "key", textField: "name" },
            { key: "subcategory", label: "Subcategory (empty: the default)", type: "text", example: "" },
            { key: "account_id", label: "Account", type: "remoteEnum", source: "/api/v1/budget/accounts", valueField: "id", textField: "name" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_BUDGET },
            { key: "is_recurring", label: "Recurring", type: "bool" },
            { key: "recurrence_interval", label: "Repetition", type: "enum", options: opt(["weekly", "monthly", "yearly"]) },
            { key: "recurrence_interval_count", label: "Every how many (1 = each time)", type: "number" }
        ],
        itemActions: [
            { label: "Confirm entry", method: "PATCH", path: "/api/v1/budget/{id}/confirm", body: {} },
            { label: "Delete whole series", method: "DELETE", path: "/api/v1/budget/{id}/series", confirm: true }
        ],
        children: [
            { title: "Accounts", collection: "budgetAccounts", global: true },
            { title: "Categories", collection: "budgetCategories", global: true },
            { title: "Plans", collection: "budgetPlans", global: true },
            { title: "Loans", collection: "budgetLoans", global: true },
            { title: "Subscriptions", collection: "subscriptions", global: true },
            { title: "Transfers", collection: "budgetTransfers", global: true }
        ],
        extraViews: [
            { title: "Statistics", path: "/api/v1/budget/stats", period: "month" }
        ]
    },
    budgetAccounts: {
        title: "Accounts",
        list: "/api/v1/budget/accounts",
        create: "/api/v1/budget/accounts",
        update: { method: "PUT", path: "/api/v1/budget/accounts/{id}" },
        remove: "/api/v1/budget/accounts/{id}",
        titleField: "name",
        subtitleFields: ["balance", "type", "currency"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "type", label: "Type", type: "enum", options: opt(["checking", "savings", "cash", "credit", "investment", "other"]) },
            { key: "currency", label: "Currency (EUR, USD, ...)", type: "text", example: "EUR" },
            { key: "starting_balance", label: "Starting balance", type: "number" },
            { key: "credit_limit", label: "Credit limit", type: "number" },
            { key: "color", label: "Colour", type: "color" },
            { key: "archived", label: "Archived", type: "bool" }
        ]
    },
    budgetCategories: {
        title: "Budget categories",
        list: "/api/v1/budget/categories",
        create: "/api/v1/budget/categories",
        update: { method: "PUT", path: "/api/v1/budget/categories/{key}" },
        remove: "/api/v1/budget/categories/{key}",
        idField: "key",
        titleField: "name",
        subtitleFields: ["type"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "type", label: "Type", type: "enum", options: opt(["expense", "income"]) }
        ],
        children: [
            { title: "Subcategories", collection: "budgetSubcategories" }
        ]
    },
    budgetSubcategories: {
        title: "Subcategories",
        list: "/api/v1/budget/categories/{parent}/subcategories",
        create: "/api/v1/budget/categories/{parent}/subcategories",
        update: { method: "PUT", path: "/api/v1/budget/categories/{parent}/subcategories/{key}" },
        remove: "/api/v1/budget/categories/{parent}/subcategories/{key}",
        idField: "key",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true } ]
    },
    budgetPlans: {
        title: "Budget plans",
        list: "/api/v1/budget/plans",
        period: "month",
        update: { method: "PUT", path: "/api/v1/budget/plans/{category}" },
        remove: "/api/v1/budget/plans/{category}",
        idField: "category",
        titleField: "category",
        subtitleFields: ["amount"],
        fields: [ { key: "amount", label: "Planned amount", type: "number", required: true } ]
    },
    budgetLoans: {
        title: "Loans",
        list: "/api/v1/budget/loans",
        create: "/api/v1/budget/loans",
        update: { method: "PUT", path: "/api/v1/budget/loans/{id}" },
        remove: "/api/v1/budget/loans/{id}",
        titleField: "title",
        subtitleFields: ["borrower", "total_amount"],
        fields: [
            { key: "title", label: "Title", type: "text", required: true },
            { key: "borrower", label: "Borrower", type: "text" },
            { key: "total_amount", label: "Total amount", type: "number", required: true },
            { key: "installment_count", label: "Number of instalments", type: "integer" },
            { key: "direction", label: "Direction", type: "enum", options: opt(["lent", "borrowed"]) },
            { key: "start_month", label: "First month (YYYY-MM)", type: "text", example: "2026-01" },
            { key: "interest_mode", label: "Interest mode", type: "enum", options: opt(["none", "fixed", "variable", "fixed_then_variable"]) },
            { key: "account_id", label: "Account", type: "remoteEnum", source: "/api/v1/budget/accounts", valueField: "id", textField: "name" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_SHARED },
            { key: "notes", label: "Notes", type: "multiline" }
        ],
        itemActions: [
            { label: "Record a payment", method: "POST", path: "/api/v1/budget/loans/{id}/payments",
              fields: [ { key: "amount", label: "Amount", type: "number" }, { key: "paid_date", label: "Date", type: "date", defaultToday: true } ] }
        ]
    },
    budgetTransfers: {
        title: "Transfers",
        create: "/api/v1/budget/transfers",
        fields: [
            { key: "from_account_id", label: "From account", type: "remoteEnum", source: "/api/v1/budget/accounts", valueField: "id", textField: "name", required: true },
            { key: "to_account_id", label: "To account", type: "remoteEnum", source: "/api/v1/budget/accounts", valueField: "id", textField: "name", required: true },
            { key: "amount", label: "Amount", type: "number", required: true },
            { key: "date", label: "Date", type: "date", defaultToday: true },
            { key: "title", label: "Title", type: "text" }
        ]
    },
    subscriptions: {
        title: "Subscriptions",
        list: "/api/v1/budget/subscriptions",
        create: "/api/v1/budget/subscriptions",
        update: { method: "PUT", path: "/api/v1/budget/subscriptions/{id}" },
        remove: "/api/v1/budget/subscriptions/{id}",
        titleField: "name",
        subtitleFields: ["amount", "billing_cycle", "next_payment_date"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "amount", label: "Amount", type: "number", required: true },
            { key: "currency", label: "Currency (EUR, USD, ...)", type: "text", example: "EUR" },
            { key: "billing_cycle", label: "Billing cycle", type: "enum", options: opt(["weekly", "monthly", "quarterly", "yearly"]) },
            { key: "next_payment_date", label: "Next payment", type: "date" },
            { key: "website_url", label: "Website", type: "url" },
            { key: "reminder_enabled", label: "Remind me", type: "bool" },
            { key: "reminder_days", label: "Days before", type: "integer" },
            { key: "notes", label: "Notes", type: "multiline" }
        ]
    },
    pantry: {
        title: "Pantry",
        list: "/api/v1/pantry",
        listKey: "items",
        create: "/api/v1/pantry",
        update: { method: "PATCH", path: "/api/v1/pantry/{id}" },
        remove: "/api/v1/pantry/{id}",
        titleField: "name",
        subtitleFields: ["quantity", "unit", "expires_on", "location_name"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "quantity", label: "Quantity", type: "number" },
            { key: "unit", label: "Unit", type: "enum", options: opt(["pcs", "g", "kg", "ml", "l", "pkg", "can", "bottle", "jar", "bag"]) },
            { key: "min_quantity", label: "Minimum stock", type: "number" },
            { key: "expires_on", label: "Best before", type: "date" },
            { key: "location_id", label: "Location", type: "remoteEnum", source: "/api/v1/pantry/locations", valueField: "id", textField: "name" },
            { key: "category", label: "Category", type: "remoteEnum", source: "/api/v1/shopping/categories", valueField: "name", textField: "name" },
            { key: "notes", label: "Notes", type: "multiline" }
        ],
        children: [
            { title: "Storage locations", collection: "pantryLocations", global: true }
        ],
        listActions: [
            { label: "Take checked shopping items", method: "POST", path: "/api/v1/pantry/import-shopping",
              fields: [ { key: "list_id", label: "Shopping list", type: "remoteEnum", source: "/api/v1/shopping", valueField: "id", textField: "name" } ] }
        ]
    },
    pantryLocations: {
        title: "Storage locations",
        list: "/api/v1/pantry/locations",
        create: "/api/v1/pantry/locations",
        update: { method: "PUT", path: "/api/v1/pantry/locations/{id}" },
        remove: "/api/v1/pantry/locations/{id}",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true }, { key: "icon", label: "Icon", type: "text" } ]
    },
    inventory: {
        title: "Inventory",
        list: "/api/v1/inventory/items",
        search: "q",
        create: "/api/v1/inventory/items",
        detail: "/api/v1/inventory/items/{id}",
        update: { method: "PUT", path: "/api/v1/inventory/items/{id}" },
        remove: "/api/v1/inventory/items/{id}",
        titleField: "name",
        subtitleFields: ["brand", "model", "location_name", "status"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "brand", label: "Brand", type: "text" },
            { key: "model", label: "Model", type: "text" },
            { key: "serial_number", label: "Serial number", type: "text" },
            { key: "category", label: "Category", type: "remoteEnum", source: "/api/v1/inventory/categories", valueField: "key", textField: "name" },
            { key: "location_id", label: "Location", type: "remoteEnum", source: "/api/v1/inventory/locations", valueField: "id", textField: "name" },
            { key: "condition", label: "Condition", type: "enum", options: opt(["good", "new", "fair", "poor"]) },
            { key: "status", label: "Status", type: "enum", options: opt(["active", "sold", "disposed", "lost"]) },
            { key: "purchase_date", label: "Purchase date", type: "date" },
            { key: "purchase_price", label: "Purchase price", type: "number" },
            { key: "currency", label: "Currency", type: "text", example: "EUR" },
            { key: "vendor", label: "Vendor", type: "text" },
            { key: "warranty_months", label: "Warranty (months)", type: "integer" },
            { key: "notes", label: "Notes", type: "multiline" }
        ],
        children: [
            { title: "Service log", collection: "inventoryServiceLog" },
            { title: "History", view: "/api/v1/inventory/items/{id}/history" },
            { title: "Locations", collection: "inventoryLocations", global: true },
            { title: "Categories", collection: "inventoryCategories", global: true }
        ]
    },
    inventoryServiceLog: {
        title: "Service log",
        list: "/api/v1/inventory/items/{parent}/service-log",
        create: "/api/v1/inventory/items/{parent}/service-log",
        update: { method: "PUT", path: "/api/v1/inventory/items/{parent}/service-log/{id}" },
        remove: "/api/v1/inventory/items/{parent}/service-log/{id}",
        titleField: "label",
        subtitleFields: ["performed_on", "vendor", "note"],
        fields: [
            { key: "label", label: "What was done", type: "text", required: true },
            { key: "performed_on", label: "Date", type: "date", required: true, defaultToday: true },
            { key: "vendor", label: "Vendor", type: "text" },
            { key: "odometer", label: "Odometer", type: "integer" },
            { key: "note", label: "Notes", type: "multiline" }
        ]
    },
    inventoryLocations: {
        title: "Inventory locations",
        list: "/api/v1/inventory/locations",
        create: "/api/v1/inventory/locations",
        update: { method: "PUT", path: "/api/v1/inventory/locations/{id}" },
        remove: "/api/v1/inventory/locations/{id}",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true }, { key: "icon", label: "Icon", type: "text" } ]
    },
    inventoryCategories: {
        title: "Inventory categories",
        list: "/api/v1/inventory/categories",
        create: "/api/v1/inventory/categories",
        update: { method: "PUT", path: "/api/v1/inventory/categories/{key}" },
        remove: "/api/v1/inventory/categories/{key}",
        idField: "key",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true }, { key: "icon", label: "Icon", type: "text" } ]
    },
    waste: {
        title: "Waste collection",
        list: "/api/v1/waste/occurrences",
        period: "range",
        readOnly: true,
        titleField: "type_name",
        subtitleFields: ["date", "date_key", "note"],
        children: [
            { title: "Waste types", collection: "wasteTypes", global: true },
            { title: "Schedules", collection: "wasteSchedules", global: true },
            { title: "One-off pickups", collection: "wastePickups", global: true },
            { title: "Import sources", collection: "wasteSources", global: true }
        ],
        extraViews: [
            { title: "Next pickups", path: "/api/v1/waste/occurrences/next" }
        ]
    },
    wasteTypes: {
        title: "Waste types",
        list: "/api/v1/waste/types",
        create: "/api/v1/waste/types",
        update: { method: "PUT", path: "/api/v1/waste/types/{id}" },
        remove: "/api/v1/waste/types/{id}",
        titleField: "name",
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "icon", label: "Icon", type: "text" },
            { key: "color", label: "Colour", type: "color" }
        ]
    },
    wasteSchedules: {
        title: "Waste schedules",
        list: "/api/v1/waste/schedules",
        create: "/api/v1/waste/schedules",
        update: { method: "PUT", path: "/api/v1/waste/schedules/{id}" },
        remove: "/api/v1/waste/schedules/{id}",
        titleField: "recurrence_kind",
        subtitleFields: ["anchor_date", "interval"],
        fields: [
            { key: "type_id", label: "Waste type", type: "remoteEnum", source: "/api/v1/waste/types", valueField: "id", textField: "name", required: true },
            { key: "recurrence_kind", label: "Repeats", type: "enum", options: opt(["weekly", "monthly_fixed_day", "monthly_ordinal_weekday"]) },
            { key: "anchor_date", label: "First collection", type: "date", required: true },
            { key: "interval", label: "Every n weeks/months", type: "integer" },
            { key: "valid_until", label: "Until", type: "date" }
        ]
    },
    wastePickups: {
        title: "One-off pickups",
        list: "/api/v1/waste/pickups",
        create: "/api/v1/waste/pickups",
        update: { method: "PUT", path: "/api/v1/waste/pickups/{id}" },
        remove: "/api/v1/waste/pickups/{id}",
        titleField: "date",
        subtitleFields: ["note"],
        fields: [
            { key: "type_id", label: "Waste type", type: "remoteEnum", source: "/api/v1/waste/types", valueField: "id", textField: "name", required: true },
            { key: "date", label: "Date", type: "date", required: true },
            { key: "note", label: "Note", type: "text" }
        ]
    },
    wasteSources: {
        title: "Import sources",
        list: "/api/v1/waste/sources",
        create: "/api/v1/waste/sources",
        update: { method: "PUT", path: "/api/v1/waste/sources/{id}" },
        remove: "/api/v1/waste/sources/{id}",
        titleField: "name",
        subtitleFields: ["url", "last_success_at"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "url", label: "ICS address", type: "url" }
        ],
        itemActions: [ { label: "Refresh now", method: "POST", path: "/api/v1/waste/sources/{id}/refresh", body: {} } ]
    },
    rewards: {
        title: "Rewards",
        list: "/api/v1/rewards/catalog",
        create: "/api/v1/rewards/catalog",
        update: { method: "PATCH", path: "/api/v1/rewards/catalog/{id}" },
        remove: "/api/v1/rewards/catalog/{id}",
        titleField: "name",
        subtitleFields: ["cost", "description"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "cost", label: "Cost (points)", type: "integer", required: true },
            { key: "description", label: "Description", type: "multiline" },
            { key: "icon", label: "Icon", type: "text" },
            { key: "quantity", label: "Quantity available", type: "integer" },
            { key: "is_active", label: "Active", type: "bool" }
        ],
        itemActions: [
            { label: "Redeem", method: "POST", path: "/api/v1/rewards/redemptions", bodyFrom: { kind: "reward", catalog_id: "{id}" } }
        ],
        listActions: [
            { label: "Grant bonus points", method: "POST", path: "/api/v1/rewards/bonus", admin: true,
              fields: [ { key: "user_id", label: "Member", type: "member", required: true },
                        { key: "delta", label: "Points (negative to deduct)", type: "integer", required: true },
                        { key: "reason", label: "Reason", type: "text" } ] }
        ],
        children: [
            { title: "Redemptions", collection: "rewardRedemptions", global: true },
            { title: "Participants", collection: "rewardParticipants", global: true },
            { title: "Pocket money", collection: "pocketMoney", global: true }
        ],
        extraViews: [
            { title: "Overview", path: "/api/v1/rewards/overview" },
            { title: "Points ledger", path: "/api/v1/rewards/ledger" }
        ]
    },
    rewardRedemptions: {
        title: "Redemptions",
        list: "/api/v1/rewards/redemptions",
        readOnly: true,
        titleField: "reward_name",
        subtitleFields: ["status", "user_name", "cost"],
        itemActions: [
            { label: "Fulfil", method: "PATCH", path: "/api/v1/rewards/redemptions/{id}", body: { action: "fulfill" }, admin: true },
            { label: "Reject", method: "PATCH", path: "/api/v1/rewards/redemptions/{id}", body: { action: "reject" }, admin: true },
            { label: "Cancel", method: "PATCH", path: "/api/v1/rewards/redemptions/{id}", body: { action: "cancel" } }
        ]
    },
    rewardParticipants: {
        title: "Participants",
        list: "/api/v1/rewards/participants",
        idField: "user_id",
        titleField: "display_name",
        update: { method: "PUT", path: "/api/v1/rewards/participants/{user_id}" },
        fields: [ { key: "enabled", label: "Takes part", type: "bool" } ]
    },
    pocketMoney: {
        title: "Pocket money",
        list: "/api/v1/rewards/money",
        idField: "user_id",
        titleField: "display_name",
        subtitleFields: ["balance", "currency"],
        create: "/api/v1/rewards/money/accounts",
        remove: "/api/v1/rewards/money/accounts/{user_id}",
        fields: [ { key: "user_id", label: "Member", type: "member", required: true } ],
        itemActions: [
            { label: "Book money", method: "POST", path: "/api/v1/rewards/money/entries", bodyFrom: { user_id: "{user_id}" },
              fields: [ { key: "direction", label: "Direction", type: "enum", options: opt(["credit", "debit"]), required: true },
                        { key: "amount", label: "Amount", type: "decimal", required: true },
                        { key: "reason", label: "Note", type: "text" } ] },
            { label: "Set allowance", method: "PUT", path: "/api/v1/rewards/money/plans/{user_id}",
              fields: [ { key: "amount", label: "Amount", type: "decimal", required: true },
                        { key: "frequency", label: "Frequency", type: "enum", options: opt(["weekly", "monthly"]), required: true },
                        { key: "anchor_day", label: "Day (of the month, or 1 = Monday)", type: "integer", required: true },
                        { key: "paused", label: "Paused", type: "bool" } ] },
            { label: "Stop allowance", method: "DELETE", path: "/api/v1/rewards/money/plans/{user_id}", confirm: true }
        ],
        extraViews: [ { title: "Money ledger", path: "/api/v1/rewards/money/ledger" } ]
    },
    housekeeping: {
        title: "Housekeeping",
        list: "/api/v1/housekeeping/decay-tasks",
        create: "/api/v1/housekeeping/decay-tasks",
        update: { method: "PATCH", path: "/api/v1/housekeeping/decay-tasks/{id}" },
        remove: "/api/v1/housekeeping/decay-tasks/{id}",
        titleField: "name",
        subtitleFields: ["area", "urgency_status", "last_completed"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "area", label: "Area", type: "text" },
            { key: "frequency_days", label: "Every n days", type: "integer", required: true },
            { key: "last_completed", label: "Last done", type: "date" }
        ],
        itemActions: [ { label: "Mark as done", method: "POST", path: "/api/v1/housekeeping/decay-tasks/{id}/complete", body: {} } ],
        listActions: [
            { label: "Check in", method: "POST", path: "/api/v1/housekeeping/work-sessions/check-in", bodyFrom: { timezone: "{tz}" },
              fields: [ { key: "worker_id", label: "Housekeeper", type: "remoteEnum", source: "/api/v1/housekeeping/workers", valueField: "id", textField: "display_name", required: true },
                        { key: "daily_rate", label: "Rate of the visit", type: "number" } ] },
            { label: "Check out", method: "POST", path: "/api/v1/housekeeping/work-sessions/check-out",
              fields: [ { key: "worker_id", label: "Housekeeper", type: "remoteEnum", source: "/api/v1/housekeeping/workers", valueField: "id", textField: "display_name", required: true },
                        { key: "extras", label: "Extras", type: "number" } ] },
            { label: "Request supplies", method: "POST", path: "/api/v1/housekeeping/supply-requests",
              fields: [ { key: "name", label: "What is needed", type: "text", required: true },
                        { key: "quantity", label: "Quantity", type: "text" },
                        { key: "description", label: "Details", type: "multiline" } ] }
        ],
        children: [
            { title: "Visits", collection: "housekeepingVisits", global: true },
            { title: "Maintenance log", collection: "maintenanceLog", global: true }
        ],
        extraViews: [
            { title: "Overview", path: "/api/v1/housekeeping/dashboard" },
            { title: "Work sessions", path: "/api/v1/housekeeping/work-sessions" },
            { title: "Summary", path: "/api/v1/housekeeping/summary" }
        ]
    },
    housekeepingVisits: {
        title: "Visits",
        list: "/api/v1/housekeeping/visits",
        period: "month",
        detail: "/api/v1/housekeeping/visits/{id}",
        update: { method: "PUT", path: "/api/v1/housekeeping/visits/{id}" },
        remove: "/api/v1/housekeeping/visits/{id}",
        titleField: "date",
        subtitleFields: ["worker_name", "hours", "amount"],
        itemActions: [
            { label: "Mark as paid", method: "POST", path: "/api/v1/housekeeping/visits/{id}/pay", body: {} },
            { label: "Mark as unpaid", method: "POST", path: "/api/v1/housekeeping/visits/{id}/unpay", body: {} }
        ]
    },
    maintenanceLog: {
        title: "Maintenance log",
        list: "/api/v1/housekeeping/maintenance-log",
        create: "/api/v1/housekeeping/maintenance-log",
        readOnly: false,
        titleField: "description",
        subtitleFields: ["created_at", "user_name"],
        fields: [
            { key: "description", label: "What happened", type: "multiline", required: true }
        ]
    },
    health: {
        title: "Health",
        list: "/api/v1/health/vitals",
        create: "/api/v1/health/vitals",
        update: { method: "PATCH", path: "/api/v1/health/vitals/{id}" },
        remove: "/api/v1/health/vitals/{id}",
        titleField: "type",
        subtitleFields: ["value_num", "unit", "measured_at"],
        fields: [
            { key: "type", label: "Measurement", type: "enum", required: true, options: [
                { value: "weight", text: "weight" }, { value: "bp", text: "blood pressure" }, { value: "temp", text: "temperature" },
                { value: "glucose", text: "blood glucose" }, { value: "spo2", text: "oxygen saturation" } ] },
            { key: "value_num", label: "Value (blood pressure: systolic)", type: "number", required: true },
            { key: "value_num2", label: "Diastolic (blood pressure)", type: "number" },
            { key: "value_num3", label: "Pulse (blood pressure)", type: "number" },
            { key: "unit", label: "Unit", type: "enum", options: opt(["kg", "lb", "cm", "in", "mmHg", "mg/dL", "mmol/L", "%", "°C", "°F", "h"]) },
            { key: "measured_at", label: "Measured at", type: "datetime", required: true, defaultNow: true },
            { key: "note", label: "Note", type: "text" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_HEALTH }
        ],
        children: [
            { title: "Medications", collection: "medications", global: true },
            { title: "Activities", collection: "activities", global: true },
            { title: "Lab reports", collection: "labs", global: true },
            { title: "Fasting", collection: "fasting", global: true }
        ]
    },
    medications: {
        title: "Medications",
        list: "/api/v1/health/medications",
        create: "/api/v1/health/medications",
        update: { method: "PATCH", path: "/api/v1/health/medications/{id}" },
        remove: "/api/v1/health/medications/{id}",
        titleField: "name",
        subtitleFields: ["dosage_text", "form", "stock_qty"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "dosage_text", label: "Dosage", type: "text" },
            { key: "form", label: "Form", type: "text" },
            { key: "dose_qty", label: "Dose quantity", type: "number" },
            { key: "start_date", label: "Start", type: "date" },
            { key: "end_date", label: "End", type: "date" },
            { key: "prn", label: "As needed", type: "bool" },
            { key: "stock_qty", label: "Stock", type: "number" },
            { key: "stock_unit", label: "Stock unit", type: "text" },
            { key: "refill_threshold", label: "Refill threshold", type: "number" },
            { key: "active", label: "Active", type: "bool" },
            { key: "note", label: "Note", type: "multiline" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_HEALTH }
        ],
        children: [
            { title: "Schedules", collection: "medicationSchedules" },
            { title: "Dose log", collection: "medicationLogs" }
        ]
    },
    medicationSchedules: {
        title: "Schedules",
        list: "/api/v1/health/medications/{parent}/schedules",
        create: "/api/v1/health/medications/{parent}/schedules",
        update: { method: "PATCH", path: "/api/v1/health/schedules/{id}" },
        remove: "/api/v1/health/schedules/{id}",
        titleField: "time_of_day",
        subtitleFields: ["dose_qty", "days_mask"],
        fields: [
            { key: "time_of_day", label: "Time", type: "time", required: true },
            { key: "dose_qty", label: "Dose quantity", type: "number" },
            { key: "days_mask", label: "Days (bit mask, 127 = every day)", type: "integer" }
        ]
    },
    medicationLogs: {
        title: "Dose log",
        list: "/api/v1/health/medications/{parent}/logs",
        create: "/api/v1/health/medications/{parent}/logs",
        update: { method: "PATCH", path: "/api/v1/health/logs/{id}" },
        remove: "/api/v1/health/logs/{id}",
        titleField: "scheduled_at",
        subtitleFields: ["status", "taken_at"],
        fields: [
            { key: "status", label: "Status", type: "enum", options: opt(["taken", "skipped", "pending"]), required: true },
            { key: "taken_at", label: "Taken at", type: "datetime", defaultNow: true },
            { key: "dose_qty", label: "Dose quantity", type: "number" },
            { key: "note", label: "Note", type: "text" }
        ],
        itemActions: [
            { label: "Taken", method: "POST", path: "/api/v1/health/logs/{id}/take", body: {} },
            { label: "Skipped", method: "POST", path: "/api/v1/health/logs/{id}/skip", body: {} },
            { label: "Undo", method: "POST", path: "/api/v1/health/logs/{id}/undo", body: {} }
        ]
    },
    activities: {
        title: "Activities",
        list: "/api/v1/health/activities",
        create: "/api/v1/health/activities",
        update: { method: "PATCH", path: "/api/v1/health/activities/{id}" },
        remove: "/api/v1/health/activities/{id}",
        titleField: "type",
        subtitleFields: ["duration_min", "distance_km", "performed_at"],
        fields: [
            { key: "type", label: "Activity", type: "text", required: true },
            { key: "performed_at", label: "When", type: "datetime", defaultNow: true },
            { key: "duration_min", label: "Duration (minutes)", type: "integer" },
            { key: "distance_km", label: "Distance (km)", type: "number" },
            { key: "calories", label: "Calories", type: "integer" },
            { key: "intensity", label: "Intensity", type: "enum", options: opt(["low", "medium", "high"]) },
            { key: "note", label: "Note", type: "text" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_HEALTH }
        ]
    },
    labs: {
        title: "Lab reports",
        list: "/api/v1/health/labs",
        create: "/api/v1/health/labs",
        detail: "/api/v1/health/labs/{id}",
        update: { method: "PATCH", path: "/api/v1/health/labs/{id}" },
        remove: "/api/v1/health/labs/{id}",
        titleField: "lab_name",
        subtitleFields: ["report_date"],
        fields: [
            { key: "lab_name", label: "Laboratory", type: "text", required: true },
            { key: "report_date", label: "Report date", type: "date", defaultToday: true },
            { key: "note", label: "Note", type: "multiline" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_HEALTH }
        ],
        itemActions: [
            { label: "Add result", method: "POST", path: "/api/v1/health/labs/{id}/results",
              fields: [ { key: "analyte", label: "Analyte", type: "text", required: true },
                        { key: "value_num", label: "Value", type: "number" },
                        { key: "unit", label: "Unit", type: "text" },
                        { key: "ref_low", label: "Reference low", type: "number" },
                        { key: "ref_high", label: "Reference high", type: "number" } ] }
        ]
    },
    fasting: {
        title: "Fasting",
        list: "/api/v1/health/fasting/history",
        readOnly: true,
        titleField: "start_at",
        subtitleFields: ["end_at", "goal_minutes"],
        listActions: [
            { label: "Start fasting", method: "POST", path: "/api/v1/health/fasting", bodyFrom: { start_tzid: "{tz}" },
              fields: [ { key: "goal_minutes", label: "Goal (minutes, at least 60)", type: "integer", example: 960 } ] }
        ],
        itemActions: [
            { label: "Finish fasting", method: "POST", path: "/api/v1/health/fasting/{id}/finish", bodyFrom: { expected_revision: "{revision}" } },
            { label: "Delete", method: "DELETE", path: "/api/v1/health/fasting/{id}?expected_revision={revision}", confirm: true }
        ],
        extraViews: [
            { title: "Current state", path: "/api/v1/health/fasting/state" },
            { title: "Statistics", path: "/api/v1/health/fasting/stats" }
        ]
    },
    schedule: {
        title: "Shift schedule",
        list: "/api/v1/schedule/entries",
        period: "range",
        readOnly: true,
        titleField: "date_key",
        subtitleFields: ["name", "start_time", "end_time"],
        children: [
            { title: "Shift types", collection: "shiftTypes", global: true },
            { title: "Cycle patterns", collection: "shiftPatterns", global: true },
            { title: "Extra shifts", collection: "shiftExtras", global: true },
            { title: "Custom fields", collection: "shiftFields", global: true }
        ]
    },
    shiftTypes: {
        title: "Shift types",
        list: "/api/v1/schedule/shift-types",
        create: "/api/v1/schedule/shift-types",
        update: { method: "PUT", path: "/api/v1/schedule/shift-types/{id}" },
        remove: "/api/v1/schedule/shift-types/{id}",
        titleField: "name",
        subtitleFields: ["short_code", "start_time", "end_time"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "short_code", label: "Short code", type: "text", example: "N" },
            { key: "start_time", label: "Start", type: "time" },
            { key: "end_time", label: "End", type: "time" },
            { key: "color", label: "Colour", type: "color" },
            { key: "icon", label: "Icon", type: "text" },
            { key: "is_active", label: "Active", type: "bool" }
        ]
    },
    shiftPatterns: {
        title: "Cycle patterns",
        list: "/api/v1/schedule/patterns",
        create: "/api/v1/schedule/patterns",
        update: { method: "PUT", path: "/api/v1/schedule/patterns/{id}" },
        remove: "/api/v1/schedule/patterns/{id}",
        titleField: "name",
        subtitleFields: ["cycle_length", "anchor_date"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "user_id", label: "Member", type: "member" },
            { key: "cycle_length", label: "Cycle length (days)", type: "integer", required: true },
            { key: "anchor_date", label: "Cycle starts", type: "date", required: true },
            { key: "valid_from", label: "Valid from", type: "date" },
            { key: "valid_until", label: "Valid until", type: "date" }
        ],
        children: [ { title: "Cycle days", view: "/api/v1/schedule/patterns/{id}/days" } ]
    },
    shiftExtras: {
        title: "Extra shifts",
        list: "/api/v1/schedule/extras",
        period: "range",
        create: "/api/v1/schedule/extras",
        update: { method: "PUT", path: "/api/v1/schedule/extras/{id}" },
        remove: "/api/v1/schedule/extras/{id}",
        titleField: "date_key",
        subtitleFields: ["note"],
        fields: [
            { key: "user_id", label: "Member", type: "member" },
            { key: "date_key", label: "Day", type: "date", required: true },
            { key: "shift_type_id", label: "Shift type", type: "remoteEnum", source: "/api/v1/schedule/shift-types", valueField: "id", textField: "name", required: true },
            { key: "note", label: "Note", type: "text" }
        ]
    },
    shiftFields: {
        title: "Custom fields",
        list: "/api/v1/schedule/custom-fields",
        create: "/api/v1/schedule/custom-fields",
        update: { method: "PUT", path: "/api/v1/schedule/custom-fields/{id}" },
        remove: "/api/v1/schedule/custom-fields/{id}",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true } ]
    },
    documents: {
        title: "Documents",
        list: "/api/v1/documents",
        search: "q",
        create: "/api/v1/documents",
        update: { method: "PUT", path: "/api/v1/documents/{id}" },
        remove: "/api/v1/documents/{id}",
        titleField: "name",
        subtitleFields: ["category", "original_name", "expires_at"],
        download: { path: "/api/v1/documents/{id}/download", nameField: "original_name" },
        fields: [
            { key: "content_data", label: "File", type: "file", createOnly: true, required: true, nameKey: "original_name" },
            { key: "name", label: "Name", type: "text", required: true },
            { key: "description", label: "Description", type: "multiline" },
            { key: "category", label: "Category", type: "enum", options: opt(["other", "medical", "school", "identity", "insurance", "finance", "home", "vehicle", "legal", "travel", "pets", "warranty", "taxes", "work"]) },
            { key: "folder_id", label: "Folder", type: "remoteEnum", source: "/api/v1/documents/folders", valueField: "id", textField: "name" },
            { key: "expires_at", label: "Expires", type: "date" },
            { key: "visibility", label: "Visibility", type: "enum", options: VIS_DOCUMENTS },
            { key: "allowed_member_ids", label: "Who may see it (restricted)", type: "members" }
        ],
        itemActions: [
            { label: "Archive", method: "PATCH", path: "/api/v1/documents/{id}/archive", body: { archived: true } },
            { label: "Restore from archive", method: "PATCH", path: "/api/v1/documents/{id}/archive", body: { archived: false } }
        ],
        children: [ { title: "Folders", collection: "documentFolders", global: true } ]
    },
    documentFolders: {
        title: "Folders",
        list: "/api/v1/documents/folders",
        create: "/api/v1/documents/folders",
        update: { method: "PUT", path: "/api/v1/documents/folders/{id}" },
        remove: "/api/v1/documents/folders/{id}",
        titleField: "name",
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "parent_id", label: "Parent folder", type: "remoteEnum", source: "/api/v1/documents/folders", valueField: "id", textField: "name" }
        ]
    },
    splitExpenses: {
        title: "Shared expenses",
        list: "/api/v1/split-expenses/groups",
        create: "/api/v1/split-expenses/groups",
        update: { method: "PATCH", path: "/api/v1/split-expenses/groups/{id}" },
        remove: "/api/v1/split-expenses/groups/{id}",
        titleField: "name",
        subtitleFields: ["description", "default_currency"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "description", label: "Description", type: "multiline" },
            { key: "type", label: "Kind", type: "enum", options: opt(["general", "household", "couple", "travel", "event", "shopping"]) },
            { key: "default_currency", label: "Currency (EUR, USD, ...)", type: "text", example: "EUR" },
            { key: "default_split_method", label: "Split method", type: "enum", options: opt(["equal", "shares", "percentage", "exact"]) }
        ],
        itemActions: [
            { label: "Archive", method: "POST", path: "/api/v1/split-expenses/groups/{id}/archive", body: {} },
            { label: "Unarchive", method: "POST", path: "/api/v1/split-expenses/groups/{id}/unarchive", body: {} }
        ],
        children: [
            { title: "Expenses", collection: "splitGroupExpenses" },
            { title: "Members", collection: "splitGroupMembers" },
            { title: "Balances", view: "/api/v1/split-expenses/groups/{id}/balances" },
            { title: "Recurring", collection: "splitRecurring" },
            { title: "Settle up", collection: "splitSettlements" }
        ]
    },
    splitGroupExpenses: {
        title: "Expenses",
        list: "/api/v1/split-expenses/groups/{parent}/expenses",
        create: "/api/v1/split-expenses/groups/{parent}/expenses",
        update: { method: "PUT", path: "/api/v1/split-expenses/expenses/{id}" },
        remove: "/api/v1/split-expenses/expenses/{id}",
        titleField: "title",
        subtitleFields: ["amount", "currency", "expense_date", "payer_name"],
        keepOnUpdate: ["split_method", "participants", "splits", "converted_amount", "converted_currency", "exchange_snapshot"],
        fields: [
            { key: "title", label: "What", type: "text", required: true },
            { key: "amount", label: "Amount", type: "decimal", required: true },
            { key: "currency", label: "Currency (EUR, USD, ...)", type: "text", example: "EUR" },
            { key: "expense_date", label: "Date", type: "date", defaultToday: true },
            { key: "payer_id", label: "Paid by", type: "member" },
            { key: "category", label: "Category", type: "enum", options: SPLIT_CATEGORIES },
            { key: "description", label: "Note", type: "multiline" }
        ],
        itemActions: [
            { label: "Comment", method: "POST", path: "/api/v1/split-expenses/expenses/{id}/comments",
              fields: [ { key: "comment", label: "Comment", type: "multiline", required: true } ] }
        ]
    },
    splitGroupMembers: {
        title: "Members",
        list: "/api/v1/split-expenses/groups/{parent}/members",
        create: "/api/v1/split-expenses/groups/{parent}/members",
        remove: "/api/v1/split-expenses/groups/{parent}/members/{user_id}",
        idField: "user_id",
        titleField: "display_name",
        fields: [ { key: "user_id", label: "Member", type: "member", required: true } ],
        listActions: [
            { label: "Invite a guest", method: "POST", path: "/api/v1/split-expenses/groups/{parent}/guests",
              fields: [ { key: "display_name", label: "Name", type: "text", required: true },
                        { key: "password", label: "Password (at least 8 characters)", type: "password", required: true },
                        { key: "username", label: "Username", type: "text" },
                        { key: "email", label: "E-mail", type: "email" },
                        { key: "phone", label: "Phone", type: "phone" } ] }
        ]
    },
    splitRecurring: {
        title: "Recurring expenses",
        list: "/api/v1/split-expenses/groups/{parent}/recurring",
        create: "/api/v1/split-expenses/groups/{parent}/recurring",
        update: { method: "PUT", path: "/api/v1/split-expenses/recurring/{id}" },
        remove: "/api/v1/split-expenses/recurring/{id}",
        titleField: "title",
        subtitleFields: ["amount", "frequency", "next_run_date"],
        fields: [
            { key: "title", label: "What", type: "text", required: true },
            { key: "amount", label: "Amount", type: "decimal", required: true },
            { key: "frequency", label: "Frequency", type: "enum", options: opt(["monthly", "weekly", "yearly"]), required: true },
            { key: "payer_id", label: "Paid by", type: "member" },
            { key: "next_run_date", label: "First date", type: "date", defaultToday: true },
            { key: "category", label: "Category", type: "enum", options: SPLIT_CATEGORIES },
            { key: "description", label: "Note", type: "multiline" }
        ],
        itemActions: [ { label: "Pause or resume", method: "POST", path: "/api/v1/split-expenses/recurring/{id}/pause", body: {} } ]
    },
    splitSettlements: {
        title: "Settlements",
        create: "/api/v1/split-expenses/groups/{parent}/settlements",
        fields: [
            { key: "payer_id", label: "Who pays", type: "member", required: true },
            { key: "payee_id", label: "Who receives", type: "member", required: true },
            { key: "amount", label: "Amount", type: "decimal", required: true },
            { key: "currency", label: "Currency (EUR, USD, ...)", type: "text", example: "EUR" },
            { key: "notes", label: "Notes", type: "text" }
        ]
    },
    quickLinks: {
        title: "Quick links",
        list: "/api/v1/quick-links",
        create: "/api/v1/quick-links",
        update: { method: "PUT", path: "/api/v1/quick-links/{id}" },
        remove: "/api/v1/quick-links/{id}",
        titleField: "name",
        subtitleFields: ["url"],
        openUrlField: "url",
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "url", label: "Address", type: "url", required: true },
            { key: "color", label: "Colour", type: "color" },
            { key: "visibility", label: "Visibility", type: "enum", options: VISIBILITY_SIMPLE }
        ]
    },
    reminders: {
        title: "Reminders",
        list: "/api/v1/reminders/upcoming",
        readOnly: true,
        titleField: "title",
        subtitleFields: ["fires_at", "remind_at", "entity_type"],
        remove: "/api/v1/reminders/{id}",
        itemActions: [ { label: "Dismiss", method: "PATCH", path: "/api/v1/reminders/{id}/dismiss", body: {} } ],
        extraViews: [ { title: "Pending reminders", path: "/api/v1/reminders/pending" } ]
    },
    availability: {
        title: "Availability",
        list: "/api/v1/availability",
        readOnly: true,
        titleField: "display_name",
        subtitleFields: ["state", "note", "expires_at"],
        listActions: [
            { label: "Set my status", method: "PUT", path: "/api/v1/availability",
              fields: [ { key: "state", label: "Status", type: "enum", required: true, options: opt(["available", "busy", "do_not_disturb", "away"]) },
                        { key: "note", label: "Note", type: "text" },
                        { key: "expires_at", label: "Until", type: "datetime", required: true, utc: true, defaultHoursAhead: 1 } ] },
            { label: "Clear my status", method: "DELETE", path: "/api/v1/availability" }
        ]
    },
    noteCategories: {
        title: "Note categories",
        list: "/api/v1/notes/categories",
        create: "/api/v1/notes/categories",
        update: { method: "PUT", path: "/api/v1/notes/categories/{id}" },
        remove: "/api/v1/notes/categories/{id}",
        titleField: "name",
        subtitleFields: ["scope"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "scope", label: "Scope", type: "enum", options: opt(["household", "personal"]), createOnly: true }
        ]
    },
    shoppingCategories: {
        title: "Shopping categories",
        list: "/api/v1/shopping/categories",
        create: "/api/v1/shopping/categories",
        update: { method: "PUT", path: "/api/v1/shopping/categories/{id}" },
        remove: "/api/v1/shopping/categories/{id}",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true }, { key: "icon", label: "Icon", type: "text" } ]
    },
    shoppingStores: {
        title: "Shops",
        list: "/api/v1/shopping/stores",
        create: "/api/v1/shopping/stores",
        update: { method: "PUT", path: "/api/v1/shopping/stores/{id}" },
        remove: "/api/v1/shopping/stores/{id}",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true } ]
    },
    taskCategories: {
        title: "Task categories",
        list: "/api/v1/tasks/categories",
        create: "/api/v1/tasks/categories",
        update: { method: "PUT", path: "/api/v1/tasks/categories/{key}" },
        remove: "/api/v1/tasks/categories/{key}",
        idField: "key",
        titleField: "name",
        fields: [ { key: "name", label: "Name", type: "text", required: true } ]
    },
    invites: {
        title: "Invitations",
        list: "/api/v1/auth/invites",
        create: "/api/v1/auth/invites",
        remove: "/api/v1/auth/invites/{id}",
        titleField: "display_name",
        subtitleFields: ["email", "username", "expires_at"],
        fields: [
            { key: "display_name", label: "Name", type: "text", required: true },
            { key: "username", label: "Username (optional)", type: "text" },
            { key: "email", label: "E-mail", type: "email" },
            { key: "family_role", label: "Family role", type: "enum", options: opt(["dad", "mom", "parent", "child", "grandparent", "relative", "other"]) },
            { key: "system_admin", label: "Administrator", type: "bool" },
            { key: "send_email", label: "Send by e-mail", type: "bool" }
        ],
        showCreateResult: true
    },
    apiTokens: {
        title: "API tokens",
        list: "/api/v1/auth/api-tokens",
        create: "/api/v1/auth/api-tokens",
        remove: "/api/v1/auth/api-tokens/{id}",
        titleField: "name",
        subtitleFields: ["created_at", "expires_at", "revoked_at"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "expires_at", label: "Expires", type: "datetime", utc: true },
            { key: "subject_user_id", label: "Acts as", type: "member" }
        ],
        itemActions: [ { label: "Remove for good", method: "POST", path: "/api/v1/auth/api-tokens/{id}/remove", body: {} } ],
        showCreateResult: true
    },
    devices: {
        title: "Signed-in devices",
        list: "/api/v1/auth/devices",
        readOnly: true,
        remove: "/api/v1/auth/devices/{id}",
        titleField: "name",
        subtitleFields: ["platform", "last_used_at"],
        listActions: [
            { label: "Create a pairing code", method: "POST", path: "/api/v1/auth/devices/pair", bodyFrom: { server: "{server}" }, showResult: true },
            { label: "Sign out all other sessions", method: "POST", path: "/api/v1/auth/logout-others", body: {}, confirm: true }
        ]
    },
    notificationChannels: {
        title: "Notification channels",
        list: "/api/v1/notifications/channels",
        create: "/api/v1/notifications/channels",
        update: { method: "PUT", path: "/api/v1/notifications/channels/{id}" },
        remove: "/api/v1/notifications/channels/{id}",
        titleField: "name",
        subtitleFields: ["provider", "enabled"],
        itemActions: [ { label: "Send a test", method: "POST", path: "/api/v1/notifications/channels/{id}/test", body: {} } ],
        extraViews: [ { title: "Providers", path: "/api/v1/notifications/providers" } ]
    },
    localCalendars: {
        title: "Calendars",
        list: "/api/v1/calendar/calendars",
        create: "/api/v1/calendar/calendars",
        update: { method: "PUT", path: "/api/v1/calendar/calendars/{id}" },
        remove: "/api/v1/calendar/calendars/{id}",
        titleField: "name",
        subtitleFields: ["event_count"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "color", label: "Colour", type: "color" }
        ]
    },
    calendarSubscriptions: {
        title: "Calendar subscriptions",
        list: "/api/v1/calendar/subscriptions",
        create: "/api/v1/calendar/subscriptions",
        update: { method: "PATCH", path: "/api/v1/calendar/subscriptions/{id}" },
        remove: "/api/v1/calendar/subscriptions/{id}",
        titleField: "name",
        subtitleFields: ["url", "last_sync"],
        fields: [
            { key: "name", label: "Name", type: "text", required: true },
            { key: "url", label: "ICS address", type: "url", required: true },
            { key: "color", label: "Colour", type: "color" },
            { key: "shared", label: "Shared with the household", type: "bool" }
        ],
        itemActions: [ { label: "Sync now", method: "POST", path: "/api/v1/calendar/subscriptions/{id}/sync", body: {} } ]
    },
    displays: {
        title: "Wall displays",
        list: "/api/v1/displays",
        create: "/api/v1/displays",
        update: { method: "PATCH", path: "/api/v1/displays/{id}" },
        remove: "/api/v1/displays/{id}",
        titleField: "display_name",
        subtitleFields: ["show_screensaver"],
        fields: [
            { key: "display_name", label: "Name (for example Kitchen)", type: "text", required: true, createOnly: true },
            { key: "show_screensaver", label: "Photo screensaver", type: "bool" }
        ],
        itemActions: [ { label: "Issue a pairing code", method: "POST", path: "/api/v1/displays/{id}/pairing-code", body: {}, showResult: true } ]
    },
    extensionModules: {
        title: "Extension modules",
        list: "/api/v1/modules",
        update: { method: "PATCH", path: "/api/v1/modules/{id}" },
        remove: "/api/v1/modules/{id}",
        titleField: "name",
        subtitleFields: ["version", "enabled"],
        fields: [ { key: "enabled", label: "Enabled", type: "bool" } ]
    }
}

// The tiles of the main page. key matches Yuvomi's module keys where the
// household can switch a module off.
var modules = [
    { key: "calendar", title: "Calendar", icon: "image://theme/icon-m-date", page: "CalendarPage.qml" },
    { key: "tasks", title: "Tasks", icon: "image://theme/icon-m-acknowledge", page: "TasksPage.qml" },
    { key: "shopping", title: "Shopping", icon: "image://theme/icon-m-clipboard", page: "ShoppingListsPage.qml" },
    { key: "meals", title: "Meal plan", icon: "image://theme/icon-m-week-view", page: "MealsPage.qml" },
    { key: "recipes", title: "Recipes", icon: "image://theme/icon-m-note", page: "RecipesPage.qml" },
    { key: "notes", title: "Notes", icon: "image://theme/icon-m-edit", page: "NotesPage.qml" },
    { key: "pantry", title: "Pantry", icon: "image://theme/icon-m-levels", collection: "pantry" },
    { key: "contacts", title: "Contacts", icon: "image://theme/icon-m-contact", collection: "contacts" },
    { key: "birthdays", title: "Birthdays", icon: "image://theme/icon-m-favorite", collection: "birthdays" },
    { key: "budget", title: "Budget", icon: "image://theme/icon-m-company", collection: "budget" },
    { key: null, title: "Shared expenses", icon: "image://theme/icon-m-transfer", collection: "splitExpenses" },
    { key: "documents", title: "Documents", icon: "image://theme/icon-m-document", collection: "documents" },
    { key: "inventory", title: "Inventory", icon: "image://theme/icon-m-region", collection: "inventory" },
    { key: "housekeeping", title: "Housekeeping", icon: "image://theme/icon-m-home", collection: "housekeeping" },
    { key: "waste", title: "Waste collection", icon: "image://theme/icon-m-delete", collection: "waste" },
    { key: "rewards", title: "Rewards", icon: "image://theme/icon-m-like", collection: "rewards" },
    { key: "health", title: "Health", icon: "image://theme/icon-m-health", collection: "health" },
    { key: "schedule", title: "Shift schedule", icon: "image://theme/icon-m-clock", collection: "schedule" },
    { key: null, title: "Reminders", icon: "image://theme/icon-m-alarm", collection: "reminders" },
    { key: null, title: "Availability", icon: "image://theme/icon-m-presence", collection: "availability" },
    { key: null, title: "Quick links", icon: "image://theme/icon-m-link", collection: "quickLinks" },
    { key: null, title: "Family & users", icon: "image://theme/icon-m-people", page: "UsersPage.qml" },
    { key: null, title: "Search", icon: "image://theme/icon-m-search", page: "SearchPage.qml" },
    { key: null, title: "API explorer", icon: "image://theme/icon-m-developer-mode", page: "ApiExplorerPage.qml" }
]
