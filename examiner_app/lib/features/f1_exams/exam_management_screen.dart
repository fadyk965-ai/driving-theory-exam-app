import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../models/exam.dart';
import '../../models/question.dart';
import '../../services/category_service.dart';
import '../../services/exam_service.dart';
import '../../services/services.dart';

// إدارة الامتحانات في التطبيق الممتحن عبر خدمات Fake المعتمدة فقط.
class ExamManagementScreen extends StatefulWidget {
  const ExamManagementScreen({super.key});

  @override
  State<ExamManagementScreen> createState() => _ExamManagementScreenState();
}

class _ExamManagementScreenState extends State<ExamManagementScreen> {
  // تجري الواجهة جميع البيانات عبر واجهات الخدمات، دون Firebase مباشرة.
  final CategoryService _categories = Services.categories;
  final ExamService _exams = Services.exams;
  String? _selectedCategoryId;
  bool _isSubmitting = false;

  // تؤجل هذه الدالة تحرير المتحكمات حتى ينتهي حذف Route الحواري من الشجرة.
  Future<void> _disposeDialogControllers(
    TextEditingController titleController,
    TextEditingController durationController,
    List<_QuestionDraft> questionDrafts,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    titleController.dispose();
    durationController.dispose();
    for (final draft in questionDrafts) {
      draft.textController.dispose();
    }
  }

  // يصمم حقل النموذج الموحد بعلامة وألوان متناسقة مع باقي التطبيق.
  InputDecoration _fieldDecoration(
    BuildContext context,
    String label,
    IconData icon,
  ) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon),
      filled: true,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: Theme.of(context).colorScheme.outlineVariant,
        ),
      ),
    );
  }

  // يؤسس حواراً للتحقق وإنشاء الامتحان مع تاريخ ومدة وعدد أسئلة حقيقي.
  Future<void> _showCreateDialog(List<Category> categories) async {
    if (categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أضف فئة أولاً قبل إنشاء الامتحان')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final durationController = TextEditingController(text: '20');
    final questionDrafts = <_QuestionDraft>[_QuestionDraft()];
    final removedQuestionDrafts = <_QuestionDraft>[];
    var categoryId = _selectedCategoryId ?? categories.first.id;
    var date = DateTime.now().add(const Duration(days: 1));
    var showFinalScore = true;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: const Row(
              children: [
                Icon(Icons.quiz_rounded),
                SizedBox(width: 10),
                Text('إنشاء امتحان جديد'),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: titleController,
                        decoration: _fieldDecoration(
                          dialogContext,
                          'عنوان الامتحان',
                          Icons.edit_rounded,
                        ),
                        // يمنع إنشاء عنوان فارغ أو قصير جداً.
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'يجب إدخال عنوان الامتحان';
                          if (text.length < 3) return 'العنوان قصير جداً';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: categoryId,
                        decoration: _fieldDecoration(
                          dialogContext,
                          'الفئة',
                          Icons.category_rounded,
                        ),
                        items: categories.map((category) {
                          return DropdownMenuItem(
                            value: category.id,
                            child: Text(category.name),
                          );
                        }).toList(),
                        onChanged: (value) => setDialogState(
                          () => categoryId = value ?? categoryId,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: durationController,
                        keyboardType: TextInputType.number,
                        decoration: _fieldDecoration(
                          dialogContext,
                          'المدة بالدقائق',
                          Icons.timer_outlined,
                        ),
                        // يتحقق من حدود المدة المقبولة للامتحان.
                        validator: (value) {
                          final minutes = int.tryParse(value?.trim() ?? '');
                          if (minutes == null || minutes < 5) {
                            return 'الحد الأدنى 5 دقائق';
                          }
                          if (minutes > 240) return 'الحد الأقصى 240 دقيقة';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('إظهار النتيجة النهائية للمرشح'),
                        value: showFinalScore,
                        onChanged: (value) =>
                            setDialogState(() => showFinalScore = value),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'الأسئلة (${questionDrafts.length})',
                              style: Theme.of(dialogContext)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: questionDrafts.length >= 100
                                ? null
                                : () => setDialogState(() {
                                    final draft = _QuestionDraft();
                                    questionDrafts.add(draft);
                                  }),
                            icon: const Icon(Icons.add_rounded),
                            label: const Text('إضافة سؤال'),
                          ),
                        ],
                      ),
                      if (questionDrafts.isEmpty)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Text('أضف سؤالاً واحداً على الأقل'),
                        ),
                      for (
                        var index = 0;
                        index < questionDrafts.length;
                        index++
                      )
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'السؤال ${index + 1}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'حذف السؤال',
                                      onPressed: () => setDialogState(
                                        () => removedQuestionDrafts.add(
                                          questionDrafts.removeAt(index),
                                        ),
                                      ),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                                TextFormField(
                                  controller:
                                      questionDrafts[index].textController,
                                  decoration: _fieldDecoration(
                                    dialogContext,
                                    'نص السؤال',
                                    Icons.help_outline_rounded,
                                  ),
                                  validator: (value) =>
                                      value == null || value.trim().isEmpty
                                      ? 'أدخل نص السؤال'
                                      : null,
                                ),
                                const SizedBox(height: 8),
                                RadioGroup<int>(
                                  groupValue:
                                      questionDrafts[index].correctIndex,
                                  onChanged: (value) {
                                    if (value != null) {
                                      setDialogState(
                                        () =>
                                            questionDrafts[index].correctIndex =
                                                value,
                                      );
                                    }
                                  },
                                  child: Column(
                                    children: [
                                      for (var answer = 0; answer < 2; answer++)
                                        RadioListTile<int>(
                                          contentPadding: EdgeInsets.zero,
                                          dense: true,
                                          title: Text(
                                            answer == 0 ? 'صح' : 'خطأ',
                                          ),
                                          value: answer,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: Theme.of(
                              dialogContext,
                            ).colorScheme.outlineVariant,
                          ),
                        ),
                        leading: const Icon(Icons.calendar_month_rounded),
                        title: const Text('موعد الامتحان'),
                        subtitle: Text(
                          '${date.year}/${date.month}/${date.day}',
                        ),
                        trailing: const Icon(Icons.edit_calendar_outlined),
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: dialogContext,
                            initialDate: date,
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(
                              const Duration(days: 365),
                            ),
                          );
                          // يتحقق السياق قبل تحديث الحوار بعد إغلاق منتقي التاريخ.
                          if (picked != null && dialogContext.mounted) {
                            setDialogState(() => date = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              OutlinedButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('إلغاء'),
              ),
              FilledButton.icon(
                onPressed: () {
                  // يمرر أسئلة صح/خطأ والنتيجة المختارة عبر عقد الإنشاء الموجود.
                  if (questionDrafts.isNotEmpty &&
                      (formKey.currentState?.validate() ?? false)) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                icon: const Icon(Icons.save_rounded),
                label: const Text('إنشاء الامتحان'),
              ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) {
      await _disposeDialogControllers(titleController, durationController, [
        ...questionDrafts,
        ...removedQuestionDrafts,
      ]);
      return;
    }

    if (confirmed != true) {
      await _disposeDialogControllers(titleController, durationController, [
        ...questionDrafts,
        ...removedQuestionDrafts,
      ]);
      return;
    }

    final title = titleController.text.trim();
    final duration = int.parse(durationController.text.trim());
    final questions = questionDrafts
        .asMap()
        .entries
        .map(
          (entry) => Question(
            text: entry.value.textController.text.trim(),
            options: const ['صح', 'خطأ'],
            correctIndex: entry.value.correctIndex,
            order: entry.key,
          ),
        )
        .toList();
    await _disposeDialogControllers(titleController, durationController, [
      ...questionDrafts,
      ...removedQuestionDrafts,
    ]);

    // تنتقل الخدمة لحالة الإرسال لمنع تكرار إنشاء الامتحان.
    // يتحقق من بقاء الشاشة حية قبل بدء انتقال الحالة بعد إغلاق الحوار.
    if (!mounted) return;
    setState(() => _isSubmitting = true);
    try {
      final exam = Exam(
        title: title,
        categoryId: categoryId,
        date: date,
        durationMinutes: duration,
        questionCount: questions.length,
        showFinalScore: showFinalScore,
      );
      await _exams.createExam(exam, questions);
      if (!mounted) return;
      setState(() => _selectedCategoryId = categoryId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تم إنشاء الامتحان "$title"'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تعذر إنشاء الامتحان: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // يحمي الحذف بتأكيد واضح ويستدعي الخدمة فقط بعد موافقة المستخدم.
  Future<void> _confirmDelete(Exam exam) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          icon: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Theme.of(dialogContext).colorScheme.errorContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.delete_forever_rounded,
              color: Theme.of(dialogContext).colorScheme.error,
            ),
          ),
          title: const Text('حذف الامتحان؟'),
          content: Text(
            'سيتم حذف "${exam.title}" وجميع أسئلته نهائياً.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              icon: const Icon(Icons.delete_outline),
              label: const Text('حذف'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;

    // يمنع استدعاء setState بعد تفكيك شاشة الامتحانات خلال تأكيد الحذف.
    if (!mounted) return;
    setState(() => _isSubmitting = true);
    try {
      await _exams.deleteExam(exam.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تم حذف "${exam.title}"'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تعذر حذف الامتحان: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // يعرض الأسئلة الحقيقية في لوحة سفلية دون تعديل بيانات الامتحان.
  Future<void> _openDetails(Exam exam) async {
    if (!mounted) return;

    // يثبت مستقبل الأسئلة قبل فتح اللوحة حتى لا تُعاد إنشاءه عند كل إعادة بناء.
    final questionsFuture = _exams.getQuestions(exam.id);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: FutureBuilder<List<Question>>(
          future: questionsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 260,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return SizedBox(
                height: 260,
                child: _F2Status(
                  icon: Icons.error_outline,
                  title: 'تعذر تحميل الأسئلة',
                  message: '${snapshot.error}',
                ),
              );
            }
            final questions = snapshot.data ?? const <Question>[];
            return ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 620),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    margin: const EdgeInsets.only(top: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                exam.title,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${questions.length} سؤال • ${exam.durationMinutes} دقيقة',
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: questions.isEmpty
                        ? const _F2Status(
                            icon: Icons.quiz_outlined,
                            title: 'لا توجد أسئلة',
                            message: 'لم يضف هذا الامتحان أسئلة بعد.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            itemCount: questions.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, index) {
                              final question = questions[index];
                              return Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.outlineVariant,
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    CircleAvatar(
                                      radius: 16,
                                      child: Text('${index + 1}'),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            question.text,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            '${question.options.length} خيارات',
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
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
              Icon(Icons.assignment_rounded),
              SizedBox(width: 10),
              Text('إدارة الامتحانات'),
            ],
          ),
        ),
        body: StreamBuilder<List<Category>>(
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
                message: 'أعد المحاولة لعرض الفئات والامتحانات.',
                actionLabel: 'إعادة المحاولة',
                onAction: () => setState(() {}),
              );
            }

            final categories = categorySnapshot.data ?? const <Category>[];
            if (categories.isEmpty) {
              return const _F2Status(
                icon: Icons.category_outlined,
                title: 'لا توجد فئات',
                message: 'أضف فئة من شاشة F1 قبل إنشاء امتحانات جديدة.',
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
                              onSelected: (_) =>
                                  setState(() => _selectedCategoryId = item.id),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                    child: FilledButton.icon(
                      onPressed: _isSubmitting
                          ? null
                          : () => _showCreateDialog(categories),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('إنشاء امتحان'),
                    ),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<Exam>>(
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
                      final exams = examSnapshot.data ?? const <Exam>[];
                      if (exams.isEmpty) {
                        return _F2Status(
                          icon: Icons.assignment_add,
                          title: 'لا توجد امتحانات في "${category.name}"',
                          message: 'أنشئ أول امتحان لهذه الفئة.',
                          actionLabel: 'إنشاء امتحان',
                          onAction: () => _showCreateDialog(categories),
                        );
                      }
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
                                  96,
                                ),
                                itemCount: exams.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  final exam = exams[index];
                                  return _ExamCard(
                                    exam: exam,
                                    categoryName: category.name,
                                    isSubmitting: _isSubmitting,
                                    onDelete: () => _confirmDelete(exam),
                                    onOpen: () => _openDetails(exam),
                                  );
                                },
                              ),
                            ),
                          );
                        },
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

// بطاقات الامتحان تعرض البيانات الحقيقية وتبقي الإجراءات واضحة ومنفصلة.
class _ExamCard extends StatelessWidget {
  const _ExamCard({
    required this.exam,
    required this.categoryName,
    required this.isSubmitting,
    required this.onDelete,
    required this.onOpen,
  });
  final Exam exam;
  final String categoryName;
  final bool isSubmitting;
  final VoidCallback onDelete;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date =
        '${exam.date.year}/${exam.date.month.toString().padLeft(2, '0')}/${exam.date.day.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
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
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.assignment_rounded,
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
              IconButton(
                onPressed: isSubmitting ? null : onDelete,
                tooltip: 'حذف الامتحان',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: theme.colorScheme.error,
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
          const SizedBox(height: 14),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.visibility_outlined),
              label: const Text('عرض الأسئلة'),
            ),
          ),
        ],
      ),
    );
  }
}

// يحتفظ بنص السؤال وخيار الإجابة الصحيحة أثناء إنشاء الامتحان.
class _QuestionDraft {
  final TextEditingController textController = TextEditingController();
  int correctIndex = 0;
}

// توحد شارات البيانات لتسهيل المسح البصري للامتحانات.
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

// يوحد الحالات الفارغة والخاطئة بمكون دعائي واحد مع إجراء اختياري.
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
