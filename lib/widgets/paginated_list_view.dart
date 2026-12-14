import 'package:flutter/material.dart';

class PaginatedListView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext, T) itemBuilder;
  final bool Function(T, String)? searchPredicate;
  final String searchHint;
  final String emptyMessage;
  final int pageSize;
  final EdgeInsetsGeometry padding;
  final IndexedWidgetBuilder? separatorBuilder;

  const PaginatedListView({
    super.key,
    required this.items,
    required this.itemBuilder,
    this.searchPredicate,
    this.searchHint = 'Search',
    this.emptyMessage = 'No matching records.',
    this.pageSize = 20,
    this.padding = const EdgeInsets.all(16),
    this.separatorBuilder,
  });

  @override
  State<PaginatedListView<T>> createState() => _PaginatedListViewState<T>();
}

class _PaginatedListViewState<T> extends State<PaginatedListView<T>> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _page = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PaginatedListView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _page = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final filtered = widget.searchPredicate == null || query.isEmpty
        ? widget.items
        : widget.items
              .where((item) => widget.searchPredicate!(item, query))
              .toList();
    final pageCount = filtered.isEmpty
        ? 1
        : (filtered.length / widget.pageSize).ceil();
    if (_page >= pageCount) _page = pageCount - 1;
    final pageItems = filtered
        .skip(_page * widget.pageSize)
        .take(widget.pageSize)
        .toList();

    return Column(
      children: [
        if (widget.searchPredicate != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value;
                _page = 0;
              }),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _page = 0;
                          });
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        Expanded(
          child: pageItems.isEmpty
              ? Center(child: Text(widget.emptyMessage))
              : ListView.separated(
                  padding: widget.padding,
                  itemCount: pageItems.length,
                  separatorBuilder:
                      widget.separatorBuilder ??
                      (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      widget.itemBuilder(context, pageItems[index]),
                ),
        ),
        _PaginationControls(
          page: _page,
          pageCount: pageCount,
          onPageChanged: (page) => setState(() => _page = page),
        ),
      ],
    );
  }
}

class PaginatedGridView<T> extends StatefulWidget {
  final List<T> items;
  final Widget Function(BuildContext, T) itemBuilder;
  final bool Function(T, String)? searchPredicate;
  final String searchHint;
  final String emptyMessage;
  final int pageSize;
  final EdgeInsetsGeometry padding;
  final SliverGridDelegate gridDelegate;

  const PaginatedGridView({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.gridDelegate,
    this.searchPredicate,
    this.searchHint = 'Search',
    this.emptyMessage = 'No matching records.',
    this.pageSize = 20,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  State<PaginatedGridView<T>> createState() => _PaginatedGridViewState<T>();
}

class _PaginatedGridViewState<T> extends State<PaginatedGridView<T>> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  int _page = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PaginatedGridView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items != widget.items) {
      _page = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final filtered = widget.searchPredicate == null || query.isEmpty
        ? widget.items
        : widget.items
              .where((item) => widget.searchPredicate!(item, query))
              .toList();
    final pageCount = filtered.isEmpty
        ? 1
        : (filtered.length / widget.pageSize).ceil();
    if (_page >= pageCount) _page = pageCount - 1;
    final pageItems = filtered
        .skip(_page * widget.pageSize)
        .take(widget.pageSize)
        .toList();

    return Column(
      children: [
        if (widget.searchPredicate != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (value) => setState(() {
                _query = value;
                _page = 0;
              }),
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _query = '';
                            _page = 0;
                          });
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
        Expanded(
          child: pageItems.isEmpty
              ? Center(child: Text(widget.emptyMessage))
              : GridView.builder(
                  padding: widget.padding,
                  gridDelegate: widget.gridDelegate,
                  itemCount: pageItems.length,
                  itemBuilder: (context, index) =>
                      widget.itemBuilder(context, pageItems[index]),
                ),
        ),
        _PaginationControls(
          page: _page,
          pageCount: pageCount,
          onPageChanged: (page) => setState(() => _page = page),
        ),
      ],
    );
  }
}

class _PaginationControls extends StatelessWidget {
  final int page;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  const _PaginationControls({
    required this.page,
    required this.pageCount,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            onPressed: page > 0 ? () => onPageChanged(page - 1) : null,
            icon: const Icon(Icons.chevron_left),
            tooltip: 'Previous page',
          ),
          for (var i = 0; i < pageCount; i++)
            TextButton(
              onPressed: i == page ? null : () => onPageChanged(i),
              child: Text('${i + 1}'),
            ),
          IconButton(
            onPressed: page + 1 < pageCount
                ? () => onPageChanged(page + 1)
                : null,
            icon: const Icon(Icons.chevron_right),
            tooltip: 'Next page',
          ),
        ],
      ),
    );
  }
}
