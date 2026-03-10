# Monthly Reset Feature

## Overview
The Finwise app now includes automatic monthly reset functionality that:
- **Auto-credits monthly salary** on the 1st of each month
- **Resets budget tracking** for the new month
- **Archives historical data** for up to 1 year
- **Maintains data integrity** across monthly periods

## How It Works

### Automatic Monthly Reset
When a user logs in on a new month:
1. System detects the month change
2. Archives the previous month's period data
3. Creates a new period record for the current month
4. Auto-credits the configured monthly salary as income
5. Resets budget tracking counters

### Data Structure

#### MonthlyPeriodModel
Each month has a period record stored at:
```
/users/{userId}/periods/{YYYY-MM}
```

Contains:
- `year`, `month`: Period identification
- `monthlySalary`: Salary amount to auto-credit
- `budgetLimit`: Budget limit for the month
- `periodStart`, `periodEnd`: Date range
- `isArchived`: Whether this is a past month

#### UserModel Extensions
Added fields:
- `monthlySalary`: Monthly salary amount (e.g., 50000.0)
- `lastResetMonth`: Last month reset was performed (e.g., "2025-12")

### Services

#### MonthlyResetService
Location: `lib/services/monthly_reset_service.dart`

Key methods:
- `checkAndPerformMonthlyReset(userId)`: Checks and performs reset if needed
- `watchUserPeriods(userId)`: Stream of historical periods (last 12 months)
- `getCurrentPeriod(userId)`: Get current month's period
- `cleanupOldPeriods(userId)`: Remove periods older than 1 year

## User Configuration

### Setting Monthly Salary
Users can configure their monthly salary in **Settings → Financial Preferences → Monthly Salary (Auto-credit)**

1. Tap the setting
2. Enter the amount (e.g., 50000 PKR)
3. Save

This amount will be automatically credited as income on the 1st of every month.

### How Auto-Credit Works
- **Date**: Always credited on the 1st day of the month
- **Source**: Labeled as "Monthly Salary (Auto-credited)"
- **Type**: Added as an `IncomeModel` entry
- **Timing**: Happens automatically on first app login of the new month

## Historical Data

### Data Retention
- **Current month**: Active data, not archived
- **Past months**: Archived with `isArchived = true`
- **Retention period**: Up to 12 months (1 year)
- **Cleanup**: Automatic removal of data older than 1 year

### Viewing Historical Data
Currently, the app shows current month data by default. Future enhancements can include:
- Period selector (1 month / 6 months / 1 year)
- Monthly comparison charts
- Year-over-year analytics

## Implementation Details

### Triggering Reset
Reset check happens in `main.dart` at login:

```dart
// Check and perform monthly reset if needed
unawaited(MonthlyResetService.instance.checkAndPerformMonthlyReset(user.uid).catchError((e) {
  debugPrint('[AuthGate] Monthly reset check failed: $e');
}));
```

### Reset Logic
1. **Read user document**: Get `lastResetMonth` and `monthlySalary`
2. **Compare dates**: Check if current month differs from `lastResetMonth`
3. **If new month**:
   - Archive previous period
   - Create current period record
   - Credit monthly salary
   - Update `lastResetMonth` timestamp

### Firestore Structure
```
users/
  {userId}/
    - monthlyBudget: 50000
    - monthlySalary: 50000
    - lastResetMonth: "2025-12"
    - lastResetDate: Timestamp
    
    periods/
      2025-11/
        - year: 2025
        - month: 11
        - monthlySalary: 50000
        - budgetLimit: 50000
        - isArchived: true
        - archivedAt: Timestamp
      
      2025-12/
        - year: 2025
        - month: 12
        - monthlySalary: 50000
        - budgetLimit: 50000
        - isArchived: false
    
    income/
      {autoId}/
        - amount: 50000
        - source: "Monthly Salary (Auto-credited)"
        - date: Timestamp(2025-12-01)
```

## Testing

### Manual Testing
1. **Set monthly salary**:
   - Go to Settings → Monthly Salary
   - Set amount (e.g., 50000)
   - Save

2. **Trigger reset** (for testing):
   - Option A: Change device date to next month, restart app
   - Option B: Manually reset `lastResetMonth` in Firestore to previous month
   - Log out and log back in

3. **Verify**:
   - Check income list for auto-credited salary
   - Verify period record created in Firestore
   - Confirm budget tracking reset

### Automated Testing
Create test cases for:
- Month boundary detection
- Salary auto-credit logic
- Period archiving
- Data cleanup (>1 year)

## Future Enhancements

### Period Selector UI
Add a dropdown/segmented control to switch between:
- **Current month** (default)
- **Last 6 months**
- **Last 12 months**

### Enhanced Analytics
- Month-over-month spending comparison
- Seasonal spending patterns
- Year-end financial summaries

### Custom Reset Date
Allow users to set a custom reset date (e.g., 15th of month for mid-month salaries)

### Multiple Income Sources
Support multiple recurring income sources with different schedules

## Troubleshooting

### Salary Not Auto-Credited
**Check**:
1. Is `monthlySalary` set in user profile?
2. Has `lastResetMonth` been updated?
3. Check Firestore logs for permission errors

**Fix**:
- Ensure Firestore rules allow writes to `/users/{userId}/income/`
- Verify user is authenticated before reset check
- Check app logs for reset service errors

### Old Data Not Cleaning Up
**Check**:
1. Run `MonthlyResetService.instance.cleanupOldPeriods(userId)`
2. Verify Firestore rules allow delete on `/users/{userId}/periods/`

### Budget Not Resetting
**Check**:
1. Verify new period created for current month
2. Check that analytics query filters by current month date range
3. Ensure `periodStart` and `periodEnd` dates are correct

## Security Considerations

### Firestore Rules
Ensure rules allow:
```javascript
// Allow user to manage their own periods
match /users/{userId}/periods/{periodId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}

// Allow user to manage their own income
match /users/{userId}/income/{incomeId} {
  allow read, write: if request.auth != null && request.auth.uid == userId;
}
```

### Data Privacy
- All reset operations are user-scoped
- No cross-user data access
- Historical data remains private to user

## Support

For issues or questions about the monthly reset feature:
1. Check logs for `[MonthlyReset]` tagged messages
2. Review Firestore console for period/income records
3. Verify user profile has `monthlySalary` and `lastResetMonth` fields

---

**Last Updated**: December 1, 2025  
**Feature Version**: 1.0.0
