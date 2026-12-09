# Replace all values in a column

DataNeat supports a controlled equivalent of Excel / Power Query “replace
values” for a whole column.

## Where to find it

- **Column settings & insights → Settings → Action → Replace all values**
  - Choose the column, enter the replacement value, and add it to the cleaning
    plan.
  - Preview the plan, then apply it. The original upload is preserved.
- **Cell correction panel → Where should this correction apply? → All values in
  this column**
  - Select any cell in the column, choose the Replace correction, enter the
    value, and choose the whole-column scope.

## Behaviour

- Every row in the selected column is replaced, **including empty cells**.
- Leaving the value empty clears the whole column.
- The affected count is calculated before applying. Apply is disabled while the
  count is unavailable or there is nothing to change.
- The change is recorded as one cleaning-history step and can be undone. Other
  columns are untouched.
- The value is treated as entered text, not converted to a number or date
  automatically. Use the column type settings if the column should be numeric
  or a date.
- Whole-column replacements are transferable in recipes; row-specific
  corrections and issue-clearing replacements are not.

## Safety

- The original upload remains available.
- No replacement happens until the explicit confirmation step.
- The operation is included in the change audit and export reports.
- Large columns use the existing background workflow; the UI reports progress.
