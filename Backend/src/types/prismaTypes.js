// This file is for the enum of the expenseCategory in the schema.prisma file.
// This helps actually define/segment the different categories in a separate file.
// This was primarily used in the expenseController.js
export const ExpenseCategory = {
    Fuel: 'Fuel',
    Maintenance: 'Maintenance',
    Electricity: 'Electricity',
    Equipment: 'Equipment',
    Miscellaneous: 'Miscellaneous',
    MachineOil: 'MachineOil',
    Others: 'Others'
};
