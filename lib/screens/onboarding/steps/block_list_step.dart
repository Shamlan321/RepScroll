import 'package:flutter/material.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/design_system/neon_button.dart';
import '../../../widgets/app_selection_list.dart';

class BlockListStep extends StatefulWidget {
  final VoidCallback onComplete;
  final Function(List<String>) onAppsSelected;

  const BlockListStep({
    super.key,
    required this.onComplete,
    required this.onAppsSelected,
  });

  @override
  State<BlockListStep> createState() => _BlockListStepState();
}

class _BlockListStepState extends State<BlockListStep> {
  int _selectedCount = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 48),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Block List',
            style: AppTheme.headlineLarge,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Select the apps that steal your time.',
            style: AppTheme.bodyLarge,
          ),
        ),
        const SizedBox(height: 8),
        
        Expanded(
          child: AppSelectionList(
            onSelectionChanged: (count) {
              setState(() => _selectedCount = count);
            },
            onAppsSelected: widget.onAppsSelected,
          ),
        ),
        
        Padding(
          padding: const EdgeInsets.all(24),
          child: NeonButton(
            text: 'Finish Setup',
            onPressed: widget.onComplete,
            fullWidth: true,
            isPrimary: _selectedCount > 0,
          ),
        ),
      ],
    );
  }
}
