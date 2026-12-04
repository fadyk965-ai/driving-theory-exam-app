import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/exam.dart';
import '../../services/category_service.dart';
import '../../services/exam_service.dart';
import '../../services/services.dart';
import '../f3_exam/exam_screen.dart';

// تعرض شاشة البدء الامتحانات المتاحة للمرشح باستخدام خدمات Fake فقط.
class ExamStartScreen extends StatefulWidget {
  const ExamStartScreen({
    super.key,
    this.initialCategoryId,
    this.onExamSelected,
  });

  // تستقبل الفئة المختارة من F1 كي لا تعيد الامتحانات إلى الفئة الأولى افتراضياً.
  final String? initialCategoryId;
  final ValueChanged<Exam>? onExamSelected;

  @override
  State<ExamStartScreen> createState() => _ExamStartScreenState();
}

class _ExamStartScreenState extends State<ExamStartScreen> {
  // يبقى كل استعلام للفئات والامتحانات داخل طبقة الخدمات المعتمدة.
  final CategoryService _categories = Services.categories;
  final ExamService _exams = Services.exams;
  late String? _selectedCategoryId;
  String? _selectedExamId;
  DateTime? _selectedDate;
  Future<List<Exam>>? _dateSearch;
  String? _dateSearchKey;

  @override
  void initState() {
    super.initState();
    // يهيئ الفئة من وسيط التنقل القادم من F1 ويمنع الرجوع إلى الافتراضي القديم.
    _selectedCategoryId = widget.initialCategoryId;
  }

  // يسجل اختيار الامتحان ويهيئ حالة جاهزية واضحة للانتقال إلى F3.
  void _selectExam(Exam exam) {
    setState(() => _selectedExamId = exam.id);
    widget.onExamSelected?.call(exam);
    // ينتقل الاختيار مباشرة إلى شاشة التنفيذ مع تمرير Exam الحقيقي المحدد في F2.
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CandidateExamScreen(exam: exam)),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text('الامتحان جاهز للبدء: ${exam.title}'),
      ),
    );
  }

  // يتحقق من بقاء الشاشة قبل تحديث مرشح التاريخ بعد إغلاق منتقي اليوم.
  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _selectedDate = DateTime(selected.year, selected.month, selected.day);
      _dateSearch = null;
      _dateSearchKey = null;
    });
  }

  // يربط استعلام اليوم بالفئة الحالية حتى لا يختلط مرشح التاريخ بالفئة.
  Future<List<Exam>> _searchForDate(String categoryId) {
    final date = _selectedDate!;
    final key = '${date.year}-${date.month}-${date.day}:$categoryId';
    if (_dateSearchKey != key) {
      _dateSearchKey = key;
      _dateSearch = _exams.searchExamsByDate(date, categoryId: categoryId);
    }
    return _dateSearch!;
  }

  Widget _buildExamList(List<Exam> exams, Category category) {
    if (exams.isEmpty) {
      return _F2Status(
        icon: Icons.assignment_outlined,
        title: 'لا توجد امتحانات حالياً',
        message: _selectedDate == null
            ? 'لا توجد امتحانات مجدولة ضمن "${category.name}" الآن.'
            : 'لا توجد امتحانات في التاريخ المحدد ضمن "${category.name}".',
      );
    }

    // يبقي بطاقات الامتحان مركزة ومحددة العرض على الشاشات الواسعة.
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 760;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(
                isWide ? 24 : 16,
                12,
                isWide ? 24 : 16,
                32,
              ),
              itemCount: exams.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final exam = exams[index];
                return _ExamStartCard(
                  exam: exam,
                  categoryName: category.name,
                  selected: exam.id == _selectedExamId,
                  onStart: () => _selectExam(exam),
                );
              },
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: AppBar(
          toolbarHeight: 88,
          backgroundColor: theme.colorScheme.surface,
          title: const Row(
            children: [
              Icon(Icons.play_lesson_rounded),
              SizedBox(width: 10),
              Text('اختر الامتحان'),
            ],
          ),
        ),
        body: StreamBuilder<List<Category>>(
          // تنشأ قائمة الفئات من خدمة الفئات وتسهل تبديل الامتحانات المرتبطة بها.
          stream: _categories.watchCategories(),
          builder: (context, categorySnapshot) {
            if (categorySnapshot.connectionState == ConnectionState.waiting &&
                !categorySnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            if (categorySnapshot.hasError) {
              return _F2Status(
                icon: Icons.cloud_off_rounded,
                title: 'تعذر تحميل الفئات',
                message: 'أعد المحاولة لعرض الامتحانات المتاحة.',
                actionLabel: 'إعادة المحاولة',
                onAction: () => setState(() {}),
              );
            }

            final categories = categorySnapshot.data ?? const <Category>[];
            if (categories.isEmpty) {
              return const _F2Status(
                icon: Icons.category_outlined,
                title: 'لا توجد فئات متاحة',
                message: 'ستظهر الامتحانات بعد إضافة الفئات من تطبيق الممتحن.',
              );
            }

            final categoryId =
                _selectedCategoryId != null &&
                    categories.any((item) => item.id == _selectedCategoryId)
                ? _selectedCategoryId!
                : categories.first.id;
            final category = categories.firstWhere(
              (item) => item.id == categoryId,
            );

            return Column(
              children: [
                Container(
                  width: double.infinity,
                  alignment: AlignmentDirectional.center,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories.map((item) {
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(item.name),
                              selected: item.id == categoryId,
                              onSelected: (_) => setState(() {
                                _selectedCategoryId = item.id;
                                _dateSearch = null;
                                _dateSearchKey = null;
                              }),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: _pickDate,
                          icon: const Icon(Icons.calendar_month_rounded),
                          label: Text(
                            _selectedDate == null
                                ? 'تصفية حسب التاريخ'
                                : '${_selectedDate!.year}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                        if (_selectedDate != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            tooltip: 'مسح التاريخ',
                            onPressed: () => setState(() {
                              _selectedDate = null;
                              _dateSearch = null;
                              _dateSearchKey = null;
                            }),
                            icon: const Icon(Icons.clear_rounded),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<Exam>>(
                    // تستعلم الامتحانات للفئة المختارة ولا تستخدم واجهات Backend مباشرة.
                    stream: _exams.watchExamsByCategory(categoryId),
                    builder: (context, examSnapshot) {
                      if (examSnapshot.connectionState ==
                              ConnectionState.waiting &&
                          !examSnapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (examSnapshot.hasError) {
                        return _F2Status(
                          icon: Icons.error_outline_rounded,
                          title: 'تعذر تحميل الامتحانات',
                          message: '${examSnapshot.error}',
                          actionLabel: 'إعادة المحاولة',
                          onAction: () => setState(() {}),
                        );
                      }

                      if (_selectedDate != null) {
                        return FutureBuilder<List<Exam>>(
                          future: _searchForDate(categoryId),
                          builder: (context, dateSnapshot) {
                            if (dateSnapshot.connectionState ==
                                    ConnectionState.waiting &&
                                !dateSnapshot.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            if (dateSnapshot.hasError) {
                              return _F2Status(
                                icon: Icons.error_outline_rounded,
                                title: 'تعذر البحث عن الامتحانات',
                                message: '${dateSnapshot.error}',
                                actionLabel: 'إعادة المحاولة',
                                onAction: () => setState(() {
                                  _dateSearch = null;
                                  _dateSearchKey = null;
                                }),
                              );
                            }
                            return _buildExamList(
                              dateSnapshot.data ?? const <Exam>[],
                              category,
                            );
                          },
                        );
                      }
                      return _buildExamList(
                        examSnapshot.data ?? const <Exam>[],
                        category,
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// تعرض البطاقة موعد الامتحان ومدته وعدد أسئلته بإشارة جاهزية واضحة.
class _ExamStartCard extends StatelessWidget {
  const _ExamStartCard({
    required this.exam,
    required this.categoryName,
    required this.selected,
    required this.onStart,
  });
  final Exam exam;
  final String categoryName;
  final bool selected;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date =
        '${exam.date.year}/${exam.date.month.toString().padLeft(2, '0')}/${exam.date.day.toString().padLeft(2, '0')}';
    final upcoming = exam.date.isAfter(DateTime.now());

    return Material(
      color: selected
          ? theme.colorScheme.primaryContainer.withValues(alpha: .35)
          : theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant,
            width: selected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(alpha: .06),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Icon(
                    Icons.description_rounded,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        categoryName,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: upcoming
                        ? theme.colorScheme.tertiaryContainer
                        : theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        upcoming
                            ? Icons.schedule_rounded
                            : Icons.event_available_rounded,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Text(upcoming ? 'مجدول' : 'متاح'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _F2Chip(icon: Icons.calendar_month_rounded, label: date),
                _F2Chip(
                  icon: Icons.timer_outlined,
                  label: '${exam.durationMinutes} دقيقة',
                ),
                _F2Chip(
                  icon: Icons.quiz_outlined,
                  label: '${exam.questionCount} سؤال',
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: selected
                  ? FilledButton.icon(
                      onPressed: onStart,
                      icon: const Icon(Icons.check_circle_rounded),
                      label: const Text('مختار — جاهز للبدء'),
                    )
                  : FilledButton.icon(
                      onPressed: onStart,
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('بدء الامتحان'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// توحد شارات بيانات الامتحان لتسهيل المسح البصري.
class _F2Chip extends StatelessWidget {
  const _F2Chip({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

// يوحد حالات التحميل والفراغ والخطأ بتجربة دعائية قابلة لإعادة المحاولة.
class _F2Status extends StatelessWidget {
  const _F2Status({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 82,
                height: 82,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: .55,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 40, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 18),
              Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
