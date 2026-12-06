import 'package:flutter/material.dart';

class PaginationFooter extends StatelessWidget {
  final bool hasMore;
  final bool loading;
  final int loadedCount;
  final VoidCallback onLoadMore;

  const PaginationFooter({
    super.key,
    required this.hasMore,
    required this.loading,
    required this.loadedCount,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (!hasMore && !loading) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: Text(
            "$loadedCount items loaded",
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: loading
            ? const CircularProgressIndicator()
            : OutlinedButton.icon(
                onPressed: onLoadMore,
                icon: const Icon(Icons.expand_more),
                label: Text("Load more ($loadedCount loaded)"),
              ),
      ),
    );
  }
}
