import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/category.dart';
import '../../services/category_service.dart';
import '../../services/services.dart';

// تُعرّف شاشة الإدارة عرض الفئات وعملياتها دون ربط الواجهة بأي SDK خارجية.
class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({super.key});

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  // جميع عمليات البيانات تمر عبر واجهة الخدمة المزيفة المفوضة في Services.
  final CategoryService _categoryService = Services.categories;
  bool _isSubmitting = false;

  // يحسن حوار الإضافة بتشكيل عربي واضح وقاعدة تحقق موحدة.
  Future<void> _showAddCategoryDialog() async {
    final formKey = GlobalKey<FormState>();
    final nameController = TextEditingController();

    final shouldAdd = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          title: const Row(
            children: [
              Icon(Icons.add_circle_rounded),
              SizedBox(width: 10),
              Text('إضافة فئة جديدة'),
            ],
          ),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('أدخل اسم الفئة ليظهر للمرشحين والمتقدمين.'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: nameController,
                    autofocus: true,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: 'اسم الفئة',
                      hintText: 'مثال: إشارات المرور',
                      helperText: 'حد أدنى حرفان واسم واضح للفئة',
                      prefixIcon: const Icon(Icons.category_outlined),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: Theme.of(
                            dialogContext,
                          ).colorScheme.outlineVariant,
                        ),
                      ),
                    ),
                    // تطبق قاعدة التحقق قبل تنفيذ أي استدعاء للخدمة.
                    validator: (value) {
                      // تتحقق الشروط بكتل صريحة لتكون الالتقاطات واضحة ولتجنب lint المراعاة.
                      if (value == null || value.trim().isEmpty) {
                        return 'يجب إدخال اسم الفئة';
                      }
                      if (value.trim().length < 2) {
                        return 'يجب أن يكون الاسم حرفين على الأقل';
                      }
                      if (value.trim().length > 60) {
                        return 'يجب ألا يتجاوز الاسم 60 حرفاً';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              onPressed: () {
                // لا يغلق الحوار ولا يتصل بالخدمة إلا بعد نجاح التحقق.
                // يغلق الحوار بصياغة شرطية صريحة بعد اجتياز قاعدة الاسم.
                if (formKey.currentState?.validate() ?? false) {
                  Navigator.of(dialogContext).pop(true);
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('حفظ الفئة'),
            ),
          ],
        ),
      ),
    );

    if (shouldAdd != true) {
      nameController.dispose();
      return;
    }

    final name = nameController.text.trim();
    nameController.dispose();

    // تمنع حالة الإرسال تكرار الطلبات وتعطي زر الحفظ حالة مرئية.
    setState(() => _isSubmitting = true);
    try {
      await _categoryService.addCategory(
        name,
        File('category-placeholder.jpg'),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تمت إضافة الفئة "$name" بنجاح'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تعذر إضافة الفئة: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  // يؤكد الحذف برسالة واضحة ويستبعد الفئات المرتبطة بالامتحانات.
  Future<void> _confirmAndDelete(Category category) async {
    final shouldDelete = await showDialog<bool>(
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
          title: const Text('تأكيد حذف الفئة'),
          content: Text(
            'هل تريد حذف "${category.name}" نهائياً؟ لا يمكن التراجع عن هذا الإجراء.',
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              icon: const Icon(Icons.delete_outline),
              label: const Text('حذف الفئة'),
            ),
          ],
        ),
      ),
    );

    if (shouldDelete != true) return;

    setState(() => _isSubmitting = true);
    try {
      await _categoryService.deleteCategory(category.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تم حذف "${category.name}"'),
        ),
      );
    } on CategoryInUseException catch (error) {
      if (!mounted) return;
      // يوضح الخطأ الخاص أن الفئة مرتبطة ويمنع الحذف بأمان.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(error.message),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('تعذر الحذف: $error'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // يجمع الاتجاه والشعار العلوي على تخطيط RTL متناسق عبر الجوال والويب.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: theme.colorScheme.surfaceContainerLowest,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(96),
          child: StreamBuilder<List<Category>>(
            // يعرض شارة العدد مباشرة من بث الخدمة ويحدثها عند كل تغيير.
            stream: _categoryService.watchCategories(),
            builder: (context, snapshot) {
              final count = snapshot.data?.length ?? 0;
              return _F1AppBar(
                title: 'إدارة الفئات',
                subtitle: 'تنظيم فئات الامتحان',
                countLabel: '$count فئات',
                icon: Icons.category_rounded,
              );
            },
          ),
        ),
        floatingActionButton: _isSubmitting
            ? null
            : FloatingActionButton.extended(
                onPressed: _showAddCategoryDialog,
                icon: const Icon(Icons.add_rounded),
                label: const Text('إضافة فئة'),
              ),
        body: StreamBuilder<List<Category>>(
          // يبقى الاشتراك متركزاً في طبقة الخدمة دون وصول مباشر للبيانات.
          stream: _categoryService.watchCategories(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return _StatusView(
                icon: Icons.cloud_off_rounded,
                title: 'تعذر تحميل الفئات',
                message: 'حدثت مشكلة أثناء قراءة الفئات، حاول مرة أخرى.',
                actionLabel: 'إعادة المحاولة',
                onAction: () => setState(() {}),
              );
            }

            final categories = snapshot.data ?? const <Category>[];

            // تعرض حالة الإفراغ دعوة واضحة لإضافة أول فئة من نفس الحوار.
            if (categories.isEmpty) {
              return _StatusView(
                icon: Icons.category_outlined,
                title: 'ابدأ بإضافة أول فئة',
                message:
                    'ستصلك فئات الامتحان هنا لتتمكن من تنظيم وإدارة المحتوى.',
                actionLabel: 'إضافة أول فئة',
                onAction: _showAddCategoryDialog,
              );
            }

            // يضبط عرض المحتوى على الشاشات الواسعة ويستخدم قائمة هجائية طبيعية للجوال.
            return LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 760;
                return Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1080),
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        isWide ? 24 : 16,
                        20,
                        isWide ? 24 : 16,
                        96,
                      ),
                      itemCount: categories.length,
                      // يفصل الفاصل بطاقات الفئات بمسافة ثابتة دون استخدام واصفات غير ضرورية.
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        return _ExaminerCategoryCard(
                          category: category,
                          isSubmitting: _isSubmitting,
                          onDelete: () => _confirmAndDelete(category),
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
    );
  }
}

// يبني رأساً موحداً بعنوان وشارة عدد متسقة مع الهوية البصرية للتطبيق.
class _F1AppBar extends StatelessWidget {
  const _F1AppBar({
    required this.title,
    required this.subtitle,
    required this.countLabel,
    required this.icon,
  });

  final String title;
  final String subtitle;
  final String countLabel;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppBar(
      toolbarHeight: 96,
      elevation: 0,
      scrolledUnderElevation: 1,
      backgroundColor: theme.colorScheme.surface,
      surfaceTintColor: theme.colorScheme.primaryContainer,
      titleSpacing: 20,
      title: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primaryContainer,
                ],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: theme.colorScheme.onPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              countLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ينتقل بين الصورة الحقيقية والرمز الزخرفي ويعالج أخطاء الصورة دون تعطل الواجهة.
class _CategoryThumbnail extends StatelessWidget {
  const _CategoryThumbnail({required this.category});
  final Category category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget fallback() => Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.colorScheme.primaryContainer,
            theme.colorScheme.secondaryContainer,
          ],
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(
        Icons.traffic_rounded,
        size: 34,
        color: theme.colorScheme.primary,
      ),
    );

    Widget imageWidget;
    final image = category.imageBase64;
    if (image.isEmpty) {
      imageWidget = fallback();
    } else if (image.startsWith('http')) {
      // يعرض البديل عند فشل تحميل الصورة ويغلق مسار الخطأ بصياغة واضحة.
      imageWidget = Image.network(
        image,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback(),
      );
    } else {
      try {
        final normalized = image.contains(',') ? image.split(',').last : image;
        // يعالج مسار Base64 المكسور ويستخدم أيقونة بديلة بنفس نسبة البطاقة.
        imageWidget = Image.memory(
          base64Decode(normalized),
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => fallback(),
        );
      } catch (_) {
        imageWidget = fallback();
      }
    }

    return Container(
      width: 72,
      height: 72,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: imageWidget,
    );
  }
}

// تبرز البطاقة اسم الفئة والحالة والإجراء مع حواف وظلال خفيفة ومتوازنة.
class _ExaminerCategoryCard extends StatelessWidget {
  const _ExaminerCategoryCard({
    required this.category,
    required this.isSubmitting,
    required this.onDelete,
  });
  final Category category;
  final bool isSubmitting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 112),
      padding: const EdgeInsets.all(12),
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
      child: Row(
        children: [
          _CategoryThumbnail(category: category),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  category.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_outline, size: 14),
                      SizedBox(width: 5),
                      Text('جاهزة للاستخدام'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: isSubmitting ? null : onDelete,
            tooltip: 'حذف الفئة',
            icon: Icon(
              Icons.delete_outline_rounded,
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ),
    );
  }
}

// يوحد حالات الفراغ والخطأ ويعطي إجراءً رئيسياً عند توفره.
class _StatusView extends StatelessWidget {
  const _StatusView({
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
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer.withValues(
                    alpha: .55,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 42, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 20),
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
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.add_rounded),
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
