# Proposed Architecture Redesign - Finwise App

## Current Issues
1. **Confusing Balance Calculation**: Currently balance = (all income) - (all expenses), which doesn't reflect real spending behavior
2. **Income vs Salary Confusion**: Users can add multiple income entries, making it unclear what's salary vs other income
3. **Currency-Specific Icons**: Monthly salary uses dollar sign icon (not currency neutral)
4. **Expense Deduction Logic**: Expenses should deduct from available salary/balance, not just track spending

---

## PROPOSED NEW ARCHITECTURE

### 1. CORE CONCEPT: Balance-First Approach

**Balance = Starting Amount + All Income - All Expenses**

- **Starting Amount** = Monthly Salary (auto-credited on 1st of each month)
- **All Income** = Additional income sources (gifts, bonuses, freelance, etc.)
- **All Expenses** = Everything user spends

---

### 2. DATA FLOW DIAGRAM

```
┌─────────────────────────────────────────────────────────────┐
│                       USER PROFILE                          │
│  • uid                                                      │
│  • monthlySalary (principal amount)                        │
│  • monthlyBudget (spending limit for insights)             │
│  • lastResetMonth                                          │
│  • currency (PKR/USD/EUR)                                  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│              MONTHLY RESET (1st of Month)                   │
│                                                             │
│  1. Create new period (YYYY-MM)                            │
│  2. Archive previous period                                │
│  3. AUTO-CREDIT: Add monthlySalary as INCOME              │
│     Source: "Monthly Salary (Auto-credited)"              │
│     Type: "salary"                                         │
│  4. Update lastResetMonth = current month                  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    INCOME SOURCES                           │
│                                                             │
│  A. Salary Income (AUTO - cannot be edited)                │
│     • source: "Monthly Salary (Auto-credited)"            │
│     • amount: monthlySalary                                │
│     • date: 1st of month                                   │
│     • type: "salary"                                       │
│                                                             │
│  B. Additional Income (MANUAL - from Settings)             │
│     • source: user-defined (e.g., "Freelance", "Gift")   │
│     • amount: user-defined                                 │
│     • date: user-selected                                  │
│     • type: "other"                                        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                   BALANCE CALCULATION                       │
│                                                             │
│  Current Balance = Sum(All Income) - Sum(All Expenses)     │
│                                                             │
│  Display Everywhere:                                        │
│  • Dashboard top card (with 30-day expense line chart)     │
│  • Add Expense screen (before submitting)                  │
│  • Analytics screen                                        │
│  • Settings screen                                         │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    EXPENSE TRACKING                         │
│                                                             │
│  User adds expense:                                         │
│  • category (Food, Transport, Utilities, etc.)            │
│  • amount (deducted from balance)                          │
│  • note (optional description)                             │
│  • date (default: today)                                   │
│                                                             │
│  Validation:                                               │
│  ❌ NO WARNING if expense > balance (allow overdraft)     │
│  ✅ Just show updated balance after expense                │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                  INSIGHTS & ANALYTICS                       │
│                                                             │
│  ALL INSIGHTS ARE EXPENSE-ONLY:                            │
│                                                             │
│  1. Budget Ring (monthlyBudget vs spent)                   │
│     • Shows: X% used of budget                             │
│     • Does NOT show: PKR amounts (removed)                │
│                                                             │
│  2. Spending Insights                                      │
│     • Top 3 spending categories (pie chart)                │
│     • Only expenses, no income                             │
│                                                             │
│  3. Analytics Screen                                       │
│     • Expense trends over time                             │
│     • Category breakdowns                                  │
│     • Weekly/Monthly comparisons                           │
│     • Does NOT include income in charts                    │
│                                                             │
│  4. Daily Log                                              │
│     • Shows expenses only                                  │
│     • Grouped by date                                      │
└─────────────────────────────────────────────────────────────┘
```

---

### 3. USER FLOWS

#### A. MONTHLY SALARY SETUP (One-time)
```
Settings → Financial Preferences → Monthly Salary
  → Enter amount (e.g., 50000)
  → Save to Firestore users/{uid}/monthlySalary
  → Next month: Auto-credited on 1st
```

#### B. ADD ADDITIONAL INCOME (Occasional)
```
Settings → Financial Preferences → Add Income
  → Enter source (e.g., "Freelance Project")
  → Enter amount (e.g., 15000)
  → Select date
  → Save to Firestore users/{uid}/income/{id}
  → Balance immediately updates
```

#### C. ADD EXPENSE (Daily)
```
Dashboard → + Button → Add Expense
  → Select category (Food, Transport, etc.)
  → Enter amount (e.g., 500)
  → Optional: Add note
  → Optional: Scan receipt
  → See preview: "Balance after: 45,500"
  → Save to Firestore users/{uid}/expenses/{id}
  → Balance updates everywhere
```

#### D. VIEW BALANCE (Anytime)
```
Dashboard → Top Card
  Shows:
    "Balance"
    "PKR 45,500" (or USD/EUR based on currency setting)
    [30-day expense line chart with green gradient]
```

---

### 4. FIRESTORE STRUCTURE

```javascript
users/{uid}
  ├── monthlySalary: 50000.0           // Principal amount
  ├── monthlyBudget: 40000.0           // Spending limit for insights
  ├── lastResetMonth: "2025-11"
  ├── currency: "PKR"
  ├── expenses/{expenseId}
  │     ├── amount: 500.0
  │     ├── category: "Food"
  │     ├── note: "Lunch at restaurant"
  │     ├── date: Timestamp
  │
  ├── income/{incomeId}
  │     ├── amount: 50000.0
  │     ├── source: "Monthly Salary (Auto-credited)"
  │     ├── type: "salary"              // NEW: "salary" or "other"
  │     ├── date: Timestamp
  │
  ├── periods/{YYYY-MM}                 // Historical tracking
        ├── year: 2025
        ├── month: 11
        ├── monthlySalary: 50000.0
        ├── budgetLimit: 40000.0
        ├── periodStart: Timestamp
        ├── periodEnd: Timestamp
        ├── isArchived: true
```

---

### 5. UI CHANGES REQUIRED

#### Dashboard Screen
- ✅ Keep: Balance card with 30-day expense chart (already done)
- ✅ Keep: Budget ring (percentage only, no PKR labels - already done)
- ❌ Remove: Any income display in main dashboard
- ✅ Update: Balance calculation to use (income - expenses)

#### Add Expense Screen
- ❌ Remove: Transaction type toggle (expense/income)
- ✅ Keep: Only expense input
- ✅ Add: "Balance after transaction: X" preview label
- ❌ Remove: Income-related UI

#### Settings Screen
- ✅ Update: Monthly Salary icon → Use currency-neutral icon (wallet or coins)
- ✅ Add: "Add Income" option (new section)
  - Opens dialog to add one-time income
  - Fields: Source name, Amount, Date
  - Saves to income collection with type="other"

#### Analytics Screen
- ✅ Keep: All expense-based charts
- ❌ Remove: Any income trend charts
- ✅ Update: Labels to clearly show "Expense Analytics"

---

### 6. ICON CHANGES (Currency Neutral)

| Current | Proposed | Icon Name |
|---------|----------|-----------|
| 💲 (Dollar) | 💰 (Money bag) | `Icons.account_balance_wallet` |
| 💲 (Dollar) | 🪙 (Coin) | `Icons.paid_outlined` |
| 💲 (Dollar) | 💵 (Money) | `Icons.attach_money` (still dollar but generic) |
| 💲 (Dollar) | 📊 (Chart) | `Icons.trending_up` |

**Recommended**: Use `Icons.account_balance_wallet_outlined` (already in use) or `Icons.paid_outlined`

---

### 7. CODE CHANGES SUMMARY

#### Models
- ✅ UserModel: Already has `monthlySalary`, `lastResetMonth`
- ✅ IncomeModel: Add `type` field ("salary" or "other")
- ✅ ExpenseModel: No changes needed

#### Services
- ✅ MonthlyResetService: Already credits salary as income
- ✅ Update: Mark auto-credited income with `type: "salary"`
- ➕ Add: `IncomeService` for manual income additions

#### Providers
- ✅ CurrentUserProvider: Already has `monthlySpent`
- ➕ Add: `totalIncome` getter (sum all income)
- ➕ Add: `currentBalance` getter (totalIncome - monthlySpent)

#### Screens
- 🔧 DashboardScreen: Update balance calculation
- 🔧 AddExpenseScreen: Remove income mode, simplify to expense-only
- 🔧 SettingsScreen: Add "Add Income" option, change icon
- 🔧 AnalyticsScreen: Ensure expense-only insights

---

### 8. BALANCE DISPLAY LOGIC

```dart
// In CurrentUserProvider
double get totalIncome {
  // Stream from income collection: sum all income.amount
  return _incomes.fold(0.0, (sum, income) => sum + income.amount);
}

double get currentBalance {
  return totalIncome - monthlySpent;
}

String get formattedBalance {
  final currency = user?.currency ?? 'PKR';
  final amount = currentBalance.toStringAsFixed(0);
  return '$currency $amount';
}
```

---

### 9. EXAMPLE USER JOURNEY

**Day 1 (December 1st)**
- User logs in
- MonthlyReset detects new month
- Auto-credits: +50,000 PKR (salary)
- Balance: **50,000 PKR**

**Day 5**
- User adds expense: -2,500 PKR (Groceries)
- Balance: **47,500 PKR**

**Day 10**
- User receives freelance payment
- Goes to Settings → Add Income
- Adds: +15,000 PKR (Freelance Project)
- Balance: **62,500 PKR**

**Day 15**
- User adds expense: -5,000 PKR (Utilities)
- Balance: **57,500 PKR**

**Throughout Month**
- Dashboard always shows current balance (57,500 PKR)
- Budget ring shows spending vs budget (7,500 spent of 40,000 budget = 18%)
- Analytics show expense breakdowns
- 30-day chart shows expense trend (not income)

---

### 10. BENEFITS OF NEW ARCHITECTURE

✅ **Clarity**: Balance is obvious - what you have left to spend
✅ **Simplicity**: Expenses are the focus, income is background setup
✅ **Realistic**: Matches how people think about money ("I have X left")
✅ **Currency Neutral**: Icons don't imply USD
✅ **Automatic**: Salary credits without user action
✅ **Flexible**: Can add other income when needed
✅ **Historical**: All data preserved in monthly periods

---

## DECISION POINT

**Should we implement this architecture?**

### Changes Required:
1. Remove income mode from AddExpenseScreen
2. Add "Add Income" dialog in Settings
3. Update balance calculation in dashboard
4. Add `type` field to IncomeModel
5. Create IncomeService for manual additions
6. Update MonthlyResetService to mark salary type
7. Add income stream to CurrentUserProvider
8. Change monthly salary icon
9. Update UI labels for clarity

### Estimated Implementation:
- 🕐 Time: 2-3 hours
- 📁 Files Modified: ~8 files
- 🧪 Testing: Balance calculations, monthly reset, income addition

---

**Your Feedback Needed:**
1. Does this data flow make sense for your use case?
2. Should balance ever show negative (overdraft), or prevent expenses when balance = 0?
3. Any other income types besides salary and "other"?
4. Should historical periods show opening/closing balance?

Let me know if you approve this architecture, and I'll implement it!
