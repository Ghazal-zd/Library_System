import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/book.dart';
import '../../providers/admin_books_provider.dart';
import '../../providers/catalog_provider.dart';
import '../../services/books_service.dart';
import '../../widgets/book_cover.dart';
import '../../widgets/feedback.dart';

class BookFormScreen extends StatefulWidget {
  const BookFormScreen({super.key, this.bookId});

  final int? bookId;

  @override
  State<BookFormScreen> createState() => _BookFormScreenState();
}

class _BookFormScreenState extends State<BookFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _authorController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _priceController = TextEditingController();
  final _descriptionController = TextEditingController();

  int? _typeId;
  Book? _book;
  bool _loadingBook = false;
  bool _saving = false;
  String? _loadError;

  bool get _isEditing => widget.bookId != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final catalog = context.read<CatalogProvider>();
      if (catalog.types.isEmpty) await catalog.loadTypes();
      if (_isEditing) await _loadBook();
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadBook() async {
    setState(() {
      _loadingBook = true;
      _loadError = null;
    });

    try {
      final book = await context.read<BooksService>().fetchBook(widget.bookId!);
      if (!mounted) return;
      setState(() {
        _book = book;
        _typeId = book.bookTypeId;
        _titleController.text = book.title;
        _authorController.text = book.author;
        _quantityController.text = '${book.quantity}';
        _priceController.text = book.dailyPrice % 1 == 0
            ? book.dailyPrice.toInt().toString()
            : book.dailyPrice.toString();
        _descriptionController.text = book.description ?? '';
        _loadingBook = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = error.toString();
        _loadingBook = false;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_typeId == null) {
      showAppSnack(context, context.tr('selectCategory'), isError: true);
      return;
    }

    setState(() => _saving = true);

    final payload = {
      'title': _titleController.text.trim(),
      'author': _authorController.text.trim(),
      'book_type_id': _typeId,
      'quantity': int.tryParse(_quantityController.text.trim()) ?? 0,
      'daily_price': double.tryParse(_priceController.text.trim()) ?? 0,
      'description': _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
    };

    try {
      await context.read<AdminBooksProvider>().save(bookId: widget.bookId, payload: payload);
      if (!mounted) return;
      showAppSnack(context, context.tr(_isEditing ? 'bookUpdated' : 'bookCreated'));
      context.pop();
    } catch (error) {
      if (!mounted) return;
      setState(() => _saving = false);
      showAppSnack(context, error.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final types = context.watch<CatalogProvider>().types;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.tr(_isEditing ? 'editBook' : 'addNewBook'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: _loadingBook
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_loadError!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.tonal(onPressed: _loadBook, child: Text(context.tr('retry'))),
                      ],
                    ),
                  ),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    children: [
                      if (_book != null)
                        Center(
                          child: BookCover(book: _book!, width: 92, height: 124, borderRadius: 16),
                        ),
                      if (_book != null) const SizedBox(height: 20),
                      TextFormField(
                        controller: _titleController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.tr('bookTitle'),
                          prefixIcon: const Icon(Icons.menu_book_outlined),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().isEmpty ? context.tr('fieldRequired') : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _authorController,
                        textInputAction: TextInputAction.next,
                        decoration: InputDecoration(
                          labelText: context.tr('bookAuthor'),
                          prefixIcon: const Icon(Icons.person_outline_rounded),
                        ),
                        validator: (value) =>
                            (value ?? '').trim().isEmpty ? context.tr('fieldRequired') : null,
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        key: ValueKey('book-type-$_typeId'),
                        initialValue: _typeId,
                        decoration: InputDecoration(
                          labelText: context.tr('bookCategory'),
                          prefixIcon: const Icon(Icons.category_outlined),
                        ),
                        items: [
                          for (final type in types)
                            DropdownMenuItem(value: type.id, child: Text(type.name)),
                        ],
                        onChanged: (value) => setState(() => _typeId = value),
                        validator: (value) => value == null ? context.tr('selectCategory') : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _quantityController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                              decoration: InputDecoration(
                                labelText: context.tr('stockQuantity'),
                                prefixIcon: const Icon(Icons.inventory_2_outlined),
                              ),
                              validator: (value) {
                                final number = int.tryParse((value ?? '').trim());
                                if (number == null || number < 0) return context.tr('fieldRequired');
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: _priceController,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                              ],
                              decoration: InputDecoration(
                                labelText: context.tr('priceShort'),
                                prefixIcon: const Icon(Icons.payments_outlined),
                              ),
                              validator: (value) {
                                final number = double.tryParse((value ?? '').trim());
                                if (number == null || number < 0) return context.tr('fieldRequired');
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          labelText: context.tr('bookDescription'),
                          hintText: context.tr('bookDescriptionHint'),
                          alignLabelWithHint: true,
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton.icon(
                        onPressed: _saving ? null : _save,
                        icon: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.save_outlined, size: 19),
                        label: Text(context.tr('saveBook')),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        context.tr('managerNote'),
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
    );
  }
}
