import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

enum ExpenseCategory {
  foodAndDining(
    'Food & Dining',
    'Groceries, restaurants, cafes, and delivery.',
    Symbols.restaurant,
  ),
  transport(
    'Transport',
    'Fuel, public transit, ride-sharing, and maintenance.',
    Symbols.directions_car,
  ),
  housing(
    'Housing & Utilities',
    'Rent, mortgage, electricity, water, and internet.',
    Symbols.home,
  ),
  shopping(
    'Shopping',
    'Clothes, electronics, and household goods.',
    Symbols.shopping_bag,
  ),
  health(
    'Health & Wellness',
    'Doctor visits, medicines, insurance, and gym.',
    Symbols.medical_services,
  ),
  entertainment(
    'Entertainment',
    'Streaming, movies, gaming, and hobbies.',
    Symbols.movie,
  ),
  personalCare(
    'Personal Care',
    'Grooming, salon visits, and hygiene products.',
    Symbols.content_cut,
  ),
  travel(
    'Travel',
    'Flights, hotels, and vacation-related costs.',
    Symbols.flight,
  ),
  education(
    'Education & Career',
    'Tuition, books, and professional development.',
    Symbols.school,
  ),
  finance(
    'Finance',
    'Loan repayments, investments, and bank fees.',
    Symbols.payments,
  ),
  gifts(
    'Gifts & Donations',
    'Charity, family support, and special occasions.',
    Symbols.redeem,
  ),
  miscellaneous(
    'Miscellaneous',
    'Anything that doesn’t fit into other categories.',
    Symbols.category,
  );

  final String title;
  final String description;
  final IconData icon;

  const ExpenseCategory(this.title, this.description, this.icon);

  /// Returns the title in lower case only.
  @override
  String toString() => title.toLowerCase();

  /// Parses a string to find the matching category.
  /// Returns [miscellaneous] if no match is found.
  static ExpenseCategory parse(String value) {
    final normalizedValue = value.trim().toLowerCase();

    return ExpenseCategory.values.firstWhere(
      (category) => category.toString() == normalizedValue,
      orElse: () => ExpenseCategory.miscellaneous,
    );
  }
}
