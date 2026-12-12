import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';

/// Ready-made "search everything" box — the single free-text search bar
/// modern data tools put above a table, alongside (not instead of)
/// per-column filters. Drop it above `AdvancedTableView`; it's entirely
/// optional and just a thin wrapper around
/// `controller.setGlobalSearch`/`clearGlobalSearch`.
class QuickSearchField extends StatefulWidget {
  final AdvancedTableController controller;
  final String hintText;

  const QuickSearchField({
    super.key,
    required this.controller,
    this.hintText = 'Search…',
  });

  @override
  State<QuickSearchField> createState() => _QuickSearchFieldState();
}

class _QuickSearchFieldState extends State<QuickSearchField> {
  late final TextEditingController _textController =
      TextEditingController(text: widget.controller.globalSearchQuery);

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final hasQuery = (widget.controller.globalSearchQuery ?? '').isNotEmpty;
        return TextField(
          controller: _textController,
          decoration: InputDecoration(
            hintText: widget.hintText,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: hasQuery
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () {
                      _textController.clear();
                      widget.controller.clearGlobalSearch();
                    },
                  )
                : null,
            isDense: true,
            filled: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          ),
          onChanged: widget.controller.setGlobalSearch,
        );
      },
    );
  }
}
