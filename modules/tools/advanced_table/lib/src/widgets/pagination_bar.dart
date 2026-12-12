import 'package:flutter/material.dart';
import '../controllers/advanced_table_controller.dart';

class PaginationBar extends StatelessWidget {
  final AdvancedTableController controller;
  final List<int> pageSizeOptions;

  const PaginationBar({
    super.key,
    required this.controller,
    this.pageSizeOptions = const [25, 50, 100, 200],
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Text(controller.totalCount != null ? '${controller.totalCount} rows' : 'many rows'),
              const Spacer(),
              const Text('Rows per page:'),
              const SizedBox(width: 8),
              DropdownButton<int>(
                value: controller.pageSize,
                items: [
                  for (final s in pageSizeOptions) DropdownMenuItem(value: s, child: Text('$s')),
                ],
                onChanged: (v) {
                  if (v != null) controller.setPageSize(v);
                },
              ),
              const SizedBox(width: 16),
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: controller.page > 0 ? () => controller.setPage(controller.page - 1) : null,
              ),
              Text(controller.pageCount != null
                  ? '${controller.page + 1} / ${controller.pageCount}'
                  : '${controller.page + 1}'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed:
                    controller.hasNextPage ? () => controller.setPage(controller.page + 1) : null,
              ),
            ],
          ),
        );
      },
    );
  }
}
