enum ExpenseCategory {
  // ignore: constant_identifier_names
  Fuel,
  // ignore: constant_identifier_names
  Maintenance,
  // ignore: constant_identifier_names
  Electricity,
  // ignore: constant_identifier_names
  Equipment,
  // ignore: constant_identifier_names
  Miscellaneous,
  // ignore: constant_identifier_names
  MachineOil,
  // ignore: constant_identifier_names
  Others;

  // Convert enum to string
  @override
  String toString() => name;

  // Convert string to enum
  static ExpenseCategory fromString(String value) {
    return ExpenseCategory.values.firstWhere(
      (category) => category.name.toLowerCase() == value.toLowerCase(),
      orElse: () => ExpenseCategory.Others,
    );
  }

  // Get all categories as a list of strings
  static List<String> get valuesAsString {
    return ExpenseCategory.values.map((e) => e.toString()).toList();
  }
}
