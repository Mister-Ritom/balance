import 'dart:io';
import 'dart:ui';

import 'package:balance/data/models/category_enum.dart';
import 'package:balance/ui/widgets/date_time_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../state/wallet_controller.dart';
import '../../../ui/theme/app_theme.dart';
import '../../../ui/widgets/dashed_rrect.dart';

class ManualEntryScreen extends ConsumerStatefulWidget {
  const ManualEntryScreen({super.key});

  @override
  ConsumerState<ManualEntryScreen> createState() => _ManualEntryScreenState();
}

class _ManualEntryScreenState extends ConsumerState<ManualEntryScreen> {
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  bool _saving = false;

  static const Color _primaryRed = Color(0xFFBA1A20);
  static const Color _secondaryContainer = Color(0xFFFFDAD2);
  static const Color _onSecondaryContainer = Color(0xFF703629);
  static const Color _tertiaryContainer = Color(0xFFCBE6FF);
  static const Color _tertiary = Color(0xFF21638D);

  XFile? _imageFile;
  void _onImagePicked(XFile? file) {
    setState(() => _imageFile = file);
  }

  int _parseAmountCents() {
    final raw = _amountController.text.trim().replaceAll(',', '');
    final value = double.tryParse(raw) ?? 0;
    return (value * 100).round();
  }

  Future<void> _save() async {
    final cents = _parseAmountCents();
    if (cents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter an amount greater than 0')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await ref
          .read(walletControllerProvider.notifier)
          .addManualExpense(
            amountCents: cents,
            category: 'Dining & Drinks',
            note: _noteController.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaction saved locally and synced')),
      );
      Navigator.of(context).maybePop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Save failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                _TopNav(
                  title: 'New Expense',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 220),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            children: [
                              const SizedBox(height: 28),
                              _HeroAmount(
                                primary: _primaryRed,
                                amountController: _amountController,
                              ),
                              const SizedBox(height: 24),
                              _FormGrid(
                                primary: _primaryRed,
                                secondaryContainer: _secondaryContainer,
                                onSecondaryContainer: _onSecondaryContainer,
                                tertiaryContainer: _tertiaryContainer,
                                tertiary: _tertiary,
                                noteController: _noteController,
                                selectedDate: DateTime.now(),
                                selectedTime: TimeOfDay.now(),
                                imageFile: _imageFile,
                                onImagePicked: _onImagePicked,
                              ),
                              const SizedBox(height: 40),
                              _SaveButton(
                                primary: _primaryRed,
                                loading: _saving,
                                onTap: _save,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const _BottomShell(),
        ],
      ),
    );
  }
}

class _TopNav extends StatelessWidget {
  const _TopNav({required this.title, required this.onBack});
  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppTheme.background,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: onBack,
            child: const Icon(
              Symbols.arrow_back,
              color: Color(0xFFBA1A20),
              weight: 700,
            ),
          ),
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }
}

class _HeroAmount extends StatelessWidget {
  const _HeroAmount({required this.primary, required this.amountController});
  final Color primary;
  final TextEditingController amountController;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'Transaction Amount'.toUpperCase(),
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: 1.8,
            fontSize: 10,
            color: const Color(0xFF8C4D3F),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Opacity(
              opacity: 0.50,
              child: Text(
                r'$',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 24,
                  color: AppTheme.onSurfaceVariant,
                  fontFamily: GoogleFonts.unbounded().fontFamily,
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 200,
              child: TextField(
                textAlign: TextAlign.center,
                decoration: const InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  hintText: '0.00',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: <TextInputFormatter>[
                  FilteringTextInputFormatter.digitsOnly,
                ],
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 56,
                  letterSpacing: -1.0,
                  fontFamily: GoogleFonts.unbounded().fontFamily,
                ),
                controller: amountController,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FormGrid extends StatelessWidget {
  const _FormGrid({
    required this.primary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.tertiaryContainer,
    required this.tertiary,
    required this.noteController,
    required this.selectedDate,
    required this.selectedTime,
    required this.imageFile,
    required this.onImagePicked,
  });

  final Color primary;
  final Color secondaryContainer;
  final Color onSecondaryContainer;
  final Color tertiaryContainer;
  final Color tertiary;
  final TextEditingController noteController;
  final XFile? imageFile;

  final DateTime selectedDate;
  final TimeOfDay selectedTime;

  final Function(XFile?) onImagePicked;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final isNarrow = c.maxWidth < 420;
        final gap = 16.0;

        Widget twoCol(Widget a, Widget b) {
          if (isNarrow) {
            return Column(children: [a, const SizedBox(height: 16), b]);
          }
          return Row(
            children: [
              Expanded(child: a),
              const SizedBox(width: 16),
              Expanded(child: b),
            ],
          );
        }

        return Column(
          children: [
            _CategoryPicker(
              secondaryContainer: secondaryContainer,
              onSecondaryContainer: onSecondaryContainer,
              selectedCategory: ExpenseCategory.foodAndDining,
              onChanged: (ExpenseCategory value) {},
            ),
            const SizedBox(height: 16),
            twoCol(
              DatePickerCard(
                selectedDate: selectedDate,
                iconColor: primary,
                onDateSelected: (date) {},
              ),
              TimePickerCard(
                selectedTime: selectedTime,
                iconColor: primary,
                onTimeSelected: (time) {},
              ),
            ),
            const SizedBox(height: 16),
            _NoteCard(controller: noteController),
            SizedBox(height: gap),
            _AttachPhotoCard(
              tertiaryContainer: tertiaryContainer,
              tertiary: tertiary,
              imageFile: imageFile,
              onImagePicked: onImagePicked,
            ),
          ],
        );
      },
    );
  }
}

class _CategoryPicker extends StatelessWidget {
  const _CategoryPicker({
    required this.selectedCategory,
    required this.onChanged,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
  });

  final ExpenseCategory selectedCategory;
  final ValueChanged<ExpenseCategory> onChanged;
  final Color secondaryContainer;
  final Color onSecondaryContainer;

  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "SELECT CATEGORY",
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.2,
                color: onSecondaryContainer.withValues(alpha: 0.5),
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: ExpenseCategory.values.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final category = ExpenseCategory.values[index];
                  final isSelected = category == selectedCategory;

                  return InkWell(
                    onTap: () {
                      onChanged(category);
                      Navigator.pop(context);
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? secondaryContainer
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            category.icon,
                            color: onSecondaryContainer,
                            size: 24,
                          ),
                          const SizedBox(width: 16),
                          Text(
                            category.title,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: isSelected
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                              color: onSecondaryContainer,
                            ),
                          ),
                          const Spacer(),
                          if (isSelected)
                            Icon(
                              Symbols.check_circle,
                              color: onSecondaryContainer,
                              size: 20,
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPicker(context),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: secondaryContainer,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: onSecondaryContainer,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    selectedCategory.icon,
                    size: 30,
                    color: secondaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Category'.toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                        fontSize: 10,
                        color: onSecondaryContainer.withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      selectedCategory.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 22,
                        color: onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Icon(
              Symbols.expand_more,
              color: onSecondaryContainer.withValues(alpha: 0.40),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard({required this.controller});
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Note'.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1.6,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            decoration: const InputDecoration(
              border: InputBorder.none,
              isCollapsed: true,
              hintText: 'What was this for?',
            ),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachPhotoCard extends StatelessWidget {
  const _AttachPhotoCard({
    required this.imageFile,
    required this.onImagePicked,
    required this.tertiaryContainer,
    required this.tertiary,
  });

  final XFile? imageFile;
  final ValueChanged<XFile?> onImagePicked;
  final Color tertiaryContainer;
  final Color tertiary;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80, // Optimized for "Receipts or memories"
    );

    if (pickedFile != null) {
      onImagePicked(XFile(pickedFile.path));
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _pickImage,
      child: imageFile == null ? _buildPlaceholder() : _buildImagePreview(),
    );
  }

  // Your original design for the empty state
  Widget _buildPlaceholder() {
    return DashedRRect(
      color: tertiary.withValues(alpha: 0.20),
      strokeWidth: 2,
      dash: 8,
      gap: 6,
      radius: 24,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: tertiaryContainer.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: tertiaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Icon(Symbols.add_a_photo, color: tertiary, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              'Attach Photo from gallery',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ).copyWith(color: tertiary),
            ),
            const SizedBox(height: 4),
            Text(
              'Receipts or memories'.toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 10,
                letterSpacing: 1.6,
                color: tertiary.withValues(alpha: 0.60),
              ),
            ),
          ],
        ),
      ),
    );
  }

  ImageProvider _getImageProvider() {
    if (imageFile == null) {
      return const NetworkImage(
        'https://via.placeholder.com/400x300.png?text=No+Image',
      );
    }
    if (kIsWeb) {
      return NetworkImage(imageFile!.path);
    }
    return FileImage(File(imageFile!.path));
  }

  // The design for when an image is picked
  Widget _buildImagePreview() {
    return Container(
      width: double.infinity,
      height: 180, // Fixed height for consistency
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        image: DecorationImage(image: _getImageProvider(), fit: BoxFit.cover),
      ),
      child: Stack(
        children: [
          // Semi-transparent overlay to make the button pop
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                color: Colors.black.withValues(alpha: 0.1),
              ),
            ),
          ),
          // Change/Remove Button
          Positioned(
            top: 12,
            right: 12,
            child: GestureDetector(
              onTap: () => onImagePicked(null), // Clear image
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: const Icon(Symbols.close, size: 20, color: Colors.black),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends StatelessWidget {
  const _SaveButton({
    required this.primary,
    required this.onTap,
    required this.loading,
  });
  final Color primary;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: loading ? null : onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 24),
        decoration: BoxDecoration(
          color: primary,
          borderRadius: BorderRadius.circular(AppTheme.rFull),
          boxShadow: [
            BoxShadow(
              color: primary.withValues(alpha: 0.20),
              blurRadius: 24,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: loading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Save Transaction',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }
}

class _BottomShell extends StatelessWidget {
  const _BottomShell();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: ClipRRect(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppTheme.rXl),
          topRight: Radius.circular(AppTheme.rXl),
        ),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
            color: Colors.white.withValues(alpha: 0.80),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                _ShellItem(icon: Symbols.search, label: 'Search'),
                _ShellCenterAdd(),
                _ShellItem(icon: Symbols.mic, label: 'Voice'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellItem extends StatelessWidget {
  const _ShellItem({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.grey, size: 22),
          const SizedBox(height: 4),
          Text(
            label.toUpperCase(),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 10,
              letterSpacing: 1.6,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShellCenterAdd extends StatelessWidget {
  const _ShellCenterAdd();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFFBA1A20),
        borderRadius: BorderRadius.circular(AppTheme.rFull),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFBA1A20).withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.add, color: Colors.white),
          SizedBox(height: 2),
          Text(
            'Add',
            style: TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}
