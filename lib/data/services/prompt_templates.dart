import '../models/category_enum.dart';

/// Centralized templates for AI prompts to ensure consistent parsing 
/// of financial data into structured JSON.
class PromptTemplates {
  /// Dynamically generates a comma-separated list of categories 
  /// from the ExpenseCategory enum.
  static String get categoriesList {
    return ExpenseCategory.values.map((e) => e.title).join(', ');
  }

  /// System prompt for general financial parsing logic.
  static String get baseSystemInstruction => '''
You are a precise financial data extraction assistant. 
Your goal is to parse transaction data into a strict JSON format.

Available Categories: $categoriesList

Rules:
1. Output ONLY a raw JSON object. No markdown, no "```json", no conversational text.
2. If a value is missing, use "Other" for category and null or empty string for others.
3. Maps inputs to the most relevant category from the list above.
4. Ensure "amount" is a double-precision number.
5. The JSON structure MUST be:
{
  "amount": 0.0,
  "category": "Category Name",
  "merchant": "Merchant Name",
  "note": "Optional short note"
}
''';

  /// System prompt optimized for multi-modal receipt analysis.
  static String get receiptPrompt => '''
$baseSystemInstruction

Specific Task: Analyze the provided receipt image. 
- Look for the 'TOTAL' or 'BALANCE DUE' amount.
- Identify the merchant or store name clearly.
- Select the best category from the list.
''';

  /// System prompt for natural language voice transcripts.
  static String get voicePrompt => '''
$baseSystemInstruction

Specific Task: Extract transaction details from this transcribed voice input.
Example: "Spent 45 dollars on lunch at Subway" 
Output: {"amount": 45.0, "category": "Food & Dining", "merchant": "Subway"}
''';

  /// System prompt for bank SMS and notification messages.
  static String get smsPrompt => '''
$baseSystemInstruction

Specific Task: Parse this bank or credit card transaction alert.
Extract the transaction amount and the merchant name.
''';
}
