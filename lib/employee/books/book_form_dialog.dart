import 'package:flutter/material.dart';

class BookFormDialog extends StatefulWidget {
  const BookFormDialog({
    super.key,
    required this.isArabic,
    required this.categories,
    this.initial,
  });

  final bool isArabic;
  final Map<int, String> categories; // id -> الاسم
  final Map<String, dynamic>? initial; // null يعني إضافة

  @override
  State<BookFormDialog> createState() => _BookFormDialogState();
}

class _BookFormDialogState extends State<BookFormDialog> {
  final formKey = GlobalKey<FormState>();
  late final data = <String, dynamic>{...?widget.initial};

  String tr(String en, String ar) => widget.isArabic ? ar : en;

  Widget field(
      String key,
      String label, {
        bool required = false,
        int? min,
        int? max,
        int? maxLength,
        bool decimal = false,
        int lines = 1,
      }) {
    final isNumber = min != null || decimal;

    return TextFormField(
      initialValue: data[key]?.toString(),
      decoration: InputDecoration(labelText: required ? '$label *' : label),
      maxLength: maxLength,
      maxLines: lines,
      keyboardType: isNumber ? TextInputType.number : null,
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return required ? tr('Required', 'مطلوب') : null;
        if (!isNumber) return null;

        final number = decimal ? double.tryParse(text) : int.tryParse(text);
        if (number == null ||
            number < (min ?? 0) ||
            (max != null && number > max)) {
          return tr('Invalid value', 'قيمة غير صحيحة');
        }
        return null;
      },
      onSaved: (value) {
        final text = value!.trim();
        data[key] = text.isEmpty
            ? null
            : decimal
            ? double.parse(text)
            : min != null
            ? int.parse(text)
            : text;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.initial == null;

    return AlertDialog(
      title: Text(isNew
          ? tr('Add book', 'إضافة كتاب')
          : tr('Edit book', 'تعديل الكتاب')),
      content: SizedBox(
        width: 420,
        child: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              children: [
                DropdownButtonFormField<int>(
                  initialValue: data['category_id'] as int?,
                  decoration: InputDecoration(
                    labelText: '${tr('Category', 'التصنيف')} *',
                  ),
                  items: [
                    for (final c in widget.categories.entries)
                      DropdownMenuItem(value: c.key, child: Text(c.value)),
                  ],
                  onChanged: (value) => data['category_id'] = value,
                  validator: (value) =>
                  value == null ? tr('Required', 'مطلوب') : null,
                ),
                field('title', tr('Title', 'اسم الكتاب'),
                    required: true, maxLength: 255),
                field('author', tr('Author', 'المؤلف'),
                    required: true, maxLength: 255),
                field('price', tr('Price per day', 'سعر اليوم'),
                    required: true, decimal: true),
                field('description', tr('Description', 'الوصف'), lines: 3),
                field('cover_image', tr('Cover link', 'رابط الغلاف')),
                field('publisher', tr('Publisher', 'دار النشر')),
                field('publication_year', tr('Year', 'سنة النشر'),
                    min: 1000, max: 2100),
                field('pages', tr('Pages', 'عدد الصفحات'), min: 1),
                if (isNew)
                  field('quantity', tr('Copies', 'عدد النسخ'), min: 1, max: 100),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('Cancel', 'إلغاء')),
        ),
        FilledButton(
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            formKey.currentState!.save();
            Navigator.pop(context, data);
          },
          child: Text(tr('Save', 'حفظ')),
        ),
      ],
    );
  }
}